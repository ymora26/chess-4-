class_name BossData
extends ArmyData
## Босс: войско + имя, описание, дроп в магазин. Особые правила появятся на этапе 8.

@export_multiline var description: String = ""

@export_group("Дроп в магазин")
## Уникальные фигуры босса: после победы одна из них заменяет слот 1 магазина.
@export var drop_pieces: Array[PieceData] = []
## Сколько слотов магазина занимает дроп (Грю — 2).
@export_range(0, 3) var drop_slots: int = 1
## Шанс, что дроп займёт все 3 слота (Грю — 0.15).
@export_range(0.0, 1.0) var drop_all_slots_chance: float = 0.0
