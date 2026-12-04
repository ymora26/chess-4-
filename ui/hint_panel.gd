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
	# Тот же свиток и тот же Профессор Пешкин, что в обучении (TutorialOverlay).
	theme = TutorialOverlay.THEME
	theme_type_variation = &"Parchment"
	var box: BoxContainer = VBoxContainer.new() if _place_at == "left" else HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	var face := TextureRect.new()
	face.texture = TutorialOverlay.PROFESSOR
	face.custom_minimum_size = Vector2(48, 64)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(face)
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.custom_minimum_size = Vector2(_width() - (130.0 if _place_at == "left" else 250.0), 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("default_color", TutorialOverlay.TEXT_COLOR)
	label.add_theme_font_size_override("normal_font_size", 18)
	label.add_theme_font_size_override("bold_font_size", 18)
	label.text = text
	head.add_child(label)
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
	return 380.0 if _place_at == "left" else WIDTH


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