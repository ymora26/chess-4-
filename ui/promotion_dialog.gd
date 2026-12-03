class_name PromotionDialog
extends Control
## Выбор фигуры для превращения пешки. open() показывает окно, выбор приходит сигналом chosen.

signal chosen(data: PieceData)


func _ready() -> void:
	hide()


func open(pieces: Array[PieceData], side: int) -> void:
	var grid: GridContainer = %Choices
	for child in grid.get_children():
		child.queue_free()
	for data in pieces:
		var b := Button.new()
		b.text = data.display_name
		b.icon = data.get_texture(side)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(110, 120)
		b.pressed.connect(_on_choice.bind(data))
		grid.add_child(b)
	show()


func _on_choice(data: PieceData) -> void:
	hide()
	chosen.emit(data)
