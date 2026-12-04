class_name MaskContainer
extends Container
## Контейнер-маска: растягивает детей на весь свой размер и показывает их только внутри
## восьмиугольника со срезанными и скруглёнными углами (как BoardMask у доски боя).
## Нужен там, где маска стоит внутри контейнеров (сетка редактора войска в каменной рамке).

@export var chamfer: float = 8.0
@export var round_radius: float = 5.0


func _ready() -> void:
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	resized.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		for c in get_children():
			if c is Control:
				fit_child_in_rect(c, Rect2(Vector2.ZERO, size))


func _get_minimum_size() -> Vector2:
	var m := Vector2.ZERO
	for c in get_children():
		if c is Control and c.visible:
			m = m.max(c.get_combined_minimum_size())
	return m


func _draw() -> void:
	var pts := BoardMask.shape_for(size, chamfer, round_radius)
	draw_colored_polygon(pts, Color.WHITE)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, Color.WHITE, 1.0, true)