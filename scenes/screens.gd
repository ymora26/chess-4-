class_name Screens
## Пути к экранам и переход между ними. Пути — только здесь.

const MAIN_MENU := "res://scenes/main_menu.tscn"
const ARMY_EDITOR := "res://scenes/army_editor.tscn"
const BOARD := "res://scenes/board.tscn"
const SHOP := "res://scenes/shop.tscn"
const RESULT := "res://scenes/result.tscn"


## Переход на другой экран. Перед ним забег сохраняется (или сохранение удаляется, если забег окончен).
static func go(from: Node, path: String) -> void:
	var run_state := from.get_tree().root.get_node_or_null("RunState")
	if run_state != null:
		run_state.autosave()
	var transition := from.get_tree().root.get_node_or_null("Transition")
	if transition != null:
		transition.go(path)
	else:
		from.get_tree().change_scene_to_file.call_deferred(path)
