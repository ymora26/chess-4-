class_name ShopItemView
extends PanelContainer
## Карточка товара в магазине. Клик — подробности, кнопка — купить.

signal buy_pressed(view: ShopItemView)
signal clicked(view: ShopItemView)

@export var normal_color := Color(0.22, 0.2, 0.26)
@export var drop_color := Color(0.38, 0.24, 0.14)
@export var selected_border := Color(1.0, 0.85, 0.1)

var item: ShopItem


func setup(it: ShopItem, can_afford: bool, is_selected: bool) -> void:
	item = it
	var style := StyleBoxFlat.new()
	style.bg_color = drop_color if it.is_drop else normal_color
	style.set_corner_radius_all(6)
	if is_selected:
		style.border_color = selected_border
		style.set_border_width_all(3)
	add_theme_stylebox_override("panel", style)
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
