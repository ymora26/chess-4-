class_name DropZone
extends PanelContainer
## Область, куда можно бросить перетаскиваемое (фигуру — в запас, карточку — обратно в колоду).

signal dropped(data: Dictionary)

## Какие типы перетаскивания принимает: "piece", "card".
@export var accepts: PackedStringArray = ["piece"]


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and accepts.has(data.get("type", ""))


func _drop_data(_at: Vector2, data: Variant) -> void:
	dropped.emit(data)
