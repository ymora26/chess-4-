extends Control
## Тесты модели. Запуск: открыть tests/tests.tscn и нажать F6.
## Результат — в консоли (Вывод) и на экране. Без окна (--headless) сцена сама закрывается.

const PAWN := preload("res://data/pieces/pawn.tres")
const BLOT_PAWN := preload("res://data/pieces/blot_pawn.tres")
const KNIGHT := preload("res://data/pieces/knight.tres")
const BISHOP := preload("res://data/pieces/bishop.tres")
const ARCHER := preload("res://data/pieces/archer.tres")
const KING := preload("res://data/pieces/king.tres")
const VANE := preload("res://data/pieces/vane.tres")
const ROOK := preload("res://data/pieces/rook.tres")
const QUEEN := preload("res://data/pieces/queen.tres")
const CROWNED := preload("res://data/statuses/crowned.tres")
const HEIR := preload("res://data/statuses/heir.tres")
const PROVOCATEUR := preload("res://data/statuses/provocateur.tres")
const CRYSTAL := preload("res://data/spells/crystal.tres")
const STONE := preload("res://data/spells/stone.tres")
const KNIGHT_STEP := preload("res://data/spells/knight_step.tres")
const MINION := preload("res://data/pieces/minion.tres")
const GRU := preload("res://data/pieces/gru.tres")
const DND := preload("res://data/pieces/dnd.tres")
const DND_BOSS := preload("res://data/bosses/a3_boss_dnd.tres")
const GRU_BOSS := preload("res://data/bosses/a2_boss_gru.tres")
const ARDAN_BOSS := preload("res://data/bosses/a1_boss_ardan.tres")
const ARDAN := preload("res://data/pieces/ardan.tres")
const ZOMBIE := preload("res://data/pieces/zombie.tres")
const GODZILLA := preload("res://data/pieces/godzilla.tres")
const DEADPOOL := preload("res://data/pieces/deadpool.tres")
const GOLEM := preload("res://data/pieces/golem_stone.tres")
const G_KNIGHT := preload("res://data/pieces/garik_knight.tres")
const G_BISHOP := preload("res://data/pieces/garik_bishop.tres")
const G_KING := preload("res://data/pieces/garik_king.tres")
const GARIK_BOSS := preload("res://data/bosses/a1_boss_garik.tres")
const CREEPER_BOSS := preload("res://data/bosses/a2_boss_creeper.tres")
const XARDAS_BOSS := preload("res://data/bosses/a3_boss_xardas.tres")

const P := BoardState.PLAYER
const E := BoardState.ENEMY

var _passed := 0
var _failed := 0
var _log: PackedStringArray = []


func _ready() -> void:
	# Тесты гоняют забеги — сохранение игрока не трогаем.
	RunState.autosave_enabled = false
	RunState.save_path = "user://test_run_save.cfg"
	for method in get_method_list():
		var name: String = method.name
		if name.begins_with("test_"):
			call(name)
	_out("")
	_out("ИТОГО: %d PASS, %d FAIL" % [_passed, _failed])
	%Output.text = "\n".join(_log)
	if DisplayServer.get_name() == "headless":
		get_tree().quit(1 if _failed > 0 else 0)


# --- Хелперы -----------------------------------------------------------------

func check(title: String, ok: bool, details: String = "") -> void:
	if ok:
		_passed += 1
		_out("PASS  " + title)
	else:
		_failed += 1
		_out("FAIL  " + title + ("  (" + details + ")" if details != "" else ""))


func _out(line: String) -> void:
	print(line)
	_log.append(line)


func targets(board: BoardState, piece: PieceInstance) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for m in MoveGen.get_moves(board, piece):
		result.append(m.to)
	return result


## Одинаковые наборы клеток (порядок не важен).
func same(a: Array[Vector2i], b: Array) -> bool:
	if a.size() != b.size():
		return false
	for c in b:
		if not a.has(c):
			return false
	return true


func find_move(board: BoardState, piece: PieceInstance, to: Vector2i) -> Move:
	for m in MoveGen.get_moves(board, piece):
		if m.to == to:
			return m
	return null


## Сделать ход фигурой на клетку to (ход должен быть разрешён) и передать ход обратно.
func play(board: BoardState, piece: PieceInstance, to: Vector2i) -> Move:
	board.side_to_move = piece.side
	var m := find_move(board, piece, to)
	if m != null:
		Rules.apply_move(board, m)
	return m


# --- Тесты из плана ----------------------------------------------------------

func test_archer_stays_on_own_color() -> void:
	var b := BoardState.new(8, 8)
	var a := b.add_piece(ARCHER, P, Vector2i(3, 4))
	# Помехи вокруг: свои и чужие.
	b.add_piece(PAWN, P, Vector2i(3, 3))
	b.add_piece(PAWN, E, Vector2i(5, 4))
	b.add_piece(ROOK, E, Vector2i(3, 0))
	b.add_piece(KNIGHT, P, Vector2i(1, 4))
	var color := BoardState.cell_color(a.pos)
	var ok := true
	var bad := ""
	var ts := targets(b, a)
	for t in ts:
		if BoardState.cell_color(t) != color:
			ok = false
			bad += str(t)
	check("лучник не может встать на клетку другого цвета", ok and not ts.is_empty(), bad)


func test_vane_turns_after_move() -> void:
	var b := BoardState.new(6, 6)
	var v := b.add_piece(VANE, P, Vector2i(0, 5))
	check("флюгер сначала ходит вверх (+ шаг по диагонали вверх)", same(targets(b, v), [Vector2i(0, 4), Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 4)]), str(targets(b, v)))
	play(b, v, Vector2i(0, 2))
	check("флюгер после хода смотрит в новую сторону (вправо)", v.facing == 1 and same(targets(b, v), [Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(1, 1), Vector2i(1, 3)]), str(targets(b, v)))
	play(b, v, Vector2i(3, 2))
	check("флюгер после второго хода смотрит вниз", same(targets(b, v), [Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5), Vector2i(2, 3), Vector2i(4, 3)]), str(targets(b, v)))
	play(b, v, Vector2i(3, 5))
	play(b, v, Vector2i(0, 5))
	check("флюгер после 4 ходов снова смотрит вверх", v.facing == 0 and targets(b, v).has(Vector2i(0, 0)), str(targets(b, v)))


func test_blot_pawn_double_step_anytime() -> void:
	var b := BoardState.new(6, 6)
	var bp := b.add_piece(BLOT_PAWN, P, Vector2i(2, 5))
	play(b, bp, Vector2i(2, 4))
	check("блатная пешка ходит на 2 не с исходной позиции", bp.has_moved and targets(b, bp).has(Vector2i(2, 2)), str(targets(b, bp)))


# --- Дополнительные тесты ----------------------------------------------------

func test_vane_flips_at_edge() -> void:
	var b := BoardState.new(6, 6)
	var v := b.add_piece(VANE, P, Vector2i(5, 5))
	play(b, v, Vector2i(5, 2))  # поворот вправо → упёрся в правый край → смотрит влево
	check("флюгер у края, смотрящий в край, разворачивается (смотрит влево)", v.facing == 3 and same(targets(b, v), [Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2), Vector2i(4, 1), Vector2i(4, 3)]), str(targets(b, v)))
	var b2 := BoardState.new(6, 6)
	var e := b2.add_piece(VANE, E, Vector2i(0, 0))
	play(b2, e, Vector2i(0, 3))  # враг: вниз → поворот влево (на экране) → край → смотрит вправо
	check("вражеский флюгер у края тоже разворачивается", targets(b2, e).has(Vector2i(5, 3)) and targets(b2, e).size() == 7, str(targets(b2, e)))


func test_vane_diagonal_step() -> void:
	var b := BoardState.new(6, 6)
	var v := b.add_piece(VANE, P, Vector2i(2, 3))
	b.add_piece(PAWN, E, Vector2i(1, 2))  # можно съесть шагом по диагонали
	b.add_piece(PAWN, P, Vector2i(3, 2))  # своя — нельзя
	var ts := targets(b, v)
	check("флюгер бьёт шагом по диагонали в сторону стрелки, только на 1 клетку", ts.has(Vector2i(1, 2)) and not ts.has(Vector2i(3, 2)) and not ts.has(Vector2i(0, 1)) and not ts.has(Vector2i(1, 4)), str(ts))


func test_vane_not_turned_by_other_pieces() -> void:
	var b := BoardState.new(6, 6)
	var v := b.add_piece(VANE, P, Vector2i(0, 5))
	var r := b.add_piece(ROOK, P, Vector2i(5, 5))
	play(b, r, Vector2i(5, 3))
	check("флюгер не поворачивается от хода другой фигуры", v.facing == 0)


func test_enemy_vane_starts_down_and_turns_clockwise() -> void:
	var b := BoardState.new(6, 6)
	var v := b.add_piece(VANE, E, Vector2i(5, 0))
	check("вражеский флюгер смотрит вниз", same(targets(b, v), [Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 1)]), str(targets(b, v)))
	play(b, v, Vector2i(5, 3))
	check("вражеский флюгер после хода смотрит влево (по часовой на экране)", same(targets(b, v), [Vector2i(4, 3), Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 3), Vector2i(4, 2), Vector2i(4, 4)]), str(targets(b, v)))


func test_pawn_basic() -> void:
	var b := BoardState.new(6, 6)
	var p := b.add_piece(PAWN, P, Vector2i(2, 5))
	check("пешка с исходной позиции ходит на 1 и 2", targets(b, p) == [Vector2i(2, 4), Vector2i(2, 3)], str(targets(b, p)))
	play(b, p, Vector2i(2, 4))
	check("пешка после хода ходит только на 1", targets(b, p) == [Vector2i(2, 3)], str(targets(b, p)))
	b.add_piece(KNIGHT, E, Vector2i(2, 3))
	check("пешку блокирует фигура спереди, вперёд она не бьёт", targets(b, p).is_empty(), str(targets(b, p)))
	b.add_piece(KNIGHT, E, Vector2i(1, 3))
	b.add_piece(KNIGHT, P, Vector2i(3, 3))
	check("пешка бьёт по диагонали только чужих", targets(b, p) == [Vector2i(1, 3)], str(targets(b, p)))


func test_pawn_double_step_blocked() -> void:
	var b := BoardState.new(6, 6)
	var p := b.add_piece(PAWN, P, Vector2i(2, 5))
	b.add_piece(ROOK, E, Vector2i(2, 4))
	check("пешка не перепрыгивает фигуру при ходе на 2", targets(b, p).is_empty(), str(targets(b, p)))


func test_enemy_pawn_moves_down() -> void:
	var b := BoardState.new(6, 6)
	var p := b.add_piece(PAWN, E, Vector2i(3, 0))
	b.add_piece(PAWN, P, Vector2i(4, 1))
	var ts := targets(b, p)
	check("вражеская пешка ходит вниз и бьёт вниз по диагонали", ts.has(Vector2i(3, 1)) and ts.has(Vector2i(3, 2)) and ts.has(Vector2i(4, 1)) and ts.size() == 3, str(ts))


func test_promotion_default_queen() -> void:
	var b := BoardState.new(6, 6)
	var p := b.add_piece(PAWN, P, Vector2i(1, 1))
	var m := play(b, p, Vector2i(1, 0))
	check("превращение: ход отмечен как превращение", m != null and m.is_promotion)
	check("превращение по умолчанию в ферзя, исходный тип — пешка", p.data == QUEEN and p.base_data == PAWN)


func test_promotion_choice() -> void:
	var b := BoardState.new(6, 6)
	var p := b.add_piece(PAWN, E, Vector2i(1, 4))
	b.side_to_move = E
	var m := find_move(b, p, Vector2i(1, 5))
	m.promote_to = ARCHER
	Rules.apply_move(b, m)
	check("превращение в выбранную фигуру (лучник)", p.data == ARCHER)


func test_rook_blocking_and_edges() -> void:
	var b := BoardState.new(6, 6)
	var r := b.add_piece(ROOK, P, Vector2i(0, 5))
	b.add_piece(PAWN, P, Vector2i(0, 2))
	b.add_piece(PAWN, E, Vector2i(3, 5))
	var ts := targets(b, r)
	check("ладья: стоп перед своей, бьёт чужую и не идёт дальше", ts == [Vector2i(0, 4), Vector2i(0, 3), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5)] or (ts.size() == 5 and ts.has(Vector2i(3, 5)) and not ts.has(Vector2i(4, 5)) and not ts.has(Vector2i(0, 2))), str(ts))


func test_board_size_is_parameter() -> void:
	for n in [6, 7, 8]:
		var b := BoardState.new(n, n)
		var r := b.add_piece(ROOK, P, Vector2i(2, 2))
		check("ладья на пустой доске %d×%d: %d ходов" % [n, n, 2 * (n - 1)], targets(b, r).size() == 2 * (n - 1))


func test_knight() -> void:
	var b := BoardState.new(8, 8)
	var k := b.add_piece(KNIGHT, P, Vector2i(4, 4))
	check("конь в центре: 8 ходов", targets(b, k).size() == 8)
	var b2 := BoardState.new(8, 8)
	var k2 := b2.add_piece(KNIGHT, P, Vector2i(0, 0))
	b2.add_piece(PAWN, P, Vector2i(1, 0))
	b2.add_piece(PAWN, P, Vector2i(0, 1))
	check("конь в углу: 2 хода, прыгает через фигуры", targets(b2, k2).size() == 2)


