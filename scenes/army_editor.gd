extends Control
## Редактор войска перед партией: расстановка в 2 своих ряда (перетаскиванием; буфер — место
## для перестановки и для лишних фигур из магазина/яйца; не расставленные к бою исчезают),
## карточки статусов и заклинаний, продажа фигур. Отсюда можно вернуться в магазин.

const SLOT_SCENE := preload("res://scenes/army_slot.tscn")
const CARD_SCENE := preload("res://ui/status_card.tscn")

## Размер клетки в редакторе.
@export var slot_size := 72.0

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
	AnteTheme.dress_background($Background, RunState.ante)
	_refresh()
	HintPanel.show_once(self, "editor", "[b]Ваше войско.[/b] Перетаскивайте фигуры по своим двум рядам. Фигура [color=gold]с короной[/color] — главная: съедят её — бой проигран. Нажмите на фигуру — увидите её описание. Вверху — кто ваш противник. Готовы — жмите [b]«В бой»[/b].")


func _refresh() -> void:
	%StageLabel.text = RunState.stage_title()
	%MoneyLabel.text = "Монеты: %d" % RunState.money
	var enemy := RunState.current_enemy
	if enemy != null:
		%EnemyLabel.text = "Противник%s: материал %d, ум ИИ %d" % [RunState.enemy_suffix(), enemy.material(), enemy.ai_level]
		if enemy is BossData:
			%EnemyLabel.text += " — правила босса справа (когда фигура не выбрана)"
	var buffered := RunState.reserve()
	%CountLabel.text = "На доске: %d / %d · в буфере: %d · всего фигур может быть %d" % [
		RunState.army.size() - buffered.size(), RunState.army_limit(), buffered.size(), RunState.army_capacity()]

	# Свои ряды: передний (ряд 1) сверху, задний (ряд 0) снизу — как на доске.
	_clear(grid)
	var w := RunState.board_size()
	grid.columns = w
	for row in [1, 0]:
		for x in w:
			var cell := Vector2i(x, row)
			_add_slot(grid, cell, RunState.piece_at_slot(cell))

	# Буфер: фигуры, а после них — свободные дополнительные места (сверх 2 рядов) для фигур из магазина и яйца.
	_clear(%ReserveBox)
	for ap in buffered:
		_add_slot(%ReserveBox, ArmyPiece.RESERVE, ap)
	for i in maxi(0, mini(RunState.EXTRA_BUFFER_SLOTS - buffered.size(), RunState.army_capacity() - RunState.army.size())):
		_add_slot(%ReserveBox, ArmyPiece.RESERVE, null)
	%ReserveHint.visible = false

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
	%EggLabel.text = RunState.incubator_text()
	%Incubator.lit = RunState.incubator_lit()
	%Incubator.has_egg = RunState.has_egg
	%Incubator.tooltip_text = RunState.INCUBATOR_TOOLTIP
	%EggLabel.tooltip_text = RunState.INCUBATOR_TOOLTIP
	%EggLabel.mouse_filter = Control.MOUSE_FILTER_STOP

	if selected != null and RunState.army.has(selected):
		info.show_piece(selected.to_instance())
		%SellButton.show()
		%SellButton.disabled = selected.status == RunState.CROWNED
		%SellButton.text = "Коронованного продать нельзя" if %SellButton.disabled else "Продать за %d" % selected.sell_price()
	else:
		selected = null
		# Ничего не выбрано: у босса здесь его особые правила — их важно прочитать до расстановки.
		if enemy is BossData and enemy.description != "":
			info.show_text(_boss_icon(enemy), "Босс: " + enemy.display_name, "Ум ИИ %d" % enemy.ai_level, enemy.description)
		else:
			info.clear()
		%SellButton.hide()

	var err := RunState.army_error()
	%ErrorLabel.text = err
	if err == "" and not buffered.is_empty():
		%ErrorLabel.text = "В буфере %d фиг. — не расставленные исчезнут в начале боя" % buffered.size()
	%FightButton.disabled = err != ""


func _add_slot(parent: Control, cell: Vector2i, ap: ArmyPiece) -> void:
	var slot: ArmySlot = SLOT_SCENE.instantiate()
	slot.custom_minimum_size = Vector2(slot_size, slot_size)
	parent.add_child(slot)
	slot.setup(cell, ap, ap != null and ap == selected, RunState.ante)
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
		Sfx.play("move", 0.1)
	elif data.type == "card" and slot.piece != null:
		var cards_before := RunState.status_cards.size() + RunState.spell_cards.size()
		_message(RunState.use_card(slot.piece, data))
		Sfx.play("promote" if RunState.status_cards.size() + RunState.spell_cards.size() < cards_before else "error")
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
	Sfx.play("error" if err != "" else "sell")
	_message(err if err != "" else "Продано за %d" % price)
	selected = null
	_refresh()


func _on_fight_pressed() -> void:
	if RunState.army_error() != "":
		return
	var buffered := RunState.reserve()
	if not buffered.is_empty():
		var names: PackedStringArray = []
		for ap in buffered:
			names.append(ap.title())
		%ConfirmFight.dialog_text = "Эти фигуры не расставлены и исчезнут навсегда:\n%s\n\nНачать бой?" % ", ".join(names)
		%ConfirmFight.popup_centered()
		return
	_start_battle()


func _start_battle() -> void:
	RunState.start_run_battle()
	Screens.go(self, Screens.BOARD)


## Фигуру — в буфер (временно, чтобы освободить клетку).
func _on_reserve_dropped(data: Dictionary) -> void:
	_message("")
	RunState.move_piece(data.piece, ArmyPiece.RESERVE)
	Sfx.play("move", 0.1)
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

## Портрет босса — его коронованная фигура.
func _boss_icon(boss: BossData) -> Texture2D:
	for e in boss.entries:
		if e.status != null and e.status.id == &"crowned":
			return e.piece.get_texture(BoardState.ENEMY)
	return null
