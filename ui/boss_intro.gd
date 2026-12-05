class_name BossIntro
extends CanvasLayer
## Появление босса в начале боя: экран темнеет, светится только его фигура, затем — карточка
## в стиле файтинга: фигура крупно, имя и одна фраза. Клик или клавиша — дальше (или сама через HOLD с).

signal finished

const SPOTLIGHT := preload("res://ui/spotlight.gdshader")
const HOLD := 3.2

var _dim: ColorRect
var _flash: ColorRect
var _card: Control
var _done := false
var _can_skip := false


## Показать появление босса boss; piece_rect — где на экране его фигура (окно в затемнении).
static func play(host: Node, boss: BossData, texture: Texture2D, piece_rect: Rect2) -> BossIntro:
	var intro := BossIntro.new()
	intro.layer = 61
	host.add_child(intro)
	intro._run(boss, texture, piece_rect)
	return intro


func _run(boss: BossData, texture: Texture2D, piece_rect: Rect2) -> void:
	var vs := get_viewport().get_visible_rect().size
	var u := vs.y / 720.0  # единица размера: всё считаем от высоты экрана
	# 1. Затемнение с окном вокруг фигуры босса (красная пульсирующая рамка).
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_input)
	var mat := ShaderMaterial.new()
	mat.shader = SPOTLIGHT
	mat.set_shader_parameter("rect_size", vs)
	mat.set_shader_parameter("hole", Vector4(piece_rect.position.x, piece_rect.position.y, piece_rect.size.x, piece_rect.size.y))
	mat.set_shader_parameter("ring_color", Vector3(1.0, 0.2, 0.12))
	mat.set_shader_parameter("dim", 0.0)
	_dim.material = mat
	add_child(_dim)
	var t := create_tween()
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("dim", v), 0.0, 0.8, 0.5)
	t.tween_interval(0.8)
	await t.finished
	if _done:
		return
	# 2. Вспышка и карточка.
	mat.set_shader_parameter("hole", Vector4.ZERO)
	mat.set_shader_parameter("dim", 0.82)
	_card = _build_card(boss, texture, vs, u)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 0.95, 0.85, 0.85)
	add_child(_flash)
	create_tween().tween_property(_flash, "color:a", 0.0, 0.35)
	Sfx.play("capture", 0.0, 2.0)
	_can_skip = true
	await get_tree().create_timer(HOLD).timeout
	close()


func _build_card(boss: BossData, texture: Texture2D, vs: Vector2, u: float) -> Control:
	var card := Control.new()
	add_child(card)  # в дереве — чтобы надписи знали свой шрифт (подгонка ширины имени)
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Косая полоса через весь экран с красными краями.
	var band_h := vs.y * 0.5
	var top := (vs.y - band_h) / 2.0
	var skew := band_h * 0.25
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([Vector2(-skew, top + skew), Vector2(vs.x + skew, top - skew * 0.3),
			Vector2(vs.x + skew, top + band_h - skew * 0.3), Vector2(-skew, top + band_h + skew)])
	band.color = Color(0.07, 0.02, 0.04, 0.96)
	card.add_child(band)
	for edge in [[Vector2(-skew, top + skew), Vector2(vs.x + skew, top - skew * 0.3)],
			[Vector2(-skew, top + band_h + skew), Vector2(vs.x + skew, top + band_h - skew * 0.3)]]:
		var line := Line2D.new()
		line.points = PackedVector2Array(edge)
		line.width = 6.0 * u
		line.default_color = Color(0.9, 0.12, 0.08)
		card.add_child(line)
	# Фигура босса — крупно слева, выезжает с разгона.
	var size := vs.y * 0.72
	var pic := TextureRect.new()
	pic.texture = texture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size = Vector2(size, size)
	var pic_home := Vector2(vs.x * 0.27 - size / 2.0, (vs.y - size) / 2.0 - 10.0 * u)
	pic.position = pic_home - Vector2(vs.x * 0.6, 0)
	card.add_child(pic)
	# Подписи справа.
	var text_x := vs.x * 0.5
	var tag := _label("БОСС", 30.0 * u, Color(1.0, 0.25, 0.15))
	var title := _label(boss.display_name.to_upper(), 96.0 * u, Color(1.0, 0.92, 0.75))
	var y := vs.y * 0.5 - 80.0 * u
	for l in [[tag, y], [title, y + 34.0 * u]]:
		var lbl: Label = l[0]
		lbl.position = Vector2(text_x + vs.x * 0.5, l[1])
		card.add_child(lbl)
	_fit_width(title, vs.x * 0.47)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	card.modulate.a = 0.0
	t.tween_property(card, "modulate:a", 1.0, 0.12)
	t.tween_property(pic, "position", pic_home, 0.45)
	t.tween_property(tag, "position:x", text_x, 0.35).set_delay(0.1)
	t.tween_property(title, "position:x", text_x, 0.4).set_delay(0.15)
	# Фигура чуть «дышит», пока карточка на экране.
	pic.pivot_offset = Vector2(size, size) / 2.0
	var breathe := pic.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	breathe.tween_property(pic, "scale", Vector2.ONE * 1.04, 0.9)
	breathe.tween_property(pic, "scale", Vector2.ONE, 0.9)
	return card


func _label(text: String, font_size: float, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(font_size))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", maxi(4, int(font_size * 0.16)))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Уменьшить шрифт надписи, чтобы она влезла в ширину max_width (длинные имена — «Гарик Потер»).
func _fit_width(l: Label, max_width: float) -> void:
	var font := l.get_theme_font("font")
	var font_size := l.get_theme_font_size("font_size")
	var w := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if w > max_width:
		font_size = int(font_size * max_width / w)
		l.add_theme_font_size_override("font_size", font_size)
		l.add_theme_constant_override("outline_size", maxi(4, int(font_size * 0.16)))


func _on_input(event: InputEvent) -> void:
	if _can_skip and event is InputEventMouseButton and event.pressed:
		close()


func _unhandled_input(event: InputEvent) -> void:
	if _can_skip and event is InputEventKey and event.pressed:
		close()


## Закрыть (можно и снаружи). Сигнал finished — сразу, затухание — следом.
func close() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	var t := create_tween().set_parallel()
	for node in [_dim, _card, _flash]:
		if node != null:
			t.tween_property(node, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(queue_free)
