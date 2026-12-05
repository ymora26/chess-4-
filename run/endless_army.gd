class_name EndlessArmy
## Бесконечный режим: войско врага собирается под материал игрока.
## Материал врага = материал игрока × (1 + MATERIAL_GROWTH × волна), ум ИИ растёт с каждой волной.
## Каждая 3-я волна — случайный босс, его войско добирается до того же материала обычными фигурами.

const MATERIAL_GROWTH := 0.06
const AI_BASE := 60
const AI_STEP := 5
## Шанс заклинания у фигуры: растёт с волной до SPELL_CHANCE_MAX.
const SPELL_CHANCE_BASE := 0.15
const SPELL_CHANCE_STEP := 0.04
const SPELL_CHANCE_MAX := 0.6
## С этой волны у врага бывает наследник.
const HEIR_FROM_WAVE := 4

const KING: PieceData = preload("res://data/pieces/king.tres")
const CROWNED: StatusData = preload("res://data/statuses/crowned.tres")
const HEIR: StatusData = preload("res://data/statuses/heir.tres")


static func target_material(player_material: int, wave: int) -> int:
	return roundi(player_material * (1.0 + MATERIAL_GROWTH * wave))


static func ai_level(wave: int) -> int:
	return mini(100, AI_BASE + AI_STEP * wave)


static func entry_cost(e: ArmyEntry) -> int:
	if e.status != null and e.status.id == &"crowned":
		return 0  # коронованный в материал не входит (как в BattleSetup.player_material)
	return e.piece.cost + (e.spell.cost if e.spell != null else 0) + (e.status.cost if e.status != null else 0)


## Записи босса, сдвинутые к центру доски шириной width (боссы 1–2 этапа рассчитаны на доску поуже).
static func centered(entries: Array[ArmyEntry], boss_ante: int, width: int) -> Array[ArmyEntry]:
	var shift := maxi(0, (width - (5 + boss_ante)) / 2)
	var result: Array[ArmyEntry] = []
	for e in entries:
		var c := ArmyEntry.new()
		c.piece = e.piece
		c.cell = e.cell + Vector2i(shift, 0)
		c.spell = e.spell
		c.status = e.status
		c.random_spell = e.random_spell
		result.append(c)
	return result


## Войско врага: base (босс или пусто) + обычные фигуры, пока материал не дойдёт до target.
## Врагу два ряда: y = 0 — задний, y = 1 — передний (пешки впереди).
static func build(base: Array[ArmyEntry], target: int, width: int, wave: int,
		pieces: Array, spells: Array, rng: RandomNumberGenerator) -> Array[ArmyEntry]:
	var result: Array[ArmyEntry] = base.duplicate()
	var taken := {}
	var total := 0
	var has_crown := false
	var has_heir := false
	for e in result:
		for c in BoardState.footprint_at(e.piece, e.cell):
			taken[c] = true
		total += entry_cost(e)
		if e.status != null and e.status.id == &"crowned":
			has_crown = true
		if e.status != null and e.status.id == &"heir":
			has_heir = true
	if not has_crown:
		var king := ArmyEntry.new()
		king.piece = KING
		king.status = CROWNED
		king.cell = _free_cell(taken, width, 0, rng, true)
		if king.cell.x < 0:
			return result
		taken[king.cell] = true
		result.append(king)
	var pool: Array[PieceData] = []
	for p in pieces:
		if p.id != &"king" and not p.big and p.cost > 0:
			pool.append(p)
	var spell_chance := minf(SPELL_CHANCE_MAX, SPELL_CHANCE_BASE + SPELL_CHANCE_STEP * wave)
	var queens := 0
	var max_queens := 1 + wave / 4
	for i in 64:
		var left := target - total
		if left <= 0:
			break
		var options: Array[PieceData] = []
		for p in pool:
			if p.cost <= left and not (p.id == &"queen" and queens >= max_queens):
				options.append(p)
		if options.is_empty():
			break
		var piece := _pick_weighted(options, rng)
		var pawnish := piece.id in [&"pawn", &"blot_pawn"]
		var cell := _free_cell(taken, width, 1 if pawnish else 0, rng, false)
		if cell.x < 0:
			break
		var e := ArmyEntry.new()
		e.piece = piece
		e.cell = cell
		var spent := piece.cost
		if rng.randf() < spell_chance:
			var fits: Array[SpellData] = []
			for s in Loadout.fitting_spells(piece, spells):
				if spent + s.cost <= left:
					fits.append(s)
			if not fits.is_empty():
				e.spell = fits[rng.randi_range(0, fits.size() - 1)]
				spent += e.spell.cost
		if not has_heir and wave >= HEIR_FROM_WAVE and not pawnish and spent + HEIR.cost <= left \
				and rng.randf() < 0.5 and Loadout.spell_error(piece, e.spell, HEIR) == "":
			e.status = HEIR
			spent += HEIR.cost
			has_heir = true
		taken[cell] = true
		total += spent
		result.append(e)
		if piece.id == &"queen":
			queens += 1
	return result


## Чем дороже фигура, тем вероятнее (иначе войско было бы из одних пешек).
static func _pick_weighted(options: Array[PieceData], rng: RandomNumberGenerator) -> PieceData:
	var sum := 0.0
	for p in options:
		sum += p.cost
	var r := rng.randf() * sum
	for p in options:
		r -= p.cost
		if r < 0.0:
			return p
	return options[options.size() - 1]


## Свободная клетка в ряду row (если ряд занят — в другом). central — ближе к центру (для короля).
## Vector2i(-1, -1) — мест нет.
static func _free_cell(taken: Dictionary, width: int, row: int, rng: RandomNumberGenerator, central: bool) -> Vector2i:
	for r in [row, 1 - row]:
		var free: Array[Vector2i] = []
		for x in width:
			var c := Vector2i(x, r)
			if taken.has(c):
				continue
			if central and absi(x * 2 + 1 - width) > 3:
				continue
			free.append(c)
		if free.is_empty() and central:
			return _free_cell(taken, width, row, rng, false)
		if not free.is_empty():
			return free[rng.randi_range(0, free.size() - 1)]
	return Vector2i(-1, -1)
