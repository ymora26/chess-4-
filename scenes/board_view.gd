class_name BoardView
extends Control
## Рисует BoardState любого размера и сообщает о кликах по клеткам и о перетаскивании фигур.
## Клик засчитывается при отпускании кнопки, если мышь почти не сдвинулась; иначе — перетаскивание
## (если drag_begin разрешил): фигура едет за курсором, при отпускании — сигнал cell_dropped.
## Размер клеток подстраивается под размер этого узла (растяните его в сцене как нужно).

signal cell_clicked(cell: Vector2i)
## Фигуру с клетки from отпустили над клеткой to (для 2×2 — её левая верхняя клетка).
signal cell_dropped(from: Vector2i, to: Vector2i)

## Через сколько пикселей движения нажатие становится перетаскиванием.
const DRAG_THRESHOLD := 8.0

## Можно ли тащить фигуру с этой клетки (экран боя заодно выделяет её). func(cell: Vector2i) -> bool.
var drag_begin: Callable

const PIECE_VIEW_SCENE := preload("res://scenes/piece_view.tscn")

@export_group("Клетки")
@export var light_color := Color(0.93, 0.86, 0.72)
@export var dark_color := Color(0.6, 0.44, 0.32)
## Необязательные текстуры клеток (если заданы — рисуются вместо цвета).
@export var light_texture: Texture2D
@export var dark_texture: Texture2D

@export_group("Подсветка")
@export var selected_color := Color(1.0, 0.85, 0.1, 0.55)
@export var move_color := Color(0.15, 0.75, 0.3, 0.6)
@export var capture_color := Color(0.9, 0.15, 0.15, 0.6)
## Ходы фигуры, которая сейчас не ходит (просмотр чужих ходов).
@export var preview_color := Color(0.25, 0.45, 1.0, 0.4)
@export var last_move_color := Color(1.0, 1.0, 0.3, 0.22)
## След голема (клетки, где противнику владельца нельзя закончить ход).
@export var trail_color := Color(0.55, 0.2, 0.85, 0.45)

@export_group("Анимация")
@export var move_time := 0.18
@export var fade_time := 0.15

var board: BoardState
var cell_size: float = 64.0
var origin: Vector2 = Vector2.ZERO
var last_move_cells: Array[Vector2i] = []
## Клетки под угрозой (коронованный под ударом) — пульсируют красным.
var danger_cells: Array[Vector2i] = []
## Слой для осколков съеденных фигур (поверх маски доски). null — рисовать в самой доске.
var fx_layer: Control
## Следующий ход — добивание босса: ход медленный, взятие разлетается сильнее.
var finisher := false

var _views: Dictionary = {}  # id фигуры -> PieceView
var _selected_cell := Vector2i(-1, -1)
var _selected_span := 1
var _targets: Array[Move] = []
var _targets_active := true
## Нажатие и перетаскивание.
var _press_cell := Vector2i(-1, -1)
var _press_pos := Vector2.ZERO
var _pressed := false
var _drag_view: PieceView
var _drag_offset := Vector2.ZERO


func _ready() -> void:
	resized.connect(_layout)


func set_board(b: BoardState) -> void:
	board = b
	for v in _views.values():
		v.queue_free()
	_views.clear()
	last_move_cells.clear()
	clear_selection()
	for p in board.pieces:
		var v: PieceView = PIECE_VIEW_SCENE.instantiate()
		add_child(v)
		_views[p.id] = v
	_layout()


func cell_to_pos(cell: Vector2i) -> Vector2:
	return origin + Vector2(cell) * cell_size


func pos_to_cell(pos: Vector2) -> Vector2i:
	var c := ((pos - origin) / cell_size).floor()
	return Vector2i(c)


## active = фигура той стороны, чей ход (иначе ходы рисуются как просмотр).
func show_selection(cell: Vector2i, moves: Array[Move], active: bool) -> void:
	_selected_cell = cell
	var sel := board.piece_at(cell)
	_selected_span = sel.data.span() if sel != null else 1
	_targets = moves
	_targets_active = active
	queue_redraw()


