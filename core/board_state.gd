class_name BoardState
extends RefCounted
## Состояние партии. Чистые данные, без узлов сцены — копируется для ИИ через clone().
##
## Координаты: x — столбец слева направо, y — строка сверху вниз.
## Игрок (PLAYER) внизу и ходит вверх, враг (ENEMY) вверху и ходит вниз.
## Цвет клетки: (x + y) % 2.

const PLAYER := 0
const ENEMY := 1
const NONE := -1

var size: Vector2i
## Плоский массив size.x * size.y: PieceInstance или null.
var cells: Array = []
## Живые фигуры.
var pieces: Array[PieceInstance] = []
var by_id: Dictionary = {}
var side_to_move: int = PLAYER
## Победитель или NONE, пока партия идёт.
var winner: int = NONE
## Номер полухода (растёт после каждого хода, включая второй ход кристальной).
var turn: int = 0
## id кристальной фигуры, которая может сделать второй ход (-1 — нет).
## Пока он не -1, сторона side_to_move ходит только этой фигурой или пропускает.
var pending_id: int = -1
var _next_id: int = 1


func _init(width: int = 6, height: int = 6) -> void:
	size = Vector2i(width, height)
	cells.resize(width * height)


static func opponent(side: int) -> int:
	return ENEMY if side == PLAYER else PLAYER


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < size.x and p.y < size.y


func piece_at(p: Vector2i) -> PieceInstance:
	return cells[p.y * size.x + p.x]


func get_piece(piece_id: int) -> PieceInstance:
	return by_id.get(piece_id)


static func cell_color(p: Vector2i) -> int:
	return (p.x + p.y) % 2


## Смещение по y для «вперёд» стороны side.
func forward_y(side: int) -> int:
	return -1 if side == PLAYER else 1


## Последняя горизонталь (горизонталь превращения) для стороны side.
func last_rank(side: int) -> int:
	return 0 if side == PLAYER else size.y - 1


func is_over() -> bool:
	return winner != NONE


func add_piece(data: PieceData, side: int, p: Vector2i, spell: SpellData = null, status: StatusData = null) -> PieceInstance:
	assert(in_bounds(p) and piece_at(p) == null, "клетка %s занята или вне доски" % p)
	var piece := PieceInstance.new()
	piece.id = _next_id
	_next_id += 1
	piece.data = data
	piece.base_data = data
	piece.side = side
	piece.pos = p
	piece.spell = spell
	piece.status = status
	piece.reset_form()
	pieces.append(piece)
	by_id[piece.id] = piece
	cells[p.y * size.x + p.x] = piece
	return piece


func remove_piece(piece: PieceInstance) -> void:
	cells[piece.pos.y * size.x + piece.pos.x] = null
	pieces.erase(piece)
	by_id.erase(piece.id)


func move_piece(piece: PieceInstance, to: Vector2i) -> void:
	cells[piece.pos.y * size.x + piece.pos.x] = null
	piece.pos = to
	cells[to.y * size.x + to.x] = piece


func pieces_of(side: int) -> Array[PieceInstance]:
	var result: Array[PieceInstance] = []
	for p in pieces:
		if p.side == side:
			result.append(p)
	return result


func has_crowned(side: int) -> bool:
	for p in pieces:
		if p.side == side and p.is_crowned():
			return true
	return false


## Материал = сумма общей стоимости фигур стороны без коронованного.
func material(side: int) -> int:
	var total := 0
	for p in pieces:
		if p.side == side and not p.is_crowned():
			total += p.total_cost()
	return total


func clone() -> BoardState:
	var b := BoardState.new(size.x, size.y)
	b.side_to_move = side_to_move
	b.winner = winner
	b.turn = turn
	b.pending_id = pending_id
	b._next_id = _next_id
	for p in pieces:
		var c := p.clone()
		b.pieces.append(c)
		b.by_id[c.id] = c
		b.cells[c.pos.y * size.x + c.pos.x] = c
	return b
