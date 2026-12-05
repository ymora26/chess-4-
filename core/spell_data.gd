class_name SpellData
extends Resource
## Заклинание (одно на фигуру): кристальная, каменная, конский шаг. res://data/spells/*.tres
## Наполнится на этапе 5.

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## Добавка к общей стоимости фигуры.
@export var cost: int = 0
@export var icon: Texture2D
## Дополнительные ходы (конский шаг).
@export var extra_moves: Array[MoveRule] = []
@export var effect: PieceEffect
## Если фигура погибнет — навсегда исчезает из войска (кристальная).
@export var lost_on_death: bool = false

@export_group("Ограничения")
## Нельзя наложить на коронованного (кристальная).
@export var forbid_crowned: bool = false
## Нельзя наложить на наследника (каменная: наследник может стать коронованным).
@export var forbid_heir: bool = false
## Только для фигур с общей стоимостью (без этого заклинания) не больше этого числа. -1 — без ограничения.
@export var max_base_cost: int = -1
