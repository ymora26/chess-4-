extends Control
## Экран партии: связывает модель (BoardState) с картинкой (BoardView), кликами игрока и ИИ.
## За каждую сторону может играть человек или ИИ (BattleSetup.*_ai_level, 0 — человек).

const REASON_TEXT := {
	"crowned": "Съеден коронованный",
	"limit": "Лимит ходов — победа по материалу",
	"no_moves": "Нет ходов — победа по материалу",
	"debug": "Отладка",
	"exit": "Вы покинули бой",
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
## Текущая подсказка обучения (первый бой забега).
var _hint: HintPanel
## Овертайм после таймера и лимит ходов без взятий.
var limits := MoveLimits.new()
## Было ли взятие за текущий ход стороны (у кристальной ход из двух частей).
var _turn_captured := false
## Появление босса (пока открыто — бой стоит).
var _intro: BossIntro
## Красная виньетка «коронованный под ударом».
var _danger: ColorRect
var _danger_on := false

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
	%StageIcon.texture = setup.stage_icon
	_apply_ante_theme()
	%LevelLabel.text = _level_text()
	resized.connect(_fit_stage)
	_fit_stage()
	# На свитке название фигуры крупнее, чем в редакторе и магазине.
	info.get_node("Margin/Scroll/VBox/NameLabel").add_theme_font_size_override("font_size", 26)
	# Компактнее, чтобы описание помещалось в поле свитка без прокрутки.
	info.get_node("Margin/Scroll/VBox/Portrait").custom_minimum_size.y = 64
	info.get_node("Margin/Scroll/VBox").add_theme_constant_override("separation", 4)
	for side in ["left", "top", "right", "bottom"]:
		info.get_node("Margin").add_theme_constant_override("margin_" + side, 0)
	%EndLabel.hide()
	%ThinkingLabel.hide()
	%AIStatsLabel.text = ""
	# Кнопки отладки — только в отладочной сборке (в релизном экспорте их нет).
	%DebugBar.visible = not setup.is_debug and GameSettings.debug_on
	view.set_board(board)
	view.fx_layer = %FxLayer
	_add_danger_vignette()
	view.cell_clicked.connect(_on_cell_clicked)
	view.cell_dropped.connect(_on_cell_dropped)
	view.drag_begin = _can_drag
	dice_rng.randomize()
	_start_turn()
	_update_hud()
	GameEvents.battle_started.emit()
	_update_danger()
	# Бой с боссом: сначала его появление (бой на это время стоит).
	if setup.boss != null:
		await get_tree().process_frame
		var boss_piece := _boss_piece()
		if boss_piece != null:
			_intro = BossIntro.play(self, setup.boss, boss_piece.data.get_texture(boss_piece.side), view.piece_screen_rect(boss_piece.id))
			await _intro.finished
			_intro = null
			if finished or not is_inside_tree():
				return
	if not setup.is_debug and is_human(BoardState.PLAYER):
		# Первый бой: сначала Профессор Пешкин рассказывает про экран боя (бой на это время стоит).
		var tut := Tutorial.play(self, "battle")
		if tut != null:
			await tut.finished
			if finished or not is_inside_tree():
				return
		_hint_show("battle_select", "[b]Ваш ход![/b] Ваши фигуры — внизу. Нажмите на любую из них, чтобы увидеть, куда она может пойти.")
		if RunState.blind == RunState.Blind.BOSS:
			_hint_show("battle_boss", "[b]Бой с боссом![/b] У него особые фигуры и правила. Нажмите на его фигуру — на свитке справа появится её описание. Особые правила босса — на том же свитке, когда фигура не выбрана.")


func _process(delta: float) -> void:
	# Пока открыт вопрос «Выйти в меню?» или идёт обучение, бой стоит: таймер не идёт, ИИ не ходит.
	if finished or %ExitConfirm.visible or Tutorial.is_open() or _intro != null:
		return
	# Таймер идёт только во время хода игрока-человека.
	if board.side_to_move == BoardState.PLAYER and is_human(BoardState.PLAYER):
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			# Время вышло: бой продолжается (без бонуса за время), но ходов осталось OVERTIME_MOVES.
			if not limits.overtime:
				limits.start_overtime()
				_update_hud()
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
			# Фигура 2×2: клик по любой из четырёх клеток цели.
			if m.to == cell or (selected.data.big and BoardState.footprint_at(selected.data, m.to).has(cell)):
				_play(m)
				return
	var p := board.piece_at(cell)
	if p == null or p == selected:
		_deselect()
		_show_status()
	else:
		_select(p)


## Можно ли перетаскивать фигуру с клетки: своя, ход этой стороны, ходит человек. Заодно выделяет её.
func _can_drag(cell: Vector2i) -> bool:
	if busy or finished:
		return false
	var p := board.piece_at(cell)
	if p == null or p.side != board.side_to_move or not is_human(p.side):
		return false
	if board.pending_id != -1 and p.id != board.pending_id:
		return false  # второй ход кристальной — только ею
	if selected != p:
		_select(p)
	return true


## Фигуру перетащили: на подсвеченную клетку — ход, иначе она возвращается (выделение остаётся).
func _on_cell_dropped(from: Vector2i, to: Vector2i) -> void:
	var p := board.piece_at(from)
	if p == null:
		return
	if not busy and not finished and selected == p:
		for m in selected_moves:
			if m.to == to and m.piece_id == p.id:
				_play(m)
				return
	view.return_piece(p.id)


func _select(p: PieceInstance, show_info := true) -> void:
	selected = p
	selected_moves = MoveGen.get_moves(board, p)
	Sfx.play("select", 0.05, -6.0)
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
	if show_info:
		info.show_piece(p)
		_show_info()
	view.show_selection(p.pos, selected_moves, p.side == board.side_to_move and is_human(p.side))
	if p.side == BoardState.PLAYER and is_human(p.side) and _hint != null and _hint.hint_id == "battle_select":
		_hint.close()
		_hint_show("battle_move", "[color=#6d6]Зелёные точки[/color] — куда фигура может пойти, [color=#e66]красные рамки[/color] — кого она может съесть. Нажмите на такую клетку, чтобы сходить, — или просто перетащите фигуру туда, зажав кнопку мыши.")


## Свиток: сводка боя (по умолчанию).
func _show_status() -> void:
	%Content.show()
	info.hide()


## Свиток: описание выбранной фигуры.
func _show_info() -> void:
	%Content.hide()
	info.show()


## Клик мимо доски (по фону или рамке) — снять выбор и вернуть сводку.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not busy and not finished:
			_deselect()
		_show_status()
		accept_event()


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
		promo.open(Rules.promotion_options(mover, RunState.PIECES.pieces), mover.side)
		m.promote_to = await promo.chosen
	var before := board.pieces.duplicate()
	Rules.apply_move(board, m)
	var victims := before.filter(func(p: PieceInstance) -> bool: return board.get_piece(p.id) == null)
	var captured := victims.size()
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
	# Лимиты (овертайм после таймера, ходы без взятий) — считаются по завершённым ходам сторон.
	_turn_captured = _turn_captured or captured > 0
	if turn_passed:
		var limit_hit := limits.on_turn_end(mover.side, _turn_captured)
		_turn_captured = false
		if limit_hit and reason == "":
			board.winner = Rules.winner_by_material(board)
			reason = "limit"
	if m.is_promotion:
		Sfx.play("promote")
	if captured == 0 and not m.is_pass:
		Sfx.play("move", 0.1)
	# Добивание босса: игрок съел коронованного босса — замах, наезд камеры, замедленный удар.
	var finisher: BossFinisher = null
	var boss_victim: PieceInstance = null
	if reason == "crowned" and board.winner == BoardState.PLAYER and setup.boss != null and is_human(mover.side):
		for v in victims:
			if v.is_crowned():
				boss_victim = v
	if boss_victim != null:
		finisher = BossFinisher.play(self)
		_zoom_to(_layout_point(boss_victim), 1.6, 0.6)
		await finisher.begin()
		view.finisher = true
	await view.animate_move(m)
	view.finisher = false
	# Удар — когда фигура доехала: звук и тряска (сильнее за дорогую жертву, большую фигуру и босса).
	if captured > 0:
		Sfx.play("capture", 0.08)
		shake(capture_shake(mover, victims))
	if finisher != null:
		await finisher.impact()
		_zoom_to(Vector2.ZERO, 1.0, 0.45)
		finisher.finish()
	_update_danger()
	# После своего хода — снова сводка боя (таймер, чей ход). Ход ИИ не сбивает то, что смотрит игрок.
	if is_human(mover.side):
		_show_status()
	# Первый ход сделан — подсказка про ход больше не нужна (цель и таймер объяснил Профессор).
	if is_human(mover.side) and _hint != null and _hint.hint_id == "battle_move":
		_hint.close()
	busy = false
	_update_hud()
	if reason != "":
		_finish(reason)
		return
	# Второй ход кристальной фигуры: сразу выделяем её.
	# (Свиток остаётся на сводке: там кнопка пропуска и подсказка про провокатора.)
	if board.pending_id != -1 and is_human(board.side_to_move):
		_select(board.get_piece(board.pending_id), false)


## Показать подсказку обучения (если её ещё не видели). Одновременно — только одна.
func _hint_show(id: String, text: String) -> void:
	if _hint != null:
		return
	_hint = HintPanel.show_once(self, id, text, "left")
	if _hint != null:
		_hint.closed.connect(func() -> void: _hint = null)


## Начало хода стороны side_to_move: Дндшники этой стороны бросают кубик.
func _start_turn() -> void:
	var rolled := Rules.roll_forms(board, board.side_to_move, dice_rng)
	if rolled.is_empty():
		return
	var names: PackedStringArray = []
	for p in rolled:
		names.append(p.form.display_name)
	_dice_text = "%s бросает кубик: %s" % [rolled[0].data.display_name, ", ".join(names)]
	Sfx.play("dice")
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
	if _hint != null:
		_hint.queue_free()
	if ai != null:
		ai.cancel()
		ai = null
	%ThinkingLabel.hide()
	_deselect()
	_show_status()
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
	%EndLabel.pivot_offset = %EndLabel.size / 2.0
	%EndLabel.scale = Vector2.ONE * 0.4
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(%EndLabel, "scale", Vector2.ONE, 0.35)
	Sfx.play("win" if won else "lose")
	_update_hud()
	await get_tree().create_timer(end_pause).timeout
	RunState.finish_battle(result)
	Screens.go(self, Screens.RESULT)


## Размер макета экрана боя (картинки фона, рамки и пергаментов нарисованы под него).
const STAGE_SIZE := Vector2(1920, 1080)
var _stage_home := Vector2.ZERO


## Вписать макет 1920×1080 в окно (по центру, с сохранением пропорций). Фон растянут на весь экран.
func _fit_stage() -> void:
	var layout: Control = $Layout
	var k := minf(size.x / STAGE_SIZE.x, size.y / STAGE_SIZE.y)
	layout.scale = Vector2.ONE * k
	_stage_home = ((size - STAGE_SIZE * k) / 2.0).floor()
	layout.position = _stage_home


## Сила тряски при взятии: от цены жертвы; ест большая фигура или босс (вражеский коронованный) —
## сильнее; съеден коронованный — сильнее всего.
static func capture_shake(mover: PieceInstance, victims: Array) -> float:
	var strength := 0.0
	for v in victims:
		strength = maxf(strength, 6.0 + 1.2 * mini(v.total_cost(), 9))
		if v.is_crowned():
			return 28.0
	strength += 3.0 * (victims.size() - 1)
	if mover.data.big or (mover.side == BoardState.ENEMY and mover.is_crowned()):
		strength = maxf(strength, 20.0)
	return minf(strength, 24.0)


## Центр фигуры в координатах макета ($Layout, без масштаба).
func _layout_point(p: PieceInstance) -> Vector2:
	var local := view.cell_to_pos(p.pos) + Vector2.ONE * view.cell_size * p.data.span() / 2.0
	return ($Layout as Control).get_global_transform().affine_inverse() * view.get_global_transform() * local


## Наезд камеры: точка макета point встаёт в центр экрана с увеличением zoom (1 — обычный вид, point не важна).
func _zoom_to(point: Vector2, zoom: float, time: float) -> void:
	var layout: Control = $Layout
	var k := minf(size.x / STAGE_SIZE.x, size.y / STAGE_SIZE.y)
	var target_scale := Vector2.ONE * k * zoom
	var target_pos := ((size - STAGE_SIZE * k) / 2.0).floor()
	if zoom != 1.0:
		target_pos = size / 2.0 - point * k * zoom
	_stage_home = target_pos  # тряска — вокруг нового положения
	if _shake_tween != null:
		_shake_tween.kill()
	var t :=create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(layout, "scale", target_scale, time)
	t.tween_property(layout, "position", target_pos, time)


## Тряска экрана: чем сильнее, тем дольше.
var _shake_tween: Tween


func shake(strength: float) -> void:
	var layout: Control = $Layout
	var home := _stage_home
	if _shake_tween != null:
		_shake_tween.kill()
	_shake_tween = create_tween()
	var steps := 6 + int(strength / 4.0)
	for i in steps:
		var k := 1.0 - float(i) / steps
		_shake_tween.tween_property(layout, "position", home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k, 0.03)
	_shake_tween.tween_property(layout, "position", home, 0.04)


# --- Угроза коронованному ----------------------------------------------------

func _add_danger_vignette() -> void:
	_danger = ColorRect.new()
	_danger.set_anchors_preset(Control.PRESET_FULL_RECT)
	_danger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/danger_vignette.gdshader")
	_danger.material = mat
	_danger.visible = false
	add_child(_danger)
	move_child(_danger, $Layout.get_index() + 1)


## Клетки коронованных фигур людей, которых противник может съесть следующим ходом.
static func threatened_crowned(b: BoardState, human: Callable) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if b.is_over():
		return cells
	for side in [BoardState.PLAYER, BoardState.ENEMY]:
		if not human.call(side):
			continue
		var crowned: PieceInstance = null
		for p in b.pieces:
			if p.side == side and p.is_crowned():
				crowned = p
		if crowned == null:
			continue
		var opp := BoardState.ENEMY if side == BoardState.PLAYER else BoardState.PLAYER
		for opp_piece in b.pieces:
			if opp_piece.side != opp:
				continue
			if MoveGen._piece_moves(b, opp_piece).any(func(m: Move) -> bool: return m.captured_id == crowned.id):
				cells.append_array(BoardState.footprint_at(crowned.data, crowned.pos))
				break
	return cells


## Обновить красную подсветку: коронованный под ударом — виньетка по краям и мигающая клетка.
func _update_danger() -> void:
	var cells := threatened_crowned(board, is_human)
	view.set_danger(cells)
	var on := not cells.is_empty()
	if on == _danger_on:
		return
	_danger_on = on
	var mat := _danger.material as ShaderMaterial
	_danger.visible = true
	var t := create_tween()
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("amount", v),
			mat.get_shader_parameter("amount") if mat.get_shader_parameter("amount") != null else 0.0,
			1.0 if on else 0.0, 0.35)
	if not on:
		t.tween_callback(_danger.hide)


