class_name BattleFactory
## Готовые расстановки. Временные: настоящие войска врагов появятся на этапе 6 (ArmyData).

const LIBRARY: PieceLibrary = preload("res://data/piece_library.tres")
const CROWNED: StatusData = preload("res://data/statuses/crowned.tres")

## Задний ряд «классики» для разных ширин доски.
const CLASSIC_BACK_ROWS := {
	6: [&"rook", &"knight", &"queen", &"king", &"knight", &"rook"],
	7: [&"rook", &"knight", &"bishop", &"queen", &"king", &"knight", &"rook"],
	8: [&"rook", &"knight", &"bishop", &"queen", &"king", &"bishop", &"knight", &"rook"],
}


static func piece(piece_id: StringName) -> PieceData:
	return LIBRARY.get_by_id(piece_id)


## Обычные шахматы на доске n×n (n = 6, 7, 8), обе стороны — люди.
static func classic(n: int) -> BattleSetup:
	var s := BattleSetup.new()
	s.title = "Тест: классика %d×%d" % [n, n]
	s.size = Vector2i(n, n)
	s.is_debug = true
	s.time_limit = 300.0
	var pawns: Array = []
	pawns.resize(n)
	pawns.fill(&"pawn")
	_add_rows(s, CLASSIC_BACK_ROWS[n], pawns)
	return s


## 8×8 со всеми фигурами: лучник, флюгер, блотные пешки.
static func all_pieces() -> BattleSetup:
	var s := BattleSetup.new()
	s.title = "Тест: все фигуры 8×8"
	s.size = Vector2i(8, 8)
	s.is_debug = true
	s.time_limit = 300.0
	var back := [&"rook", &"archer", &"bishop", &"queen", &"king", &"vane", &"knight", &"rook"]
	var pawns := [&"pawn", &"blot_pawn", &"pawn", &"blot_pawn", &"pawn", &"blot_pawn", &"pawn", &"blot_pawn"]
	_add_rows(s, back, pawns)
	return s


## Временная партия забега: стартовое войско (конь, король, слон, 3 пешки) против такого же.
static func starter_battle(n: int) -> BattleSetup:
	var s := BattleSetup.new()
	s.size = Vector2i(n, n)
	var c := n / 2
	var back: Array = []
	back.resize(n)
	back[c - 1] = &"knight"
	back[c] = &"king"
	back[c + 1] = &"bishop"
	var pawns: Array = []
	pawns.resize(n)
	for x in [c - 1, c, c + 1]:
		pawns[x] = &"pawn"
	_add_rows(s, back, pawns)
	return s


## Ставит одинаковые ряды обеим сторонам: игрок внизу, враг вверху. null в ряду — пустая клетка.
## Король — коронованный.
static func _add_rows(s: BattleSetup, back: Array, front: Array) -> void:
	var h := s.size.y
	for side in [BoardState.PLAYER, BoardState.ENEMY]:
		var back_y := h - 1 if side == BoardState.PLAYER else 0
		var front_y := h - 2 if side == BoardState.PLAYER else 1
		for x in back.size():
			if back[x] != null:
				s.add(side, piece(back[x]), Vector2i(x, back_y), null, CROWNED if back[x] == &"king" else null)
		for x in front.size():
			if front[x] != null:
				s.add(side, piece(front[x]), Vector2i(x, front_y))
