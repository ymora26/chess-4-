class_name ShopItemView
extends PanelContainer
## Карточка товара в магазине. Клик — подробности, кнопка — купить.

signal buy_pressed(view: ShopItemView)
signal clicked(view: ShopItemView)

## Трофей босса — тёплый оттенок каменной карточки.
@export var drop_tint := Color(1.0, 0.78, 0.55)
@export var selected_border := Color(1.0, 0.85, 0.1)

var item: ShopItem
var _selected := false


func setup(it: ShopItem, can_afford: bool, is_selected: bool) -> void:
	item = it
	# Каменная карточка из темы (StoneCard); трофей босса подкрашен, выбранная обведена в _draw.
	var style: StyleBox = get_theme_stylebox("panel", "StoneCard").duplicate()
	if style is StyleBoxTexture:
		style.modulate_color = drop_tint if it.is_drop else Color.WHITE
	add_theme_stylebox_override("panel", style)
	_selected = is_selected
	queue_redraw()
	%Icon.texture = it.icon()
	%SpellIcon.texture = it.spell.icon if it.kind == ShopItem.Kind.PIECE_SPELL else null
	%SpellIcon.visible = it.kind == ShopItem.Kind.PIECE_SPELL
	%KindLabel.text = _kind_text()
	%NameLabel.text = it.title()
	tooltip_text = it.description()
	if it.sold:
		%BuyButton.text = "Куплено"
		%BuyButton.disabled = true
		modulate.a = 0.5
	else:
		%BuyButton.text = "Купить за %d" % it.price()
		%BuyButton.disabled = not can_afford
		modulate.a = 1.0


func _kind_text() -> String:
	if item.is_drop:
		return "Трофей босса"
	match item.kind:
		ShopItem.Kind.SPELL:
			return "Заклинание"
		ShopItem.Kind.STATUS:
			return "Карточка статуса"
		ShopItem.Kind.PIECE_SPELL:
			return "Фигура с заклинанием"
		_:
			return "Фигура"


func _on_buy_pressed() -> void:
	buy_pressed.emit(self)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		clicked.emit(self)


func _draw() -> void:
	if _selected:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-3), selected_border, false, 3.0)
