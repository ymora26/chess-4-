class_name ProvocateurEffect
extends PieceEffect
## Провокатор: если вражеская фигура может его съесть, враг обязан сделать такое взятие.


func is_forced_target(_board: BoardState, _holder: PieceInstance) -> bool:
	return true
