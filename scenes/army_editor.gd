extends Control
## Редактор войска перед партией: расстановка в 2 своих ряда (перетаскиванием; буфер — временное место
## для перестановки, в бой с фигурами в буфере нельзя),
## карточки статусов и заклинаний, продажа фигур. Отсюда можно вернуться в магазин.

const SLOT_SCENE := preload("res://scenes/army_slot.tscn")
const CARD_SCENE := preload("res://ui/status_card.tscn")

## Размер клетки в редакторе.
@export var slot_size := 80.0

var selected: ArmyPiece

@onready var grid: GridContainer = %Grid
@onready var cards_box: HBoxContainer = %CardsBox
@onready var info: PieceInfoPanel = %InfoPanel


func _ready() -> void:
	if RunState.army.is_empty():  # сцену запустили напрямую (F6)
		RunState.start_new_run()
	if RunState.current_enemy == null:
		RunState.pick_enemy()
	%ReserveZone.dropped.connect(_on_reserve_dropped)
	%MessageLabel.text = ""
	_refresh()


func _refresh() -> void:
	%StageLabel.text = RunState.stage_title()
	%MoneyLabel.text = "Монеты: %d" % RunState.money
	var enemy := RunState.current_enemy
	if enemy != null:
		%EnemyLabel.text = "Противник: %s — материал %d, ум ИИ %d" % [enemy.display_name, enemy.material(), enemy.ai_level]
	%CountLabel.text = "Фигур: %d / %d (лимит — 2 ряда доски %d×%d)" % [
		RunState.army.size(), RunState.army_limit(), RunState.board_size(), RunState.board_size()]

	# Свои ряды: передний (ряд 1) сверху, задний (ряд 0) снизу — как на доске.
	_clear(grid)
	var w := RunState.board_size()
	grid.columns = w
	for row in [1, 0]:
		for x in w:
			var cell := Vector2i(x, row)
			_add_slot(grid, cell, RunState.piece_at_slot(cell))

	_clear(%ReserveBox)
	for ap in RunState.reserve():
		_add_slot(%ReserveBox, ArmyPiece.RESERVE, ap)
	%ReserveHint.visible = RunState.reserve().is_empty()

	%ShopButton.visible = RunState.shop != null

	_clear(cards_box)
	for st in RunState.status_cards:
		var card: StatusCard = CARD_SCENE.instantiate()
		cards_box.add_child(card)
		card.setup(st, RunState.status_holder(st))
	for sp in RunState.spell_cards:
		var card: StatusCard = CARD_SCENE.instantiate()
		cards_box.add_child(card)
		card.setup_spell(sp)
	%CardsHint.visible = RunState.status_cards.is_empty() and RunState.spell_cards.is_empty()
	%EggLabel.text = "Яйцо: вылупится после босса" if RunState.has_egg else "Новое яйцо — в следующем анте"

	if selected != null and RunState.army.has(selected):
		info.show_piece(selected.to_instance())
		%SellButton.show()
		%SellButton.disabled = selected.status == RunState.CROWNED
		%SellButton.text = "Коронованного продать нельзя" if %SellButton.disabled else "Продать за %d" % selected.sell_price()
	else:
		selected = null
		info.clear()
		%SellButton.hide()

	var err := RunState.army_error()
	%ErrorLabel.text = err
	%FightButton.disabled = err != ""


func _add_slot(parent: Control, cell: Vector2i, ap: ArmyPiece) -> void:
	var slot: ArmySlot = SLOT_SCENE.instantiate()
	slot.custom_minimum_size = Vector2(slot_size, slot_size)
	parent.add_child(slot)
	slot.setup(cell, ap, ap != null and ap == selected)
	slot.dropped.connect(_on_slot_dropped)
	slot.clicked.connect(_on_slot_clicked)


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _message(text: String) -> void:
	%MessageLabel.text = text


# --- Перетаскивание и клики --------------------------------------------------

func _on_slot_dropped(slot: ArmySlot, data: Dictionary) -> void:
	_message("")
	if data.type == "piece":
		RunState.move_piece(data.piece, slot.cell)
		selected = data.piece
	elif data.type == "card" and slot.piece != null:
		_message(RunState.use_card(slot.piece, data))
		selected = slot.piece
	_refresh.call_deferred()


func _on_slot_clicked(slot: ArmySlot) -> void:
	selected = slot.piece
	_refresh.call_deferred()


func _on_sell_pressed() -> void:
	if selected == null:
		return
	var price := selected.sell_price()
	var err := RunState.sell(selected)
	_message(err if err != "" else "Продано за %d" % price)
	selected = null
	_refresh()


func _on_fight_pressed() -> void:
	if RunState.army_error() != "":
		return
	RunState.start_run_battle()
	Screens.go(self, Screens.BOARD)


## Фигуру — в буфер (временно, чтобы освободить клетку).
func _on_reserve_dropped(data: Dictionary) -> void:
	_message("")
	RunState.move_piece(data.piece, ArmyPiece.RESERVE)
	_refresh.call_deferred()


func _on_all_to_buffer_pressed() -> void:
	for ap in RunState.army:
		RunState.move_piece(ap, ArmyPiece.RESERVE)
	_message("Все фигуры в буфере — расставьте их заново")
	_refresh()


## Обратно в магазин (есть, пока бой не начат).
func _on_shop_pressed() -> void:
	Screens.go(self, Screens.SHOP)


func _on_menu_pressed() -> void:
	Screens.go(self, Screens.MAIN_MENU)
