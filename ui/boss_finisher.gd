class_name BossFinisher
extends CanvasLayer
## Добивание босса — кинематографичный последний удар, без надписей:
## 1) begin(): края экрана темнеют (экран боя тем временем наезжает на босса);
## 2) impact(): белая вспышка, замедление времени — осколки босса разлетаются как в замедленной съёмке;
## 3) finish(): всё гаснет.

const SLOW_SCALE := 0.18
const SLOW_TIME := 0.55

var _vignette: TextureRect
var _flash: ColorRect


static func play(host: Node) -> BossFinisher:
	var f := BossFinisher.new()
	f.layer = 59
	host.add_child(f)
	f._build()
	return f


func _build() -> void:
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
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)


## Замах: края темнеют, пауза перед ударом.
func begin() -> void:
	var t := create_tween()
	t.tween_property(_vignette, "modulate:a", 1.0, 0.35)
	Sfx.play("promote", 0.0, 2.0)
	await t.finished
	await get_tree().create_timer(0.3).timeout


## Удар: вспышка и замедление времени, потом время плавно возвращается.
func impact() -> void:
	_flash.color.a = 0.9
	create_tween().set_ignore_time_scale().tween_property(_flash, "color:a", 0.0, 0.4)
	Sfx.play("capture", 0.0, 4.0)
	Engine.time_scale = SLOW_SCALE
	await get_tree().create_timer(SLOW_TIME, true, false, true).timeout
	var back := create_tween().set_ignore_time_scale()
	back.tween_method(func(v: float) -> void: Engine.time_scale = v, SLOW_SCALE, 1.0, 0.3)
	await back.finished
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.6).timeout


## Погасить и удалить.
func finish() -> void:
	Engine.time_scale = 1.0
	var t := create_tween()
	t.tween_property(_vignette, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