func clear_selection() -> void:
	_selected_cell = Vector2i(-1, -1)
	_targets = []
	queue_redraw()


## Анимировать сделанный ход (модель уже изменена) и привести картинки в соответствие с моделью.
func animate_move(move: Move) -> void:
	last_move_cells = [move.from, move.to]
	# Погибшие фигуры стоят, пока к ним едет победитель, и разлетаются на осколки в момент удара.
	var dead: Array[PieceView] = []
	for id in _views.keys():
		if board.get_piece(id) == null:
			dead.append(_views[id])
			_views.erase(id)
	# Едут все фигуры, сменившие клетку (групповой шаг миньонов — сразу несколько).
	var t: Tween = null
	var moved: Array[PieceView] = []
	for p in board.pieces:
		var v: PieceView = _views.get(p.id)
		if v == null or v.position == cell_to_pos(p.pos):
			continue
		if t == null:
			t = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if move.is_group:
			last_move_cells.append(pos_to_cell(v.position + Vector2.ONE * cell_size / 2.0))
			last_move_cells.append(p.pos)
		move_child(v, get_child_count() - 1)  # над остальными
		var mt := move_time * 3.0 if finisher else move_time
		var tw := t.tween_property(v, "position", cell_to_pos(p.pos), mt)
		if finisher:
			tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)  # разгон в удар
		moved.append(v)
	queue_redraw()
	if t != null:
		await t.finished
	for v in dead:
		_shatter(v)
	sync()
	# Приземление: фигура чуть «пружинит».
	for v in moved:
		v.pivot_offset = v.size / 2.0
		var bounce := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		v.scale = Vector2(1.12, 0.9)
		bounce.tween_property(v, "scale", Vector2.ONE, 0.16)


## Фигура разлетается на осколки (сильнее — большая). Осколки летят поверх рамки доски (fx_layer).
func _shatter(v: PieceView) -> void:
	var layer: Control = fx_layer if fx_layer != null else self
	var rect := Rect2(v.position, v.size)
	if layer != self:
		rect = layer.get_global_transform().affine_inverse() * get_global_transform() * rect
	var power := 1.0 + (0.5 if v.size.x > cell_size * 1.5 else 0.0) + (0.4 if v.status_icon.visible else 0.0)
	if finisher:
		# Добивание босса: мелкие осколки, втрое сильнее разлёт, три волны.
		ShatterFx.burst(layer, v.body.texture, rect, 2.6, 5)
	else:
		ShatterFx.burst(layer, v.body.texture, rect, power)
	v.queue_free()


## Где фигура на экране (в координатах окна) — для затемнения с окном вокруг неё.
func piece_screen_rect(piece_id: int) -> Rect2:
	var v: PieceView = _views.get(piece_id)
	if v == null:
		return Rect2()
	return v.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, v.size)


## Пульсирующая красная подсветка клеток (коронованный под ударом). Пусто — нет подсветки.
func set_danger(cells: Array[Vector2i]) -> void:
	danger_cells = cells
	queue_redraw()


func _process(_delta: float) -> void:
	if not danger_cells.is_empty():
		queue_redraw()


## Привести все картинки фигур к модели без анимации.
func sync() -> void:
	for p in board.pieces:
		var v: PieceView = _views.get(p.id)
		if v == null:
			continue
		v.refresh(p, cell_size * p.data.span())
		v.position = cell_to_pos(p.pos)


func _layout() -> void:
	if board == null:
		return
	cell_size = floorf(minf(size.x / board.size.x, size.y / board.size.y))
	cell_size = maxf(cell_size, 1.0)
	origin = ((size - Vector2(board.size) * cell_size) / 2.0).floor()
	sync()
	queue_redraw()


