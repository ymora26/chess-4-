extends Control
## Экран результата партии: причина, материал, время, разбивка награды, вылупившееся яйцо.
## В конце забега (победа над последним боссом или поражение) — итог забега и «Новый забег».

const GOLD := Color(1.0, 0.82, 0.3)
const GREEN := Color(0.55, 1.0, 0.55)
const RED := Color(1.0, 0.42, 0.38)


func _ready() -> void:
	var r := RunState.last_result
	var debug := RunState.battle != null and RunState.battle.is_debug
	var details := ""
	if not r.is_empty():
		details = "%s\nМатериал: %d : %d\nОсталось времени: %s" % [
			r.reason_text, r.player_material, r.enemy_material, _fmt_time(r.time_left)]
	var lost: Array = r.get("lost", [])
	if not lost.is_empty() and not RunState.battle.is_debug:
		var names: PackedStringArray = []
		for ap in lost:
			names.append(ap.title())
		details += "\nНавсегда потеряны: " + ", ".join(names)
	var reward: Dictionary = r.get("reward", {})
	if not reward.is_empty() and reward.total > 0:
		details += "\n\nНаграда:"
		for line in reward.lines:
			details += "\n  %s: +%d" % [line[0], line[1]]
		details += "\n  Итого: +%d (теперь монет: %d)" % [reward.total, RunState.money]
	var hatched: ArmyPiece = r.get("hatched")
	if hatched != null:
		details += "\n\nИз яйца вылупилась фигура: %s!" % hatched.title()
	%RewardLabel.text = details
	if not debug and r.get("won", false):
		_show_news.call_deferred(hatched, lost)

	if debug:
		%TitleLabel.text = "Победа белых" if r.get("won", false) else "Победа чёрных"
		%InfoLabel.text = RunState.battle.title
		%ContinueButton.text = "Ещё раз"
		%InfoLabel.text += "\nУм: белые %s, чёрные %s" % [_level_text(RunState.battle.player_ai_level), _level_text(RunState.battle.enemy_ai_level)]
	elif RunState.is_run_complete():
		%TitleLabel.text = "Забег пройден!"
		%TitleLabel.modulate = GOLD
		%InfoLabel.text = "Все три босса повержены. Ваше войско, дошедшее до конца:"
		_end_of_run()
	elif RunState.last_battle_won:
		%TitleLabel.text = "Победа"
		%TitleLabel.modulate = GREEN
		%InfoLabel.text = r.get("stage_title", RunState.stage_title())
	else:
		%TitleLabel.text = "Поражение"
		%TitleLabel.modulate = RED
		var won_battles := (RunState.ante - 1) * 3 + int(RunState.blind)
		%InfoLabel.text = "Забег окончен на этапе: %s\nВыиграно боёв: %d из 9, повержено боссов: %d из 3" % [
			RunState.stage_title(), won_battles, RunState.ante - 1]
		_end_of_run()
	_pop_in()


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


## Конец забега: войско иконками, «Новый забег» вместо «В магазин».
func _end_of_run() -> void:
	%ContinueButton.visible = false
	%NewRunButton.visible = true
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


## Заголовок «выпрыгивает», остальное проявляется.
func _pop_in() -> void:
	var title: Label = %TitleLabel
	await get_tree().process_frame
	title.pivot_offset = title.size / 2.0
	title.scale = Vector2.ONE * 0.3
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(title, "scale", Vector2.ONE, 0.4)
	for node in [%InfoLabel, %RewardLabel, %ArmyRow]:
		var target: float = node.modulate.a
		node.modulate.a = 0.0
		t.parallel().tween_property(node, "modulate:a", target, 0.5).set_delay(0.15)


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
