class_name Move
extends RefCounted
## Один ход. Фигуры ссылаются по id, чтобы ход работал и на копии доски.

var piece_id: int = 0
var from: Vector2i
var to: Vector2i
## id съедаемой фигуры, -1 — без взятия.
var captured_id: int = -1
## Ход заканчивается на последней горизонтали фигурой, которая умеет превращаться.
var is_promotion: bool = false
## Во что превратиться. null — в фигуру по умолчанию (PieceData.promotion_default).
var promote_to: PieceData = null
## Отказ от второго хода кристальной фигуры («Завершить ход»).
var is_pass: bool = false
## Групповой шаг миньонов: все миньоны стороны идут на 1 клетку вперёд.
## piece_id/from/to — одного из шагающих (для подсветки и анимации), шагают все.
var is_group: bool = false


static func make_pass(piece: PieceInstance) -> Move:
	var m := Move.new()
	m.piece_id = piece.id
	m.from = piece.pos
	m.to = piece.pos
	m.is_pass = true
	return m


func is_capture() -> bool:
	return captured_id != -1


func _to_string() -> String:
	if is_pass:
		return "pass"
	if is_group:
		return "group"
	return "%s->%s%s" % [from, to, " x" if is_capture() else ""]
