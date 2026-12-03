extends Control
## Редактор войска (заглушка этапа 1). Расстановка — этап 6.


func _ready() -> void:
	%StageLabel.text = RunState.stage_title()
	%MoneyLabel.text = "Монеты: %d" % RunState.money


func _on_fight_pressed() -> void:
	RunState.start_run_battle()
	Screens.go(self, Screens.BOARD)


func _on_menu_pressed() -> void:
	Screens.go(self, Screens.MAIN_MENU)
