extends Control
## Экран партии: связывает модель (BoardState) с картинкой (BoardView), кликами игрока и ИИ.
## За каждую сторону может играть человек или ИИ (BattleSetup.*_ai_level, 0 — человек).

const REASON_TEXT := {
	"crowned": "Съеден коронованный",
	"time": "Время вышло — победа по материалу",
	"no_moves": "Нет ходов — победа по материалу",
	"debug": "Отладка",
}

## Сколько секунд показывать итог на доске перед экраном результата.
@export var end_pause := 1.5
## Минимальное время «раздумья» ИИ, чтобы его ход было видно (особенно ИИ против ИИ).
@export var ai_min_think := 0.35
## Считать ИИ без потока (как в вебе) — для проверки запасного режима.
@export var force_ai_main_thread := false

var board: BoardState
var setup: BattleSetup
var time_left: float = 0.0
var selected: PieceInstance
var selected_moves: Array[Move] = []
var busy := false
var finished := false
var ai: AIRunner
var _ai_started_ms := 0
## Сколько ходов уже сделал враг (для правила «каждый 3-й ход — идеальный»).
var enemy_moves_done := 0
## Кубики Дндшников.
var dice_rng := RandomNumberGenerator.new()
var _dice_text := ""

@onready var view: BoardView = %BoardView
@onready var info: PieceInfoPanel = %InfoPanel
@onready var promo: PromotionDialog = %PromotionDialog


func _ready() -> void:
	setup = RunState.battle
	if setup == null:  # сцену запустили напрямую (F6)
		setup = BattleFactory.classic(6)
		RunState.start_debug_battle(setup)
	board = setup.build_board()
	time_left = setup.time_limit
	%StageLabel.text = setup.title
	%LevelLabel.text = _level_text()
	%EndLabel.hide()
	%ThinkingLabel.hide()
	%AIStatsLabel.text = ""
	%DebugBar.visible = not setup.is_debug
	view.set_board(board)
	view.cell_clicked.connect(_on_cell_clicked)
	dice_rng.randomize()
	_start_turn()
	_update_hud()
	GameEvents.battle_started.emit()


func _process(delta: float) -> void:
	if finished:
		return
	# Таймер идёт только во время хода игрока-человека.
	if board.side_to_move == BoardState.PLAYER and is_human(BoardState.PLAYER):
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			board.winner = Rules.winner_by_material(board)
			_finish("time")
			return
	_update_timer()
	_process_ai()


func _exit_tree() -> void:
	if ai != null:
		ai.cancel()


func is_human(side: int) -> bool:
	return setup.ai_level(side) <= 0


# --- ИИ ----------------------------------------------------------------------

func _process_ai() -> void:
	if busy or is_human(board.side_to_move):
		return
	if ai == null:
		var level := setup.ai_level(board.side_to_move)
		if board.side_to_move == BoardState.ENEMY:
			level = setup.enemy_level_for_move(enemy_moves_done + 1)
		ai = AIRunner.new(board, board.side_to_move, level, force_ai_main_thread)
		_ai_started_ms = Time.get_ticks_msec()
		%ThinkingLabel.show()
		return
	if not ai.poll():
		return
	if Time.get_ticks_msec() - _ai_started_ms < int(ai_min_think * 1000.0):
		return
	var runner := ai
	ai = null
	%ThinkingLabel.hide()
	%AIStatsLabel.text = runner.stats_text()
	print(runner.stats_text())
	if runner.search.result != null:
		_play(runner.search.result)


# --- Клики -------------------------------------------------------------------

func _on_cell_clicked(cell: Vector2i) -> void:
	if busy or finished:
		return
	if selected != null and selected.side == board.side_to_move and is_human(selected.side):
		for m in selected_moves:
			if m.to == cell:
				_play(m)
				return
	var p := board.piece_at(cell)
	if p == null or p == selected:
		_deselect()
	else:
		_select(p)


func _select(p: PieceInstance) -> void:
	selected = p
	selected_moves = MoveGen.get_moves(board, p)
	# Групповой шаг: подсвечиваем, куда шагнут все миньоны (клик по любой из клеток — шаг всех).
	# (Подсвечиваем и тогда, когда сам этот миньон стоит, а шагают другие.)
	var group_ok := p.data.group_step and MoveGen.get_all_moves(board, p.side).any(func(m: Move) -> bool: return m.is_group)
	if group_ok:
		for step in MoveGen.group_steps(board, p.side):
			if step[0] != p:
				var g := Move.new()
				g.piece_id = step[0].id
				g.from = step[0].pos
				g.to = step[1]
				g.is_group = true
				selected_moves.append(g)
	info.show_piece(p)
	view.show_selection(p.pos, selected_moves, p.side == board.side_to_move and is_human(p.side))


func _deselect() -> void:
	selected = null
	selected_moves = []
	view.clear_selection()


# --- Ход ---------------------------------------------------------------------

