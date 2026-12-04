class_name MoveGen
## Генерация ходов. Одна и та же функция и для подсветки игроку, и для ИИ.
## Учитывает все правила: второй ход кристальной, обязательное взятие провокатора, каменную.

const _UNLIMITED := 1000


## Все разрешённые ходы стороны side (с ходом-пропуском, если сейчас второй ход кристальной).
static func get_all_moves(board: BoardState, side: int) -> Array[Move]:
	var moves: Array[Move] = []
	if board.is_over():
		return moves
	var pending: PieceInstance = null
	if board.pending_id != -1 and side == board.side_to_move:
		pending = board.get_piece(board.pending_id)
	if pending != null:
		moves = _piece_moves(board, pending)
		# Кристальный миньон: второй ход может быть ещё одним групповым шагом.
		if pending.data.group_step:
			var again := _group_move(board, side)
			if again != null:
				moves.append(again)
	else:
		for piece in board.pieces:
			if piece.side == side:
				moves.append_array(_piece_moves(board, piece))
		var group := _group_move(board, side)
		if group != null:
			moves.append(group)
	moves = _apply_forced(board, moves)
	var is_forced := moves.any(func(m: Move) -> bool: return _is_forced_capture(board, m))
	# Пропуск второго хода кристальной запрещён, если она может съесть провокатора:
	# провокатор — контра кристальной, его взятие обязательно и вторым ходом.
	if pending != null and not is_forced:
		moves.append(Move.make_pass(pending))
	return moves


## Разрешённые ходы одной фигуры (для подсветки). Ход-пропуск сюда не входит.
## Групповой шаг есть у каждого шагающего миньона: клетка перед ним (шагают все вместе).
static func get_moves(board: BoardState, piece: PieceInstance) -> Array[Move]:
	var result: Array[Move] = []
	for m in get_all_moves(board, piece.side):
		if m.is_pass:
			continue
		if m.is_group:
			for step in group_steps(board, piece.side):
				if step[0] == piece:
					var own := _make_move(board, piece, step[1], null)
					own.is_group = true
					own.is_promotion = false
					result.append(own)
		elif m.piece_id == piece.id:
			result.append(m)
	return result


## Групповой шаг стороны side: список [фигура, клетка] — кто куда шагнёт.
## Шагают все фигуры с group_step, каждая — если клетка перед ней свободна. Считаем от передних
## к задним, поэтому колонна миньонов шагает целиком (задний занимает клетку, которую освободил передний).
static func group_steps(board: BoardState, side: int) -> Array:
	var group: Array[PieceInstance] = []
	for p in board.pieces:
		if p.side == side and p.data.group_step:
			group.append(p)
	if group.is_empty():
		return []
	var fy := board.forward_y(side)
	# Передние — ближе к краю противника.
	group.sort_custom(func(a: PieceInstance, b: PieceInstance) -> bool: return a.pos.y * -fy < b.pos.y * -fy)
	var vacated := {}
	var taken := {}
	var steps: Array = []
	for p in group:
		var to := p.pos + Vector2i(0, fy)
		if not board.in_bounds(to) or taken.has(to) or on_enemy_trail(board, side, to):
			continue
		if board.piece_at(to) != null and not vacated.has(to):
			continue
		vacated[p.pos] = true
		taken[to] = true
		steps.append([p, to])
	return steps


static func has_any_move(board: BoardState, side: int) -> bool:
	return not get_all_moves(board, side).is_empty()


## Может ли attacker съесть victim с учётом эффектов (каменная и т.п.).
static func can_capture(board: BoardState, attacker: PieceInstance, victim: PieceInstance) -> bool:
	if victim.has_effects():
		for e in victim.get_effects():
			if not e.allows_capture(board, victim, attacker, victim):
				return false
	if attacker.has_effects():
		for e in attacker.get_effects():
			if not e.allows_capture(board, attacker, attacker, victim):
				return false
	return true


## Направление из координат владельца (y+ = вперёд) в координаты доски,
## плюс поворот флюгера на facing × 90° по часовой (как видно на экране).
static func to_board_dir(d: Vector2i, forward_y: int, facing: int) -> Vector2i:
	var b := Vector2i(d.x, d.y * forward_y)
	for i in facing:
		b = Vector2i(-b.y, b.x)
	return b


# --- Внутреннее --------------------------------------------------------------

## Ходы фигуры по её правилам (без правил уровня стороны вроде провокатора).
static func _piece_moves(board: BoardState, piece: PieceInstance) -> Array[Move]:
	if piece.data.big:
		return _big_moves(board, piece)
	var moves: Array[Move] = []
	var fy := board.forward_y(piece.side)
	var seen := {}  # клетки, куда ход уже добавлен (правила могут пересекаться)
	for rule in piece.get_rules():
		var limit := 1
		if rule.slide:
			limit = rule.max_steps if rule.max_steps > 0 else _UNLIMITED
		if rule.always_double_step or (rule.double_first_step and not piece.has_moved):
			limit = maxi(limit, 2)
		for d in rule.get_dirs():
			var step := to_board_dir(d, fy, piece.facing if piece.move_data().rotating_direction else 0)
			var p := piece.pos
			for i in limit:
				p += step
				if not board.in_bounds(p):
					break
				if rule.needs_free_step and not _has_free_step(board, piece.pos, p):
					break
				var other := board.piece_at(p)
				# След голема противника: пройти можно, закончить ход нельзя.
				if on_enemy_trail(board, piece.side, p):
					if other != null and not rule.ignore_blockers:
						break
					continue
				if other == null:
					if rule.mode != MoveRule.Mode.CAPTURE_ONLY and not seen.has(p):
						seen[p] = true
						moves.append(_make_move(board, piece, p, null))
				else:
					if other.side != piece.side and rule.mode != MoveRule.Mode.MOVE_ONLY \
							and not seen.has(p) and can_capture(board, piece, other) \
							and (not rule.capture_needs_clear_path or _line_clear(board, piece.pos, p)):
						seen[p] = true
						moves.append(_make_move(board, piece, p, other))
					if not rule.ignore_blockers:
						break
	return moves


