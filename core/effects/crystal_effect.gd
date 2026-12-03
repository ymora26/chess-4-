class_name CrystalEffect
extends PieceEffect
## Кристальная: фигура делает 2 хода за ход (второй — по желанию).
## Гибель = фигура навсегда исчезает из войска (учитывается в забеге).


func extra_moves_per_turn(_holder: PieceInstance) -> int:
	return 1
