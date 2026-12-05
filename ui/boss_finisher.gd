class_name BossFinisher
extends CanvasLayer
## Добивание босса — кинематографичный последний удар:
## 1) begin(): края экрана темнеют, с размаху падает надпись «ДОБИВАНИЕ!» (экран боя тем временем наезжает на босса);
## 2) impact(): белая вспышка, замедление времени — осколки босса разлетаются как в замедленной съёмке,
##    надпись сменяется на «<ИМЯ> ПОВЕРЖЕН!»;
## 3) finish(): всё гаснет.

const SLOW_SCALE := 0.18
const SLOW_TIME := 0.55

var _vignette: TextureRect
var _flash: ColorRect
var _title: Label
var _sub: Label
var _u := 1.0


static func play(host: Node) -> BossFinisher:
	var f := BossFinisher.new()
	f.layer = 59
	host.add_child(f)
	f._build()
	return f


func _build() -> void:
	var vs := get_viewport().get_visible_rect().size
	_u = vs.y / 720.0
	# Тёмная виньетка по краям (центр — где босс — остаётся видимым).
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.05, 0, 0, 0.35), Color(0.05, 0, 0, 0.92)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 1.0)
	_vignette = TextureRect.new()
	_vignette.texture = tex
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.mouse_filter = Control.MOUSE_FILTER_STOP  # во время добивания доска не кликается
	_vignette.modulate.a = 0.0
	add_child(_vignette)
	_title = _label("ДОБИВАНИЕ!", 110.0 * _u, Color(1.0, 0.2, 0.1))
	_title.size = Vector2(vs.x, 140.0 * _u)
	_title.position = Vector2(0, vs.y * 0.1)
	_title.pivot_offset = _title.size / 2.0
	_title.modulate.a = 0.0
	add_child(_title)
	_sub = _label("", 44.0 * _u, Color(1.0, 0.88, 0.45))
	_sub.size = Vector2(vs.x, 70.0 * _u)
	_sub.position = Vector2(0, vs.y * 0.1 + 130.0 * _u)
	_sub.modulate.a = 0.0
	add_child(_sub)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)


func _label(text: String, font_size: float, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", int(font_size))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.0, 0.0))
	l.add_theme_constant_override("outline_size", maxi(6, int(font_size * 0.18)))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Замах: затемнение и надпись падает с размаху. Ждёт, пока надпись встанет.
func begin() -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_vignette, "modulate:a", 1.0, 0.35)
	_title.scale = Vector2.ONE * 3.0
	_title.rotation_degrees = -8.0
	t.tween_property(_title, "modulate:a", 1.0, 0.15)
	t.tween_property(_title, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_title, "rotation_degrees", -3.0, 0.3)
	Sfx.play("promote", 0.0, 2.0)
	await t.finished
	await get_tree().create_timer(0.25).timeout


## Удар: вспышка, замедление времени, «<ИМЯ> ПОВЕРЖЕН!».
func impact(boss_name: String) -> void:
	_flash.color.a = 0.9
	create_tween().set_ignore_time_scale().tween_property(_flash, "color:a", 0.0, 0.4)
	Sfx.play("capture", 0.0, 4.0)
	Engine.time_scale = SLOW_SCALE
	await get_tree().create_timer(SLOW_TIME, true, false, true).timeout
	# Время возвращается плавно.
	var back := create_tween().set_ignore_time_scale()
	back.tween_method(func(v: float) -> void: Engine.time_scale = v, SLOW_SCALE, 1.0, 0.3)
	_title.text = "%s ПОВЕРЖЕН!" % boss_name.to_upper()
	_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	_fit_width(_title, _title.size.x * 0.92)
	_title.scale = Vector2.ONE * 1.3
	var t := create_tween().set_ignore_time_scale().set_parallel()
	t.tween_property(_title, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_title, "rotation_degrees", 0.0, 0.35)
	_sub.text = "Финальный удар"
	t.tween_property(_sub, "modulate:a", 1.0, 0.4).set_delay(0.25)
	await back.finished
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.3).timeout


## Уменьшить шрифт, если надпись шире max_width («ГАРИК ПОТЕР ПОВЕРЖЕН!»).
func _fit_width(l: Label, max_width: float) -> void:
	var fs := l.get_theme_font_size("font_size")
	while l.get_minimum_size().x > max_width and fs > 12:
		fs -= 4
		l.add_theme_font_size_override("font_size", fs)
		l.add_theme_constant_override("outline_size", maxi(6, int(fs * 0.18)))


## Погасить и удалить.
func finish() -> void:
	Engine.time_scale = 1.0
	var t := create_tween().set_parallel()
	for n in [_vignette, _title, _sub]:
		t.tween_property(n, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(queue_free)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