func test_archer_jumps_through_pieces() -> void:
	var b := BoardState.new(8, 8)
	var a := b.add_piece(ARCHER, P, Vector2i(0, 7))
	b.add_piece(PAWN, P, Vector2i(0, 6))
	b.add_piece(PAWN, P, Vector2i(0, 5))  # своя на (0,5) — туда нельзя, но дальше можно
	b.add_piece(PAWN, E, Vector2i(0, 3))
	b.add_piece(PAWN, E, Vector2i(0, 1))
	var ts := targets(b, a)
	check("лучник ходит сквозь фигуры, но бьёт только по свободной линии", not ts.has(Vector2i(0, 5)) and not ts.has(Vector2i(0, 3)) and not ts.has(Vector2i(0, 1)) and not ts.has(Vector2i(0, 6)), str(ts))
	var b2 := BoardState.new(8, 8)
	var a2 := b2.add_piece(ARCHER, P, Vector2i(0, 7))
	b2.add_piece(PAWN, P, Vector2i(0, 6))
	ts = targets(b2, a2)
	check("сквозь свою пешку — ход на пустые клетки 5, 3, 1", ts.has(Vector2i(0, 5)) and ts.has(Vector2i(0, 3)) and ts.has(Vector2i(0, 1)), str(ts))
	var b3 := BoardState.new(8, 8)
	var a3 := b3.add_piece(ARCHER, P, Vector2i(0, 7))
	b3.add_piece(PAWN, E, Vector2i(0, 3))
	b3.add_piece(PAWN, E, Vector2i(0, 1))
	ts = targets(b3, a3)
	check("по свободной линии бьёт на 4; дальше — сквозь жертву — нет", ts.has(Vector2i(0, 3)) and ts.has(Vector2i(0, 5)) and not ts.has(Vector2i(0, 1)), str(ts))
	# Начальная расстановка 7×7: лучник врага в заднем ряду не бьёт короля сквозь фигуры.
	var b4 := BoardState.new(7, 7)
	var ea := b4.add_piece(ARCHER, E, Vector2i(3, 0))
	b4.add_piece(PAWN, E, Vector2i(3, 1))
	b4.add_piece(PAWN, P, Vector2i(3, 5))
	b4.add_piece(KING, P, Vector2i(3, 6), null, CROWNED)
	check("7×7: лучник с заднего ряда не съест короля сквозь пешки", not targets(b4, ea).has(Vector2i(3, 6)))


func test_king_moves() -> void:
	var b := BoardState.new(6, 6)
	var k := b.add_piece(KING, P, Vector2i(2, 2))
	check("король: 8 ходов в центре", targets(b, k).size() == 8)


func test_bishop_moves() -> void:
	var b := BoardState.new(8, 8)
	var s := b.add_piece(BISHOP, P, Vector2i(0, 0))
	check("слон из угла 8×8: 7 ходов", targets(b, s).size() == 7)


func test_capture_crowned_wins() -> void:
	var b := BoardState.new(6, 6)
	var r := b.add_piece(ROOK, P, Vector2i(0, 5))
	b.add_piece(KING, E, Vector2i(0, 0), null, CROWNED)
	b.add_piece(KING, P, Vector2i(5, 5), null, CROWNED)
	play(b, r, Vector2i(0, 0))
	check("взятие коронованного = победа", b.winner == P)
	check("после победы ходов нет", MoveGen.get_all_moves(b, E).is_empty())


func test_capture_uncrowned_king_not_win() -> void:
	var b := BoardState.new(6, 6)
	var r := b.add_piece(ROOK, P, Vector2i(0, 5))
	b.add_piece(KING, E, Vector2i(0, 0))
	b.add_piece(KNIGHT, E, Vector2i(5, 0), null, CROWNED)
	play(b, r, Vector2i(0, 0))
	check("взятие некоронованного короля — не победа", b.winner == BoardState.NONE)


func test_material_and_no_moves() -> void:
	var b := BoardState.new(6, 6)
	b.add_piece(KING, P, Vector2i(5, 5), null, CROWNED)
	b.add_piece(ROOK, P, Vector2i(4, 5))
	b.add_piece(KING, E, Vector2i(0, 0), null, CROWNED)
	b.add_piece(PAWN, E, Vector2i(1, 1))
	check("материал без коронованного: 5 и 1", b.material(P) == 5 and b.material(E) == 1)
	check("победитель по материалу — игрок", Rules.winner_by_material(b) == P)
	var b2 := BoardState.new(6, 6)
	b2.add_piece(KNIGHT, P, Vector2i(5, 5))
	b2.add_piece(KNIGHT, E, Vector2i(0, 0))
	check("равный материал — поражение игрока", Rules.winner_by_material(b2) == E)
	# Пешка врага упёрлась в фигуру — у врага нет ходов.
	var b3 := BoardState.new(6, 6)
	b3.add_piece(PAWN, E, Vector2i(0, 4))
	b3.add_piece(ROOK, P, Vector2i(0, 5))
	b3.side_to_move = E
	check("нет ходов → партия окончена по материалу", Rules.check_no_moves(b3) and b3.winner == P)


func test_clone_independent() -> void:
	var b := BoardState.new(6, 6)
	var r := b.add_piece(ROOK, P, Vector2i(0, 5))
	var c := b.clone()
	var cr := c.get_piece(r.id)
	play(c, cr, Vector2i(0, 0))
	check("копия доски не меняет оригинал", r.pos == Vector2i(0, 5) and b.piece_at(Vector2i(0, 5)) == r and cr.pos == Vector2i(0, 0) and not r.has_moved)


## Найти ход ИИ синхронно. random_off — убрать случайные ходы (на уме 90 их шанс 4%).
func ai_move(board: BoardState, side: int, level: int, random_off := false) -> AISearch:
	var params := AIParams.from_level(level)
	if random_off:
		params.random_chance = 0.0
	var s := AISearch.new(board, side, params, 12345)
	s.begin()
	s.run_to_end()
	return s


func test_ai_params_scale() -> void:
	var p1 := AIParams.from_level(1)
	var p50 := AIParams.from_level(50)
	var p90 := AIParams.from_level(90)
	check("ум 1 / 50 / 90 → глубина 1 / 2 / 3", p1.depth == 1 and p50.depth == 2 and p90.depth == 3)
	check("ум 100 → нет случайных ходов и шума", AIParams.from_level(100).random_chance == 0.0 and AIParams.from_level(100).noise == 0.0)
	check("лимит времени на уме 90 = 1,65 с", is_equal_approx(p90.time_limit, 1.65))


func _crowned_hanging_board() -> BoardState:
	var b := BoardState.new(6, 6)
	b.add_piece(KING, P, Vector2i(2, 5), null, CROWNED)
	b.add_piece(ROOK, E, Vector2i(2, 0))
	b.add_piece(KING, E, Vector2i(5, 0), null, CROWNED)
	b.add_piece(QUEEN, P, Vector2i(0, 3))
	b.side_to_move = E
	return b


## Сколько раз из n ИИ съел коронованного.
func _crowned_taken(level: int, n: int) -> int:
	var taken := 0
	for i in n:
		var b := _crowned_hanging_board()
		var s := AISearch.new(b, E, AIParams.from_level(level), i + 1)
		s.begin()
		s.run_to_end()
		if s.result != null and s.result.to == Vector2i(2, 5):
			taken += 1
	return taken


func test_ai_takes_crowned() -> void:
	var ok := true
	for level in [50, 70, 90, 100]:
		if _crowned_taken(level, 20) != 20:
			ok = false
	check("коронованный под боем → ИИ его съедает (ум 50–100 всегда)", ok)
	var t1 := _crowned_taken(1, 200)
	_out("      ум 1: съел коронованного в %d из 200" % t1)
	check("слабый ИИ (ум 1) иногда проморгает победу (~40%)", t1 >= 90 and t1 <= 150)
	var t30 := _crowned_taken(30, 200)
	_out("      ум 30: съел коронованного в %d из 200" % t30)
	check("ум 30 промаргивает реже (~16%)", t30 > t1 and t30 < 200)


func test_ai90_does_not_hang_queen() -> void:
	# Ферзь врага может съесть коня на (4,3), но клетку защищает пешка игрока с (3,4).
	var b := BoardState.new(6, 6)
	b.add_piece(QUEEN, E, Vector2i(4, 0))
	b.add_piece(KING, E, Vector2i(0, 0), null, CROWNED)
	b.add_piece(KNIGHT, P, Vector2i(4, 3))
	b.add_piece(PAWN, P, Vector2i(3, 4))
	b.add_piece(KING, P, Vector2i(0, 5), null, CROWNED)
	b.side_to_move = E
	var s := ai_move(b, E, 90, true)
	var after := b.clone()
	Rules.apply_move(after, s.result)
	var queen_lost := false
	for m in MoveGen.get_all_moves(after, P):
		if m.is_capture() and after.get_piece(m.captured_id).data == QUEEN:
			queen_lost = true
	check("ИИ с умом 90 не подставляет ферзя под пешку", not queen_lost, "ход %s" % s.result)
	# Для сравнения: глубина 1 без шума не видит ответа пешки и жадно берёт коня.
	var p1 := AIParams.from_level(1)
	p1.random_chance = 0.0
	p1.noise = 0.0
	var s1 := AISearch.new(b, E, p1, 1)
	s1.begin()
	s1.run_to_end()
	check("(для сравнения) глубина 1 без шума жадно берёт коня", s1.result.to == Vector2i(4, 3), "ход %s" % s1.result)


func test_ai_does_not_modify_board() -> void:
	var b := BattleFactory.classic(6).build_board()
	var before := b.pieces.size()
	ai_move(b, P, 60)
	check("ИИ считает на копии и не трогает доску", b.pieces.size() == before and b.turn == 0 and b.side_to_move == P)


func test_ai_speed_8x8_level90() -> void:
	var b := BattleFactory.classic(8).build_board()
	var s := ai_move(b, P, 90, true)
	_out("      8×8, ум 90: %d позиций, %d мс, глубина %d" % [s.nodes, s.elapsed_ms, s.reached_depth])
	check("ход ИИ на 8×8 при уме 90 не дольше ~2 с", s.elapsed_ms <= 2000 and s.result != null)


# --- Заклинания и статусы ----------------------------------------------------

func test_total_cost() -> void:
	var b := BoardState.new(6, 6)
	var p := b.add_piece(BISHOP, P, Vector2i(0, 0), STONE, PROVOCATEUR)
	check("общая стоимость = фигура + заклинание + статус (3+1+3)", p.total_cost() == 7)


func test_crystal_two_moves() -> void:
	var b := BoardState.new(6, 6)
	var k := b.add_piece(KNIGHT, P, Vector2i(1, 5), CRYSTAL)
	var other := b.add_piece(ROOK, P, Vector2i(5, 5))
	b.add_piece(KING, E, Vector2i(5, 0), null, CROWNED)
	Rules.apply_move(b, find_move(b, k, Vector2i(2, 3)))
	check("кристальная: после первого хода ход не переходит", b.side_to_move == P and b.pending_id == k.id)
	check("кристальная: вторым ходом ходит только она", MoveGen.get_moves(b, other).is_empty() and not MoveGen.get_moves(b, k).is_empty())
	var has_pass := false
	for m in MoveGen.get_all_moves(b, P):
		has_pass = has_pass or m.is_pass
	check("кристальная: второй ход можно пропустить", has_pass)
	Rules.apply_move(b, find_move(b, k, Vector2i(3, 1)))
	check("кристальная: после второго хода ход переходит к врагу", b.side_to_move == E and b.pending_id == -1)
	# Пропуск.
	var b2 := BoardState.new(6, 6)
	var k2 := b2.add_piece(KNIGHT, P, Vector2i(1, 5), CRYSTAL)
	Rules.apply_move(b2, find_move(b2, k2, Vector2i(2, 3)))
	Rules.apply_move(b2, Move.make_pass(k2))
	check("кристальная: пропуск второго хода передаёт ход", b2.side_to_move == E and b2.pending_id == -1 and k2.pos == Vector2i(2, 3))


func test_crystal_wins_on_first_move() -> void:
	var b := BoardState.new(6, 6)
	var r := b.add_piece(ROOK, P, Vector2i(0, 5), CRYSTAL)
	b.add_piece(KING, E, Vector2i(0, 0), null, CROWNED)
	Rules.apply_move(b, find_move(b, r, Vector2i(0, 0)))
	check("кристальная съела коронованного первым ходом — победа, второго хода нет", b.winner == P and b.pending_id == -1)


