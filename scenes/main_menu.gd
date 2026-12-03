extends Control


func _ready() -> void:
	# В вебе выход из игры не имеет смысла.
	%QuitButton.visible = not OS.has_feature("web")


func _on_new_run_pressed() -> void:
	RunState.start_new_run()
	Screens.go(self, Screens.ARMY_EDITOR)


func _on_quit_pressed() -> void:
	get_tree().quit()