## Клетка — след голема противника стороны side (закончить на ней ход нельзя).
static func on_enemy_trail(board: BoardState, side: int, cell: Vector2i) -> bool:
	return not board.trail.is_empty() and board.trail.get(cell, side) != side


## Ходы фигуры 2×2: каждое правило в масштабе ×2. Цель — левый верхний угол новой позиции.
## Нельзя встать на свою фигуру; все фигуры противника под новыми клетками съедаются.
static func _big_moves(board: BoardState, piece: PieceInstance) -> Array[Move]:
	var moves: Array[Move] = []
	var fy := board.forward_y(piece.side)
	var seen := {}
	for rule in piece.get_rules():
		var limit := 1
		if rule.slide:
			limit = rule.max_steps if rule.max_steps > 0 else _UNLIMITED
		for d in rule.get_dirs():
			var step := to_board_dir(d, fy, 0) * 2
			var anchor := piece.pos
			for i in limit:
				anchor += step
				if not board.fits(piece.data, anchor):
					break
				var victims: Array[PieceInstance] = []
				var blocked := false
				var on_trail := false
				for c in BoardState.footprint_at(piece.data, anchor):
					on_trail = on_trail or on_enemy_trail(board, piece.side, c)
					var other := board.piece_at(c)
					if other == null or other == piece or victims.has(other):
						continue
					if other.side == piece.side or not can_capture(board, piece, other):
						blocked = true
						break
					victims.append(other)
				if blocked:
					if rule.ignore_blockers:
						continue
					break
				var allowed := not on_trail and not seen.has(anchor)
				if victims.is_empty():
					allowed = allowed and rule.mode != MoveRule.Mode.CAPTURE_ONLY
				else:
					allowed = allowed and rule.mode != MoveRule.Mode.MOVE_ONLY
				if allowed:
					seen[anchor] = true
					# Взятие засчитываем по самой дорогой жертве (коронованная — важнее всех).
					victims.sort_custom(func(a: PieceInstance, b: PieceInstance) -> bool:
						return (1000 if a.is_crowned() else a.total_cost()) > (1000 if b.is_crowned() else b.total_cost()))
					moves.append(_make_move(board, piece, anchor, victims[0] if not victims.is_empty() else null))
				if not victims.is_empty() and not rule.ignore_blockers:
					break
	return moves


## Один ход «групповой шаг» на всю сторону (null — шагать некому).
static func _group_move(board: BoardState, side: int) -> Move:
	var steps := group_steps(board, side)
	if steps.is_empty():
		return null
	var m := _make_move(board, steps[0][0], steps[0][1], null)
	m.is_group = true
	m.is_promotion = false
	return m


## Есть ли пустая клетка, соседняя и с from, и с to (через неё можно «прошагать» на 2 клетки).
static func _has_free_step(board: BoardState, from: Vector2i, to: Vector2i) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var c := from + Vector2i(dx, dy)
			if c == from or c == to or maxi(absi(c.x - to.x), absi(c.y - to.y)) > 1:
				continue
			if board.in_bounds(c) and board.piece_at(c) == null:
				return true
	return false


## Пусты ли все клетки строго между from и to (по прямой или диагонали).
static func _line_clear(board: BoardState, from: Vector2i, to: Vector2i) -> bool:
	var unit := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var p := from + unit
	while p != to:
		if board.piece_at(p) != null:
			return false
		p += unit
	return true


## Обязательные взятия (провокатор): если есть взятия «обязательных целей» — остаются только они.
static func _apply_forced(board: BoardState, moves: Array[Move]) -> Array[Move]:
	var forced: Array[Move] = []
	for m in moves:
		if _is_forced_capture(board, m):
			forced.append(m)
	return forced if not forced.is_empty() else moves


## Ход — взятие «обязательной цели» (провокатора).
static func _is_forced_capture(board: BoardState, m: Move) -> bool:
	if m.is_pass or not m.is_capture():
		return false
	var victim := board.get_piece(m.captured_id)
	if victim == null or not victim.has_effects():
		return false
	for e in victim.get_effects():
		if e.is_forced_target(board, victim):
			return true
	return false


static func _make_move(board: BoardState, piece: PieceInstance, to: Vector2i, victim: PieceInstance) -> Move:
	var m := Move.new()
	m.piece_id = piece.id
	m.from = piece.pos
	m.to = to
	if victim != null:
		m.captured_id = victim.id
	m.is_promotion = piece.data.can_promote() and to.y == board.last_rank(piece.side)
	return m
