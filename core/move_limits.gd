class_name MoveLimits
extends RefCounted
## Защита от бесконечной партии. Конец таймера бой не заканчивает (только бонуса за время не будет):
## начинается овертайм — у игрока ещё OVERTIME_MOVES ходов. А если NO_CAPTURE_MOVES ходов подряд
## (каждой стороны) никто никого не съел — тоже конец. В обоих случаях побеждает больший материал.

const OVERTIME_MOVES := 15
const NO_CAPTURE_MOVES := 20

var overtime := false
## Сколько ходов игрока осталось в овертайме.
var overtime_left := OVERTIME_MOVES
## Сколько ходов (сторон по очереди) подряд прошло без взятий.
var quiet_turns := 0


func start_overtime() -> void:
	if not overtime:
		overtime = true
		overtime_left = OVERTIME_MOVES


## Ход стороны закончился (вместе со вторым ходом кристальной). captured — было ли взятие за этот ход.
## true — лимит исчерпан, партию решает материал.
func on_turn_end(side: int, captured: bool) -> bool:
	quiet_turns = 0 if captured else quiet_turns + 1
	if overtime and side == BoardState.PLAYER:
		overtime_left -= 1
	return reached()


func reached() -> bool:
	return quiet_turns >= NO_CAPTURE_MOVES * 2 or (overtime and overtime_left <= 0)


## Полных ходов без взятий (пара «белые + чёрные» = 1).
func quiet_moves() -> int:
	return quiet_turns / 2