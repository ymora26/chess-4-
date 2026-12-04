class_name TutorialOverlay
extends CanvasLayer
## Одна часть обучения: экран затемняется, вокруг того, о чём речь, — светлое окно с золотой рамкой,
## Профессор Пешкин рассказывает в облачке-свитке. Шаги идут по «Далее» (или Enter/пробел),
## клики мимо облачка не проходят в игру. Шаг — словарь:
##   text   — текст (BBCode);
##   target — что подсветить: путь к узлу от host ("%Имя" или "Layout/..."), массив путей
##            (окно охватит все), Callable → Control, или null (без окна);
##   rows   — необязательно: строки-карточки [иконка, название, описание] под текстом.

signal finished(skipped: bool)

const PROFESSOR := preload("res://art/ui/tutor/professor.svg")
const SPOTLIGHT := preload("res://ui/spotlight.gdshader")
const THEME := preload("res://ui/dungeon_theme.tres")
const MASCOT_SIZE := Vector2(150, 200)
const BUBBLE_WIDTH := 540.0
## На сколько окно подсветки больше самого элемента.
const PAD := 8.0
const TEXT_COLOR := Color(0.24, 0.14, 0.07)

var host: Control
var steps: Array = []
var index := -1

var _root: Control
var _mat: ShaderMaterial
var _mascot: TextureRect
var _bubble: PanelContainer
var _text: RichTextLabel
var _rows: VBoxContainer
var _counter: Label
var _next: Button
var _hole := Vector4.ZERO
var _hole_tween: Tween
var _typing: Tween
var _closing := false


func _ready() -> void:
	layer = 60
	_root = Control.new()
	_root.theme = THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_root_input)
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SPOTLIGHT
	dim.material = _mat
	_root.add_child(dim)

	_mascot = TextureRect.new()
	_mascot.texture = PROFESSOR
	_mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mascot.size = MASCOT_SIZE
	_mascot.pivot_offset = Vector2(MASCOT_SIZE.x / 2.0, MASCOT_SIZE.y)
	_mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_mascot)

	_build_bubble()
	_root.resized.connect(_layout)
	_root.modulate.a = 0.0
	# Подождать, пока экран под нами разложится, — иначе окна подсветки встанут не туда.
	await get_tree().process_frame
	await get_tree().process_frame
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.2)
	_mascot.position.y = _root.size.y + 10.0
	_go(0)


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.theme_type_variation = &"Parchment"
	_bubble.custom_minimum_size = Vector2(BUBBLE_WIDTH, 0)
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_bubble)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_bubble.add_child(box)
	var name_label := Label.new()
	name_label.text = "Профессор Пешкин"
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.add_theme_color_override("font_color", Color(0.55, 0.32, 0.12))
	name_label.add_theme_constant_override("outline_size", 0)
	box.add_child(name_label)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_color_override("default_color", TEXT_COLOR)
	for kind in ["normal", "bold"]:
		_text.add_theme_font_size_override(kind + "_font_size", 19)
	box.add_child(_text)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	box.add_child(_rows)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	box.add_child(bar)
	var skip := Button.new()
	skip.text = "Пропустить обучение"
	skip.flat = true
	skip.add_theme_font_size_override("font_size", 14)
	skip.add_theme_color_override("font_color", Color(0.45, 0.3, 0.18))
	skip.add_theme_color_override("font_hover_color", Color(0.7, 0.2, 0.1))
	skip.pressed.connect(_close.bind(true))
	bar.add_child(skip)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	_counter = Label.new()
	_counter.add_theme_font_size_override("font_size", 15)
	_counter.add_theme_color_override("font_color", Color(0.45, 0.3, 0.18))
	_counter.add_theme_constant_override("outline_size", 0)
	_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_counter)
	_next = Button.new()
	_next.custom_minimum_size = Vector2(140, 42)
	_next.pressed.connect(_on_next)
	bar.add_child(_next)


func _input(event: InputEvent) -> void:
	if _closing:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		_on_next()


## Клик мимо облачка дописывает текст сразу (как в визуальных новеллах), но шаг не листает.
func _on_root_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and _typing != null and _typing.is_running():
		_finish_typing()


func _on_next() -> void:
	if _closing:
		return
	if _typing != null and _typing.is_running():
		_finish_typing()
		return
	Sfx.play("move", 0.05)
	_go(index + 1)


func _finish_typing() -> void:
	_typing.kill()
	_text.visible_ratio = 1.0


