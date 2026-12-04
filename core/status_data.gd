class_name StatusData
extends Resource
## Статус (карточка): коронованный, наследник, провокатор. res://data/statuses/*.tres

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## Добавка к общей стоимости фигуры и цена карточки в магазине.
@export var cost: int = 0
## Цена карточки в магазине; -1 — равна cost (у короны cost 0, а карточка платная).
@export var shop_price: int = -1
## Как часто карточка выпадает в магазине относительно других статусов (вес).
@export var shop_weight: float = 1.0
@export var icon: Texture2D
@export var effect: PieceEffect


func card_price() -> int:
	return shop_price if shop_price >= 0 else cost
