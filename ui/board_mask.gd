class_name BoardMask
extends Control
## Маска доски под форму выемки каменной плиты: углы срезаны наискосок, изломы слегка скруглены.
## Работает через clip_children: дети (BoardView) видны только внутри нарисованной фигуры.

## Длина среза угла (по каждой стороне), px.
@export var chamfer: float = 50.0
## Скругление изломов, px.
@export var round_radius: float = 10.0


func _ready() -> void:
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func shape() -> PackedVector2Array:
	return shape_for(size, chamfer, round_radius)


## Восьмиугольник со срезанными углами и скруглёнными изломами (общий для BoardMask и MaskContainer).
static func shape_for(rect_size: Vector2, chamfer: float, round_radius: float) -> PackedVector2Array:
	var w := rect_size.x
	var h := rect_size.y
	var c := minf(chamfer, minf(w, h) / 3.0)
	var corners := [
		Vector2(c, 0), Vector2(w - c, 0), Vector2(w, c), Vector2(w, h - c),
		Vector2(w - c, h), Vector2(c, h), Vector2(0, h - c), Vector2(0, c),
	]
	var pts := PackedVector2Array()
	var n := corners.size()
	for i in n:
		var p: Vector2 = corners[i]
		var prev: Vector2 = corners[(i - 1 + n) % n]
		var next: Vector2 = corners[(i + 1) % n]
		var r := minf(round_radius, minf(p.distance_to(prev), p.distance_to(next)) / 2.0)
		var a := p + (prev - p).normalized() * r
		var b := p + (next - p).normalized() * r
		for k in 7:
			var t := k / 6.0
			pts.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	return pts


func _draw() -> void:
	var pts := shape()
	draw_colored_polygon(pts, Color.WHITE)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, Color.WHITE, 1.0, true)