func _play(m: Move) -> void:
	busy = true
	_deselect()
	var mover := board.get_piece(m.piece_id)
	if m.is_promotion and is_human(mover.side):
		promo.open(RunState.PIECES.pieces, mover.side)
		m.promote_to = await promo.chosen
	Rules.apply_move(board, m)
	var turn_passed := board.side_to_move != mover.side
	if turn_passed and mover.side == BoardState.ENEMY:
		enemy_moves_done += 1
	var reason := ""
	if board.is_over():
		reason = "crowned"
	else:
		# Новый ход стороны: кубики бросаются до проверки «нет ходов» — ходы Дндшника зависят от броска.
		if turn_passed:
			_start_turn()
		if Rules.check_no_moves(board):
			reason = "no_moves"
	await view.animate_move(m)
	# После своего хода показываем свою фигуру; ход ИИ не сбивает то, что смотрит игрок.
	if board.get_piece(m.piece_id) != null and is_human(mover.side):
		info.show_piece(board.get_piece(m.piece_id))
	busy = false
	_update_hud()
	if reason != "":
		_finish(reason)
		return
	# Второй ход кристальной фигуры: сразу выделяем её.
	if board.pending_id != -1 and is_human(board.side_to_move):
		_select(board.get_piece(board.pending_id))


## Начало хода стороны side_to_move: Дндшники этой стороны бросают кубик.
func _start_turn() -> void:
	var rolled := Rules.roll_forms(board, board.side_to_move, dice_rng)
	if rolled.is_empty():
		return
	var names: PackedStringArray = []
	for p in rolled:
		names.append(p.form.display_name)
	_dice_text = "%s бросает кубик: %s" % [rolled[0].data.display_name, ", ".join(names)]
	print(_dice_text)


func _on_pass_pressed() -> void:
	if busy or finished or board.pending_id == -1 or not is_human(board.side_to_move):
		return
	for m in MoveGen.get_all_moves(board, board.side_to_move):
		if m.is_pass:
			_play(m)
			return


func _finish(reason: String) -> void:
	if finished:
		return
	finished = true
	if ai != null:
		ai.cancel()
		ai = null
	%ThinkingLabel.hide()
	_deselect()
	var won := board.winner == BoardState.PLAYER
	var result := {
		won = won,
		winner = board.winner,
		reason = reason,
		reason_text = REASON_TEXT.get(reason, reason),
		player_material = board.material(BoardState.PLAYER),
		enemy_material = board.material(BoardState.ENEMY),
		time_left = time_left,
		time_limit = setup.time_limit,
		lost = setup.lost_refs(board),
		crowned = setup.crowned_ref(board),
	}
	%EndLabel.text = "%s\n%s" % ["Победа белых!" if won else "Победа чёрных!", result.reason_text]
	%EndLabel.show()
	_update_hud()
	await get_tree().create_timer(end_pause).timeout
	RunState.finish_battle(result)
	Screens.go(self, Screens.RESULT)


# --- Интерфейс ---------------------------------------------------------------

func _update_hud() -> void:
	if board.is_over():
		%TurnLabel.text = "Партия окончена"
	else:
		var s := board.side_to_move
		%TurnLabel.text = "Ход: %s (%s)" % [
			"белые" if s == BoardState.PLAYER else "чёрные",
			"человек" if is_human(s) else "ИИ"]
		if board.pending_id != -1:
			%TurnLabel.text = "%s: второй ход кристальной" % ("Белые" if s == BoardState.PLAYER else "Чёрные")
	%PassButton.visible = not board.is_over() and board.pending_id != -1 and is_human(board.side_to_move)
	%MaterialLabel.text = "Материал: %d : %d" % [board.material(BoardState.PLAYER), board.material(BoardState.ENEMY)]
	%BossLabel.text = _boss_text()
	%BossLabel.visible = %BossLabel.text != ""
	_update_timer()


## Ум ИИ для верхней строки: всегда виден. Если за белых тоже играет ИИ — оба.
func _level_text() -> String:
	var text := "Ум врага: %d" % setup.enemy_ai_level
	if setup.perfect_every > 0:
		text += " (%d-й ход — %d)" % [setup.perfect_every, setup.perfect_level]
	if not is_human(BoardState.PLAYER):
		text = "Ум белых: %d, %s" % [setup.player_ai_level, text.replace("Ум врага", "чёрных")]
	return text


## Строка особых правил босса: бросок кубика, счётчик идеального хода.
func _boss_text() -> String:
	var parts: PackedStringArray = []
	if _dice_text != "":
		parts.append(_dice_text)
	if setup.perfect_every > 0 and not board.is_over():
		var left := setup.moves_until_perfect(enemy_moves_done + 1)
		parts.append("Следующий ход врага — идеальный!" if left == 0 else "Идеальный ход врага через: %d" % left)
	return "   ".join(parts)


func _update_timer() -> void:
	var t := int(ceil(time_left))
	%TimerLabel.text = "%d:%02d" % [t / 60, t % 60]
	%TimerLabel.modulate = Color(1, 0.4, 0.4) if time_left < 30.0 else Color.WHITE


func _on_debug_win_pressed() -> void:
	board.winner = BoardState.PLAYER
	_finish("debug")


func _on_debug_lose_pressed() -> void:
	board.winner = BoardState.ENEMY
	_finish("debug")
