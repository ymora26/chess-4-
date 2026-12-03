class_name StoneEffect
extends PieceEffect
## Каменная: носителя не может съесть фигура с меньшей общей стоимостью.


func allows_capture(_board: BoardState, holder: PieceInstance, attacker: PieceInstance, victim: PieceInstance) -> bool:
	if victim != holder:
		return true
	return attacker.total_cost() >= victim.total_cost()
