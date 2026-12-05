extends Control
## Магазин после победы: 3 товара, переброс, покупка, продажа фигур войска.
## Купленные фигуры встают на свободную клетку (запаса нет), карточки — в руку.
## Магазин — подготовка к следующему бою; между ним и редактором войска можно ходить сколько угодно.

const ITEM_SCENE := preload("res://ui/shop_item_view.tscn")
const SLOT_SCENE := preload("res://scenes/army_slot.tscn")
const CARD_SCENE := preload("res://ui/status_card.tscn")

@export var slot_size := 64.0

var selected_piece: ArmyPiece
var selected_item: ShopItem

@onready var info: PieceInfoPanel = %InfoPanel


func _ready() -> void:
	if RunState.army.is_empty():  # сцену запустили напрямую (F6)
		RunState.start_new_run()
		RunState.money = 15
	if RunState.shop == null:
		RunState.open_shop()
	if RunState.current_enemy == null:
		RunState.pick_enemy()
	%MessageLabel.text = ""
	AnteTheme.dress_background($Background, RunState.ante)
	Music.play("shop")
	_refresh()
	Tutorial.play(self, "shop")


func _refresh() -> void:
	var enemy := RunState.current_enemy
	%StageLabel.text = "Следующий бой: %s%s" % [RunState.stage_title(), RunState.enemy_suffix() if enemy != null else ""]
	%ErrorLabel.text = "Из яйца вылупилась «%s» — ей нет места, продайте фигуру" % RunState.waiting_piece.title() \
			if RunState.waiting_piece != null else ""
	%MoneyLabel.text = "Монеты: %d" % RunState.money
	%EggLabel.text = RunState.incubator_text()
	%Incubator.lit = RunState.incubator_lit()
	%Incubator.has_egg = RunState.has_egg
	%Incubator.tooltip_text = RunState.INCUBATOR_TOOLTIP
	%EggLabel.tooltip_text = RunState.INCUBATOR_TOOLTIP
	%EggLabel.mouse_filter = Control.MOUSE_FILTER_STOP

	_clear(%Items)
	for it in RunState.shop.items:
		var view: ShopItemView = ITEM_SCENE.instantiate()
		%Items.add_child(view)
		view.setup(it, RunState.money >= it.price(), it == selected_item)
		view.buy_pressed.connect(_on_buy_pressed)
		view.clicked.connect(_on_item_clicked)
	var reroll := RunState.shop.reroll_price()
	%RerollButton.text = "Перебросить за %d" % reroll
	%RerollButton.disabled = RunState.money < reroll

	_clear(%ArmyBox)
	var army_slot := _army_slot_size(RunState.army.size())
	for ap in RunState.army:
		var slot: ArmySlot = SLOT_SCENE.instantiate()
		slot.custom_minimum_size = Vector2(army_slot, army_slot)
		%ArmyBox.add_child(slot)
		slot.setup(ArmyPiece.RESERVE, ap, ap == selected_piece)
		if not ap.is_placed():
			slot.modulate.a = 0.55  # в буфере — исчезнет, если не расставить
			slot.tooltip_text += "\nВ буфере: расставьте в редакторе, иначе исчезнет в начале боя"
		slot.clicked.connect(_on_slot_clicked)
		slot.dropped.connect(_on_slot_dropped)
	%ArmyTitle.text = "Ваше войско: %d. Клик — подробнее и продажа" % RunState.army.size()

	_clear(%CardsBox)
	for st in RunState.status_cards:
		var card: StatusCard = CARD_SCENE.instantiate()
		%CardsBox.add_child(card)
		card.setup(st, RunState.status_holder(st))
	for sp in RunState.spell_cards:
		var card: StatusCard = CARD_SCENE.instantiate()
		%CardsBox.add_child(card)
		card.setup_spell(sp)
	%CardsHint.visible = RunState.status_cards.is_empty() and RunState.spell_cards.is_empty()

	if selected_piece != null and RunState.army.has(selected_piece):
		info.show_piece(selected_piece.to_instance())
		%SellButton.show()
		%SellButton.disabled = selected_piece.status == RunState.CROWNED
		%SellButton.text = "Коронованного продать нельзя" if %SellButton.disabled else "Продать за %d" % selected_piece.sell_price()
	else:
		selected_piece = null
		%SellButton.hide()
		if selected_item != null:
			_show_item(selected_item)
		else:
			info.clear()


