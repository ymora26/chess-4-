class_name Rules
## Применение хода и все особые правила. Работает и на настоящей доске, и на копии для ИИ.
## Особые эффекты (заклинания, статусы) срабатывают через события PieceEffect:
## on_move, on_capture, on_death, on_turn_start.


## Применить ход. Ход должен быть получен из MoveGen для этой доски (или её копии).
static func apply_move(board: BoardState, move: Move) -> void:
	var piece := board.get_piece(move.piece_id)
	assert(piece != null, "нет фигуры с id %d" % move.piece_id)
	if move.is_pass:
		# Отказ от второго хода кристальной фигуры.
		board.pending_id = -1
		_end_turn(board)
		return
	if move.is_group:
		_apply_group(board, move)
		return
	var is_second_move := board.pending_id == piece.id
	# Жертвы: фигура на клетке хода, у фигуры 2×2 — все фигуры противника под её новыми клетками.
	var victims: Array[PieceInstance] = []
	for c in BoardState.footprint_at(piece.data, move.to):
		var other := board.piece_at(c)
		if other != null and other != piece and other.side != piece.side and not victims.has(other):
			victims.append(other)
	for v in victims:
		board.remove_piece(v)

	if piece.data.leaves_trail:
		_leave_trail(board, piece, move.from, move.to)
	board.move_piece(piece, move.to)
	piece.has_moved = true
	if piece.move_data().rotating_direction:
		piece.facing = (piece.facing + 1) % 4
		# Уткнулся стрелкой в край доски — разворачивается на 180°.
		if _faces_edge(board, piece):
			piece.facing = (piece.facing + 2) % 4
	# Ардан: после своего хода ходит следующей фигурой (пешка ↔ ферзь).
	piece.advance_form()
	if move.is_promotion:
		piece.data = promotion_target(piece, move.promote_to)
		# Превратилась во флюгер на последней горизонтали — стрелка смотрит в край, разворачиваем.
		if piece.data.rotating_direction and _faces_edge(board, piece):
			piece.facing = (piece.facing + 2) % 4

	_emit_move(board, move)
	for victim in victims:
		_emit_capture(board, piece, victim)
		_emit_death(board, victim, piece)
		# Коронованный погиб и корону никто не подхватил (наследник) — партия окончена.
		if victim.is_crowned() and not board.has_crowned(victim.side):
			board.winner = piece.side

	# Кристальная: после первого хода — ещё один ход этой же фигурой (по желанию).
	if not is_second_move and not board.is_over() and board.get_piece(piece.id) == piece \
			and _extra_moves(piece) > 0:
		board.pending_id = piece.id
		board.turn += 1
		return
	board.pending_id = -1
	_end_turn(board)


## Групповой шаг: все миньоны стороны идут на 1 клетку вперёд (без взятий).
## Дошедший до последней горизонтали превращается в фигуру по умолчанию (ферзь).
## Если среди шагнувших есть кристальный миньон, а это был первый ход — он даёт второй ход
## (ещё один групповой шаг или взятие этим миньоном).
static func _apply_group(board: BoardState, move: Move) -> void:
	var side := board.side_to_move
	var is_second_move := board.pending_id != -1
	var extra: PieceInstance = null
	for step in MoveGen.group_steps(board, side):
		var p: PieceInstance = step[0]
		board.move_piece(p, step[1])
		p.has_moved = true
		if p.data.can_promote() and p.pos.y == board.last_rank(side):
			p.data = promotion_target(p)
		if extra == null and p.data.group_step and _extra_moves(p) > 0:
			extra = p
	_emit_move(board, move)
	if not is_second_move and not board.is_over() and extra != null:
		board.pending_id = extra.id
		board.turn += 1
		return
	board.pending_id = -1
	_end_turn(board)


## Начало хода стороны side на настоящей доске: Дндшники бросают кубик.
## На копиях доски в поиске ИИ кубик не бросается — фигура ходит тем, что выпало.
## Возвращает фигуры, которые бросили кубик.
static func roll_forms(board: BoardState, side: int, rng: RandomNumberGenerator) -> Array[PieceInstance]:
	var rolled: Array[PieceInstance] = []
	for p in board.pieces:
		if p.side == side and p.data.has_random_form():
			p.form = p.data.random_forms[rng.randi_range(0, p.data.random_forms.size() - 1)]
			p.facing = 0
			# Выпал флюгер, а стрелка смотрит в край — разворачиваем, как при превращении.
			if p.form.rotating_direction and _faces_edge(board, p):
				p.facing = 2
			rolled.append(p)
	return rolled


## След голема: стартовая клетка и все клетки пути до конечной (не включая её).
## Ход не по прямой (конский шаг) оставляет след только на старте.
static func _leave_trail(board: BoardState, piece: PieceInstance, from: Vector2i, to: Vector2i) -> void:
	var d := to - from
	var straight := d.x == 0 or d.y == 0 or absi(d.x) == absi(d.y)
	var unit := Vector2i(signi(d.x), signi(d.y))
	var c := from
	while true:
		board.trail[c] = piece.side
		if not straight:
			break
		c += unit
		if c == to:
			break


