extends Node
## Состояние забега. Автозагрузка «RunState».
## На этапе 1 — только анте/блайнд/деньги для переходов между экранами.
## Войско, яйцо инкубатора и т.д. появятся на этапе 6.

enum Blind { SMALL, BIG, BOSS }

const ANTE_COUNT := 3
const BLIND_NAMES := {
	Blind.SMALL: "Малый блайнд",
	Blind.BIG: "Большой блайнд",
	Blind.BOSS: "Босс",
}

var ante: int = 1
var blind: Blind = Blind.SMALL
var money: int = 0:
	set(value):
		money = value
		GameEvents.money_changed.emit(money)
var last_battle_won: bool = false
var run_active: bool = false


func start_new_run() -> void:
	ante = 1
	blind = Blind.SMALL
	money = 0
	last_battle_won = false
	run_active = true
	GameEvents.run_started.emit()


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


func blind_name() -> String:
	return BLIND_NAMES[blind]


func stage_title() -> String:
	return "Анте %d / %d — %s" % [ante, ANTE_COUNT, blind_name()]
