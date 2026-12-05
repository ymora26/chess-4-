class_name ArmySlot
extends PanelContainer
## Клетка редактора войска (или место в запасе). Фигуру можно перетащить, на фигуру можно бросить карточку статуса.

signal dropped(slot: ArmySlot, data: Dictionary)
signal clicked(slot: ArmySlot)

@export var reserve_color := Color(0.25, 0.25, 0.3)
@export var selected_border := Color(1.0, 0.85, 0.1)

## Клетка в рядах игрока или ArmyPiece.RESERVE для запаса.
var cell: Vector2i = ArmyPiece.RESERVE
var piece: ArmyPiece

const SLOT_SELECTED := preload("res://art/ui/shop/slot_stone_selected.png")

@onready var view: PieceView = $PieceView


## ante — для цвета клеток рядов (как доска этого анте).
func setup(at: Vector2i, ap: ArmyPiece, is_selected: bool, ante := 1) -> void:
	cell = at
	piece = ap
	if cell == ArmyPiece.RESERVE:
		# Место в буфере / войско в магазине — каменная ячейка (выбранная — с голубой рамкой).
		var slot_style: StyleBox = get_theme_stylebox("panel", "Slot")
		if slot_style is StyleBoxTexture:
			slot_style = slot_style.duplicate()
			if is_selected:
				slot_style.texture = SLOT_SELECTED
				slot_style.modulate_color = Color(0.85, 0.85, 0.85)  # бирюзовая рамка — ярче затемнённого камня
			add_theme_stylebox_override("panel", slot_style)
		else:
			add_theme_stylebox_override("panel", _flat(reserve_color, is_selected))
	else:
		# Клетки рядов — цветов доски текущего анте.
		var colors := AnteTheme.of(ante)
		add_theme_stylebox_override("panel", _flat(colors.light if (cell.x + cell.y) % 2 == 0 else colors.dark, is_selected))
	view.visible = ap != null
	if ap != null:
		# Фигура — во внутренней части ячейки (внутри каменного бортика), а не во всю ячейку.
		var style := get_theme_stylebox("panel")
		var inner := custom_minimum_size.x - style.get_margin(SIDE_LEFT) - style.get_margin(SIDE_RIGHT)
		view.refresh(ap.to_instance(), inner)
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


func _flat(color: Color, is_selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	if is_selected:
		style.border_color = selected_border
		style.set_border_width_all(4)
	return style
