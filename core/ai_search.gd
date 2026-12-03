class_name AISearch
extends RefCounted
## Минимакс (negamax) с альфа-бета отсечением на копиях доски.
## Ходы берутся из MoveGen.get_moves, применяются через Rules.apply_move — те же правила, что у игрока.
##
## Поиск идёт по частям: step() считает одну ветку корневого хода. Так его можно
## и крутить целиком в потоке (run_to_end), и раскладывать по кадрам (веб без потоков).
## Итеративное углубление: глубина 1, 2, … до params.depth, пока не кончится время.

const WIN := 100000.0
const CROWN_VALUE := 1000.0
const HEAVY_WEIGHT := 1.5

var params: AIParams
var side: int
var root: BoardState
var rng := RandomNumberGenerator.new()

## Итог.
var result: Move
var done := false
## Выставляется снаружи, чтобы прервать поиск (уход со сцены).
var cancelled := false

## Статистика для отладки.
var nodes := 0
var elapsed_ms := 0
var reached_depth := 0
var reason := ""  # как выбран ход: search / random / crowned / only
## Слабый ИИ «проморгал» взятие коронованного в этот ход.
var missed_win := false

var _started_ms := 0
var _deadline_ms := 0
var _root_moves: Array[Move] = []
var _depth := 1
var _index := 0
var _alpha := -INF
var _cur_best: Move
var _cur_score := -INF
var _aborted := false


func _init(board: BoardState, ai_side: int, ai_params: AIParams, rng_seed: int = 0) -> void:
	root = board.clone()
	side = ai_side
	params = ai_params
	if rng_seed != 0:
		rng.seed = rng_seed
	else:
		rng.randomize()


## Подготовка: быстрые решения (взятие коронованного, случайный ход) и старт поиска.
func begin() -> void:
	_started_ms = Time.get_ticks_msec()
	_deadline_ms = _started_ms + int(params.time_limit * 1000.0)
	_root_moves = MoveGen.get_all_moves(root, side)
	if _root_moves.is_empty():
		_finish(null, "none")
		return
	if _root_moves.size() == 1:
		_finish(_root_moves[0], "only")
		return
	# Коронованный под боем: слабый ИИ может этого не заметить (тогда в этот ход
	# таких взятий для него нет), остальные съедают сразу.
	var wins: Array[Move] = []
	for m in _root_moves:
		if _captures_crowned(root, m):
			wins.append(m)
	if not wins.is_empty():
		if wins.size() < _root_moves.size() and rng.randf() < params.miss_win_chance:
			missed_win = true
			for m in wins:
				_root_moves.erase(m)
		else:
			_finish(wins[0], "crowned")
			return
	if rng.randf() < params.random_chance:
		_finish(_root_moves[rng.randi() % _root_moves.size()], "random")
		return
	_order(root, _root_moves)
	result = _root_moves[0]
	_start_depth()


## Посчитать ветку одного корневого хода. Возвращает true, когда поиск закончен.
func step() -> bool:
	if done:
		return true
	if cancelled:
		_finish(result, "cancelled")
		return true
	var m := _root_moves[_index]
	var child := root.clone()
	Rules.apply_move(child, m)
	var score := _child_score(root, child, _depth - 1, _alpha, INF, 1)
	if _aborted:
		# Время вышло посреди глубины: лучший ход этой глубины, если хоть один посчитан
		# (первым всегда идёт лучший ход прошлой глубины).
		_finish(_cur_best if _cur_best != null else result, "search")
		return true
	if _cur_best == null or score > _cur_score:
		_cur_score = score
		_cur_best = m
		_alpha = maxf(_alpha, score)
	_index += 1
	if _index >= _root_moves.size():
		result = _cur_best
		reached_depth = _depth
		if _depth >= params.depth or absf(_cur_score) >= WIN / 2.0:
			_finish(result, "search")
			return true
		# Лучший ход — первым на следующей глубине.
		_root_moves.erase(result)
		_root_moves.push_front(result)
		_depth += 1
		_start_depth()
	if Time.get_ticks_msec() > _deadline_ms:
		_finish(_cur_best if _cur_best != null else result, "search")
		return true
	return false