func test_stone() -> void:
	var b := BoardState.new(6, 6)
	var sb := b.add_piece(BISHOP, E, Vector2i(2, 2), STONE)  # общая 4
	var kn := b.add_piece(KNIGHT, P, Vector2i(1, 4))        # 3 — не может
	var rk := b.add_piece(ROOK, P, Vector2i(2, 5))          # 5 — может
	var bs := b.add_piece(BISHOP, P, Vector2i(4, 4), STONE) # 4 — может (не меньше)
	check("каменного слона (4) не съест конь (3)", not targets(b, kn).has(Vector2i(2, 2)))
	check("каменного слона съест ладья (5)", targets(b, rk).has(Vector2i(2, 2)))
	check("каменного слона съест каменный слон (4)", targets(b, bs).has(Vector2i(2, 2)))
	var b2 := BoardState.new(6, 6)
	b2.add_piece(PAWN, E, Vector2i(2, 2), STONE)  # 2
	var pw := b2.add_piece(PAWN, P, Vector2i(1, 3))
	check("каменную пешку (2) не съест пешка (1)", not targets(b2, pw).has(Vector2i(2, 2)))


func test_knight_step() -> void:
	var b := BoardState.new(8, 8)
	var r := b.add_piece(ROOK, P, Vector2i(4, 4), KNIGHT_STEP)
	var ts := targets(b, r)
	check("конский шаг: ладья ходит и как ладья, и как конь", ts.size() == 14 + 8 and ts.has(Vector2i(5, 2)) and ts.has(Vector2i(4, 0)))


func test_heir() -> void:
	var b := BoardState.new(6, 6)
	var r := b.add_piece(ROOK, P, Vector2i(0, 5))
	b.add_piece(KING, E, Vector2i(0, 0), null, CROWNED)
	var h := b.add_piece(QUEEN, E, Vector2i(5, 1), null, HEIR)
	b.add_piece(KING, P, Vector2i(5, 5), null, CROWNED)
	play(b, r, Vector2i(0, 0))
	check("наследник: после гибели коронованного партия продолжается", b.winner == BoardState.NONE)
	check("наследник: корона перешла к наследнику", h.is_crowned())
	var r2 := b.get_piece(r.id)
	play(b, r2, Vector2i(0, 1))
	play(b, r2, Vector2i(5, 1))
	check("наследник: взятие нового коронованного — победа", b.winner == P)


func test_provocateur() -> void:
	var b := BoardState.new(6, 6)
	var r := b.add_piece(ROOK, E, Vector2i(0, 0))
	b.add_piece(QUEEN, P, Vector2i(0, 4))                 # ферзь под боем ладьи
	b.add_piece(PAWN, P, Vector2i(3, 0), null, PROVOCATEUR) # провокатор под боем ладьи
	b.add_piece(KING, E, Vector2i(5, 0), null, CROWNED)
	b.side_to_move = E
	var all := MoveGen.get_all_moves(b, E)
	var ok := all.size() == 1 and all[0].to == Vector2i(3, 0)
	check("провокатор: враг обязан съесть провокатора, а не ферзя", ok, str(all))
	var b2 := BoardState.new(6, 6)
	b2.add_piece(ROOK, E, Vector2i(0, 0))
	b2.add_piece(PAWN, P, Vector2i(0, 4), null, PROVOCATEUR)
	b2.add_piece(KNIGHT, E, Vector2i(1, 2))  # тоже достаёт провокатора
	b2.add_piece(QUEEN, P, Vector2i(5, 0))   # ферзя ладья тоже может съесть, но нельзя
	var all2 := MoveGen.get_all_moves(b2, E)
	var both := all2.size() == 2 and all2.all(func(m: Move) -> bool: return m.to == Vector2i(0, 4))
	check("провокатор: если его могут съесть несколько фигур — любой из них", both, str(all2))
	var b3 := BoardState.new(6, 6)
	b3.add_piece(KNIGHT, E, Vector2i(0, 0))
	b3.add_piece(PAWN, P, Vector2i(5, 5), null, PROVOCATEUR)
	check("провокатор вне досягаемости ничего не ограничивает", MoveGen.get_all_moves(b3, E).size() == 2)
	# Второй ход кристальной: провокатор тоже обязателен, пропуск запрещён.
	var b4 := BoardState.new(6, 6)
	var cr := b4.add_piece(ROOK, P, Vector2i(0, 5), CRYSTAL)
	b4.add_piece(PAWN, E, Vector2i(3, 2), null, PROVOCATEUR)
	b4.add_piece(KNIGHT, E, Vector2i(5, 0))
	b4.add_piece(KING, E, Vector2i(5, 5), null, CROWNED)
	Rules.apply_move(b4, find_move(b4, cr, Vector2i(0, 2)))  # теперь провокатор под боем
	var all4 := MoveGen.get_all_moves(b4, P)
	var only_prov := all4.size() == 1 and all4[0].to == Vector2i(3, 2) and not all4[0].is_pass
	check("провокатор: второй ход кристальной обязан его съесть, без пропуска", only_prov, str(all4))
	var b5 := BoardState.new(6, 6)
	var cr5 := b5.add_piece(ROOK, P, Vector2i(0, 5), CRYSTAL)
	b5.add_piece(KING, E, Vector2i(5, 0), null, CROWNED)
	Rules.apply_move(b5, find_move(b5, cr5, Vector2i(0, 2)))
	check("без провокатора второй ход кристальной можно пропустить", MoveGen.get_all_moves(b5, P).any(func(m: Move) -> bool: return m.is_pass))


func test_loadout_rules() -> void:
	check("кристальную нельзя на коронованного", Loadout.spell_error(KING, CRYSTAL, CROWNED) != "")
	check("кристальную можно на обычного коня", Loadout.spell_error(KNIGHT, CRYSTAL, null) == "")
	check("кристальную можно на флюгер (4)", Loadout.spell_error(load("res://data/pieces/vane.tres"), CRYSTAL, null) == "")
	check("кристальную нельзя на ладью (5) и ферзя (9)", Loadout.spell_error(ROOK, CRYSTAL, null) != "" and Loadout.spell_error(QUEEN, CRYSTAL, null) != "")
	check("кристальную нельзя на коня-наследника (3+3 > 4)", Loadout.spell_error(KNIGHT, CRYSTAL, HEIR) != "")
	check("каменную нельзя на ладью (5 > 3)", Loadout.spell_error(ROOK, STONE, null) != "")
	check("каменную можно на слона (3)", Loadout.spell_error(BISHOP, STONE, null) == "")
	check("каменную нельзя на слона-провокатора (3+3 > 3)", Loadout.spell_error(BISHOP, STONE, PROVOCATEUR) != "")
	check("каменную нельзя на коронованного короля", Loadout.spell_error(KING, STONE, CROWNED) != "")
	check("каменную нельзя на наследника", Loadout.spell_error(KING, STONE, HEIR) != "")
	check("каменную можно на обычного короля", Loadout.spell_error(KING, STONE, null) == "")
	check("статусы: коронованный + наследник + провокатор — можно", Loadout.army_status_error([CROWNED, HEIR, PROVOCATEUR, null]) == "")
	check("статусы: один статус дважды — нельзя", Loadout.army_status_error([CROWNED, HEIR, HEIR]) != "")
	check("статусы: без коронованного — нельзя", Loadout.army_status_error([HEIR]) != "")


func test_ai_crystal_combo() -> void:
	# Кристальная ладья врага за два хода добирается до коронованного.
	var b := BoardState.new(6, 6)
	b.add_piece(ROOK, E, Vector2i(0, 0), CRYSTAL)
	b.add_piece(KING, E, Vector2i(3, 0), null, CROWNED)
	b.add_piece(KING, P, Vector2i(5, 5), null, CROWNED)
	b.side_to_move = E
	var s := ai_move(b, E, 90, true)
	var after := b.clone()
	Rules.apply_move(after, s.result)
	var wins := false
	for m in MoveGen.get_all_moves(after, E):
		if m.is_capture() and after.get_piece(m.captured_id).is_crowned():
			wins = true
	check("ИИ видит комбинацию кристальной фигуры из двух ходов", after.side_to_move == E and wins, "ход %s" % s.result)


func test_ai_respects_provocateur_and_stone() -> void:
	var b := BoardState.new(6, 6)
	b.add_piece(KNIGHT, E, Vector2i(2, 2))
	b.add_piece(QUEEN, P, Vector2i(3, 4), STONE)  # ферзь с каменной (стоимость 10 > 3 — для теста модели)
	b.add_piece(PAWN, P, Vector2i(0, 3), null, PROVOCATEUR)
	b.add_piece(KING, E, Vector2i(5, 0), null, CROWNED)
	b.add_piece(KING, P, Vector2i(5, 5), null, CROWNED)
	b.side_to_move = E
	var s := ai_move(b, E, 90, true)
	check("ИИ соблюдает провокатора (и каменную)", s.result.to == Vector2i(0, 3), "ход %s" % s.result)


# --- Забег и войско ----------------------------------------------------------

func test_run_starting_army() -> void:
	RunState.start_new_run()
	var ids := []
	for ap in RunState.army:
		ids.append(String(ap.data.id))
	ids.sort()
	check("старт: король, слон, конь, 3 пешки", ids == ["bishop", "king", "knight", "pawn", "pawn", "pawn"], str(ids))
	check("старт: король коронованный, войско готово к бою", RunState.status_holder(CROWNED).data == KING and RunState.army_error() == "", RunState.army_error())
	check("лимит войска анте 1 = 12", RunState.army_limit() == 12)


func test_run_move_and_swap() -> void:
	RunState.start_new_run()
	var king := RunState.status_holder(CROWNED)
	var knight := RunState.piece_at_slot(Vector2i(2, 0))
	RunState.move_piece(king, Vector2i(2, 0))
	check("перестановка на занятую клетку меняет фигуры местами", king.slot == Vector2i(2, 0) and knight.slot == Vector2i(3, 0))
	RunState.move_piece(king, ArmyPiece.RESERVE)
	check("коронованный в буфере — в бой нельзя", RunState.army_error() != "")
	RunState.move_piece(king, Vector2i(0, 0))
	check("поставили на доску — снова можно", RunState.army_error() == "")


func test_run_statuses_and_sell() -> void:
	RunState.start_new_run()
	check("на старте карточек нет", RunState.status_cards.is_empty())
	var bishop := RunState.piece_at_slot(Vector2i(4, 0))
	var knight := RunState.piece_at_slot(Vector2i(2, 0))
	var king := RunState.status_holder(CROWNED)
	check("без карточки статус не дать", RunState.use_status_card(bishop, HEIR) != "" and bishop.status == null)
	RunState.status_cards.append(HEIR)
	RunState.status_cards.append(HEIR)
	check("наследник на слона, карточка израсходована", RunState.use_status_card(bishop, HEIR) == "" and bishop.status == HEIR and RunState.status_cards.size() == 1)
	check("продажа учитывает статус (слон+наследник = 3)", bishop.sell_price() == 3)
	check("вторая карточка переносит статус: у прежней фигуры пропадает", RunState.use_status_card(knight, HEIR) == "" and knight.status == HEIR and bishop.status == null and RunState.status_cards.is_empty())
	RunState.status_cards.append(HEIR)
	check("корону нельзя заменить другим статусом", RunState.use_status_card(king, HEIR) != "" and king.status == CROWNED and RunState.status_cards.size() == 1)
	bishop.status = PROVOCATEUR
	check("статусы не заменяют друг друга (провокатор → наследник нельзя)", RunState.use_status_card(bishop, HEIR) != "" and bishop.status == PROVOCATEUR and RunState.status_cards.size() == 1)
	bishop.status = null
	bishop.spell = KNIGHT_STEP
	check("статус и заклинание на одной фигуре — можно", RunState.use_status_card(bishop, HEIR) == "" and bishop.status == HEIR and bishop.spell == KNIGHT_STEP)
	bishop.status = null
	bishop.spell = null
	RunState.status_cards.clear()
	check("коронованного нельзя продать", RunState.sell(king) != "" and RunState.army.has(king))
	RunState.status_cards.append(CROWNED)
	check("карточка короны переносит корону", RunState.use_status_card(bishop, CROWNED) == "" and bishop.status == CROWNED and king.status == null)
	RunState.status_cards.append(CROWNED)
	knight.status = null
	knight.spell = CRYSTAL
	check("корону нельзя на кристальную", RunState.use_status_card(knight, CROWNED) != "" and RunState.status_cards.size() == 1)
	var money := RunState.money
	var price := knight.sell_price()  # (3 + 6) / 2 = 4
	RunState.sell(knight)
	check("продажа: 50%% общей стоимости, вниз (конь+кристальная = 4)", price == 4 and RunState.money == money + 4 and not RunState.army.has(knight))
	var pawn := RunState.piece_at_slot(Vector2i(3, 1))
	check("пешку продать минимум за 1", pawn.sell_price() == 1)


