class_name HeirEffect
extends PieceEffect
## Наследник: когда погибает коронованный своей стороны, корона переходит к наследнику.


func on_death(board: BoardState, holder: PieceInstance, dead: PieceInstance, _killer: PieceInstance) -> void:
	if dead == holder or dead.side != holder.side or not dead.is_crowned():
		return
	if board.get_piece(holder.id) != holder:
		return  # наследник сам уже не на доске
	holder.status = dead.status  # тот же ресурс «Коронованный»
