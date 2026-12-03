class_name ArmySlot
extends PanelContainer
## Клетка редактора войска (или место в запасе). Фигуру можно перетащить, на фигуру можно бросить карточку статуса.

signal dropped(slot: ArmySlot, data: Dictionary)
signal clicked(slot: ArmySlot)

@export var light_color := Color(0.93, 0.86, 0.72)
@export var dark_color := Color(0.6, 0.44, 0.32)
@export var reserve_color := Color(0.25, 0.25, 0.3)
@export var selected_border := Color(1.0, 0.85, 0.1)

## Клетка в рядах игрока или ArmyPiece.RESERVE для запаса.
var cell: Vector2i = ArmyPiece.RESERVE
var piece: ArmyPiece

@onready var view: PieceView = $PieceView


func setup(at: Vector2i, ap: ArmyPiece, is_selected: bool) -> void:
	cell = at
	piece = ap
	var style := StyleBoxFlat.new()
	if cell == ArmyPiece.RESERVE:
		style.bg_color = reserve_color
	else:
		style.bg_color = light_color if (cell.x + cell.y) % 2 == 0 else dark_color
	if is_selected:
		style.border_color = selected_border
		style.set_border_width_all(4)
	add_theme_stylebox_override("panel", style)
	view.visible = ap != null
	if ap != null:
		view.refresh(ap.to_instance(), custom_minimum_size.x)
		tooltip_text = "%s — общая стоимость %d" % [ap.title(), ap.total_cost()]
	else:
		tooltip_text = ""


func _get_drag_data(_at: Vector2) -> Variant:
	if piece == null:
		return null
	var preview := TextureRect.new()
	preview.texture = piece.data.get_texture(BoardState.PLAYER)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.size = custom_minimum_size
	preview.modulate.a = 0.8
	set_drag_preview(preview)
	return {type = "piece", piece = piece}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	return data.get("type") == "piece" or (data.get("type") == "card" and piece != null)


func _drop_data(_at: Vector2, data: Variant) -> void:
	dropped.emit(self, data)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		clicked.emit(self)