func test_run_limit() -> void:
	RunState.start_new_run()
	for i in 6:
		RunState.add_to_army(PAWN)
	check("6 фигур добавлены на свободные клетки, ряды заполнены", RunState.army.size() == 12 and RunState.reserve().is_empty() and RunState.free_slot() == ArmyPiece.RESERVE and RunState.army_error() == "")
	var extra := RunState.add_to_army(KNIGHT)
	check("ряды заняты — новая фигура на доп. место буфера", extra != null and not extra.is_placed() and RunState.overflow_count() == 1)
	check("с фигурой в буфере в бой можно (она исчезнет)", RunState.army_error() == "")
	RunState.add_to_army(PAWN)
	RunState.add_to_army(PAWN)
	check("доп. мест в буфере 3: всего 15, больше нельзя", RunState.army.size() == 15 and not RunState.has_free_slot() and RunState.add_to_army(PAWN) == null)
	RunState.money = 20
	RunState.open_shop()
	RunState.shop.items[0] = ShopItem.make_piece(ROOK)
	check("в магазине фигуру не купить без места (деньги целы)", RunState.buy(RunState.shop.items[0]) != "" and RunState.money == 20 and not RunState.shop.items[0].sold)
	RunState.sell(RunState.reserve()[0])
	check("продали фигуру — теперь купить можно, ладья в буфере", RunState.buy(RunState.shop.items[0]) == "" and RunState.army.back().data == ROOK and not RunState.army.back().is_placed())
	# Фигуру из буфера можно поставить вместо фигуры на доске (та уходит в буфер).
	var rook: ArmyPiece = RunState.army.back()
	var pawn_on_board := RunState.piece_at_slot(Vector2i(0, 1))
	RunState.move_piece(rook, Vector2i(0, 1))
	check("ладья из буфера на доску, пешка — в буфер", rook.slot == Vector2i(0, 1) and not pawn_on_board.is_placed())
	RunState.pick_enemy()
	var discarded := RunState.reserve()
	RunState.start_run_battle()
	check("в начале боя не расставленные фигуры исчезают", RunState.army.size() == 12 and RunState.reserve().is_empty() and not RunState.army.has(discarded[0]) and RunState.army.has(rook))
	check("на доску пошли только расставленные", RunState.battle.placements.filter(func(p): return p.side == P).size() == 12)


func test_run_battle_setup() -> void:
	RunState.start_new_run()
	RunState.pick_enemy()
	RunState.start_run_battle()
	var b := RunState.battle.build_board()
	check("партия анте 1: доска 6×6, у игрока 6 фигур", b.size == Vector2i(6, 6) and b.pieces_of(P).size() == 6)
	check("материал врага на доске = материал войска (≈9 у малого блайнда анте 1)", b.material(E) == RunState.current_enemy.material() and absi(b.material(E) - 9) <= 1)
	check("король игрока стоит внизу", RunState.status_holder(CROWNED) != null and b.piece_at(Vector2i(3, 5)).is_crowned())
	check("ум врага из войска", RunState.battle.enemy_ai_level == RunState.current_enemy.ai_level)


func test_run_all_blinds_have_armies() -> void:
	var ok := true
	var bad := ""
	for ante in [1, 2, 3]:
		for blind in [0, 1, 2]:
			var list := RunState.ARMIES.candidates(ante, blind)
			if list.is_empty():
				ok = false
				bad += "%d/%d " % [ante, blind]
			for a in list:
				for e in a.entries:
					if e.cell.x >= 5 + ante or e.cell.y > 1:
						ok = false
						bad += a.display_name + " "
	check("у каждого блайнда есть войско, и оно помещается на доску", ok, bad)


func test_blind_armies_match_player() -> void:
	# Средний материал игрока к блайнду (симуляция забега): [анте][малый, большой].
	var target := [[9, 12], [25, 28], [40, 42]]
	var ok := true
	var bad := ""
	for ante in [1, 2, 3]:
		for blind in [0, 1]:
			var list := RunState.ARMIES.candidates(ante, blind)
			if list.size() != 5:
				ok = false
				bad += "%d/%d: %d вариантов " % [ante, blind, list.size()]
			for a in list:
				var t: int = target[ante - 1][blind]
				var statuses: Array = []
				for e in a.entries:
					statuses.append(e.status)
					if Loadout.spell_error(e.piece, e.spell, e.status) != "":
						ok = false
						bad += a.display_name + "(заклинание) "
				if absi(a.material() - t) > maxi(1, t / 10) or Loadout.army_status_error(statuses) != "":
					ok = false
					bad += "%s(%d) " % [a.display_name, a.material()]
	check("по 5 войск на малый и большой блайнд, материал ≈ средний у игрока, правила соблюдены", ok, bad)
	var prov_armies := 0
	for ante in [1, 2, 3]:
		for blind in [0, 1]:
			for a in RunState.ARMIES.candidates(ante, blind):
				if a.entries.any(func(e): return e.status != null and e.status.id == &"provocateur"):
					prov_armies += 1
	check("провокатор есть примерно у половины войск блайндов (≥ 14 из 30)", prov_armies >= 14, str(prov_armies))
	var with_extras := 0
	for a in RunState.ARMIES.armies:
		if a.entries.any(func(e): return e.spell != null or (e.status != null and e.status != CROWNED)):
			with_extras += 1
	check("у войск врагов бывают заклинания и статусы", with_extras >= 20, str(with_extras))


func test_run_crystal_lost() -> void:
	RunState.start_new_run()
	var knight := RunState.piece_at_slot(Vector2i(2, 0))
	knight.spell = CRYSTAL
	var bishop := RunState.piece_at_slot(Vector2i(4, 0))
	RunState.pick_enemy()
	RunState.start_run_battle()
	var setup := RunState.battle
	var b := setup.build_board()
	# Убираем с доски кристального коня и слона (как будто их съели).
	for id in setup.piece_refs.keys():
		if setup.piece_refs[id] == knight or setup.piece_refs[id] == bishop:
			b.remove_piece(b.get_piece(id))
	var lost := setup.lost_refs(b)
	check("погибшая кристальная — в списке потерь, обычная — нет", lost == [knight])
	RunState.finish_battle({won = true, lost = lost})
	check("после партии кристальная исчезла из войска, слон вернулся", not RunState.army.has(knight) and RunState.army.has(bishop))


func test_economy_reward() -> void:
	var r := Economy.reward(true, 100.0, 180.0, 15, 6)  # 55% времени, +9 материала
	check("награда: 3 + 2 (≥50%% времени) + 3 (+9 материала)", r.total == 8 and r.lines.size() == 3, str(r))
	r = Economy.reward(true, 50.0, 180.0, 10, 8)  # 28%, +2
	check("награда: 3 + 1 (≥25%%), за +2 материала бонуса нет", r.total == 4, str(r))
	r = Economy.reward(true, 10.0, 180.0, 40, 0)
	check("бонус за материал максимум +3", r.total == 6, str(r))
	r = Economy.reward(true, 10.0, 180.0, 0, 5)
	check("отставание в материале — бонуса нет, награда 3", r.total == 3, str(r))
	check("поражение — 0", Economy.reward(false, 170.0, 180.0, 20, 0).total == 0)
	RunState.start_new_run()
	RunState.finish_battle({won = true, time_left = 120.0, time_limit = 180.0, player_material = 9, enemy_material = 3, lost = []})
	check("после победы деньги начислены и открыт магазин", RunState.money == 7 and RunState.shop != null and RunState.shop.items.size() == 3, str(RunState.money))


func test_shop_generation() -> void:
	RunState.start_new_run()
	RunState.rng.seed = 12345
	RunState.open_shop()
	var counts := {}
	for i in 600:
		var it := RunState.shop.random_item()
		counts[it.kind] = counts.get(it.kind, 0) + 1
		if it.kind == ShopItem.Kind.PIECE_SPELL:
			if Loadout.spell_error(it.piece, it.spell, null) != "":
				check("фигура с заклинанием всегда допустима", false, it.title())
				return
	check("в магазине бывают все 4 вида товаров", counts.size() == 4, str(counts))
	check("фигур больше, чем заклинаний, а заклинаний больше, чем карточек", counts[ShopItem.Kind.PIECE] > counts[ShopItem.Kind.SPELL] and counts[ShopItem.Kind.SPELL] > counts[ShopItem.Kind.STATUS], str(counts))
	var with_spell: float = float(counts[ShopItem.Kind.PIECE_SPELL]) / (counts[ShopItem.Kind.PIECE] + counts[ShopItem.Kind.PIECE_SPELL])
	check("заклинание примерно у каждой 4–5-й фигуры магазина (15–28%)", with_spell > 0.15 and with_spell < 0.28, str(with_spell))
	var st := {}
	for i in 3000:
		var s: StatusData = RunState.shop.pick_status()
		st[s.id] = st.get(s.id, 0) + 1
	check("статусы в магазине: провокатор чаще всех, наследник реже всех", st[&"provocateur"] > st[&"crowned"] and st[&"crowned"] > st[&"heir"], str(st))
	check("цена товара = общая стоимость", ShopItem.make_piece(KNIGHT, CRYSTAL).price() == 9 and ShopItem.make_spell(CRYSTAL).price() == 6 and ShopItem.make_status(HEIR).price() == 3 and ShopItem.make_spell(STONE).price() == 1 and ShopItem.make_spell(KNIGHT_STEP).price() == 6)


func test_shop_buy_and_reroll() -> void:
	RunState.start_new_run()
	RunState.money = 20
	RunState.open_shop()
	var shop := RunState.shop
	shop.items[0] = ShopItem.make_piece(ROOK, KNIGHT_STEP)
	shop.items[1] = ShopItem.make_spell(STONE)
	shop.items[2] = ShopItem.make_status(PROVOCATEUR)
	var before := RunState.army.size()
	check("покупка фигуры с заклинанием за 11 (ладья 5 + конский шаг 6)", RunState.buy(shop.items[0]) == "" and RunState.money == 9 and RunState.army.size() == before + 1 and RunState.army.back().spell == KNIGHT_STEP)
	check("новая фигура встала на свободную клетку", RunState.army.back().is_placed())
	check("купленное второй раз не купить", RunState.buy(shop.items[0]) != "" and RunState.money == 9)
	check("заклинание — в руку", RunState.buy(shop.items[1]) == "" and RunState.spell_cards == [STONE])
	check("статус — в руку", RunState.buy(shop.items[2]) == "" and RunState.status_cards == [PROVOCATEUR] and RunState.money == 5)
	RunState.money = 2
	shop.items[0] = ShopItem.make_piece(QUEEN)
	check("без денег не купить", RunState.buy(shop.items[0]) != "" and RunState.money == 2)
	RunState.money = 20
	check("переброс: 3, затем 5, затем 7", RunState.reroll_shop() == "" and RunState.money == 17 and shop.reroll_price() == 5
		and RunState.reroll_shop() == "" and RunState.money == 12 and shop.reroll_price() == 7)
	RunState.open_shop()
	check("в новом магазине переброс снова 3", RunState.shop.reroll_price() == 3)
	RunState.money = 1
	check("на переброс не хватает", RunState.reroll_shop() != "" and RunState.money == 1)


func test_spell_cards() -> void:
	RunState.start_new_run()
	var bishop := RunState.piece_at_slot(Vector2i(4, 0))
	var king := RunState.status_holder(CROWNED)
	RunState.spell_cards.append(CRYSTAL)
	check("кристальную нельзя на коронованного (карточка остаётся)", RunState.use_spell_card(king, CRYSTAL) != "" and RunState.spell_cards.size() == 1)
	check("кристальная на слона, карточка израсходована", RunState.use_spell_card(bishop, CRYSTAL) == "" and bishop.spell == CRYSTAL and RunState.spell_cards.is_empty())
	RunState.spell_cards.append(KNIGHT_STEP)
	check("заклинания не заменяют друг друга (карточка остаётся)", RunState.use_spell_card(bishop, KNIGHT_STEP) != "" and bishop.spell == CRYSTAL and RunState.spell_cards == [KNIGHT_STEP])
	var knight := RunState.piece_at_slot(Vector2i(2, 0))
	check("use_card с карточкой заклинания", RunState.use_card(knight, {type = "card", spell = KNIGHT_STEP, status = null}) != "" and knight.spell == KNIGHT_STEP and RunState.spell_cards.is_empty())
	RunState.spell_cards.append(STONE)
	RunState.status_cards.append(PROVOCATEUR)
	var pawn := RunState.piece_at_slot(Vector2i(3, 1))
	RunState.use_status_card(pawn, PROVOCATEUR)
	check("каменную нельзя на пешку-провокатора (1+3 > 3)", RunState.use_spell_card(pawn, STONE) != "" and pawn.spell == null)
	pawn.status = null
	check("каменную на пешку без статуса — можно", RunState.use_spell_card(pawn, STONE) == "" and pawn.spell == STONE)
	RunState.status_cards.append(CROWNED)
	check("карточка короны в магазине стоит 3", ShopItem.make_status(CROWNED).price() == 3 and RunState.SHOP_POOL.statuses.has(CROWNED))
	check("корону нельзя на каменную пешку (её могло бы быть невозможно съесть)", RunState.use_status_card(pawn, CROWNED) != "" and pawn.status == null and king.status == CROWNED)
	RunState.status_cards.append(HEIR)
	check("наследника нельзя на каменную пешку", RunState.use_status_card(pawn, HEIR) != "" and pawn.status == null)
	pawn.spell = KNIGHT_STEP
	check("корона на фигуру с другим заклинанием (пешка с конским шагом) — можно, король теряет корону", RunState.use_status_card(pawn, CROWNED) == "" and pawn.status == CROWNED and king.status == null and RunState.army_error() == "", RunState.army_error())