## Фигура босса для его появления: вражеский коронованный (или любая вражеская).
func _boss_piece() -> PieceInstance:
	var any: PieceInstance = null
	for p in board.pieces:
		if p.side == BoardState.ENEMY:
			if p.is_crowned():
				return p
			if any == null:
				any = p
	return any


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
	var can_pass := false
	if not board.is_over() and board.pending_id != -1 and is_human(board.side_to_move):
		can_pass = MoveGen.get_all_moves(board, board.side_to_move).any(func(m: Move) -> bool: return m.is_pass)
		if not can_pass:
			%TurnLabel.text += " — надо съесть провокатора"
	%PassButton.visible = can_pass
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
	if not board.is_over():
		if limits.overtime:
			parts.append("Время вышло — бонуса за время не будет")
		# Счётчик ходов без взятий — когда до лимита осталось меньше половины.
		var quiet := limits.quiet_moves()
		if quiet >= MoveLimits.NO_CAPTURE_MOVES / 2:
			parts.append("Без взятий: %d из %d ходов" % [quiet, MoveLimits.NO_CAPTURE_MOVES])
	return "   ".join(parts)


func _update_timer() -> void:
	# Овертайм: вместо часов — сколько ходов осталось.
	if limits.overtime:
		%TimerLabel.text = "Ходов: %d" % maxi(0, limits.overtime_left)
		%TimerLabel.add_theme_color_override("font_color", Color(0.75, 0.08, 0.05))
		return
	var t := int(ceil(time_left))
	%TimerLabel.text = "%d:%02d" % [t / 60, t % 60]
	if time_left < 10.0:
		%TimerLabel.add_theme_color_override("font_color", Color(0.75, 0.08, 0.05))
	else:
		%TimerLabel.remove_theme_color_override("font_color")


