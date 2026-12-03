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
