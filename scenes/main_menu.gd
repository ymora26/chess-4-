extends Control
## Главное меню: новый забег, правила, звук, обучение заново, режим отладки. Тестовые партии видны только
## в режиме отладки (по умолчанию он выключен) и лежат под спойлером.

const HOW_TO := """[b]Цель.[/b] Пройти 3 этапа. На каждом три партии: малая, большая и босс. Доска растёт: 6×6, 7×7, 8×8.

[b]Бой.[/b] Обычные шахматные ходы, но короля нет — у одной фигуры каждой стороны есть [color=gold]корона[/color]. Съел коронованную фигуру врага — победил.
Таймер идёт только во время вашего хода. Успели — получите бонус монет. Время вышло — бой продолжается, но у вас остаётся 15 ходов. Когда они кончатся, или 20 ходов подряд никто никого не съест, или у стороны нет ходов — побеждает тот, у кого больше [b]материала[/b] (сумма стоимостей фигур).
Нажмите на фигуру: [color=#5c5]зелёные точки[/color] — куда она пойдёт, [color=#e55]красные рамки[/color] — кого съест. Ходить можно кликом по клетке или перетаскиванием фигуры. Можно нажимать и на фигуры врага — посмотреть, как они ходят. Справа — описание фигуры.

[b]Войско.[/b] Перед боем расставьте фигуры в свои два нижних ряда (перетаскиванием). Погибшие в бою фигуры возвращаются, исчезают только кристальные и погибший коронованный.

[b]Магазин.[/b] За победы дают монеты. На них покупайте фигуры, [b]заклинания[/b] (добавляют фигуре ход) и [b]статусы[/b] (особые свойства). Карточку перетаскивают на фигуру. Лишние фигуры можно продать за полцены.

[b]Боссы.[/b] У каждого босса свои фигуры и правила — читайте описание перед боем. После победы над боссом в магазине бывают его фигуры.

[b]Инкубатор.[/b] В начале каждого этапа в инкубатор кладётся яйцо. За каждую победу на этапе на нём загорается лампочка, а после победы над боссом из яйца вылупляется случайная фигура со случайным заклинанием."""

const PIECE_ICONS := ["pawn", "knight", "bishop", "rook", "queen", "king"]


func _ready() -> void:
	# В вебе выход из игры не имеет смысла.
	%QuitButton.visible = not OS.has_feature("web")
	%Text.text = HOW_TO
	%DebugToggle.button_pressed = false
	_update_options()
	_make_piece_row()
	_update_continue()
	AnteTheme.dress_background($Background, 1)
	# Первый запуск — Профессор Пешкин встречает в меню (дальше — на каждом новом экране).
	Tutorial.play(self, "menu")


## Ряд фигур под заголовком, они покачиваются по очереди.
func _make_piece_row() -> void:
	var i := 0
	for p in RunState.PIECES.pieces:
		if String(p.id) not in PIECE_ICONS:
			continue
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(56, 64)
		var icon := TextureRect.new()
		icon.texture = p.get_texture(BoardState.PLAYER if i % 2 == 0 else BoardState.ENEMY)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(56, 56)
		icon.position = Vector2(0, 4)
		holder.add_child(icon)
		%PieceRow.add_child(holder)
		var t := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		t.tween_interval(i * 0.15)
		t.tween_property(icon, "position:y", -4.0, 0.6)
		t.tween_property(icon, "position:y", 4.0, 0.6)
		i += 1


func _update_options() -> void:
	%SoundButton.text = "Звук: " + ("вкл" if GameSettings.sound_on else "выкл")
	%HintsButton.text = "Обучение"
	%HintsButton.tooltip_text = "Пройти обучение заново: Профессор Пешкин снова всё покажет"
	%DebugModeButton.text = "Режим отладки: " + ("вкл" if GameSettings.debug_on else "выкл")
	%DebugToggle.visible = GameSettings.debug_on
	_show_debug_box(GameSettings.debug_on and %DebugToggle.button_pressed)


func _on_how_to_pressed() -> void:
	%HowToDialog.popup_centered()


func _on_sound_pressed() -> void:
	GameSettings.sound_on = not GameSettings.sound_on
	GameSettings.save()
	_update_options()


## «Обучение» — пройти обучение заново: все части и подсказки покажутся снова, начиная с меню.
func _on_hints_pressed() -> void:
	Tutorial.restart()
	Tutorial.play(self, "menu")


func _on_debug_toggled(on: bool) -> void:
	_show_debug_box(on and GameSettings.debug_on)


## Раскрытые тестовые партии не помещаются по высоте — на это время прячем подзаголовок и ряд фигур.
func _show_debug_box(on: bool) -> void:
	%DebugBox.visible = on
	%PieceRow.visible = not on
	%Subtitle.visible = not on


func _on_debug_mode_pressed() -> void:
	GameSettings.debug_on = not GameSettings.debug_on
	GameSettings.save()
	_update_options()


## «Продолжить забег» — есть, если есть сохранение. Под кнопкой — этап и монеты.
## Игру закрыли посреди боя — это поражение: сохранение удаляется, под меню — пояснение.
func _update_continue() -> void:
	if RunState.save_abandoned_battle():
		%AbandonedLabel.text = "Прошлый забег окончен (%s): бой был прерван — это поражение." % RunState.save_summary().get_slice(" · ", 0)
		%AbandonedLabel.show()
		RunState.delete_save()
	var has := RunState.has_save()
	%ContinueBox.visible = has
	%ContinueInfo.text = RunState.save_summary()
	# Главная кнопка — крупная: «Продолжить», если есть что продолжать.
	%NewRunButton.custom_minimum_size.y = 46 if has else 58
	%NewRunButton.add_theme_font_size_override("font_size", 20 if has else 26)


func _on_continue_pressed() -> void:
	var screen := RunState.load_run()
	if screen == "":
		RunState.delete_save()
		_update_continue()
		return
	Screens.go(self, screen)


func _on_new_run_pressed() -> void:
	if RunState.has_save():
		%NewRunConfirm.popup_centered()
	else:
		_start_new_run()


func _start_new_run() -> void:
	RunState.start_new_run()
	Screens.go(self, Screens.ARMY_EDITOR)


func _on_quit_pressed() -> void:
	get_tree().quit()


# --- Тестовые партии (игра за обе стороны) ---

func _start_debug(setup: BattleSetup) -> void:
	setup.player_ai_level = int(%WhiteLevel.value)
	setup.enemy_ai_level = int(%BlackLevel.value)
	RunState.start_debug_battle(setup)
	Screens.go(self, Screens.BOARD)


func _on_test_6_pressed() -> void:
	_start_debug(BattleFactory.classic(6))


func _on_test_8_pressed() -> void:
	_start_debug(BattleFactory.classic(8))


func _on_test_all_pressed() -> void:
	_start_debug(BattleFactory.all_pieces())


func _on_test_effects_pressed() -> void:
	_start_debug(BattleFactory.effects_showcase())


## Тест босса: полная шахматная армия против войска босса. Ум чёрных — свой у босса.
func _on_boss_pressed(path: String) -> void:
	var setup := BattleFactory.boss_battle(load(path))
	setup.player_ai_level = int(%WhiteLevel.value)
	RunState.start_debug_battle(setup)
	Screens.go(self, Screens.BOARD)