func test_incubator() -> void:
	RunState.start_new_run()
	check("яйцо выдаётся в начале забега", RunState.has_egg)
	RunState.blind = RunState.Blind.BOSS
	RunState.pick_enemy()
	var before := RunState.army.size()
	RunState.finish_battle({won = true, lost = []})
	var hatched: ArmyPiece = RunState.last_result.get("hatched")
	check("после победы над боссом яйцо вылупилось в войско на клетку", hatched != null and RunState.army.size() == before + 1 and RunState.army.has(hatched) and hatched.is_placed())
	check("вылупилась фигура с допустимым заклинанием", hatched != null and hatched.spell != null and Loadout.spell_error(hatched.data, hatched.spell, null) == "")
	check("после победы сразу следующий блайнд: анте 2, новое яйцо, противник выбран, магазин открыт",
		RunState.ante == 2 and RunState.blind == RunState.Blind.SMALL and RunState.has_egg and RunState.current_enemy != null and RunState.shop != null)
	check("на экране результата — название выигранного блайнда", RunState.last_result.stage_title == "Этап 1 / 3 — Босс", str(RunState.last_result.get("stage_title")))
	before = RunState.army.size()
	RunState.finish_battle({won = true, lost = []})
	check("после малого блайнда яйцо не вылупляется", RunState.army.size() == before and RunState.has_egg and RunState.blind == RunState.Blind.BIG)
	RunState.start_run_battle()
	check("бой начался — магазин закрыт", RunState.shop == null)
	RunState.ante = 3
	RunState.blind = RunState.Blind.BIG
	RunState.finish_battle({won = true, lost = []})
	check("победа на большом блайнде анте 3 — забег ещё не пройден, дальше босс", not RunState.is_run_complete() and RunState.blind == RunState.Blind.BOSS and RunState.run_active)
	RunState.finish_battle({won = true, lost = []})
	check("победа над боссом анте 3 — забег пройден, магазина нет", RunState.is_run_complete() and not RunState.run_active and RunState.shop == null)
	# Ряды заняты, но в буфере есть место — вылупившаяся фигура в буфере.
	RunState.start_new_run()
	while RunState.free_slot() != ArmyPiece.RESERVE:
		RunState.add_to_army(PAWN)
	var in_buffer := RunState.hatch_egg()
	check("ряды заняты — вылупившаяся фигура в буфере", in_buffer != null and RunState.army.has(in_buffer) and not in_buffer.is_placed())
	# Нет места и в буфере: вылупившаяся фигура ждёт, в бой нельзя, пока не продашь фигуру.
	RunState.start_new_run()
	while RunState.has_free_slot():
		RunState.add_to_army(PAWN)
	var ap := RunState.hatch_egg()
	check("нет места — вылупившаяся фигура ждёт, в бой нельзя", RunState.waiting_piece == ap and not RunState.army.has(ap) and RunState.army_error() != "")
	RunState.sell(RunState.piece_at_slot(Vector2i(0, 1)))
	check("продали фигуру — вылупившаяся встала на освободившуюся клетку", RunState.waiting_piece == null and RunState.army.has(ap) and ap.slot == Vector2i(0, 1) and RunState.army_error() == "", RunState.army_error())


func test_bought_piece_survives_hatch_and_battle() -> void:
	RunState.start_new_run()
	RunState.blind = RunState.Blind.BOSS
	RunState.pick_enemy()
	RunState.finish_battle({won = true, lost = []})  # яйцо вылупилось, открылся магазин
	var hatched: ArmyPiece = RunState.last_result.get("hatched")
	RunState.money = 20
	RunState.shop.items[0] = ShopItem.make_piece(ROOK, CRYSTAL)
	check("покупка кристальной ладьи после вылупления", RunState.buy(RunState.shop.items[0]) == "")
	var rook: ArmyPiece = RunState.army.back()
	check("в войске и ладья, и фигура из яйца", rook.data == ROOK and rook.spell == CRYSTAL and RunState.army.has(hatched) and rook != hatched)
	RunState.start_run_battle()
	var on_board := false
	for p in RunState.battle.placements:
		if p.ref == rook:
			on_board = true
	check("кристальная ладья вышла на доску", on_board)
	var b := RunState.battle.build_board()
	RunState.finish_battle({won = true, lost = RunState.battle.lost_refs(b)})
	check("ладья не погибла — осталась в войске", RunState.army.has(rook))


func test_heir_keeps_crown_after_battle() -> void:
	RunState.start_new_run()
	var king := RunState.status_holder(CROWNED)
	var bishop := RunState.piece_at_slot(Vector2i(4, 0))
	bishop.status = HEIR
	RunState.pick_enemy()
	RunState.start_run_battle()
	var setup := RunState.battle
	var b := setup.build_board()
	var king_piece: PieceInstance = null
	for id in setup.piece_refs:
		if setup.piece_refs[id] == king:
			king_piece = b.get_piece(id)
	# Короля съедают — корона переходит к наследнику.
	var near := king_piece.pos + Vector2i(0, -1)
	if b.piece_at(near) != null:
		b.remove_piece(b.piece_at(near))  # пешка перед королём «погибла»
	var killer := b.add_piece(QUEEN, E, near)
	b.side_to_move = E
	var m := find_move(b, killer, king_piece.pos)
	Rules.apply_move(b, m)
	check("в бою наследник подхватил корону", not b.is_over() and b.has_crowned(P))
	RunState.finish_battle({won = true, lost = setup.lost_refs(b), crowned = setup.crowned_ref(b)})
	check("после партии погибший коронованный исчез из войска", not RunState.army.has(king))
	check("наследник стал коронованным в войске", bishop.status == CROWNED and RunState.status_holder(HEIR) == null and RunState.army_error() == "", RunState.army_error())


func test_vane_promotion_faces_away_from_edge() -> void:
	var b := BoardState.new(6, 6)
	var pawn := b.add_piece(PAWN, P, Vector2i(2, 1))
	b.side_to_move = P
	var m: Move = null
	for mv in MoveGen.get_moves(b, pawn):
		if mv.to == Vector2i(2, 0):
			m = mv
	m.promote_to = VANE
	Rules.apply_move(b, m)
	check("пешка → флюгер на последней горизонтали смотрит вниз (от края) и может ходить", pawn.data == VANE and pawn.facing == 2 and not MoveGen.get_moves(b, pawn).is_empty())
	var eb := BoardState.new(6, 6)
	var ep := eb.add_piece(PAWN, E, Vector2i(3, 4))
	eb.side_to_move = E
	for mv in MoveGen.get_moves(eb, ep):
		if mv.to == Vector2i(3, 5):
			mv.promote_to = VANE
			Rules.apply_move(eb, mv)
	check("у врага тоже: превращённый флюгер смотрит от края", ep.data == VANE and ep.facing == 2 and not MoveGen.get_moves(eb, ep).is_empty())


func test_blot_pawn_step_back() -> void:
	var b := BoardState.new(6, 6)
	var bp := b.add_piece(BLOT_PAWN, P, Vector2i(2, 3))
	check("блатная пешка может отступить на 1 клетку назад", targets(b, bp).has(Vector2i(2, 4)))
	b.add_piece(PAWN, E, Vector2i(2, 4))
	check("назад не бьёт", not targets(b, bp).has(Vector2i(2, 4)))
	var b2 := BoardState.new(6, 6)
	var bp2 := b2.add_piece(BLOT_PAWN, P, Vector2i(2, 5))
	check("с первой горизонтали назад некуда, вперёд на 1 и 2", same(targets(b2, bp2), [Vector2i(2, 4), Vector2i(2, 3)]), str(targets(b2, bp2)))
	var b3 := BoardState.new(6, 6)
	var bp3 := b3.add_piece(BLOT_PAWN, P, Vector2i(2, 2))
	check("назад только на 1 клетку (не на 2)", not targets(b3, bp3).has(Vector2i(2, 4)))


func test_boss_drop() -> void:
	RunState.start_new_run()
	var boss := BossData.new()
	boss.drop_pieces = [ARCHER]
	boss.drop_slots_min = 1
	boss.drop_slots_max = 1
	RunState.open_shop(boss)
	var items := RunState.shop.items
	check("дроп босса: слот 1 — его фигура", items[0].is_drop and items[0].piece == ARCHER and not items[1].is_drop)
	RunState.money = 10
	RunState.reroll_shop()
	check("переброс меняет и некупленный дроп", not RunState.shop.items.any(func(it): return it.is_drop))
	boss.drop_pieces = []
	RunState.open_shop(boss)
	check("босс без дропа — обычный магазин", not RunState.shop.items.any(func(it): return it.is_drop))


func test_real_boss_drops() -> void:
	RunState.start_new_run()
	RunState.open_shop(ARDAN_BOSS)
	var items := RunState.shop.items
	check("после Ардана в слоте 1 — фигура «Ардан», остальные обычные", items[0].is_drop and items[0].piece == ARDAN and not items[1].is_drop and not items[2].is_drop)
	var useless := false
	for i in 300:
		var it := ShopState.random_piece_with_spell([KNIGHT], RunState.SHOP_POOL.spells, RunState.rng)
		useless = useless or it.spell == KNIGHT_STEP
	check("коню не выпадает бесполезный конский шаг", not useless)
	check("конский шаг бесполезен коню, но не ладье", Loadout.spell_useless(KNIGHT, KNIGHT_STEP) and not Loadout.spell_useless(ROOK, KNIGHT_STEP))
	var counts := {}
	for i in 200:
		RunState.open_shop(GRU_BOSS)
		var n := RunState.shop.items.filter(func(it): return it.is_drop and it.piece == MINION).size()
		counts[n] = true
	check("после Грю миньонов в магазине от 1 до 3 (бывает каждое число)", counts.keys().size() == 3 and counts.has(1) and counts.has(2) and counts.has(3), str(counts.keys()))
	RunState.open_shop(DND_BOSS)
	check("после Дндшника (финал) дропа нет", not RunState.shop.items.any(func(it): return it.is_drop))
	var pool_pieces := RunState.PIECES.pieces
	check("миньон, Грю, Дндшник и Ардан не продаются как обычные фигуры", not pool_pieces.has(MINION) and not pool_pieces.has(GRU) and not pool_pieces.has(DND) and not pool_pieces.has(ARDAN))


func test_boss_armies() -> void:
	for boss in [DND_BOSS, GRU_BOSS, ARDAN_BOSS, GARIK_BOSS, CREEPER_BOSS, XARDAS_BOSS]:
		var n: int = 5 + boss.ante
		var crowned := 0
		var fits := true
		for e in boss.entries:
			if e.status == CROWNED:
				crowned += 1
			if e.cell.x >= n or e.cell.y >= RunState.ARMY_ROWS:
				fits = false
		check("%s: войско влезает в 2 ряда %d×%d, коронованный один" % [boss.display_name, n, n], fits and crowned == 1)
		var cands := RunState.ARMIES.candidates(boss.ante, ArmyData.Blind.BOSS)
		check("%s — один из двух боссов своего анте в библиотеке" % boss.display_name, cands.size() == 2 and cands.has(boss))
	# Дндшник в забеге (анте 3): кони получают случайные заклинания.
	RunState.start_new_run()
	RunState.ante = 3
	RunState.current_enemy = DND_BOSS
	RunState.start_run_battle()
	var knights := RunState.battle.placements.filter(func(p): return p.side == E and p.data == KNIGHT)
	check("у Дндшника 4 коня, все с заклинаниями", knights.size() == 4 and knights.all(func(p): return p.spell != null))
	check("у Дндшника 8 пешек", RunState.battle.placements.filter(func(p): return p.side == E and p.data == PAWN).size() == 8)
	RunState.start_new_run()
	RunState.current_enemy = ARDAN_BOSS
	RunState.start_run_battle()
	check("Ардан: правило идеального хода переходит в партию", RunState.battle.perfect_every == 2 and RunState.battle.perfect_level == 100)


func test_ardan_army_matches_player() -> void:
	RunState.start_new_run()  # стартовое войско: материал 9
	RunState.current_enemy = ARDAN_BOSS
	RunState.start_run_battle()
	var b := RunState.battle.build_board()
	check("Ардан против стартового войска: материал равный (9 : 9)", b.material(P) == 9 and b.material(E) == 9, "%d : %d" % [b.material(P), b.material(E)])
	check("у Ардана всегда есть коронованный король", b.has_crowned(E))
	check("материал 0 — только король", ARDAN_BOSS.entries_for(0).size() == 1)
	var full := ARDAN_BOSS.entries_for(100)
	var total := 0
	for e in full:
		if e.status == null:
			total += e.piece.cost
	check("при большом материале — полная расстановка 6×6 (31)", full.size() == ARDAN_BOSS.entries.size() and total == 31, str(total))
	var some := ARDAN_BOSS.entries_for(20)
	var sum := 0
	for e in some:
		if e.status == null:
			sum += e.piece.cost
	check("материал Ардана не больше материала игрока", sum <= 20 and sum >= 18, str(sum))


