extends Control
## Экран результата партии. Победа над блайндом — как «расчёт» в Balatro: строки награды,
## у каждой монетки выскакивают по одной, затем считается итог и кнопка «Забрать».
## В конце забега (победа над последним боссом или поражение) — итог забега и «Новый забег».

const GOLD := Color(1.0, 0.82, 0.3)
const GREEN := Color(0.55, 1.0, 0.55)
const RED := Color(1.0, 0.42, 0.38)
const COIN := preload("res://art/coins/coin.svg")
## Размер монетки в строке награды и пауза между монетками.
const COIN_SIZE := 34.0
const COIN_STEP := 0.16

var _reward_total := 0


func _ready() -> void:
	var r := RunState.last_result
	var debug := RunState.battle != null and RunState.battle.is_debug
	AnteTheme.dress_background($Background, RunState.battle.ante if RunState.battle != null else RunState.ante)
	if not r.is_empty():
		%StatsLabel.text = "%s · Материал %d : %d · Осталось времени %s" % [
			r.reason_text, r.player_material, r.enemy_material, _fmt_time(r.time_left)]
	else:
		%StatsLabel.text = ""
	var news: PackedStringArray = []
	var lost: Array = r.get("lost", [])
	if not lost.is_empty() and not debug:
		var names: PackedStringArray = []
		for ap in lost:
			names.append(ap.title())
		news.append("Навсегда потеряны: " + ", ".join(names))
	var hatched: ArmyPiece = r.get("hatched")
	if hatched != null:
		news.append("Инкубатор: из яйца вылупилась фигура «%s»!" % hatched.title())
	%NewsLabel.text = "\n".join(news)
	%NewsLabel.visible = not news.is_empty()

	var reward: Dictionary = r.get("reward", {})
	var lines: Array = reward.get("lines", [])
	_reward_total = reward.get("total", 0)
	%RewardPanel.visible = _reward_total > 0
	%TotalRow.visible = _reward_total > 0
	for line in lines:
		_add_reward_row(line[0], line[1])
	%TotalLabel.text = "+0"
	%WalletLabel.text = "в кошельке: %d" % (RunState.money - _reward_total)

	if debug:
		%TitleLabel.text = "Победа белых" if r.get("won", false) else "Победа чёрных"
		%InfoLabel.text = RunState.battle.title
		%ContinueButton.text = "Ещё раз"
		%InfoLabel.text += "\nУм: белые %s, чёрные %s" % [_level_text(RunState.battle.player_ai_level), _level_text(RunState.battle.enemy_ai_level)]
	elif RunState.is_run_complete():
		%TitleLabel.text = "Забег пройден!"
		%TitleLabel.modulate = GOLD
		%InfoLabel.text = "Все три босса повержены. Ваше войско, дошедшее до конца:"
		if GameSettings.endless_best > 0:
			%InfoLabel.text = "Все три босса повержены. Рекорд бесконечного режима: %d волн.\nВаше войско, дошедшее до конца:" % GameSettings.endless_best
		_show_stage_icon()
		_end_of_run()
	elif RunState.last_battle_won:
		%TitleLabel.text = "Победа"
		%TitleLabel.modulate = GREEN
		_show_stage_icon()
		%InfoLabel.text = r.get("stage_title", RunState.stage_title())
		if _reward_total > 0:
			%ContinueButton.text = "Забрать +%d · в магазин" % _reward_total
	elif RunState.endless:
		%TitleLabel.text = "Поражение"
		%TitleLabel.modulate = RED
		var waves := RunState.wave - 1
		%InfoLabel.text = "Бесконечный режим окончен на волне %d.\nПройдено волн: %d · рекорд: %d" % [RunState.wave, waves, maxi(waves, GameSettings.endless_best)]
		if RunState.endless_new_record:
			%InfoLabel.text += "\nНовый рекорд!"
		_end_of_run()
	else:
		%TitleLabel.text = "Поражение"
		%TitleLabel.modulate = RED
		var won_battles := (RunState.ante - 1) * 3 + int(RunState.blind)
		%InfoLabel.text = "Забег окончен на этапе: %s\nВыиграно боёв: %d из 9, повержено боссов: %d из 3" % [
			RunState.stage_title(), won_battles, RunState.ante - 1]
		_end_of_run()
	_play_intro(not debug and r.get("won", false), hatched, lost)


## Значок побеждённого блайнда (или босса) над заголовком — тот же, что был в медальоне над доской.
func _show_stage_icon() -> void:
	if RunState.battle != null and RunState.battle.stage_icon != null:
		%StageIcon.texture = RunState.battle.stage_icon
		%StageIcon.show()
		%IconGap.show()  # отступ, чтобы значок не касался верхней рамки