func _go(i: int) -> void:
	if i >= steps.size():
		_close(false)
		return
	index = i
	var step: Dictionary = steps[i]
	_text.text = step.get("text", "")
	_text.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, clampf(_text.get_parsed_text().length() * 0.012, 0.25, 1.4))
	for c in _rows.get_children():
		c.queue_free()
	for row in step.get("rows", []):
		_rows.add_child(_make_row(row[0], row[1], row[2]))
	_counter.text = "%d / %d" % [i + 1, steps.size()]
	_next.text = "Понятно!" if i == steps.size() - 1 else "Далее ▸"
	_next.grab_focus()
	# Размер облачка пересчитается на следующем кадре (новые строки текста).
	_bubble.size = Vector2.ZERO
	await get_tree().process_frame
	if _closing:
		return
	_layout(true)
	# Профессор «кивает» на каждой реплике.
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_mascot, "scale", Vector2(1.06, 0.94), 0.08)
	t.tween_property(_mascot, "scale", Vector2.ONE, 0.25)


func _make_row(icon: Texture2D, title: String, desc: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var pic := TextureRect.new()
	pic.texture = icon
	pic.custom_minimum_size = Vector2(44, 44)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pic)
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("default_color", TEXT_COLOR)
	for kind in ["normal", "bold"]:
		label.add_theme_font_size_override(kind + "_font_size", 16)
	label.text = "[b]%s.[/b] %s" % [title, desc]
	row.add_child(label)
	return row


## Прямоугольник того, что подсвечивает шаг (в координатах экрана), или пустой.
func _target_rect(step: Dictionary) -> Rect2:
	var target = step.get("target")
	var list: Array = target if target is Array else [target]
	var rect := Rect2()
	for t in list:
		var node: Control = null
		if t is Callable:
			node = t.call()
		elif t is String and host != null:
			node = host.get_node_or_null(t) as Control
		if node == null or not node.is_visible_in_tree():
			continue
		var r := node.get_global_rect()
		rect = r if rect.size == Vector2.ZERO else rect.merge(r)
	return rect.grow(PAD) if rect.size != Vector2.ZERO else Rect2()


## Разложить окно подсветки, профессора и облачко так, чтобы они не закрывали подсвеченное.
func _layout(animate := false) -> void:
	if index < 0 or _closing:
		return
	var view := _root.size
	_mat.set_shader_parameter("rect_size", view)
	var r := _target_rect(steps[index])
	var hole := Vector4(r.position.x, r.position.y, r.size.x, r.size.y)
	if _hole_tween != null:
		_hole_tween.kill()
	if animate and _hole.z > 0.0 and hole.z > 0.0:
		_hole_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_hole_tween.tween_method(_set_hole, _hole, hole, 0.3)
	else:
		_set_hole(hole)

	# Профессор — в нижнем углу, подальше от подсвеченного.
	var has_target := r.size != Vector2.ZERO
	var on_left := not has_target or r.get_center().x >= view.x / 2.0
	var mascot_pos := Vector2(14.0 if on_left else view.x - MASCOT_SIZE.x - 14.0, view.y - MASCOT_SIZE.y - 6.0)
	if has_target and Rect2(mascot_pos, MASCOT_SIZE).intersects(r):
		on_left = not on_left
		mascot_pos.x = 14.0 if on_left else view.x - MASCOT_SIZE.x - 14.0
	var bsize := _bubble.get_combined_minimum_size()
	_bubble.size = bsize
	var bpos := Vector2(mascot_pos.x + MASCOT_SIZE.x + 6.0 if on_left else mascot_pos.x - bsize.x - 6.0,
			view.y - bsize.y - 40.0)
	if has_target and Rect2(bpos, bsize).intersects(r):
		if r.position.y - bsize.y - 14.0 >= 8.0:
			bpos.y = r.position.y - bsize.y - 14.0
		elif r.end.y + 14.0 + bsize.y <= view.y - 8.0:
			bpos.y = r.end.y + 14.0
		else:
			bpos.y = 8.0
	bpos.x = clampf(bpos.x, 8.0, view.x - bsize.x - 8.0)
	bpos.y = clampf(bpos.y, 8.0, view.y - bsize.y - 8.0)
	if animate:
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(_mascot, "position", mascot_pos, 0.35)
		t.tween_property(_bubble, "position", bpos, 0.3)
	else:
		_mascot.position = mascot_pos
		_bubble.position = bpos


## Обучение ещё на экране и ждёт игрока (не закрывается).
func is_active() -> bool:
	return not _closing


func _set_hole(v: Vector4) -> void:
	_hole = v
	_mat.set_shader_parameter("hole", v)


func _close(skipped: bool) -> void:
	if _closing:
		return
	_closing = true
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit(skipped)
	var t := create_tween()
	t.tween_property(_root, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)
