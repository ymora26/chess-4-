class_name ShatterFx
extends Control
## Съеденная фигура разлетается на осколки (треугольники её же картинки), снизу — облачко пыли,
## вокруг — кольцо удара. Рисуется в координатах родителя и сам удаляется, когда всё улетело.

const LIFE := 0.9
const GRAVITY := 1400.0
const GRID := 4

var _texture: Texture2D
var _shards: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
## Искры (только при сильном ударе): яркие точки с хвостами.
var _sparks: Array[Dictionary] = []
var _ring_center := Vector2.ZERO
var _ring_radius := 0.0
var _age := 0.0
var _grid := GRID
var _power := 1.0


## Разбить картинку tex, нарисованную в прямоугольнике rect (как TextureRect «по центру с пропорциями»).
## power: 1 — обычное взятие, больше — сильнее разлёт (босс, большая фигура, коронованный).
## grid — на сколько кусков по стороне резать (больше — мельче и больше осколков).
static func burst(parent: Control, tex: Texture2D, rect: Rect2, power := 1.0, grid := GRID) -> ShatterFx:
	var fx := ShatterFx.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx._texture = tex
	fx._grid = grid
	fx._build(rect, power)
	parent.add_child(fx)
	return fx


func _build(rect: Rect2, power: float) -> void:
	var drawn := rect
	if _texture != null:
		var ts := _texture.get_size()
		var k := minf(rect.size.x / ts.x, rect.size.y / ts.y)
		drawn = Rect2(rect.position + (rect.size - ts * k) / 2.0, ts * k)
	_power = power
	var center := rect.get_center()
	_ring_center = center
	_ring_radius = rect.size.x * 0.5
	# Сетка с дрожащими внутренними узлами: осколки получаются неровными.
	var nodes := []
	for gy in _grid + 1:
		var row := []
		for gx in _grid + 1:
			var uv := Vector2(gx, gy) / _grid
			if gx > 0 and gx < _grid and gy > 0 and gy < _grid:
				uv += Vector2(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35)) / _grid
			row.append(uv)
		nodes.append(row)
	if _texture != null:
		for gy in _grid:
			for gx in _grid:
				var a: Vector2 = nodes[gy][gx]
				var b: Vector2 = nodes[gy][gx + 1]
				var c: Vector2 = nodes[gy + 1][gx + 1]
				var d: Vector2 = nodes[gy + 1][gx]
				var tris := [[a, b, c], [a, c, d]] if randf() < 0.5 else [[a, b, d], [b, c, d]]
				for tri in tris:
					_add_shard(tri, drawn, center, power)
	# Сильный удар (добивание босса): веер огненных искр.
	if power >= 2.0:
		for i in 60:
			var dir := Vector2.from_angle(randf() * TAU)
			_sparks.append({
				pos = center + dir * rect.size.x * 0.1,
				vel = dir * randf_range(300.0, 1100.0) * power * 0.6,
				hot = randf_range(0.6, 1.0),
			})
	# Пыль — у основания фигуры.
	for i in int(10 * clampf(power, 1.0, 2.0)):
		var start := Vector2(rect.position.x + rect.size.x * randf_range(0.2, 0.8), rect.end.y - rect.size.y * randf_range(0.05, 0.25))
		_dust.append({
			pos = start,
			vel = Vector2(randf_range(-1.0, 1.0) * 110.0, randf_range(-70.0, -10.0)) * power,
			r = rect.size.x * randf_range(0.07, 0.13),
			grow = rect.size.x * randf_range(0.25, 0.45),
			shade = randf_range(0.55, 0.8),
		})


func _add_shard(tri: Array, drawn: Rect2, center: Vector2, power: float) -> void:
	var pts := PackedVector2Array()
	var mid := Vector2.ZERO
	for uv in tri:
		var p: Vector2 = drawn.position + uv * drawn.size
		pts.append(p)
		mid += p / 3.0
	for i in pts.size():
		pts[i] -= mid
	var away := (mid - center)
	away = away.normalized() if away.length() > 0.01 else Vector2.UP
	var speed := randf_range(220.0, 520.0) * power
	_shards.append({
		pts = pts,
		uvs = PackedVector2Array(tri),
		pos = mid,
		vel = away * speed + Vector2(0, -randf_range(150.0, 380.0) * power),
		rot = 0.0,
		spin = randf_range(-9.0, 9.0),
	})


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	for s in _shards:
		s.vel.y += GRAVITY * delta
		s.pos += s.vel * delta
		s.rot += s.spin * delta
	for d in _dust:
		d.pos += d.vel * delta
		d.vel *= 1.0 - 2.5 * delta
	for sp in _sparks:
		sp.vel.y += GRAVITY * 0.5 * delta
		sp.vel *= 1.0 - 1.5 * delta
		sp.pos += sp.vel * delta
	queue_redraw()


func _draw() -> void:
	var t := _age / LIFE
	# Огненная вспышка в центре удара (сильный удар).
	if _power >= 2.0 and t < 0.5:
		var f := 1.0 - t / 0.5
		draw_circle(_ring_center, _ring_radius * (1.2 + t * 3.0), Color(1.0, 0.55, 0.1, 0.35 * f))
		draw_circle(_ring_center, _ring_radius * (0.6 + t * 1.5), Color(1.0, 0.9, 0.6, 0.6 * f))
	# Кольца удара: быстро расходятся и гаснут (при сильном ударе — три волны, шире).
	var rings := 3 if _power >= 2.0 else 1
	for i in rings:
		var k := (t - i * 0.08) / 0.35
		if k < 0.0 or k >= 1.0:
			continue
		var reach := 0.9 * (1.0 + (_power - 1.0) * 1.5)
		draw_arc(_ring_center, _ring_radius * (0.5 + k * reach), 0.0, TAU, 48,
				Color(1.0, 0.95 - i * 0.25, 0.8 - i * 0.35, (1.0 - k) * 0.85), maxf(1.0, _ring_radius * 0.12 * (1.0 - k)), true)
	# Пыль.
	for d in _dust:
		var a := (1.0 - t) * 0.45
		var col := Color(d.shade, d.shade * 0.9, d.shade * 0.8, a)
		draw_circle(d.pos, d.r + d.grow * t, col)
	# Осколки: в начале чуть светятся, в конце тают.
	var alpha := clampf((1.0 - t) / 0.4, 0.0, 1.0)
	var glow := clampf(1.0 - t * 5.0, 0.0, 1.0)
	var col := Color(1.0 + glow * 0.8, 1.0 + glow * 0.5, 1.0 + glow * 0.3, alpha)
	for s in _shards:
		draw_set_transform(s.pos, s.rot)
		draw_colored_polygon(s.pts, col, s.uvs, _texture)
	draw_set_transform(Vector2.ZERO)
	# Искры: хвост по скорости, гаснут к концу.
	for sp in _sparks:
		var c := Color(1.0, 0.45 + 0.5 * sp.hot * (1.0 - t), 0.1, clampf((1.0 - t) * 1.5, 0.0, 1.0))
		draw_line(sp.pos, sp.pos - sp.vel * 0.03, c, maxf(1.5, _ring_radius * 0.05), true)
