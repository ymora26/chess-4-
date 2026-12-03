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


func is_capture() -> bool:
	return captured_id != -1


func _to_string() -> String:
	return "%s->%s%s" % [from, to, " x" if is_capture() else ""]
