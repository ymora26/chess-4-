class_name ArmyData
extends Resource
## Войско врага для одного блайнда (res://data/armies/*.tres).
## На каждый блайнд может быть несколько вариантов — в забеге выбирается случайный.
## Не забудьте добавить новое войско в res://data/army_library.tres.

enum Blind { SMALL, BIG, BOSS }

@export var display_name: String = ""
@export_range(1, 3) var ante: int = 1
@export var blind: Blind = Blind.SMALL
## Ум ИИ, 1–100.
@export_range(1, 100) var ai_level: int = 20
## Значок в медальоне над доской. Пусто — заглушка по типу блайнда (малый/большой/босс).
@export var icon: Texture2D
## Расстановка в 2 верхних рядах (ряд 0 — самый верхний).
@export var entries: Array[ArmyEntry] = []


## Материал войска (без коронованного) — для сверки с таблицей баланса.
func material() -> int:
	var total := 0
	for e in entries:
		if e.status != null and e.status.id == &"crowned":
			continue
		total += e.piece.cost + (e.spell.cost if e.spell != null else 0) + (e.status.cost if e.status != null else 0)
	return total
