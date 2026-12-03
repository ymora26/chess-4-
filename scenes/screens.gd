class_name Screens
## Пути к экранам и переход между ними. Пути — только здесь.

const MAIN_MENU := "res://scenes/main_menu.tscn"
const ARMY_EDITOR := "res://scenes/army_editor.tscn"
const BOARD := "res://scenes/board.tscn"
const SHOP := "res://scenes/shop.tscn"
const RESULT := "res://scenes/result.tscn"


static func go(from: Node, path: String) -> void:
	from.get_tree().change_scene_to_file.call_deferred(path)
