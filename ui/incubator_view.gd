class_name IncubatorView
extends Control
## Инкубатор: стеклянная колба с яйцом и три лампочки этапов анте (малый блайнд, большой, босс).
## Лампочка загорается за каждую победу в анте; после босса яйцо вылупляется, в новом анте — новое яйцо.
## Яйцо слегка покачивается, перед боссом — сильнее (скоро вылупится).

const BODY := preload("res://art/ui/incubator/incubator.svg")
const EGG := preload("res://art/eggs/egg.svg")
## Размер рисунка (viewBox incubator.svg) и места в нём: колба с яйцом, лампочки.
const ART_SIZE := Vector2(96, 128)
const EGG_RECT := Rect2(27, 40, 42, 56)
const LAMPS := [Vector2(34, 114), Vector2(48, 114), Vector2(62, 114)]
const LAMP_ON := [Color(0.45, 0.85, 1.0), Color(0.45, 0.95, 0.45), Color(1.0, 0.4, 0.3)]

## Сколько лампочек горит (побед в этом анте: 0–3).
@export_range(0, 3) var lit := 0:
	set(v):
		lit = v
		queue_redraw()
@export var has_egg := true:
	set(v):
		has_egg = v
		queue_redraw()

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if has_egg:
		queue_redraw()


func _draw() -> void:
	# Вписать рисунок в размер узла с сохранением пропорций, по центру.
	var k := minf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	var origin := (size - ART_SIZE * k) / 2.0
	draw_texture_rect(BODY, Rect2(origin, ART_SIZE * k), false)
	if has_egg:
		var r := Rect2(origin + EGG_RECT.position * k, EGG_RECT.size * k)
		var amp := 0.18 if lit >= 2 else 0.06
		var speed := 9.0 if lit >= 2 else 2.5
		var bottom := r.position + Vector2(r.size.x / 2.0, r.size.y)
		draw_set_transform(bottom, sin(_t * speed) * amp)
		draw_texture_rect(EGG, Rect2(-Vector2(r.size.x / 2.0, r.size.y), r.size), false)
		draw_set_transform(Vector2.ZERO)
	for i in LAMPS.size():
		if i < lit:
			var c: Vector2 = origin + LAMPS[i] * k
			draw_circle(c, 6.5 * k, Color(LAMP_ON[i], 0.35))
			draw_circle(c, 3.6 * k, LAMP_ON[i])