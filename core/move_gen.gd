class_name MoveGen
## Генерация ходов. Одна и та же функция и для подсветки игроку, и для ИИ.

const _UNLIMITED := 1000


## Все ходы фигуры piece на доске board.
static func get_moves(board: BoardState, piece: PieceInstance) -> Array[Move]:
	var moves: Array[Move] = []
	if board.is_over():
		return moves
	var fy := board.forward_y(piece.side)
	var seen := {}  # клетки, куда ход уже добавлен (правила могут пересекаться)
	for rule in piece.get_rules():
		var limit := 1
		if rule.slide:
			limit = rule.max_steps if rule.max_steps > 0 else _UNLIMITED
		if rule.always_double_step or (rule.double_first_step and not piece.has_moved):
			limit = maxi(limit, 2)
		for d in rule.get_dirs():
			var step := to_board_dir(d, fy, piece.facing if piece.data.rotating_direction else 0)
			var p := piece.pos
			for i in limit:
				p += step
				if not board.in_bounds(p):
					break
				var other := board.piece_at(p)
				if other == null:
					if rule.mode != MoveRule.Mode.CAPTURE_ONLY and not seen.has(p):
						seen[p] = true
						moves.append(_make_move(board, piece, p, null))
				else:
					if other.side != piece.side and rule.mode != MoveRule.Mode.MOVE_ONLY \
							and not seen.has(p) and can_capture(board, piece, other):
						seen[p] = true
						moves.append(_make_move(board, piece, p, other))
					if not rule.ignore_blockers:
						break
	return moves


## Все ходы стороны side.
static func get_all_moves(board: BoardState, side: int) -> Array[Move]:
	var moves: Array[Move] = []
	for piece in board.pieces:
		if piece.side == side:
			moves.append_array(get_moves(board, piece))
	return moves


static func has_any_move(board: BoardState, side: int) -> bool:
	for piece in board.pieces:
		if piece.side == side and not get_moves(board, piece).is_empty():
			return true
	return false


## Может ли attacker съесть victim с учётом эффектов (каменная и т.п.).
static func can_capture(board: BoardState, attacker: PieceInstance, victim: PieceInstance) -> bool:
	for e in victim.get_effects():
		if not e.allows_capture(board, victim, attacker, victim):
			return false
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


static func _make_move(board: BoardState, piece: PieceInstance, to: Vector2i, victim: PieceInstance) -> Move:
	var m := Move.new()
	m.piece_id = piece.id
	m.from = piece.pos
	m.to = to
	if victim != null:
		m.captured_id = victim.id
	m.is_promotion = piece.data.can_promote() and to.y == board.last_rank(piece.side)
	return m
