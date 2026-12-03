class_name StatusData
extends Resource
## Статус (карточка): коронованный, наследник, провокатор. res://data/statuses/*.tres

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## Добавка к общей стоимости фигуры и цена карточки в магазине.
@export var cost: int = 0
@export var icon: Texture2D
@export var effect: PieceEffect
