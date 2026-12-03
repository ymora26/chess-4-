extends Control
## Экран партии: связывает модель (BoardState) с картинкой (BoardView) и кликами игрока.
## Пока за врага тоже ходит человек (игра за обе стороны); ИИ — этап 4.

const REASON_TEXT := {
	"crowned": "Съеден коронованный",
	"time": "Время вышло — победа по материалу",
	"no_moves": "Нет ходов — победа по материалу",
	"debug": "Отладка",
}

## Сколько секунд показывать итог на доске перед экраном результата.
@export var end_pause := 1.5

var board: BoardState
var setup: BattleSetup
var time_left: float = 0.0
var selected: PieceInstance
var selected_moves: Array[Move] = []
var busy := false
var finished := false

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
	%EndLabel.hide()
	%DebugBar.visible = not setup.is_debug
	view.set_board(board)
	view.cell_clicked.connect(_on_cell_clicked)
	_update_hud()
	GameEvents.battle_started.emit()


func _process(delta: float) -> void:
	if finished:
		return
	# Таймер идёт только во время хода игрока.
	if board.side_to_move == BoardState.PLAYER:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			board.winner = Rules.winner_by_material(board)
			_finish("time")
	_update_timer()


func is_human(side: int) -> bool:
	return side == BoardState.PLAYER or setup.enemy_is_human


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
	info.show_piece(p)
	view.show_selection(p.pos, selected_moves, p.side == board.side_to_move)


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
	var reason := ""
	if board.is_over():
		reason = "crowned"
	elif Rules.check_no_moves(board):
		reason = "no_moves"
	await view.animate_move(m)
	if board.get_piece(m.piece_id) != null:
		info.show_piece(board.get_piece(m.piece_id))
	busy = false
	_update_hud()
	if reason != "":
		_finish(reason)


func _finish(reason: String) -> void:
	if finished:
		return
	finished = true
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
		%TurnLabel.text = "Ход: белые (вы)" if board.side_to_move == BoardState.PLAYER else "Ход: чёрные (враг)"
	%MaterialLabel.text = "Материал: %d : %d" % [board.material(BoardState.PLAYER), board.material(BoardState.ENEMY)]
	_update_timer()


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