func test_ardan_piece_cycles() -> void:
	var b := BoardState.new(6, 6)
	var a := b.add_piece(ARDAN, P, Vector2i(2, 5))
	check("фигура «Ардан» начинает пешкой (вперёд на 1 или 2)", a.form == PAWN and same(targets(b, a), [Vector2i(2, 4), Vector2i(2, 3)]), str(targets(b, a)))
	play(b, a, Vector2i(2, 3))
	check("после хода — ферзь", a.form == QUEEN and targets(b, a).has(Vector2i(5, 0)) and targets(b, a).has(Vector2i(0, 3)))
	play(b, a, Vector2i(0, 3))
	check("потом снова пешка (шаг на 1)", a.form == PAWN and same(targets(b, a), [Vector2i(0, 2)]), str(targets(b, a)))
	var ap := ArmyPiece.new(ARDAN)
	check("в магазине и войске показывается пешкой", ap.to_instance().form == PAWN)
	check("Ардан стоит 6", ARDAN.cost == 6)


func test_crystal_minion_second_group_step() -> void:
	var b := BoardState.new(7, 7)
	var cm := b.add_piece(MINION, P, Vector2i(1, 5), CRYSTAL)
	var m2 := b.add_piece(MINION, P, Vector2i(3, 5))
	b.side_to_move = P
	Rules.apply_move(b, find_move(b, m2, Vector2i(3, 4)))
	check("после группового шага кристальный миньон даёт второй ход", b.side_to_move == P and b.pending_id == cm.id)
	var second := MoveGen.get_all_moves(b, P)
	var g := second.filter(func(m: Move) -> bool: return m.is_group)
	check("второй ход — ещё один групповой шаг или пропуск", g.size() == 1 and second.any(func(m: Move) -> bool: return m.is_pass))
	Rules.apply_move(b, g[0])
	check("все миньоны шагнули дважды, ход перешёл", cm.pos == Vector2i(1, 3) and m2.pos == Vector2i(3, 3) and b.side_to_move == E and b.pending_id == -1)
	# Взятие кристальным миньоном → второй ход тоже может быть групповым шагом.
	var b2 := BoardState.new(7, 7)
	var c2 := b2.add_piece(MINION, P, Vector2i(1, 5), CRYSTAL)
	b2.add_piece(PAWN, E, Vector2i(2, 4))
	b2.add_piece(MINION, P, Vector2i(5, 5))
	b2.side_to_move = P
	Rules.apply_move(b2, find_move(b2, c2, Vector2i(2, 4)))
	check("после взятия кристальным миньоном можно сделать групповой шаг", b2.pending_id == c2.id and MoveGen.get_all_moves(b2, P).any(func(m: Move) -> bool: return m.is_group))


func test_gru_moves_diamond() -> void:
	var b := BoardState.new(7, 7)
	var g := b.add_piece(GRU, E, Vector2i(3, 3))
	var diamond: Array = []
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			if (dx != 0 or dy != 0) and absi(dx) + absi(dy) <= 2:
				diamond.append(Vector2i(3 + dx, 3 + dy))
	check("Грю ходит ромбом: король + на 2 по прямой (12 клеток)", same(targets(b, g), diamond), str(targets(b, g).size()))
	b.add_piece(MINION, E, Vector2i(3, 4))
	check("Грю прыгает на 2 по прямой через фигуру", targets(b, g).has(Vector2i(3, 5)) and not targets(b, g).has(Vector2i(3, 4)))
	check("миньон игрока зелёный, у Грю — жёлтый", MINION.texture_white.resource_path.ends_with("minion_white.png") and MINION.texture_black.resource_path.ends_with("minion_black.png"))


func test_battle_effects() -> void:
	var board_script := preload("res://scenes/board.gd")
	var b := BoardState.new(6, 6)
	var king := b.add_piece(KING, P, Vector2i(0, 5), null, CROWNED)
	var pawn := b.add_piece(PAWN, P, Vector2i(5, 5))
	var queen := b.add_piece(QUEEN, P, Vector2i(5, 4))
	var rook := b.add_piece(ROOK, E, Vector2i(3, 0))
	var g_king := b.add_piece(G_KING, E, Vector2i(4, 0), null, CROWNED)
	var human := func(side: int) -> bool: return side == P
	var weak: float = board_script.capture_shake(rook, [pawn])
	var strong: float = board_script.capture_shake(rook, [queen])
	check("тряска: за ферзя сильнее, чем за пешку", strong > weak, "%s / %s" % [weak, strong])
	check("тряска: большая фигура и босс трясут сильнее", board_script.capture_shake(g_king, [pawn]) > weak)
	check("тряска: съеден коронованный — сильнее всего", board_script.capture_shake(rook, [king]) > board_script.capture_shake(g_king, [queen]))
	check("коронованный не под ударом — подсветки нет", board_script.threatened_crowned(b, human).is_empty())
	b.move_piece(rook, Vector2i(0, 0))
	check("ладья бьёт короля — клетка короля подсвечена", board_script.threatened_crowned(b, human) == [Vector2i(0, 5)])
	check("коронованный ИИ не подсвечивается", board_script.threatened_crowned(b, func(_s: int) -> bool: return false).is_empty())
	var holder := Control.new()
	add_child(holder)
	var fx := ShatterFx.burst(holder, PAWN.texture_white, Rect2(0, 0, 100, 100))
	check("фигура разлетается на 32 осколка", fx._shards.size() == 32, str(fx._shards.size()))
	var boss_fx := ShatterFx.burst(holder, PAWN.texture_white, Rect2(0, 0, 100, 100), 2.6, 5)
	check("добивание босса: 50 осколков и веер искр", boss_fx._shards.size() == 50 and boss_fx._sparks.size() == 60)
	holder.queue_free()


func test_minion_group_step() -> void:
	var b := BoardState.new(7, 7)
	var front := b.add_piece(MINION, E, Vector2i(2, 1))
	var back := b.add_piece(MINION, E, Vector2i(2, 0))
	var blocked := b.add_piece(MINION, E, Vector2i(4, 1))
	b.add_piece(PAWN, P, Vector2i(4, 2))
	var lone := b.add_piece(MINION, E, Vector2i(6, 0))
	b.side_to_move = E
	var group := MoveGen.get_all_moves(b, E).filter(func(m: Move) -> bool: return m.is_group)
	check("групповой шаг — один ход на всю сторону", group.size() == 1)
	check("миньон не ходит вперёд поодиночке: шаг вперёд — только групповой", same(targets(b, lone), [Vector2i(6, 1)]) \
			and find_move(b, lone, Vector2i(6, 1)).is_group)
	check("миньон с занятой клеткой впереди шага не получает", targets(b, blocked).is_empty(), str(targets(b, blocked)))
	Rules.apply_move(b, group[0])
	check("колонна шагнула целиком (передний и задний)", front.pos == Vector2i(2, 2) and back.pos == Vector2i(2, 1))
	check("миньон с занятой клеткой стоит, остальные шагнули", blocked.pos == Vector2i(4, 1) and lone.pos == Vector2i(6, 1))
	check("после группового шага ход переходит", b.side_to_move == P)
	var cap := b.add_piece(PAWN, P, Vector2i(5, 2))
	b.side_to_move = E
	var m := find_move(b, blocked, Vector2i(5, 2))
	check("миньон бьёт по диагонали", m != null and m.is_capture() and not m.is_group)


func test_minion_promotes_and_player_group() -> void:
	var b := BoardState.new(6, 6)
	var m1 := b.add_piece(MINION, P, Vector2i(1, 1))
	var m2 := b.add_piece(MINION, P, Vector2i(3, 4))
	b.side_to_move = P
	var g := find_move(b, m2, Vector2i(3, 3))
	check("у игрока миньоны тоже шагают группой", g != null and g.is_group)
	Rules.apply_move(b, g)
	check("миньон на последней горизонтали превращается в ферзя", m1.pos == Vector2i(1, 0) and m1.data == QUEEN and m2.pos == Vector2i(3, 3))
	check("превращённый больше не шагает группой", MoveGen.group_steps(b, P).size() == 1)


func test_ai_uses_group_step() -> void:
	# У врага только миньоны и коронованный Грю в углу: ИИ должен увидеть групповой шаг как свой ход.
	var b := BoardState.new(7, 7)
	b.add_piece(GRU, E, Vector2i(0, 0), null, CROWNED)
	b.add_piece(MINION, E, Vector2i(1, 0))
	b.add_piece(MINION, E, Vector2i(0, 1))
	b.add_piece(MINION, E, Vector2i(1, 1))
	b.add_piece(KING, P, Vector2i(6, 6), null, CROWNED)
	b.side_to_move = E
	var s := AISearch.new(b, E, AIParams.from_level(80), 7)
	s.begin()
	s.run_to_end()
	check("ИИ видит групповой шаг как свой ход", s.result != null and s.result.is_group, str(s.result))
	# Позиция с выбором: миньон может съесть ладью или вся группа шагнуть — ИИ ест.
	b.add_piece(ROOK, P, Vector2i(2, 2))
	var s2 := AISearch.new(b, E, AIParams.from_level(80), 7)
	s2.begin()
	s2.run_to_end()
	check("ИИ выбирает между взятием миньоном и групповым шагом", s2.result != null and s2.result.is_capture(), str(s2.result))