## Строка награды: название, точки, монетки (пока спрятаны) и «+N».
func _add_reward_row(text: String, coins: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.modulate.a = 0.0
	var name_label := Label.new()
	name_label.text = text
	name_label.add_theme_font_size_override("font_size", 20)
	row.add_child(name_label)
	var dots := Label.new()
	dots.text = "· · · · · · · · · · · · · · · · · · · · · · · · · · · · · ·"
	dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dots.clip_text = true
	dots.modulate.a = 0.35
	row.add_child(dots)
	var coin_box := HBoxContainer.new()
	coin_box.add_theme_constant_override("separation", 4)
	row.add_child(coin_box)
	for i in coins:
		var c := TextureRect.new()
		c.texture = COIN
		c.custom_minimum_size = Vector2(COIN_SIZE, COIN_SIZE)
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		c.pivot_offset = Vector2(COIN_SIZE, COIN_SIZE) / 2.0
		c.scale = Vector2.ZERO
		coin_box.add_child(c)
	var amount := Label.new()
	amount.text = "+%d" % coins
	amount.custom_minimum_size = Vector2(44, 0)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.add_theme_font_size_override("font_size", 24)
	amount.add_theme_color_override("font_color", GOLD)
	amount.modulate.a = 0.0
	row.add_child(amount)
	%RewardBox.add_child(row)


## Конец забега: войско иконками, «Новый забег» вместо «В магазин».
func _end_of_run() -> void:
	%ContinueButton.visible = false
	%NewRunButton.visible = true
	%EndlessButton.visible = RunState.is_run_complete()
	%ArmyRow.visible = true
	for ap in RunState.army:
		var icon := TextureRect.new()
		icon.texture = ap.data.get_texture(BoardState.PLAYER)
		icon.custom_minimum_size = Vector2(44, 44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.tooltip_text = ap.title()
		%ArmyRow.add_child(icon)
	if RunState.is_run_complete():
		Sfx.play("run_win")


## Заголовок «выпрыгивает», затем строки награды по очереди: монетки выскакивают по одной
## со звоном, «+N» в конце строки, и итог досчитывается до суммы. Потом — окно новостей.
func _play_intro(with_news: bool, hatched: ArmyPiece, lost: Array) -> void:
	var title: Label = %TitleLabel
	await get_tree().process_frame
	title.pivot_offset = title.size / 2.0
	title.scale = Vector2.ONE * 0.3
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(title, "scale", Vector2.ONE, 0.4)
	var icon: TextureRect = %StageIcon
	if icon.visible:
		# Значок блайнда «падает» на карточку с поворотом, как печать.
		icon.pivot_offset = icon.size / 2.0
		icon.scale = Vector2.ONE * 1.8
		icon.rotation = -0.5
		icon.modulate.a = 0.0
		t.parallel().tween_property(icon, "scale", Vector2.ONE, 0.45)
		t.parallel().tween_property(icon, "rotation", 0.0, 0.45)
		t.parallel().tween_property(icon, "modulate:a", 1.0, 0.2)
	for node in [%InfoLabel, %StatsLabel, %NewsLabel, %ArmyRow]:
		var target: float = node.modulate.a
		node.modulate.a = 0.0
		t.parallel().tween_property(node, "modulate:a", target, 0.4).set_delay(0.1)
	var shown := 0
	for row in %RewardBox.get_children():
		t.tween_property(row, "modulate:a", 1.0, 0.18)
		var coin_box: HBoxContainer = row.get_child(2)
		for c in coin_box.get_children():
			shown += 1
			t.tween_callback(Sfx.play.bind("buy", 0.0, -8.0))
			t.tween_property(c, "scale", Vector2.ONE, COIN_STEP).from(Vector2.ZERO)
			t.tween_callback(_set_total.bind(shown))
		t.tween_property(row.get_child(3), "modulate:a", 1.0, 0.15)
	if _reward_total > 0:
		var coin: TextureRect = %TotalCoin
		coin.pivot_offset = coin.size / 2.0
		t.tween_property(coin, "scale", Vector2.ONE * 1.35, 0.12)
		t.tween_property(coin, "scale", Vector2.ONE, 0.2)
		t.parallel().tween_callback(func(): %WalletLabel.text = "в кошельке: %d" % RunState.money)
	await t.finished
	# Первая победа: Профессор Пешкин объясняет награду.
	if with_news and not RunState.is_run_complete():
		var tut := Tutorial.play(self, "result")
		if tut != null:
			await tut.finished
	if with_news:
		_show_news(hatched, lost)


func _set_total(n: int) -> void:
	%TotalLabel.text = "+%d" % n
	var lbl: Label = %TotalLabel
	lbl.pivot_offset = lbl.size / 2.0
	var t := create_tween()
	t.tween_property(lbl, "scale", Vector2.ONE * 1.25, 0.06)
	t.tween_property(lbl, "scale", Vector2.ONE, 0.1)


## Окно: что вылупилось из яйца и какие фигуры потеряны навсегда.
func _show_news(hatched: ArmyPiece, lost: Array) -> void:
	var where := ""
	if hatched != null:
		if hatched == RunState.waiting_piece:
			where = "Места нет ни в рядах, ни в буфере — продайте фигуру, и она встанет на освободившееся место. До этого в бой нельзя."
		elif hatched.is_placed():
			where = "Она уже стоит в ваших рядах — её можно переставить в редакторе войска."
		else:
			where = "Ряды заняты — она в буфере. Расставьте её в редакторе войска, иначе она исчезнет в начале боя."
	%NewsDialog.show_news(hatched, where, lost)


## Победа в забеге → бесконечный режим: то же войско, волны врагов под его материал.
func _on_endless_pressed() -> void:
	RunState.start_endless()
	Screens.go(self, Screens.SHOP)


func _on_new_run_pressed() -> void:
	RunState.start_new_run()
	Screens.go(self, Screens.ARMY_EDITOR)


func _level_text(level: int) -> String:
	return "человек" if level <= 0 else str(level)


func _fmt_time(seconds: float) -> String:
	var t := int(ceil(seconds))
	return "%d:%02d" % [t / 60, t % 60]


func _on_continue_pressed() -> void:
	if RunState.battle != null and RunState.battle.is_debug:
		Screens.go(self, Screens.BOARD)  # та же расстановка заново
	else:
		Screens.go(self, Screens.SHOP)


func _on_menu_pressed() -> void:
	Screens.go(self, Screens.MAIN_MENU)