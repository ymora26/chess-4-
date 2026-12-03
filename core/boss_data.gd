class_name BossData
extends ArmyData
## Босс: войско + имя, описание, дроп в магазин и особые правила.

@export_multiline var description: String = ""

@export_group("Дроп в магазин")
## Уникальные фигуры босса: после победы они занимают первые слоты магазина.
@export var drop_pieces: Array[PieceData] = []
## Сколько слотов магазина занимает дроп: случайно от min до max (Грю — 1–3, Дндшник — 3).
@export_range(0, 3) var drop_slots_min: int = 1
@export_range(0, 3) var drop_slots_max: int = 1
## Каждая фигура дропа — со случайным подходящим ей заклинанием (кони Дндшника).
@export var drop_with_spell: bool = false

@export_group("Идеальный ход (Ардан)")
## Каждый N-й ход босса считается с умом perfect_level. 0 — правила нет.
@export_range(0, 10) var perfect_every: int = 0
@export_range(1, 100) var perfect_level: int = 100
