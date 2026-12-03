class_name ArmyEntry
extends Resource
## Одна фигура в расстановке войска врага.

@export var piece: PieceData
## Клетка в рядах владельца: x — столбец слева направо, y — ряд: 0 — задний (край доски), 1 — передний.
@export var cell: Vector2i = Vector2i.ZERO
@export var spell: SpellData
@export var status: StatusData
