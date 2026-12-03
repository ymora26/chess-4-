class_name PieceLibrary
extends Resource
## Список всех фигур игры (res://data/piece_library.tres).
## Новую фигуру добавляйте сюда — она появится в выборе превращения пешки (позже и в магазине).

@export var pieces: Array[PieceData] = []


func get_by_id(piece_id: StringName) -> PieceData:
	for p in pieces:
		if p.id == piece_id:
			return p
	push_error("Нет фигуры с id '%s' в библиотеке" % piece_id)
	return null
