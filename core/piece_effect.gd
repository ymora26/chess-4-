class_name PieceEffect
extends Resource
## Базовый класс эффекта заклинания или статуса.
## Эффект подписан на события партии: переопределите нужные методы.
## События рассылаются ВСЕМ эффектам на доске; holder — фигура, на которой висит эффект.
## Эффект не хранит состояние (один ресурс на все копии доски) — всё состояние в BoardState/PieceInstance.


## Ход сделан (фигура уже на новой клетке).
func on_move(_board: BoardState, _holder: PieceInstance, _move: Move) -> void:
	pass


## attacker съел victim.
func on_capture(_board: BoardState, _holder: PieceInstance, _attacker: PieceInstance, _victim: PieceInstance) -> void:
	pass


## Фигура погибла (уже снята с доски).
func on_death(_board: BoardState, _holder: PieceInstance, _dead: PieceInstance, _killer: PieceInstance) -> void:
	pass


## Начался ход стороны side.
func on_turn_start(_board: BoardState, _holder: PieceInstance, _side: int) -> void:
	pass


## Может ли attacker съесть victim (каменная и т.п.). По умолчанию — да.
func allows_capture(_board: BoardState, _holder: PieceInstance, _attacker: PieceInstance, _victim: PieceInstance) -> bool:
	return true


## Сколько дополнительных ходов за ход даёт эффект фигуре-носителю (кристальная — 1).
func extra_moves_per_turn(_holder: PieceInstance) -> int:
	return 0


## Если противник может съесть носителя — обязан ли он это сделать (провокатор).
func is_forced_target(_board: BoardState, _holder: PieceInstance) -> bool:
	return false