## Войско — всегда в один ряд: при большом войске ячейки мельче (иначе второй ряд
## не помещается по высоте и весь экран магазина съезжает).
func _army_slot_size(count: int) -> float:
	var width: float = %ArmyBox.size.x
	if width <= 0.0:  # первый вызов до раскладки: ширина левой колонки по размеру окна
		width = get_viewport_rect().size.x - 28.0 - 14.0 - 330.0 - 32.0
	var gap: float = %ArmyBox.get_theme_constant("h_separation")
	var fit := floorf((width + gap) / maxi(count, 1) - gap)
	return clampf(fit, 36.0, slot_size)


func _show_item(it: ShopItem) -> void:
	match it.kind:
		ShopItem.Kind.PIECE, ShopItem.Kind.PIECE_SPELL:
			var p := PieceInstance.new()
			p.data = it.piece
			p.base_data = it.piece
			p.side = BoardState.PLAYER
			p.spell = it.spell
			info.show_piece(p)
			if it.is_drop:
				info.get_node("%SideLabel").text = "Трофей босса"
			else:
				info.get_node("%SideLabel").text = "Товар"
		_:
			info.show_text(it.icon(), it.title(), "Цена: %d" % it.price(), it.description())


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _message(text: String) -> void:
	%MessageLabel.text = text


func _on_buy_pressed(view: ShopItemView) -> void:
	var it := view.item
	var err := RunState.buy(it)
	Sfx.play("error" if err != "" else "buy")
	if err != "":
		_message(err)
	elif it.kind == ShopItem.Kind.PIECE or it.kind == ShopItem.Kind.PIECE_SPELL:
		if RunState.army.back().is_placed():
			_message("Куплено: %s — встала на свободную клетку" % it.title())
		else:
			_message("Куплено: %s — ряды заняты, она в буфере: расставьте её, иначе исчезнет в начале боя" % it.title())
	else:
		_message("Куплено: %s — карточка в руке, перетащите её на фигуру" % it.title())
	selected_item = null
	_refresh.call_deferred()


func _on_item_clicked(view: ShopItemView) -> void:
	selected_item = view.item
	selected_piece = null
	_refresh.call_deferred()


func _on_slot_clicked(slot: ArmySlot) -> void:
	selected_piece = slot.piece
	selected_item = null
	_refresh.call_deferred()


func _on_slot_dropped(slot: ArmySlot, data: Dictionary) -> void:
	if data.type == "card" and slot.piece != null:
		var cards_before := RunState.status_cards.size() + RunState.spell_cards.size()
		_message(RunState.use_card(slot.piece, data))
		Sfx.play("promote" if RunState.status_cards.size() + RunState.spell_cards.size() < cards_before else "error")
		selected_piece = slot.piece
		_refresh.call_deferred()


func _on_reroll_pressed() -> void:
	var err := RunState.reroll_shop()
	Sfx.play("error" if err != "" else "reroll")
	_message(err)
	selected_item = null
	_refresh()


func _on_sell_pressed() -> void:
	if selected_piece == null:
		return
	var price := selected_piece.sell_price()
	var err := RunState.sell(selected_piece)
	Sfx.play("error" if err != "" else "sell")
	_message(err if err != "" else "Продано за %d" % price)
	selected_piece = null
	_refresh()


## В редактор войска. Вернуться в магазин можно оттуда — до начала боя магазин не закрывается.
func _on_next_pressed() -> void:
	Screens.go(self, Screens.ARMY_EDITOR)
