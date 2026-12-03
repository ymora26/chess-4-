class_name HintPanel
extends PanelContainer
## Подсказка обучения поверх экрана: текст и кнопка «Понятно». Каждая показывается один раз
## (что уже показано — хранит GameSettings). Место: "bottom", "top" или "left" (слева по центру — на доске там пусто).

signal closed

const WIDTH := 560.0

var hint_id := ""
var _place_at := "bottom"
var _closing := false


## Показать подсказку id на host, если её ещё не видели. Иначе вернёт null.
static func show_once(host: Control, id: String, text: String, place_at := "bottom") -> HintPanel:
	if not GameSettings.hint_needed(id):
		return null
	var h := HintPanel.new()
	h.hint_id = id
	h._place_at = place_at
	h._build(text)
	host.add_child(h)
	return h


func _build(text: String) -> void:
	z_index = 50
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.16, 0.96)
	style.border_color = Color(1.0, 0.8, 0.3)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	add_theme_stylebox_override("panel", style)
	var box: BoxContainer = VBoxContainer.new() if _place_at == "left" else HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.custom_minimum_size = Vector2(_width() - (30.0 if _place_at == "left" else 150.0), 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("normal_font_size", 18)
	label.add_theme_font_size_override("bold_font_size", 18)
	label.text = text
	box.add_child(label)
	var ok := Button.new()
	ok.text = "Понятно"
	ok.custom_minimum_size = Vector2(110, 40)
	ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.pressed.connect(close)
	box.add_child(ok)


func _ready() -> void:
	custom_minimum_size = Vector2(_width(), 0)
	await get_tree().process_frame
	_place()
	var final_pos := position
	position += {"top": Vector2(0, -40), "left": Vector2(-40, 0)}.get(_place_at, Vector2(0, 40))
	modulate.a = 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", final_pos, 0.35)
	t.tween_property(self, "modulate:a", 1.0, 0.2)


func _place() -> void:
	var host := get_parent() as Control
	size = get_combined_minimum_size()
	match _place_at:
		"left":
			position = Vector2(16, (host.size.y - size.y) / 2.0)
		"top":
			position = Vector2((host.size.x - size.x) / 2.0, 70.0)
		_:
			position = Vector2((host.size.x - size.x) / 2.0, host.size.y - size.y - 64.0)


func _width() -> float:
	return 330.0 if _place_at == "left" else WIDTH


## Закрыть и запомнить, что подсказка показана.
func close() -> void:
	if _closing:
		return
	_closing = true
	GameSettings.mark_hint_seen(hint_id)
	closed.emit()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.15)
	t.tween_callback(queue_free)