extends Control
## Экран результата партии: причина, материал, время, разбивка награды, вылупившееся яйцо.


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
		%InfoLabel.text = "Все три босса повержены."
		%ContinueButton.visible = false
	elif RunState.last_battle_won:
		%TitleLabel.text = "Победа"
		%InfoLabel.text = r.get("stage_title", RunState.stage_title())
	else:
		%TitleLabel.text = "Поражение"
		%InfoLabel.text = "Забег окончен. " + RunState.stage_title()
		%ContinueButton.visible = false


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
