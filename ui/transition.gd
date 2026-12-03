extends CanvasLayer
## Плавный переход между экранами: затемнение → смена сцены → проявление.

const TIME := 0.18

var _rect: ColorRect
var _busy := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func go(path: String) -> void:
	if _busy:
		return
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP  # клики во время перехода не проходят
	var t := create_tween()
	t.tween_property(_rect, "color:a", 1.0, TIME)
	await t.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	t = create_tween()
	t.tween_property(_rect, "color:a", 0.0, TIME)
	await t.finished
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false