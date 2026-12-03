extends Node
## Состояние забега. Автозагрузка «RunState».
## Войско, яйцо инкубатора и т.д. появятся на этапе 6.

enum Blind { SMALL, BIG, BOSS }

## Все фигуры игры (выбор превращения, позже — магазин).
const PIECES: PieceLibrary = preload("res://data/piece_library.tres")
const ANTE_COUNT := 3
const BLIND_NAMES := {
	Blind.SMALL: "Малый блайнд",
	Blind.BIG: "Большой блайнд",
	Blind.BOSS: "Босс",
}
## Таймер партии в минутах: [анте][блайнд].
const TIMER_MINUTES := [
	[3, 4, 5],
	[4, 5, 6],
	[5, 6, 7],
]
## Ум ИИ врага: [анте][блайнд]. Временный — на этапе 6 берётся из ArmyData.
const AI_LEVELS := [
	[10, 20, 35],
	[30, 45, 60],
	[55, 70, 90],
]

var ante: int = 1
var blind: Blind = Blind.SMALL
var money: int = 0:
	set(value):
		money = value
		GameEvents.money_changed.emit(money)
var last_battle_won: bool = false
var run_active: bool = false

## Текущая (или последняя) партия.
var battle: BattleSetup
## Итог последней партии: {won, winner, reason, player_material, enemy_material, time_left, time_limit}.
var last_result: Dictionary = {}


func start_new_run() -> void:
	ante = 1
	blind = Blind.SMALL
	money = 0
	last_battle_won = false
	run_active = true
	GameEvents.run_started.emit()


## Подготовить партию текущего блайнда забега.
func start_run_battle() -> void:
	battle = BattleFactory.starter_battle(board_size())
	battle.title = stage_title()
	battle.time_limit = time_limit_seconds()
	battle.enemy_ai_level = AI_LEVELS[ante - 1][blind]


## Тестовая партия из меню.
func start_debug_battle(setup: BattleSetup) -> void:
	battle = setup


## Партия закончилась (вызывает экран партии).
func finish_battle(result: Dictionary) -> void:
	last_result = result
	if battle != null and battle.is_debug:
		GameEvents.battle_finished.emit(result.won)
		return
	report_battle_result(result.won)


func report_battle_result(won: bool) -> void:
	last_battle_won = won
	GameEvents.battle_finished.emit(won)
	if not won:
		run_active = false
		GameEvents.run_ended.emit(false)
	elif is_run_complete():
		run_active = false
		GameEvents.run_ended.emit(true)


## Победа над боссом последнего анте.
func is_run_complete() -> bool:
	return last_battle_won and ante == ANTE_COUNT and blind == Blind.BOSS


func advance_blind() -> void:
	if blind == Blind.BOSS:
		ante += 1
		blind = Blind.SMALL
	else:
		blind = (blind + 1) as Blind


## Размер доски: анте 1 — 6, анте 2 — 7, анте 3 — 8.
func board_size() -> int:
	return 5 + ante


func time_limit_seconds() -> float:
	return TIMER_MINUTES[ante - 1][blind] * 60.0


func blind_name() -> String:
	return BLIND_NAMES[blind]


func stage_title() -> String:
	return "Анте %d / %d — %s" % [ante, ANTE_COUNT, blind_name()]