## Посчитать всё сразу (для потока и тестов). Перед этим должен быть вызван begin().
func run_to_end() -> void:
	while not done:
		step()


## Оценка позиции с точки зрения стороны persp.
func evaluate(board: BoardState, persp: int) -> float:
	var score := 0.0
	for p in board.pieces:
		var v := CROWN_VALUE if p.is_crowned() else float(p.total_cost())
		if params.heavy_weights and p.side != side and (p.has_spell(&"crystal") or p.has_status(&"heir")):
			v *= HEAVY_WEIGHT
		score += v if p.side == persp else -v
	if params.guard_bonus > 0.0:
		score += _guard_score(board, persp) - _guard_score(board, BoardState.opponent(persp))
	if params.noise > 0.0:
		score += rng.randf_range(-params.noise, params.noise)
	return score


# --- Внутреннее --------------------------------------------------------------

func _start_depth() -> void:
	_index = 0
	_alpha = -INF
	_cur_best = null
	_cur_score = -INF


func _finish(m: Move, why: String) -> void:
	result = m
	reason = why
	done = true
	elapsed_ms = Time.get_ticks_msec() - _started_ms


## Оценка хода, приведшего parent → child, с точки зрения стороны, ходившей в parent.
## Учитывает, что сторона может ходить дважды подряд (кристальная фигура, этап 5).
func _child_score(parent: BoardState, child: BoardState, depth: int, alpha: float, beta: float, ply: int) -> float:
	if child.side_to_move == parent.side_to_move:
		return _negamax(child, depth, alpha, beta, ply)
	return -_negamax(child, depth, -beta, -alpha, ply)


## Оценка позиции с точки зрения board.side_to_move.
func _negamax(board: BoardState, depth: int, alpha: float, beta: float, ply: int) -> float:
	nodes += 1
	var me := board.side_to_move
	if board.is_over():
		return (WIN - ply) if board.winner == me else -(WIN - ply)
	if depth <= 0:
		return evaluate(board, me)
	if (nodes & 127) == 0 and (cancelled or Time.get_ticks_msec() > _deadline_ms):
		_aborted = true
		return 0.0
	var moves := MoveGen.get_all_moves(board, me)
	if moves.is_empty():
		return (WIN - ply) if Rules.winner_by_material(board) == me else -(WIN - ply)
	_order(board, moves)
	var best := -INF
	for m in moves:
		var child := board.clone()
		Rules.apply_move(child, m)
		var s := _child_score(board, child, depth - 1, alpha, beta, ply + 1)
		if _aborted:
			return 0.0
		if s > best:
			best = s
		if s > alpha:
			alpha = s
		if alpha >= beta:
			break
	return best


## Порядок ходов: взятие коронованного, потом взятия (дорогая жертва дешёвым — раньше), потом остальные.
func _order(board: BoardState, moves: Array[Move]) -> void:
	var keys := {}
	for m in moves:
		var k := 0.0
		if m.is_capture():
			var victim := board.get_piece(m.captured_id)
			var attacker := board.get_piece(m.piece_id)
			if victim.is_crowned():
				k = 100000.0
			else:
				k = 1000.0 + victim.total_cost() * 10.0 - attacker.total_cost()
		if m.is_promotion:
			k += 500.0
		if m.is_pass:
			k = -1.0
		keys[m] = k
	moves.sort_custom(func(a: Move, b: Move) -> bool: return keys[a] > keys[b])


func _captures_crowned(board: BoardState, m: Move) -> bool:
	return m.is_capture() and board.get_piece(m.captured_id).is_crowned()


## Число своих фигур вплотную к своему коронованному × бонус.
func _guard_score(board: BoardState, s: int) -> float:
	var total := 0.0
	for c in board.pieces:
		if c.side != s or not c.is_crowned():
			continue
		for p in board.pieces:
			if p != c and p.side == s and absi(p.pos.x - c.pos.x) <= 1 and absi(p.pos.y - c.pos.y) <= 1:
				total += params.guard_bonus
	return total
