class_name SpellAura
extends Control
## Магия вокруг фигуры с заклинанием: у ног вращается круг с рунами, вверх летят искры.
## Два слоя: задний (за фигурой — дальняя половина круга) и передний (ближняя половина и искры).

const RUNES := 6
const SPARKS := 7
## Цвет магии по заклинанию.
const COLORS := {
	&"crystal": Color(0.15, 0.65, 1.0),
	&"stone": Color(0.95, 0.5, 0.08),
	&"knight_step": Color(0.15, 0.8, 0.2),
}
const DEFAULT_COLOR := Color(0.7, 0.3, 1.0)

var front := false
var color := DEFAULT_COLOR
var _seed := 0.0


static func make(is_front: bool) -> SpellAura:
	var a := SpellAura.new()
	a.front = is_front
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.set_anchors_preset(Control.PRESET_FULL_RECT)
	a._seed = randf() * 100.0
	a.visible = false
	return a


func set_spell(spell: SpellData) -> void:
	visible = spell != null
	if spell != null:
		color = COLORS.get(spell.id, DEFAULT_COLOR)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0 + _seed
	var w := size.x
	var c := Vector2(w * 0.5, size.y * 0.86)
	var rx := w * 0.4
	var ry := w * 0.11
	var pulse := 0.75 + 0.25 * sin(t * 3.0)
	# Половина эллипса: дальняя (верхняя на экране) — сзади фигуры, ближняя — спереди.
	var from := PI if not front else 0.0
	var pts := PackedVector2Array()
	for i in 25:
		var a := from + PI * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, Color(color, 0.3 * pulse), maxf(5.0, w * 0.09), true)
	draw_polyline(pts, Color(color, 0.95), maxf(2.0, w * 0.03), true)
	draw_polyline(pts, Color(color.lightened(0.6), 0.8 * pulse), maxf(1.0, w * 0.01), true)
	# Руны по кругу: свои на каждой половине.
	for i in RUNES:
		var a := fposmod(t * 0.9 + i * TAU / RUNES, TAU)
		if (a < PI) != front:
			continue
		var p := c + Vector2(cos(a) * rx, sin(a) * ry)
		_rune(p, w * 0.055, i, Color(color.darkened(0.15), 0.95))
	if not front:
		return
	# Искры поднимаются от круга.
	for i in SPARKS:
		var k := fposmod(t * 0.45 + float(i) / SPARKS + _seed, 1.0)
		var x := c.x + sin(i * 12.9898 + _seed) * rx * 0.85 + sin(t * 2.0 + i) * w * 0.03
		var y := c.y - k * size.y * 0.8
		var a := sin(k * PI)
		var r := w * 0.045 * (1.0 - k * 0.5)
		draw_circle(Vector2(x, y), r * 0.9, Color(color, a * 0.35))
		var col := Color(color, a)
		draw_line(Vector2(x - r, y), Vector2(x + r, y), col, maxf(1.5, w * 0.018), true)
		draw_line(Vector2(x, y - r * 1.4), Vector2(x, y + r * 1.4), col, maxf(1.5, w * 0.018), true)
		draw_circle(Vector2(x, y), r * 0.3, Color(1, 1, 1, a))


## Маленькая «руна» из 2–3 штрихов (рисунок зависит от номера).
func _rune(p: Vector2, s: float, kind: int, col: Color) -> void:
	var width := maxf(1.0, s * 0.22)
	draw_line(p + Vector2(0, -s), p + Vector2(0, s), col, width, true)
	match kind % 3:
		0:
			draw_line(p + Vector2(0, -s * 0.6), p + Vector2(s * 0.7, -s), col, width, true)
			draw_line(p + Vector2(0, 0), p + Vector2(s * 0.7, -s * 0.4), col, width, true)
		1:
			draw_line(p + Vector2(0, -s), p + Vector2(s * 0.7, -s * 0.3), col, width, true)
			draw_line(p + Vector2(s * 0.7, -s * 0.3), p + Vector2(0, s * 0.3), col, width, true)
		2:
			draw_line(p + Vector2(-s * 0.6, -s * 0.5), p + Vector2(s * 0.6, s * 0.5), col, width, true)
			draw_line(p + Vector2(s * 0.6, -s * 0.5), p + Vector2(-s * 0.6, s * 0.5), col, width, true)
