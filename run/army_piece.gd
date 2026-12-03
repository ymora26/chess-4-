class_name ArmyPiece
extends RefCounted
## Фигура войска игрока между партиями. Всегда хранит исходный тип (пешка остаётся пешкой).

const RESERVE := Vector2i(-1, -1)

var data: PieceData
var spell: SpellData
var status: StatusData
## Клетка в рядах игрока: x — столбец, y — ряд: 0 — задний (нижний край доски), 1 — передний.
## RESERVE — фигура в запасе, не расставлена.
var slot: Vector2i = RESERVE


func _init(piece_data: PieceData = null, at: Vector2i = RESERVE, piece_spell: SpellData = null, piece_status: StatusData = null) -> void:
	data = piece_data
	slot = at
	spell = piece_spell
	status = piece_status


func is_placed() -> bool:
	return slot != RESERVE


## Временная фигура для показа (панель информации, картинка).
func to_instance(side: int = BoardState.PLAYER) -> PieceInstance:
	var p := PieceInstance.new()
	p.data = data
	p.base_data = data
	p.side = side
	p.spell = spell
	p.status = status
	return p


func total_cost() -> int:
	return to_instance().total_cost()


## Цена продажи: 50% общей стоимости без статуса (карточка статуса возвращается игроку), вниз, минимум 1.
func sell_price() -> int:
	var p := to_instance()
	p.status = null
	return maxi(1, p.total_cost() / 2)


func title() -> String:
	var t := data.display_name
	if spell != null:
		t += " (%s)" % spell.display_name.to_lower()
	return t
