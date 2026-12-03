extends Control


func _ready() -> void:
	# В вебе выход из игры не имеет смысла.
	%QuitButton.visible = not OS.has_feature("web")


func _on_new_run_pressed() -> void:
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