static func _end_turn(board: BoardState) -> void:
	board.turn += 1
	board.side_to_move = BoardState.opponent(board.side_to_move)
	# Начался ход стороны — её след голема исчезает.
	if not board.trail.is_empty():
		for c in board.trail.keys():
			if board.trail[c] == board.side_to_move:
				board.trail.erase(c)
	if not board.is_over():
		_emit_turn_start(board, board.side_to_move)


static func _extra_moves(piece: PieceInstance) -> int:
	var total := 0
	if piece.has_effects():
		for e in piece.get_effects():
			total += e.extra_moves_per_turn(piece)
	return total


## Если у стороны, чей ход, нет ходов — партия заканчивается по материалу.
## Вызывать после хода на настоящей доске. Возвращает true, если партия окончена.
static func check_no_moves(board: BoardState) -> bool:
	if board.is_over():
		return true
	if not MoveGen.has_any_move(board, board.side_to_move):
		board.winner = winner_by_material(board)
		return true
	return false


## Победитель по материалу. Равный материал — поражение игрока.
static func winner_by_material(board: BoardState) -> int:
	if board.material(BoardState.PLAYER) > board.material(BoardState.ENEMY):
		return BoardState.PLAYER
	return BoardState.ENEMY


## Смотрит ли поворотная фигура прямо в край доски: все её собственные ходы по стрелке уходят за доску
## (ходы от заклинаний, например конский шаг, не считаются).
static func _faces_edge(board: BoardState, piece: PieceInstance) -> bool:
	var fy := board.forward_y(piece.side)
	for rule in piece.move_data().moves:
		for d in rule.get_dirs():
			if board.in_bounds(piece.pos + MoveGen.to_board_dir(d, fy, piece.facing)):
				return false
	return true


# --- События -----------------------------------------------------------------
# Рассылаются всем эффектам на доске (плюс погибшей фигуре для on_death).

## Фигуры с эффектами (копия списка: эффекты могут менять доску). Пусто — быстрый выход для ИИ.
static func _holders(board: BoardState) -> Array[PieceInstance]:
	var result: Array[PieceInstance] = []
	for p in board.pieces:
		if p.has_effects():
			result.append(p)
	return result


static func _emit_move(board: BoardState, move: Move) -> void:
	for holder in _holders(board):
		for e in holder.get_effects():
			e.on_move(board, holder, move)


static func _emit_capture(board: BoardState, attacker: PieceInstance, victim: PieceInstance) -> void:
	for holder in _holders(board):
		for e in holder.get_effects():
			e.on_capture(board, holder, attacker, victim)
	for e in victim.get_effects():
		e.on_capture(board, victim, attacker, victim)


static func _emit_death(board: BoardState, dead: PieceInstance, killer: PieceInstance) -> void:
	for e in dead.get_effects():
		e.on_death(board, dead, dead, killer)
	for holder in _holders(board):
		for e in holder.get_effects():
			e.on_death(board, holder, dead, killer)


static func _emit_turn_start(board: BoardState, side: int) -> void:
	for holder in _holders(board):
		for e in holder.get_effects():
			e.on_turn_start(board, holder, side)


# --- Превращение пешки ---------------------------------------------------------
# Заклинание остаётся на фигуре и после превращения, поэтому стать можно только той фигурой,
# на которую это заклинание можно наложить (каменная — общая стоимость до 3, кристальная — до 4).

## Если выбранная (или фигура по умолчанию) не подходит — первая подходящая из этого ряда.
const PROMOTION_FALLBACK := [&"queen", &"rook", &"bishop", &"knight"]


## Может ли фигура piece (с её заклинанием и статусом) превратиться в data.
## В пешку (и блатную — любую фигуру, которая сама превращается) нельзя; в короля можно.
static func can_promote_to(piece: PieceInstance, data: PieceData) -> bool:
	return data != null and not data.can_promote() and Loadout.spell_error(data, piece.spell, piece.status) == ""


## Фигуры из списка, в которые piece может превратиться (для окна выбора).
static func promotion_options(piece: PieceInstance, pieces: Array[PieceData]) -> Array[PieceData]:
	var result: Array[PieceData] = []
	for d in pieces:
		if can_promote_to(piece, d):
			result.append(d)
	return result


## Во что превратится piece: выбранная wanted, иначе фигура по умолчанию, иначе первая подходящая
## из PROMOTION_FALLBACK. Если не подходит ничего — остаётся собой.
static func promotion_target(piece: PieceInstance, wanted: PieceData = null) -> PieceData:
	if can_promote_to(piece, wanted):
		return wanted
	if can_promote_to(piece, piece.data.promotion_default):
		return piece.data.promotion_default
	var library: PieceLibrary = load("res://data/piece_library.tres")
	for id in PROMOTION_FALLBACK:
		var d := library.get_by_id(id)
		if can_promote_to(piece, d):
			return d
	return piece.data