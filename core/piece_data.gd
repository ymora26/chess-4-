class_name PieceData
extends Resource
## Тип фигуры. Создаётся и правится в инспекторе (res://data/pieces/*.tres).
## Новая фигура = новый .tres, скрипт не нужен, если ход описывается правилами MoveRule.

@export var id: StringName
@export var display_name: String = ""
## Как ходит — текст для панели информации.
@export_multiline var description: String = ""
@export var cost: int = 1
@export var moves: Array[MoveRule] = []

@export_group("Особые правила")
## Флюгер: все правила хода поворачиваются по направлению фигуры,
## после хода самой фигуры направление поворачивается на 90° по часовой.
@export var rotating_direction: bool = false
## Если задано — фигура превращается на последней горизонтали.
## Это фигура по умолчанию (ИИ всегда выбирает её); игрок может выбрать любую.
@export var promotion_default: PieceData
## Групповой шаг (миньон): шаг вперёд — только вместе со всеми такими фигурами своей стороны,
## одним ходом. Сам шаг в moves не пишется — его добавляет MoveGen.
@export var group_step: bool = false
## Дндшник: в начале каждого хода своей стороны бросает кубик и ходит как случайная фигура
## из этого списка. До первого броска ходит по своим moves.
@export var random_forms: Array[PieceData] = []
## Ардан: ходит по очереди как фигуры из списка, меняя их после каждого своего хода
## (пешка → ферзь → пешка…). Начинает с первой.
@export var cycle_forms: Array[PieceData] = []

@export_group("Графика")
@export var texture_white: Texture2D
@export var texture_black: Texture2D


func can_promote() -> bool:
	return promotion_default != null


func has_random_form() -> bool:
	return not random_forms.is_empty()


func get_texture(side: int) -> Texture2D:
	return texture_white if side == BoardState.PLAYER else texture_black
