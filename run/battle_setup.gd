class_name BattleSetup
extends RefCounted
## Описание партии: размер доски, расстановка обеих сторон, таймер, кто играет за врага.
## По нему экран партии строит BoardState. Расстановку врага пишут в его координатах доски (он вверху).

var title: String = ""
var size: Vector2i = Vector2i(6, 6)
## Каждая запись: {side, data, pos, spell, status}.
var placements: Array[Dictionary] = []
## Время на все ходы игрока за партию, в секундах.
var time_limit: float = 180.0
## Ум ИИ за каждую сторону (1–100). 0 — ходит человек.
var player_ai_level: int = 0
var enemy_ai_level: int = 50
## Тестовая партия из меню (не часть забега).
var is_debug: bool = false


func add(side: int, data: PieceData, pos: Vector2i, spell: SpellData = null, status: StatusData = null) -> void:
	placements.append({side = side, data = data, pos = pos, spell = spell, status = status})


func ai_level(side: int) -> int:
	return player_ai_level if side == BoardState.PLAYER else enemy_ai_level


func build_board() -> BoardState:
	var board := BoardState.new(size.x, size.y)
	for p in placements:
		board.add_piece(p.data, p.side, p.pos, p.spell, p.status)
	return board