func test_dnd_rolls_form() -> void:
	var b := BoardState.new(6, 6)
	var d := b.add_piece(DND, E, Vector2i(2, 0), null, CROWNED)
	check("до броска Дндшник ходит как король", same(targets(b, d), [Vector2i(1, 0), Vector2i(3, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)]), str(targets(b, d)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	for i in 300:
		Rules.roll_forms(b, E, rng)
		seen[d.form] = true
	check("на кубике выпадают все 9 обычных фигур", seen.size() == 9 and DND.random_forms.all(func(f): return seen.has(f)))
	d.form = KNIGHT
	check("выпал конь — ходит конём", same(targets(b, d), [Vector2i(0, 1), Vector2i(4, 1), Vector2i(1, 2), Vector2i(3, 2)]), str(targets(b, d)))
	d.form = ROOK
	b.side_to_move = E
	var m := find_move(b, d, Vector2i(2, 5))
	Rules.apply_move(b, m)
	check("ход по выпавшей фигуре работает, Дндшник остаётся Дндшником", d.pos == Vector2i(2, 5) and d.data == DND and d.is_crowned())
	check("кубик бросают только фигуры стороны, чей ход", Rules.roll_forms(b, P, rng).is_empty())
	var c := b.clone()
	check("выпавшая фигура копируется для ИИ", c.get_piece(d.id).form == ROOK)


func test_ardan_perfect_schedule() -> void:
	var s := BattleSetup.new()
	s.enemy_ai_level = 20
	s.perfect_every = 3
	s.perfect_level = 100
	var levels := []
	var left := []
	for k in range(1, 7):
		levels.append(s.enemy_level_for_move(k))
		left.append(s.moves_until_perfect(k))
	check("Ардан: каждый 3-й ход с умом 100", levels == [20, 20, 100, 20, 20, 100], str(levels))
	check("счётчик «Идеальный ход через»: 2, 1, сейчас", left == [2, 1, 0, 2, 1, 0], str(left))
	var plain := BattleSetup.new()
	plain.enemy_ai_level = 50
	check("без правила ум не меняется", plain.enemy_level_for_move(3) == 50)


func test_run_progression() -> void:
	RunState.start_new_run()
	var seen := []
	for i in 9:
		seen.append("%d:%d:%d" % [RunState.ante, RunState.blind, RunState.board_size()])
		RunState.report_battle_result(true)
		if RunState.is_run_complete():
			break
		RunState.advance_blind()
	check("9 партий: анте 1–3 × малый/большой/босс, доски 6/7/8, затем победа", seen.size() == 9 and seen[0] == "1:0:6" and seen[3] == "2:0:7" and seen[8] == "3:2:8" and RunState.is_run_complete(), str(seen))
	RunState.start_new_run()
	RunState.report_battle_result(false)
	check("проигрыш — конец забега", not RunState.run_active)


func test_turn_switches() -> void:
	var b := BoardState.new(6, 6)
	var r := b.add_piece(ROOK, P, Vector2i(0, 5))
	Rules.apply_move(b, find_move(b, r, Vector2i(0, 4)))
	check("после хода ход переходит к врагу", b.side_to_move == E and b.turn == 1)

# --- Дополнительные боссы -----------------------------------------------------

func test_varied_blind_crown() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var not_king := 0
	var off_center := 0
	var total := 0
	var bad := ""
	for ante in [1, 2, 3]:
		for blind in [0, 1]:
			for src in RunState.ARMIES.candidates(ante, blind):
				for i in 20:
					var a := RunState.varied_army(src, random)
					total += 1
					var crowns := a.entries.filter(func(e): return e.status != null and e.status.id == &"crowned")
					var cells := {}
					var statuses: Array = []
					for e in a.entries:
						cells[e.cell] = true
						statuses.append(e.status)
						if Loadout.spell_error(e.piece, e.spell, e.status) != "":
							bad += "%s: заклинание+статус " % a.display_name
					if crowns.size() != 1 or cells.size() != a.entries.size() or Loadout.army_status_error(statuses) != "":
						bad += "%s: войско сломано " % a.display_name
						continue
					if absi(a.material() - src.material()) > 2:
						bad += "%s: материал %d→%d " % [a.display_name, src.material(), a.material()]
					var c: ArmyEntry = crowns[0]
					if c.piece.id != &"king":
						not_king += 1
					if absi(c.cell.x * 2 - (5 + ante - 1)) > 1:
						off_center += 1
	check("разные короны у блайндов: войско остаётся правильным, материал ±2", bad == "", bad)
	check("корона не у короля примерно в половине случаев (30–60%)", not_king > total * 0.3 and not_king < total * 0.6, "%d из %d" % [not_king, total])
	check("коронованный часто не в центре (> 50%)", off_center > total * 0.5, "%d из %d" % [off_center, total])
	check("исходное войско не меняется", RunState.ARMIES.candidates(1, 0)[0].entries.any(func(e): return e.piece.id == &"king" and e.status != null))


func test_extra_boss_armies() -> void:
	var godzillas := CREEPER_BOSS.entries.filter(func(e): return e.piece == GODZILLA)
	var zombies := CREEPER_BOSS.entries.filter(func(e): return e.piece == ZOMBIE)
	check("Сиквел: Годзилла коронованная + 13 зомби", godzillas.size() == 1 and godzillas[0].status == CROWNED and zombies.size() == 13)
	check("Сиквел: дроп — Годзилла, зомби или Дедпул, 1 слот", CREEPER_BOSS.drop_pieces.has(DEADPOOL) and CREEPER_BOSS.drop_pieces.size() == 3 and CREEPER_BOSS.drop_slots_max == 1)
	var golem_cells := XARDAS_BOSS.entries.filter(func(e): return e.piece.leaves_trail).map(func(e): return e.cell)
	check("Ксардас: големы вместо крайних пешек и пешки перед королём", golem_cells.size() == 3 and golem_cells.has(Vector2i(0, 1)) and golem_cells.has(Vector2i(7, 1)) and golem_cells.has(Vector2i(4, 1)), str(golem_cells))
	check("Гарик: три фигуры 2×2, коронованный — Гарик", GARIK_BOSS.entries.size() == 3 and GARIK_BOSS.entries.all(func(e): return e.piece.big) and GARIK_BOSS.entries.filter(func(e): return e.status == CROWNED)[0].piece == G_KING)
	var pool := RunState.PIECES.pieces
	check("фигуры новых боссов не продаются как обычные", not pool.has(ZOMBIE) and not pool.has(GODZILLA) and not pool.has(DEADPOOL) and not pool.has(GOLEM) and not pool.has(G_KNIGHT))
	var seen := {}
	for i in 300:
		RunState.open_shop(CREEPER_BOSS)
		seen[RunState.shop.items[0].piece] = true
	check("после Сиквела в слоте 1 бывает каждая из трёх фигур", seen.size() == 3)
	var all_spells := true
	var kinds := {}
	for i in 100:
		RunState.open_shop(GARIK_BOSS)
		all_spells = all_spells and RunState.shop.items.size() == 3 and RunState.shop.items.all(func(it): return it.is_drop and it.kind == ShopItem.Kind.SPELL and it.spell != null)
		for it in RunState.shop.items:
			kinds[it.spell] = true
	check("после Гарика все 3 слота — случайные заклинания", all_spells and kinds.size() == RunState.SHOP_POOL.spells.size(), str(kinds.size()))
	# Гарик в настоящем забеге: доска строится, фигуры занимают по 4 клетки.
	RunState.start_new_run()
	RunState.current_enemy = GARIK_BOSS
	RunState.start_run_battle()
	var b := RunState.battle.build_board()
	check("Гарик на доске 6×6: 12 клеток заняты его фигурами", range(36).filter(func(i): var c = b.cells[i]; return c != null and c.side == E).size() == 12)


func test_zombie_moves() -> void:
	var b := BoardState.new(7, 7)
	var z := b.add_piece(ZOMBIE, P, Vector2i(3, 3))
	b.add_piece(ROOK, E, Vector2i(2, 2))
	b.add_piece(ROOK, P, Vector2i(4, 2))
	check("зомби: вперёд и по диагонали вперёд, бьёт так же, своих не бьёт", same(targets(b, z), [Vector2i(3, 2), Vector2i(2, 2)]), str(targets(b, z)))
	var b2 := BoardState.new(7, 7)
	var z2 := b2.add_piece(ZOMBIE, P, Vector2i(3, 6))
	check("зомби на старте не ходит на 2", not targets(b2, z2).has(Vector2i(3, 4)))
	var b3 := BoardState.new(7, 7)
	var z3 := b3.add_piece(ZOMBIE, P, Vector2i(3, 1))
	check("зомби на последней горизонтали превращается", find_move(b3, z3, Vector2i(2, 0)).is_promotion)


func test_deadpool_moves() -> void:
	var b := BoardState.new(8, 8)
	var d := b.add_piece(DEADPOOL, P, Vector2i(3, 3))
	check("Дедпул: ферзь (27) + конь (8) = 35 клеток", targets(b, d).size() == 35, str(targets(b, d).size()))
	var b2 := BoardState.new(8, 8)
	var g := b2.add_piece(GODZILLA, E, Vector2i(3, 3))
	var expect: Array = []
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			if (dx != 0 or dy != 0) and not (absi(dx) == 2 and absi(dy) == 2):
				expect.append(Vector2i(3 + dx, 3 + dy))
	check("Годзилла: «круг» 5×5 без углов — 20 клеток", same(targets(b2, g), expect), str(targets(b2, g).size()))
	# Окружим кольцом своих фигур: шагнуть некуда, а прыгать через фигуры Годзилла не умеет.
	for c in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(2, 3), Vector2i(4, 3), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4)]:
		b2.add_piece(ZOMBIE, E, c)
	check("Годзилла не прыгает через фигуры: в кольце своих — ходов нет", targets(b2, g).is_empty(), str(targets(b2, g)))
	b2.remove_piece(b2.piece_at(Vector2i(3, 4)))
	check("Годзилла: открыли одну клетку — шагает через неё (4 клетки)",
			same(targets(b2, g), [Vector2i(3, 4), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5)]), str(targets(b2, g)))


func test_golem_trail() -> void:
	var b := BoardState.new(8, 8)
	var golem := b.add_piece(GOLEM, P, Vector2i(7, 6))
	var rook := b.add_piece(ROOK, E, Vector2i(5, 2))
	play(b, golem, Vector2i(2, 6))
	var trail_cells: Array[Vector2i] = []
	trail_cells.assign(b.trail.keys())
	check("след голема: старт и путь без конечной клетки", same(trail_cells, [Vector2i(7, 6), Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6), Vector2i(3, 6)]), str(b.trail.keys()))
	check("противник проходит сквозь след, но не заканчивает на нём ход", not targets(b, rook).has(Vector2i(5, 6)) and targets(b, rook).has(Vector2i(5, 7)) and targets(b, rook).has(Vector2i(5, 5)), str(targets(b, rook)))
	check("копия доски для ИИ помнит след", b.clone().trail.size() == 5)
	var own := b.add_piece(ROOK, P, Vector2i(4, 0))
	b.side_to_move = P
	check("владелец голема на свой след ходить может", targets(b, own).has(Vector2i(4, 6)))
	b.side_to_move = E
	Rules.apply_move(b, find_move(b, rook, Vector2i(5, 5)))
	check("в начале следующего хода владельца след исчезает", b.trail.is_empty() and b.side_to_move == P)


func test_big_pieces() -> void:
	var b := BoardState.new(6, 6)
	var k := b.add_piece(G_KNIGHT, E, Vector2i(0, 0))
	check("фигура 2×2 занимает 4 клетки", b.piece_at(Vector2i(1, 1)) == k and b.piece_at(Vector2i(0, 1)) == k and b.piece_at(Vector2i(2, 0)) == null)
	check("большой конь прыгает на (4, 2) и (2, 4)", same(targets(b, k), [Vector2i(2, 4), Vector2i(4, 2)]), str(targets(b, k)))
	var p1 := b.add_piece(PAWN, P, Vector2i(2, 4))
	var p2 := b.add_piece(PAWN, P, Vector2i(3, 5))
	b.add_piece(PAWN, E, Vector2i(4, 3))
	check("на свою фигуру встать нельзя", same(targets(b, k), [Vector2i(2, 4)]), str(targets(b, k)))
	b.side_to_move = E
	var m := find_move(b, k, Vector2i(2, 4))
	check("ход на две фигуры игрока — взятие", m != null and m.is_capture())
	Rules.apply_move(b, m)
	check("встав на фигуры игрока, съедает их все", b.get_piece(p1.id) == null and b.get_piece(p2.id) == null and b.piece_at(Vector2i(3, 5)) == k and b.piece_at(Vector2i(0, 0)) == null)
	var c := b.clone()
	check("копия доски: большая фигура тоже на 4 клетках", c.piece_at(Vector2i(2, 5)) != null and c.piece_at(Vector2i(2, 5)) == c.piece_at(Vector2i(3, 4)))
	var r := b.add_piece(ROOK, P, Vector2i(3, 1))
	b.side_to_move = P
	check("обычная фигура бьёт большую в любую из её клеток", targets(b, r).has(Vector2i(3, 4)))
	Rules.apply_move(b, find_move(b, r, Vector2i(3, 4)))
	check("большая фигура погибла целиком", b.get_piece(k.id) == null and b.piece_at(Vector2i(2, 5)) == null and b.piece_at(Vector2i(3, 4)) == r)
	var b2 := BoardState.new(6, 6)
	var bi := b2.add_piece(G_BISHOP, E, Vector2i(0, 0))
	check("большой слон скользит шагами по 2", same(targets(b2, bi), [Vector2i(2, 2), Vector2i(4, 4)]), str(targets(b2, bi)))
	var b3 := BoardState.new(6, 6)
	var king := b3.add_piece(G_KING, E, Vector2i(2, 0), null, CROWNED)
	var q := b3.add_piece(QUEEN, P, Vector2i(3, 4))
	b3.side_to_move = P
	Rules.apply_move(b3, find_move(b3, q, Vector2i(3, 1)))
	check("взятие любой клетки коронованного Гарика — победа", b3.winner == P and b3.get_piece(king.id) == null)


func test_ai_with_new_bosses() -> void:
	for boss in [GARIK_BOSS, CREEPER_BOSS, XARDAS_BOSS]:
		var setup := BattleFactory.boss_battle(boss)
		var b := setup.build_board()
		b.side_to_move = E
		var runner := AIRunner.new(b, E, boss.ai_level, true)
		while not runner.poll(1000):
			pass
		check("ИИ %s находит ход" % boss.display_name, runner.search.result != null)


func test_ante_theme_colors() -> void:
	# Анте 1 — синий, 2 — зелёный, 3 — красный: в оттенке плиты/фона преобладает свой канал.
	var t1: Color = AnteTheme.of(1).tint
	var t2: Color = AnteTheme.of(2).tint
	var t3: Color = AnteTheme.of(3).tint
	check("анте 1 синее", t1.b > t1.r and t1.b > t1.g)
	check("анте 2 зелёное", t2.g > t2.r and t2.g > t2.b)
	check("анте 3 красное", t3.r > t3.g and t3.r > t3.b)
	check("тёмные клетки анте разные", AnteTheme.of(1).dark != AnteTheme.of(2).dark and AnteTheme.of(2).dark != AnteTheme.of(3).dark)
	# Бой знает своё анте: тест босса — по боссу, классика — по размеру доски.
	var boss: BossData = load("res://data/bosses/a2_boss_creeper.tres")
	check("бой с боссом: анте босса", BattleFactory.boss_battle(boss).ante == 2)
	check("классика 8×8: анте 3", BattleFactory.classic(8).ante == 3)
	check("свой фон у каждого анте, все разные", AnteTheme.background(1) != null and AnteTheme.background(2) != null and AnteTheme.background(3) != null and AnteTheme.BACKGROUNDS[1] != AnteTheme.BACKGROUNDS[2] and AnteTheme.BACKGROUNDS[2] != AnteTheme.BACKGROUNDS[3])


