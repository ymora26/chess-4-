class_name BattleSetup
extends RefCounted
## Описание партии: размер доски, расстановка обеих сторон, таймер, кто играет за каждую сторону.
## По нему экран партии строит BoardState. Расстановку врага пишут в его координатах доски (он вверху).

var title: String = ""
var size: Vector2i = Vector2i(6, 6)
## Каждая запись: {side, data, pos, spell, status, ref}. ref — фигура войска игрока (ArmyPiece) или null.
var placements: Array[Dictionary] = []
## Время на все ходы игрока за партию, в секундах.
var time_limit: float = 180.0
## Ум ИИ за каждую сторону (1–100). 0 — ходит человек.
var player_ai_level: int = 0
var enemy_ai_level: int = 50
## Тестовая партия из меню (не часть забега).
var is_debug: bool = false
## После build_board(): id фигуры на доске → ref из расстановки.
var piece_refs: Dictionary = {}


func add(side: int, data: PieceData, pos: Vector2i, spell: SpellData = null, status: StatusData = null, ref: Variant = null) -> void:
	placements.append({side = side, data = data, pos = pos, spell = spell, status = status, ref = ref})


func ai_level(side: int) -> int:
	return player_ai_level if side == BoardState.PLAYER else enemy_ai_level


func build_board() -> BoardState:
	var board := BoardState.new(size.x, size.y)
	piece_refs.clear()
	for p in placements:
		var piece := board.add_piece(p.data, p.side, p.pos, p.spell, p.status)
		if p.ref != null:
			piece_refs[piece.id] = p.ref
	return board


## Фигуры войска, которые погибли в партии и исчезают навсегда (кристальные).
func lost_refs(board: BoardState) -> Array:
	var lost: Array = []
	for id in piece_refs:
		var ref = piece_refs[id]
		if board.get_piece(id) == null and ref.spell != null and ref.spell.lost_on_death:
			lost.append(ref)
	return lost
