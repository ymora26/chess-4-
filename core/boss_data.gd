class_name BossData
extends ArmyData
## Босс: войско + имя, описание, дроп в магазин и особые правила.

@export_multiline var description: String = ""
## Одна фраза на карточке появления босса в начале боя (BossIntro).
@export var intro_line: String = ""

@export_group("Дроп в магазин")
## Уникальные фигуры босса: после победы они занимают первые слоты магазина.
@export var drop_pieces: Array[PieceData] = []
## Сколько слотов магазина занимает дроп: случайно от min до max (Грю — 1–3, Дндшник — 3).
@export_range(0, 3) var drop_slots_min: int = 1
@export_range(0, 3) var drop_slots_max: int = 1
## Каждая фигура дропа — со случайным подходящим ей заклинанием (кони Дндшника).
@export var drop_with_spell: bool = false
## Дроп — карточки случайных заклинаний (Гарик) вместо фигур: занимают drop_slots_min..max слотов.
## Заклинания могут повторяться.
@export var drop_spells: bool = false

@export_group("Войско под игрока (Ардан)")
## Войско подбирается под материал игрока: коронованный всегда, остальные записи берутся
## по порядку списка (первые — самые важные), пока сумма не превысит материал игрока.
@export var match_player_material: bool = false

@export_group("Идеальный ход (Ардан)")
## Каждый N-й ход босса считается с умом perfect_level. 0 — правила нет.
@export_range(0, 10) var perfect_every: int = 0
@export_range(1, 100) var perfect_level: int = 100


## Записи войска для партии против игрока с материалом player_material (без коронованного).
func entries_for(player_material: int) -> Array[ArmyEntry]:
	if not match_player_material:
		return entries
	var result: Array[ArmyEntry] = []
	var total := 0
	for e in entries:
		if e.status != null and e.status.id == &"crowned":
			result.append(e)
			continue
		var cost := e.piece.cost + (e.spell.cost if e.spell != null else 0) + (e.status.cost if e.status != null else 0)
		if total + cost <= player_material:
			total += cost
			result.append(e)
	return result
