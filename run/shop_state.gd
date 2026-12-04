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


## Перебросить товары. Меняются все слоты, в том числе некупленный дроп босса.
func reroll() -> void:
	for i in items.size():
		items[i] = random_item()
	rerolls += 1


## Дроп босса: уникальные фигуры заменяют первые слоты (сколько — случайно от min до max).
func apply_boss_drop(boss: BossData) -> void:
	if boss == null or boss.drop_slots_max <= 0:
		return
	if boss.drop_spells:
		if pool.spells.is_empty():
			return
	elif boss.drop_pieces.is_empty():
		return
	var n := rng.randi_range(boss.drop_slots_min, maxi(boss.drop_slots_min, boss.drop_slots_max))
	for i in mini(n, items.size()):
		var item: ShopItem
		if boss.drop_spells:
			item = ShopItem.make_spell(pick(pool.spells))
		elif boss.drop_with_spell:
			item = random_piece_with_spell(boss.drop_pieces, pool.spells, rng)
		else:
			item = ShopItem.make_piece(pick(boss.drop_pieces))
		item.is_drop = true
		items[i] = item


func random_item() -> ShopItem:
	if not pool.statuses.is_empty() and rng.randf() < pool.status_chance:
		return ShopItem.make_status(pick_status())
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
	var fits := Loadout.fitting_spells(p, spell_list)
	if fits.is_empty():
		return ShopItem.make_piece(p)
	return ShopItem.make_piece(p, fits[random.randi_range(0, fits.size() - 1)])


## Случайный статус с учётом shop_weight (провокатор частый, наследник редкий).
func pick_status() -> StatusData:
	var total := 0.0
	for s in pool.statuses:
		total += s.shop_weight
	var r := rng.randf() * total
	for s in pool.statuses:
		r -= s.shop_weight
		if r < 0.0:
			return s
	return pool.statuses[pool.statuses.size() - 1]


func pick(arr: Array) -> Variant:
	return arr[rng.randi_range(0, arr.size() - 1)]