## «В меню»: спросить. В забеге выход из боя — поражение (забег окончен), в тестовой партии — просто выход.
func _on_menu_pressed() -> void:
	if finished:
		return
	if setup.is_debug:
		%ExitConfirm.dialog_text = "Тестовая партия будет прервана."
		%ExitConfirm.ok_button_text = "В меню"
	else:
		%ExitConfirm.dialog_text = "Выход из боя засчитывается как поражение — забег закончится."
		%ExitConfirm.ok_button_text = "Сдаться"
	%ExitConfirm.popup_centered()


func _exit_to_menu() -> void:
	if finished:
		return
	if not setup.is_debug:
		board.winner = BoardState.ENEMY
		_finish("exit")  # экран поражения, оттуда — в меню или новый забег
		return
	finished = true
	if ai != null:
		ai.cancel()
		ai = null
	Screens.go(self, Screens.MAIN_MENU)


func _on_debug_win_pressed() -> void:
	board.winner = BoardState.PLAYER
	_finish("debug")


func _on_debug_lose_pressed() -> void:
	board.winner = BoardState.ENEMY
	_finish("debug")


## Цвет экрана по анте: фон, каменная плита, медальон, свиток и клетки доски.
func _apply_ante_theme() -> void:
	var theme_colors := AnteTheme.of(setup.ante)
	AnteTheme.dress_background($Background, setup.ante)
	Music.play("boss" if setup.boss != null else "battle")
	$Layout/Slab.material = AnteTheme.material(setup.ante, AnteTheme.SLAB_AMOUNT)
	$Layout/Medallion.material = AnteTheme.material(setup.ante, AnteTheme.MEDALLION_AMOUNT)
	%MenuButton.material = AnteTheme.material(setup.ante, AnteTheme.BUTTON_AMOUNT)
	# Материал узла не переходит на детей: текст свитка не перекрашивается.
	$Layout/Scroll.material = AnteTheme.material(setup.ante, AnteTheme.PARCHMENT_AMOUNT)
	view.light_color = theme_colors.light
	view.dark_color = theme_colors.dark
	view.queue_redraw()
