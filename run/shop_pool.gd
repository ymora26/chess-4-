class_name ShopPool
extends Resource
## Что и как часто бывает в магазине и инкубаторе (res://data/shop_pool.tres).
## Фигуры берутся из библиотеки фигур.

## Заклинания для продажи и для яиц.
@export var spells: Array[SpellData] = []
## Карточки статусов, которые иногда попадаются как товар.
@export var statuses: Array[StatusData] = []

@export_group("Товары")
@export var slot_count: int = 3
## Шанс, что слот будет карточкой статуса (иначе — по весам ниже).
@export_range(0.0, 1.0) var status_chance: float = 0.15
@export var piece_weight: float = 50.0
@export var spell_weight: float = 30.0
@export var piece_spell_weight: float = 20.0

@export_group("Переброс")
@export var reroll_base: int = 3
@export var reroll_step: int = 2
