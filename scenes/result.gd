extends Control
## Экран результата партии. Разбивка награды — этап 7.


func _ready() -> void:
	if RunState.is_run_complete():
		%TitleLabel.text = "Забег пройден!"
		%InfoLabel.text = "Все три босса повержены."
		%ContinueButton.visible = false
	elif RunState.last_battle_won:
		%TitleLabel.text = "Победа"
		%InfoLabel.text = RunState.stage_title()
	else:
		%TitleLabel.text = "Поражение"
		%InfoLabel.text = "Забег окончен. " + RunState.stage_title()
		%ContinueButton.visible = false


func _on_continue_pressed() -> void:
	Screens.go(self, Screens.SHOP)


func _on_menu_pressed() -> void:
	Screens.go(self, Screens.MAIN_MENU)