func test_save_and_load_run() -> void:
	RunState.start_new_run()
	RunState.money = 17
	RunState.status_cards.append(RunState.SHOP_POOL.statuses[0])
	RunState.spell_cards.append(RunState.SHOP_POOL.spells[0])
	RunState.move_piece(RunState.army[0], ArmyPiece.RESERVE)
	RunState.open_shop()
	RunState.shop.items[0].sold = true
	RunState.shop.rerolls = 2
	RunState.pick_enemy()
	var army_before := RunState.army.map(func(ap): return "%s@%s" % [ap.data.id, ap.slot])
	var shop_before := RunState.shop.items.map(func(it): return "%s/%s" % [it.title(), it.sold])
	var enemy_before: ArmyData = RunState.current_enemy
	var enemy_cells := enemy_before.entries.map(func(e): return "%s@%s:%s" % [e.piece.id, e.cell, e.status != null])
	RunState.save_run()
	var next_random := RunState.rng.randi()
	RunState.start_new_run()  # всё затирается
	var screen := RunState.load_run()
	check("сохранение: продолжение — в магазин", screen == "res://scenes/shop.tscn", screen)
	check("сохранение: монеты, анте и блайнд", RunState.money == 17 and RunState.ante == 1 and RunState.blind == RunState.Blind.SMALL and RunState.run_active)
	check("сохранение: войско с клетками и буфером", RunState.army.map(func(ap): return "%s@%s" % [ap.data.id, ap.slot]) == army_before, str(RunState.army.size()))
	check("сохранение: карточки статусов и заклинаний", RunState.status_cards.size() == 1 and RunState.spell_cards.size() == 1 and RunState.spell_cards[0] == RunState.SHOP_POOL.spells[0])
	check("сохранение: магазин (товары, проданное, перебросы)", RunState.shop.items.map(func(it): return "%s/%s" % [it.title(), it.sold]) == shop_before and RunState.shop.rerolls == 2)
	check("сохранение: перемешанное войско блайнда то же самое", RunState.current_enemy.entries.map(func(e): return "%s@%s:%s" % [e.piece.id, e.cell, e.status != null]) == enemy_cells and RunState.current_enemy.ai_level == enemy_before.ai_level)
	check("сохранение: случайность продолжается с того же места", RunState.rng.randi() == next_random)

	check("в меню — подпись этапа и монет", RunState.save_summary().begins_with("Этап 1 / 3 — Малая партия"), RunState.save_summary())
	check("сохранение вне боя — не прерванный бой", not RunState.save_abandoned_battle())

	# Игру закрыли посреди боя: это поражение — продолжить нельзя.
	RunState.current_enemy = ARDAN_BOSS
	RunState.start_run_battle()
	RunState.save_run()
	check("сохранение посреди боя помечено как прерванный бой", RunState.save_abandoned_battle())
	check("прерванный бой продолжить нельзя", RunState.load_run() == "")

	# Конец забега удаляет сохранение.
	RunState.autosave_enabled = true
	RunState.autosave()
	var had := RunState.has_save()
	RunState.report_battle_result(false)
	check("поражение удаляет сохранение", had and not RunState.has_save())
	RunState.autosave_enabled = false
	RunState.delete_save()


func test_stone_pawn_promotes_only_to_allowed() -> void:
	var b := BoardState.new(6, 6)
	var p := b.add_piece(PAWN, P, Vector2i(1, 1), STONE)
	var opts := Rules.promotion_options(p, RunState.PIECES.pieces)
	var too_costly := opts.filter(func(d): return d.cost > 3)
	check("каменной пешке в окне превращения — только фигуры до 3", too_costly.is_empty() and opts.has(BISHOP) and opts.has(KNIGHT) and not opts.has(QUEEN))
	play(b, p, Vector2i(1, 0))
	check("каменная пешка без выбора — не в ферзя, а в первую подходящую (слон), камень остаётся", p.data == BISHOP and p.spell == STONE, str(p.data.id))
	var b2 := BoardState.new(6, 6)
	var e := b2.add_piece(PAWN, E, Vector2i(1, 4), STONE)
	b2.side_to_move = E
	var m := find_move(b2, e, Vector2i(1, 5))
	m.promote_to = QUEEN
	Rules.apply_move(b2, m)
	check("выбор ферзя для каменной пешки не проходит", e.data != QUEEN and e.data.cost <= 3)
	var b3 := BoardState.new(6, 6)
	var c := b3.add_piece(PAWN, P, Vector2i(1, 1), CRYSTAL)
	check("кристальной пешке ладья и ферзь недоступны", not Rules.can_promote_to(c, ROOK) and not Rules.can_promote_to(c, QUEEN) and Rules.can_promote_to(c, BISHOP))
	var b4 := BoardState.new(6, 6)
	var plain := b4.add_piece(PAWN, P, Vector2i(1, 1), KNIGHT_STEP)
	check("пешке с конским шагом можно в ферзя", Rules.can_promote_to(plain, QUEEN))


func test_no_promotion_to_pawns() -> void:
	var b := BoardState.new(6, 6)
	var p := b.add_piece(PAWN, P, Vector2i(1, 1))
	var opts := Rules.promotion_options(p, RunState.PIECES.pieces)
	check("в пешку и блатную пешку превратиться нельзя, в короля можно", not opts.has(PAWN) and not opts.any(func(d): return d.id == &"blot_pawn") and opts.any(func(d): return d.id == &"king"))
	var b2 := BoardState.new(6, 6)
	var e := b2.add_piece(PAWN, E, Vector2i(1, 4))
	b2.side_to_move = E
	var m := find_move(b2, e, Vector2i(1, 5))
	m.promote_to = PAWN
	Rules.apply_move(b2, m)
	check("выбор пешки при превращении не проходит — ферзь", e.data == QUEEN)


func test_move_limits() -> void:
	var l := MoveLimits.new()
	var hit := false
	for i in MoveLimits.NO_CAPTURE_MOVES * 2 - 1:
		hit = l.on_turn_end(P if i % 2 == 0 else E, false) or hit
	check("без взятий: 19,5 хода — ещё играем", not hit and l.quiet_moves() == MoveLimits.NO_CAPTURE_MOVES - 1)
	check("без взятий: 20-й ход — лимит", l.on_turn_end(E, false))
	var l2 := MoveLimits.new()
	for i in 30:
		l2.on_turn_end(P, false)
		l2.on_turn_end(E, i % 5 == 0)  # взятия сбрасывают счётчик
	check("взятие сбрасывает счётчик ходов без взятий", not l2.reached() and l2.quiet_turns < 10)
	var l3 := MoveLimits.new()
	l3.start_overtime()
	var ended_at := -1
	for i in 40:
		if l3.on_turn_end(P, true):
			ended_at = i + 1
			break
		l3.on_turn_end(E, true)
	check("овертайм: ровно 15 ходов игрока, потом решает материал", ended_at == MoveLimits.OVERTIME_MOVES, str(ended_at))
	var l4 := MoveLimits.new()
	l4.start_overtime()
	for i in 10:
		l4.on_turn_end(E, true)
	check("в овертайме считаются только ходы игрока", l4.overtime_left == MoveLimits.OVERTIME_MOVES)

func test_tutorial() -> void:
	var host := Control.new()
	var all_ok := true
	for part in ["menu", "editor", "battle", "result", "shop"]:
		var steps: Array = Tutorial.steps_for(part, host)
		all_ok = all_ok and not steps.is_empty() and steps.all(func(s): return s.get("text", "") != "")
	check("обучение: все 5 частей не пустые, у каждого шага есть текст", all_ok)
	var shop: Array = Tutorial.steps_for("shop", host)
	var spell_rows: Array = shop.filter(func(s): return s.has("rows") and s.rows.size() == RunState.SHOP_POOL.spells.size() and s.text.contains("Заклинания"))
	var status_rows: Array = shop.filter(func(s): return s.has("rows") and s.rows.size() == RunState.SHOP_POOL.statuses.size() and s.text.contains("Статусы"))
	check("обучение в магазине объясняет все заклинания и все статусы (с иконками)",
			spell_rows.size() == 1 and status_rows.size() == 1
			and (spell_rows[0].rows + status_rows[0].rows).all(func(r): return r[0] != null and r[1] != "" and r[2] != ""))
	var text := ""
	for part in ["menu", "editor", "battle", "result", "shop"]:
		for s in Tutorial.steps_for(part, host):
			text += s.text
	check("обучение не раскрывает фигуры боссов", not ["Годзилл", "Ардан", "Гарик", "Ксардас", "голем", "Голем", "Дедпул", "зомби"].any(func(w): return text.contains(w)))
	host.free()


func test_music() -> void:
	var all_loop := true
	for id in Music.IDS:
		all_loop = all_loop and Music.has_track(id) and Music._streams[id].loop
	check("музыка: все 4 трека есть и зациклены", all_loop)
	var was: bool = GameSettings.music_on
	GameSettings.music_on = true
	Music.play("battle")
	check("музыка: играет трек боя", Music.current == "battle" and Music._players[Music._active].playing)
	var active: int = Music._active
	Music.play("battle")
	check("музыка: тот же трек не перезапускается", Music._active == active)
	Music.play("boss")
	check("музыка: смена трека — на другом плеере", Music._active != active and Music._players[Music._active].stream == Music._streams["boss"])
	Music.play("")
	GameSettings.music_on = was


func test_endless_army() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ok := true
	var detail := ""
	for wave in [1, 3, 6, 12]:
		for target in [8, 25, 45]:
			var base: Array[ArmyEntry] = []
			var army := EndlessArmy.build(base, target, 8, wave, RunState.PIECES.pieces, RunState.SHOP_POOL.spells, rng)
			var crowns := 0
			var total := 0
			var cells := {}
			for e in army:
				if e.status != null and e.status.id == &"crowned":
					crowns += 1
				total += EndlessArmy.entry_cost(e)
				if cells.has(e.cell) or e.cell.x < 0 or e.cell.x >= 8 or e.cell.y < 0 or e.cell.y > 1:
					ok = false
				cells[e.cell] = true
				if Loadout.spell_error(e.piece, e.spell, e.status) != "":
					ok = false
			if crowns != 1 or total > target or total < mini(target, 30) - 3:
				ok = false
				detail += "w%d t%d: crowns %d total %d; " % [wave, target, crowns, total]
	check("бесконечный: войско под материал — один коронованный, клетки не пересекаются, материал ≈ цели", ok, detail)
	check("бесконечный: материал и ум ИИ растут с волной", EndlessArmy.target_material(30, 5) > EndlessArmy.target_material(30, 1) and EndlessArmy.ai_level(5) > EndlessArmy.ai_level(1) and EndlessArmy.ai_level(100) == 100)
	var garik: BossData = load("res://data/bosses/a1_boss_garik.tres")
	var shifted := EndlessArmy.centered(garik.entries, garik.ante, 8)
	check("бесконечный: босс 1 этапа сдвинут к центру доски 8", shifted[0].cell == garik.entries[0].cell + Vector2i(1, 0))
	var with_boss := EndlessArmy.build(shifted, 60, 8, 3, RunState.PIECES.pieces, RunState.SHOP_POOL.spells, rng)
	var crowns := with_boss.filter(func(e): return e.status != null and e.status.id == &"crowned").size()
	check("бесконечный: босса добирают фигурами, корона одна", with_boss.size() > shifted.size() and crowns == 1)


func test_endless_run() -> void:
	RunState.start_new_run()
	RunState.ante = 3
	RunState.blind = RunState.Blind.BOSS
	RunState.current_enemy = load("res://data/bosses/a3_boss_dnd.tres")
	RunState.report_battle_result(true)
	check("бесконечный: забег пройден", RunState.is_run_complete())
	RunState.start_endless()
	check("бесконечный: старт — волна 1, малая, магазин с дропом, враг «Волна 1»", RunState.endless and RunState.wave == 1 and RunState.blind == RunState.Blind.SMALL and RunState.shop != null and RunState.current_enemy.display_name == "Волна 1" and RunState.run_active and not RunState.is_run_complete())
	RunState.start_run_battle()
	var s := RunState.battle
	var enemy_mat := 0
	var enemy_crowns := 0
	for pl in s.placements:
		if pl.side != BoardState.ENEMY:
			continue
		if pl.status != null and pl.status.id == &"crowned":
			enemy_crowns += 1
			continue
		enemy_mat += pl.data.cost + (pl.spell.cost if pl.spell != null else 0) + (pl.status.cost if pl.status != null else 0)
	var target := EndlessArmy.target_material(s.player_material(), 1)
	check("бесконечный: враг собран под материал игрока", enemy_crowns == 1 and enemy_mat <= target and enemy_mat >= target - 2 and s.size == Vector2i(8, 8), "%d / %d" % [enemy_mat, target])
	check("бесконечный: ум врага по волне", s.enemy_ai_level == EndlessArmy.ai_level(1))
	RunState.finish_battle({won = true, lost = []})
	check("бесконечный: победа — волна 2, большая, тот же этап", RunState.wave == 2 and RunState.blind == RunState.Blind.BIG and RunState.ante == 3 and RunState.run_active)
	RunState.start_run_battle()
	RunState.finish_battle({won = true, lost = []})
	check("бесконечный: 3-я волна — босс", RunState.wave == 3 and RunState.current_enemy is BossData)
	RunState.start_run_battle()
	check("бесконечный: в бою с боссом — босс и его карточка", RunState.battle.boss != null and RunState.battle.title.contains("волна 3"))
	RunState.finish_battle({won = true, lost = []})
	check("бесконечный: после босса — волна 4, малая, новое яйцо, доска 8", RunState.wave == 4 and RunState.blind == RunState.Blind.SMALL and RunState.has_egg and RunState.board_size() == 8)
	RunState.save_run()
	RunState.endless = false
	RunState.wave = 0
	RunState.load_run()
	check("бесконечный: сохранение помнит режим и волну", RunState.endless and RunState.wave == 4)
	RunState.start_run_battle()
	RunState.finish_battle({won = false, lost = []})
	check("бесконечный: поражение — режим окончен", not RunState.run_active and not RunState.is_run_complete())
