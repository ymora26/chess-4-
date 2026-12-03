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
## Пока нет ИИ — за врага ходит человек (игра за обе стороны).
var enemy_is_human: bool = true
## Тестовая партия из меню (не часть забега).
var is_debug: bool = false


func add(side: int, data: PieceData, pos: Vector2i, spell: SpellData = null, status: StatusData = null) -> void:
	placements.append({side = side, data = data, pos = pos, spell = spell, status = status})


func build_board() -> BoardState:
	var board := BoardState.new(size.x, size.y)
	for p in placements:
		board.add_piece(p.data, p.side, p.pos, p.spell, p.status)
	return board
