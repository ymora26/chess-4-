class_name ShopState
extends RefCounted
## Магазин после победы: товары и переброс. Деньги и войско меняет RunState.

var pool: ShopPool
var pieces: Array[PieceData]
var rng: RandomNumberGenerator
var items: Array[ShopItem] = []
## Сколько раз уже перебрасывали в этом магазине.
var rerolls: int = 0


func _init(shop_pool: ShopPool, piece_list: Array[PieceData], random: RandomNumberGenerator) -> void:
	pool = shop_pool
	pieces = piece_list
	rng = random
	for i in pool.slot_count:
		items.append(random_item())


## Цена следующего переброса: 3, 5, 7…
func reroll_price() -> int:
	return pool.reroll_base + pool.reroll_step * rerolls


## Перебросить товары. Дроп босса (если ещё не куплен) остаётся на месте.
func reroll() -> void:
	for i in items.size():
		if not (items[i].is_drop and not items[i].sold):
			items[i] = random_item()
	rerolls += 1


## Дроп босса: уникальные фигуры заменяют первые слоты.
func apply_boss_drop(boss: BossData) -> void:
	if boss == null or boss.drop_pieces.is_empty() or boss.drop_slots <= 0:
		return
	var n := boss.drop_slots
	if rng.randf() < boss.drop_all_slots_chance:
		n = items.size()
	for i in mini(n, items.size()):
		var item := ShopItem.make_piece(pick(boss.drop_pieces))
		item.is_drop = true
		items[i] = item


func random_item() -> ShopItem:
	if not pool.statuses.is_empty() and rng.randf() < pool.status_chance:
		return ShopItem.make_status(pick(pool.statuses))
	var total := pool.piece_weight + pool.spell_weight + pool.piece_spell_weight
	var r := rng.randf() * total
	if r < pool.piece_weight or pool.spells.is_empty():
		return ShopItem.make_piece(pick(pieces))
	if r < pool.piece_weight + pool.spell_weight:
		return ShopItem.make_spell(pick(pool.spells))
	return random_piece_with_spell(pieces, pool.spells, rng)


## Случайная фигура со случайным подходящим ей заклинанием (магазин, яйцо инкубатора).
static func random_piece_with_spell(piece_list: Array, spell_list: Array, random: RandomNumberGenerator) -> ShopItem:
	var p: PieceData = piece_list[random.randi_range(0, piece_list.size() - 1)]
	var fits: Array = []
	for s in spell_list:
		if Loadout.spell_error(p, s, null) == "":
			fits.append(s)
	if fits.is_empty():
		return ShopItem.make_piece(p)
	return ShopItem.make_piece(p, fits[random.randi_range(0, fits.size() - 1)])


func pick(arr: Array) -> Variant:
	return arr[rng.randi_range(0, arr.size() - 1)]