func _draw() -> void:
	if board == null:
		return
	for y in board.size.y:
		for x in board.size.x:
			var c := Vector2i(x, y)
			var rect := Rect2(cell_to_pos(c), Vector2(cell_size, cell_size))
			var light := BoardState.cell_color(c) == 0
			var tex := light_texture if light else dark_texture
			if tex != null:
				draw_texture_rect(tex, rect, false)
			else:
				draw_rect(rect, light_color if light else dark_color)
	for c in board.trail:
		_fill(c, trail_color)
		# Штриховка — чтобы след отличался от подсветки хода.
		var r := Rect2(cell_to_pos(c), Vector2(cell_size, cell_size))
		for k in range(1, 4):
			var t := k / 4.0
			draw_line(r.position + Vector2(r.size.x * t, 0), r.position + Vector2(0, r.size.y * t), trail_color.lightened(0.3), 2.0)
			draw_line(r.end - Vector2(r.size.x * t, 0), r.end - Vector2(0, r.size.y * t), trail_color.lightened(0.3), 2.0)
	for c in last_move_cells:
		_fill(c, last_move_color)
	if not danger_cells.is_empty():
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 6.0)
		for c in danger_cells:
			_fill(c, Color(0.9, 0.05, 0.05, 0.25 + 0.3 * pulse))
			draw_rect(Rect2(cell_to_pos(c), Vector2.ONE * cell_size).grow(-2.0), Color(1.0, 0.2, 0.15, 0.6 + 0.4 * pulse), false, maxf(2.0, cell_size * 0.05))
	if _selected_cell.x >= 0:
		draw_rect(Rect2(cell_to_pos(_selected_cell), Vector2.ONE * cell_size * _selected_span), selected_color)
	for m in _targets:
		var color := preview_color
		if _targets_active:
			color = capture_color if m.is_capture() else move_color
		# Фигура 2×2 — цель тоже 2×2.
		var area := Vector2.ONE * cell_size * _selected_span
		if m.is_capture():
			# Взятие — рамка по краю клетки.
			var r := Rect2(cell_to_pos(m.to), area).grow(-cell_size * 0.04)
			draw_rect(r, color, false, maxf(3.0, cell_size * 0.08))
		else:
			draw_circle(cell_to_pos(m.to) + area / 2.0, cell_size * 0.16 * _selected_span, color)


func _fill(c: Vector2i, color: Color) -> void:
	draw_rect(Rect2(cell_to_pos(c), Vector2(cell_size, cell_size)), color)


func _gui_input(event: InputEvent) -> void:
	if board == null:
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		var c := pos_to_cell(mb.position)
		if mb.pressed:
			if board.in_bounds(c):
				_pressed = true
				_press_cell = c
				_press_pos = mb.position
				accept_event()
		elif _pressed:
			_pressed = false
			accept_event()
			if _drag_view != null:
				var dropped := pos_to_cell(_drag_view.position + Vector2.ONE * cell_size * 0.5)
				_drag_view.z_index = 0
				_drag_view = null
				cell_dropped.emit(_press_cell, dropped)
			else:
				cell_clicked.emit(_press_cell)
		return
	var mm := event as InputEventMouseMotion
	if mm != null and _pressed:
		if _drag_view == null and mm.position.distance_to(_press_pos) >= DRAG_THRESHOLD:
			_try_start_drag()
		if _drag_view != null:
			_drag_view.position = mm.position - _drag_offset
			accept_event()


## Начать перетаскивание фигуры с клетки нажатия, если экран боя разрешает.
func _try_start_drag() -> void:
	var p := board.piece_at(_press_cell)
	if p == null or not _views.has(p.id) or not drag_begin.is_valid() or not drag_begin.call(_press_cell):
		return
	_drag_view = _views[p.id]
	move_child(_drag_view, get_child_count() - 1)
	_drag_view.z_index = 2
	# Фигура берётся за ту точку, за которую её схватили.
	_drag_offset = _press_pos - _drag_view.position


## Перетаскивание отменено (ход не сделан) — фигура плавно возвращается на клетку.
func return_piece(piece_id: int) -> void:
	var v: PieceView = _views.get(piece_id)
	var p := board.get_piece(piece_id)
	if v == null or p == null:
		return
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(v, "position", cell_to_pos(p.pos), move_time)
