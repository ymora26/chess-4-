extends Node
## Состояние забега. Автозагрузка «RunState».
## Войско игрока, карточки статусов, деньги, анте/блайнд, текущий противник.

enum Blind { SMALL, BIG, BOSS }

## Все фигуры игры (выбор превращения, позже — магазин).
const PIECES: PieceLibrary = preload("res://data/piece_library.tres")
## Все войска врагов.
const ARMIES: ArmyLibrary = preload("res://data/army_library.tres")
const CROWNED: StatusData = preload("res://data/statuses/crowned.tres")
## Что продаётся в магазине и что бывает в яйце.
const SHOP_POOL: ShopPool = preload("res://data/shop_pool.tres")

const ANTE_COUNT := 3
const BLIND_NAMES := {
	Blind.SMALL: "Малая партия",
	Blind.BIG: "Большая партия",
	Blind.BOSS: "Босс",
}
## Таймер партии в секундах: [анте][блайнд]. Идёт только во время хода игрока.
const TIMER_SECONDS := [
	[40, 50, 60],
	[60, 75, 90],
	[90, 105, 120],
]
## Сколько рядов доски занимает войско.
const ARMY_ROWS := 2
## Дополнительные места буфера сверх 2 рядов: туда попадают фигуры из магазина и яйца,
## когда ряды заняты. Не расставленные к началу боя фигуры исчезают.
const EXTRA_BUFFER_SLOTS := 3

var ante: int = 1
var blind: Blind = Blind.SMALL
var money: int = 0:
	set(value):
		money = value
		GameEvents.money_changed.emit(money)
var last_battle_won: bool = false
## Забег пройден (побеждён босс последнего анте).
var run_won: bool = false
var run_active: bool = false
## Бесконечный режим (после победы над последним боссом): волны врагов под материал игрока.
var endless: bool = false
## Номер ближайшей волны (с 1). Каждая 3-я — босс.
var wave: int = 0
## Последнее поражение в бесконечном режиме побило рекорд.
var endless_new_record: bool = false

## Войско игрока.
var army: Array[ArmyPiece] = []
## Неиспользованные карточки статусов (одноразовые, покупаются в магазине; одинаковые могут повторяться).
var status_cards: Array[StatusData] = []
## Неиспользованные карточки заклинаний (одноразовые, покупаются в магазине).
var spell_cards: Array[SpellData] = []
## Противник текущего блайнда (выбирается при входе в редактор войска).
var current_enemy: ArmyData
## Яйцо инкубатора: выдаётся в начале каждого анте, вылупляется после победы над боссом.
var has_egg: bool = false
## Вылупилась из яйца, но в рядах нет места: ждёт, пока игрок продаст фигуру (в бой нельзя).
var waiting_piece: ArmyPiece
## Магазин после последней победы.
var shop: ShopState
## Случайность забега (магазин, яйца). В тестах можно задать seed.
var rng := RandomNumberGenerator.new()

## Текущая (или последняя) партия.
var battle: BattleSetup
## Итог последней партии: {won, winner, reason, reason_text, player_material, enemy_material, time_left, time_limit, lost}.
var last_result: Dictionary = {}
## Идёт бой забега (между start_run_battle и finish_battle). Бой, прерванный закрытием игры,
## засчитывается как поражение: такое сохранение продолжить нельзя (см. save_abandoned_battle).
var in_battle: bool = false
## Файл сохранения забега и автосохранение (в тестах выключено, чтобы не трогать сохранение игрока).
var save_path := "user://run_save.cfg"
var autosave_enabled := true


func start_new_run() -> void:
	ante = 1
	blind = Blind.SMALL
	money = 0
	last_battle_won = false
	run_won = false
	run_active = true
	endless = false
	wave = 0
	current_enemy = null
	has_egg = true
	waiting_piece = null
	shop = null
	rng.randomize()
	battle = null
	last_result = {}
	in_battle = false
	_make_starting_army()
	GameEvents.run_started.emit()


## Старт: король (коронованный), слон, конь, 3 пешки — по центру своих рядов.
func _make_starting_army() -> void:
	army.clear()
	status_cards.clear()
	spell_cards.clear()
	var c := board_size() / 2
	army.append(ArmyPiece.new(PIECES.get_by_id(&"knight"), Vector2i(c - 1, 0)))
	army.append(ArmyPiece.new(PIECES.get_by_id(&"king"), Vector2i(c, 0), null, CROWNED))
	army.append(ArmyPiece.new(PIECES.get_by_id(&"bishop"), Vector2i(c + 1, 0)))
	for x in [c - 1, c, c + 1]:
		army.append(ArmyPiece.new(PIECES.get_by_id(&"pawn"), Vector2i(x, 1)))


# --- Войско ------------------------------------------------------------------

## Лимит войска = 2 ряда доски.
func army_limit() -> int:
	return ARMY_ROWS * board_size()


func piece_at_slot(slot: Vector2i) -> ArmyPiece:
	for ap in army:
		if ap.slot == slot:
			return ap
	return null


func reserve() -> Array[ArmyPiece]:
	var result: Array[ArmyPiece] = []
	for ap in army:
		if not ap.is_placed():
			result.append(ap)
	return result


## Переставить фигуру на клетку (или в запас). Если клетка занята — фигуры меняются местами.
func move_piece(ap: ArmyPiece, slot: Vector2i) -> void:
	if slot != ArmyPiece.RESERVE:
		var other := piece_at_slot(slot)
		if other != null and other != ap:
			other.slot = ap.slot
	ap.slot = slot


## Первая свободная клетка (сначала задний ряд) или RESERVE.
func free_slot() -> Vector2i:
	for row in ARMY_ROWS:
		for x in board_size():
			if piece_at_slot(Vector2i(x, row)) == null:
				return Vector2i(x, row)
	return ArmyPiece.RESERVE


## Сколько фигур всего может быть у игрока: 2 ряда + дополнительные места буфера.
func army_capacity() -> int:
	return army_limit() + EXTRA_BUFFER_SLOTS


## Есть ли место для новой фигуры (на свободной клетке или на дополнительном месте буфера).
func has_free_slot() -> bool:
	return army.size() < army_capacity()


## Фигуры, которые не поместятся на доску: столько исчезнет в начале боя, даже если всё расставить.
func overflow_count() -> int:
	return maxi(0, army.size() - army_limit())


## Добавить фигуру в войско (магазин, инкубатор): на первую свободную клетку, а если клетки заняты —
## на дополнительное место буфера (не расставленная к бою — исчезнет). Если места нет совсем — null.
func add_to_army(data: PieceData, spell: SpellData = null) -> ArmyPiece:
	if not has_free_slot():
		return null
	var ap := ArmyPiece.new(data, free_slot(), spell)
	army.append(ap)
	return ap


## Продать фигуру. Коронованного продать нельзя. Статус пропадает вместе с фигурой.
## Если вылупившаяся фигура ждёт места — она сразу встаёт на освободившуюся клетку.
func sell(ap: ArmyPiece) -> String:
	if ap.status == CROWNED:
		return "Коронованного продать нельзя"
	money += ap.sell_price()
	army.erase(ap)
	place_waiting_piece()
	return ""


## Поставить ждущую место вылупившуюся фигуру, если место появилось.
func place_waiting_piece() -> void:
	if waiting_piece != null and has_free_slot():
		waiting_piece.slot = free_slot()
		army.append(waiting_piece)
		waiting_piece = null


func status_holder(status: StatusData) -> ArmyPiece:
	for ap in army:
		if ap.status == status:
			return ap
	return null


## Использовать карточку статуса на фигуре. Карточка одноразовая — исчезает.
## Если этот статус уже был у другой фигуры — у неё он пропадает (статус переносится).
## Статусы не заменяют друг друга: у выбранной фигуры статуса быть не должно.
func use_status_card(ap: ArmyPiece, status: StatusData) -> String:
	if not status_cards.has(status):
		return "Нет такой карточки"
	if ap.status != null:
		return "У фигуры уже есть статус «%s» — статусы не заменяют друг друга" % ap.status.display_name
	var err := Loadout.status_error(ap.data, ap.spell, status)
	if err != "":
		return err
	var prev := status_holder(status)
	if prev != null:
		prev.status = null
	ap.status = status
	status_cards.erase(status)
	return ""


## Использовать карточку заклинания на фигуре. Карточка одноразовая; заклинания не заменяют друг друга.
func use_spell_card(ap: ArmyPiece, spell: SpellData) -> String:
	if not spell_cards.has(spell):
		return "Нет такой карточки"
	if ap.spell != null:
		return "У фигуры уже есть заклинание «%s» — заклинания не заменяют друг друга" % ap.spell.display_name
	var err := Loadout.spell_error(ap.data, spell, ap.status)
	if err != "":
		return err
	ap.spell = spell
	spell_cards.erase(spell)
	return ""


## Карточка из руки (данные перетаскивания StatusCard) на фигуру. Возвращает сообщение для игрока.
func use_card(ap: ArmyPiece, card: Dictionary) -> String:
	if card.get("spell") != null:
		var spell_err := use_spell_card(ap, card.spell)
		return spell_err if spell_err != "" else "%s получает «%s»" % [ap.data.display_name, card.spell.display_name]
	var err := use_status_card(ap, card.status)
	return err if err != "" else "%s теперь «%s»" % [ap.data.display_name, card.status.display_name]


# --- Магазин и инкубатор -----------------------------------------------------

func open_shop(boss: BossData = null) -> void:
	shop = ShopState.new(SHOP_POOL, PIECES.pieces, rng)
	shop.apply_boss_drop(boss)


## Купить товар. Фигура встаёт на свободную клетку или на дополнительное место буфера
## (если и там места нет — купить нельзя), карточки — в руку.
func buy(item: ShopItem) -> String:
	if item.sold:
		return "Уже куплено"
	if money < item.price():
		return "Не хватает монет: нужно %d" % item.price()
	var is_piece := item.kind == ShopItem.Kind.PIECE or item.kind == ShopItem.Kind.PIECE_SPELL
	if is_piece and not has_free_slot():
		return "Нет места ни в рядах, ни в буфере — сначала продайте фигуру"
	match item.kind:
		ShopItem.Kind.SPELL:
			spell_cards.append(item.spell)
		ShopItem.Kind.STATUS:
			status_cards.append(item.status)
		_:
			add_to_army(item.piece, item.spell)
	money -= item.price()
	item.sold = true
	return ""


func reroll_shop() -> String:
	if shop == null:
		return "Магазин закрыт"
	var price := shop.reroll_price()
	if money < price:
		return "Не хватает монет на переброс: нужно %d" % price
	money -= price
	shop.reroll()
	return ""


## Инкубатор: сколько лампочек горит — побед в этом анте (0–2; после босса яйцо вылупляется,
## в новом анте — новое яйцо и лампочки гаснут).
func incubator_lit() -> int:
	return int(blind)


## Подпись инкубатора в магазине и редакторе.
func incubator_text() -> String:
	if not has_egg:
		return "Инкубатор пуст — новое яйцо на следующем этапе"
	return "Инкубатор %d/3 — вылупится после босса" % (incubator_lit())


## Подсказка при наведении на инкубатор.
const INCUBATOR_TOOLTIP := "Инкубатор. В начале каждого этапа в него кладётся яйцо. Лампочки загораются за победы на этапе: малая партия, большая, босс. После победы над боссом из яйца вылупляется случайная фигура со случайным заклинанием."


## Яйцо вылупляется: случайная фигура со случайным заклинанием встаёт на свободную клетку
## или на дополнительное место буфера. Если места нет совсем — она ждёт (waiting_piece),
## пока игрок не продаст фигуру.
func hatch_egg() -> ArmyPiece:
	if not has_egg:
		return null
	has_egg = false
	return _hatch_piece()


func _hatch_piece() -> ArmyPiece:
	var item := ShopState.random_piece_with_spell(PIECES.pieces, SHOP_POOL.spells, rng)
	if has_free_slot():
		return add_to_army(item.piece, item.spell)
	waiting_piece = ArmyPiece.new(item.piece, ArmyPiece.RESERVE, item.spell)
	return waiting_piece


## Что мешает начать партию ("" — можно).
func army_error() -> String:
	if waiting_piece != null:
		return "Из яйца вылупилась фигура «%s», но нет места — продайте фигуру" % waiting_piece.title()
	var crowned := status_holder(CROWNED)
	if crowned != null and not crowned.is_placed():
		return "Коронованный должен стоять на доске"
	# Фигуры в буфере в бой не идут (и исчезнут) — проверяем только расставленные.
	var statuses: Array = []
	for ap in army:
		if not ap.is_placed():
			continue
		statuses.append(ap.status)
		var err := Loadout.spell_error(ap.data, ap.spell, ap.status)
		if err != "":
			return "%s: %s" % [ap.data.display_name, err]
	return Loadout.army_status_error(statuses)


# --- Партии ------------------------------------------------------------------

## Выбрать противника текущего блайнда (случайный из вариантов).
func pick_enemy() -> void:
	if endless:
		_pick_endless_enemy()
		return
	var options := ARMIES.candidates(ante, blind)
	if options.is_empty():
		push_error("Нет войск для анте %d, блайнд %d" % [ante, blind])
		current_enemy = null
		return
	current_enemy = options.pick_random()
	if not current_enemy is BossData:
		current_enemy = varied_army(current_enemy, rng)


## Бесконечный режим: на волне босса — случайный босс, иначе заготовка «Волна N»
## (само войско собирается в начале боя под материал игрока, см. EndlessArmy).
func _pick_endless_enemy() -> void:
	if blind == Blind.BOSS:
		var bosses: Array[BossData] = []
		for a in ARMIES.armies:
			if a is BossData:
				bosses.append(a)
		current_enemy = bosses[rng.randi_range(0, bosses.size() - 1)]
		return
	var a := ArmyData.new()
	a.display_name = "Волна %d" % wave
	a.ante = ante
	a.blind = int(blind) as ArmyData.Blind
	a.ai_level = EndlessArmy.ai_level(wave)
	current_enemy = a


## Перейти в бесконечный режим после победы над последним боссом: то же войско, деньги и карточки.
## Яйцо последнего этапа вылупляется, магазин — с дропом побеждённого босса. Возвращает вылупившуюся фигуру.
func start_endless() -> ArmyPiece:
	var boss := current_enemy as BossData
	endless = true
	wave = 1
	run_won = false
	run_active = true
	last_battle_won = false
	blind = Blind.SMALL
	var hatched: ArmyPiece = null
	if has_egg:
		hatched = _hatch_piece()
	has_egg = true
	current_enemy = null
	pick_enemy()
	open_shop(boss)
	return hatched


## Шанс, что у войска блайнда корона перейдёт с короля на другую фигуру.
const CROWN_MOVE_CHANCE := 0.5
## Шанс, что коронованный поменяется местами с другой клеткой заднего ряда.
const CROWN_SHIFT_CHANCE := 0.7


## Копия войска блайнда с непредсказуемой короной: иногда коронован не король (конь, слон,
## лучник, флюгер или ладья — без статуса и без заклинания),
## и коронованный часто стоит не в центре. Исходный ресурс не меняется.
static func varied_army(src: ArmyData, random: RandomNumberGenerator) -> ArmyData:
	var a := ArmyData.new()
	a.display_name = src.display_name
	a.ante = src.ante
	a.blind = src.blind
	a.ai_level = src.ai_level
	a.icon = src.icon
	var crown: ArmyEntry = null
	for e in src.entries:
		var c := ArmyEntry.new()
		c.piece = e.piece
		c.cell = e.cell
		c.spell = e.spell
		c.status = e.status
		c.random_spell = e.random_spell
		a.entries.append(c)
		if c.status != null and c.status.id == &"crowned":
			crown = c
	if crown == null:
		return a
	var crowned_status := crown.status
	if random.randf() < CROWN_MOVE_CHANCE:
		var options: Array[ArmyEntry] = []
		for e in a.entries:
			# Без заклинаний: иначе материал войска упал бы ещё и на цену заклинания.
			if e == crown or e.status != null or e.spell != null or e.random_spell or e.piece.big:
				continue
			if e.piece.cost < 3 or e.piece.cost > 5 or e.piece.group_step:
				continue
			options.append(e)
		if not options.is_empty():
			var to: ArmyEntry = options[random.randi_range(0, options.size() - 1)]
			crown.status = null
			to.status = crowned_status
			crown = to
	if random.randf() < CROWN_SHIFT_CHANCE:
		var width := 0
		for e in a.entries:
			width = maxi(width, e.cell.x + 1)
		width = maxi(width, 5 + src.ante)
		# Другая клетка заднего ряда: пустая или с фигурой (не пешкой — пешка сзади смотрится странно).
		var targets: Array[Vector2i] = []
		for x in width:
			var cell := Vector2i(x, 0)
			if cell == crown.cell:
				continue
			var other: ArmyEntry = null
			for e in a.entries:
				if e.cell == cell:
					other = e
			if other == null or not (other.piece.id in [&"pawn", &"blot_pawn"]):
				targets.append(cell)
		if not targets.is_empty():
			var target: Vector2i = targets[random.randi_range(0, targets.size() - 1)]
			for e in a.entries:
				if e.cell == target:
					e.cell = crown.cell  # меняются местами
					break
			crown.cell = target
	return a


## Имя противника для игрока: у босса — " — Имя", у блайнда пусто (игрок не должен знать, какое войско его ждёт).
func enemy_suffix() -> String:
	return " — " + current_enemy.display_name if current_enemy is BossData else ""


## Подготовить партию текущего блайнда забега: войско игрока против current_enemy.
func start_run_battle() -> void:
	if current_enemy == null:
		pick_enemy()
	shop = null  # бой начался — магазин этого блайнда закрыт
	# Не расставленные фигуры (в буфере) исчезают.
	var discarded := reserve()
	for ap in discarded:
		army.erase(ap)
	var n := board_size()
	var s := BattleSetup.new()
	s.size = Vector2i(n, n)
	s.title = stage_title() + enemy_suffix()
	s.stage_icon = stage_icon_for(current_enemy, blind)
	s.ante = ante
	s.time_limit = time_limit_seconds()
	s.player_ai_level = 0
	s.enemy_ai_level = current_enemy.ai_level
	for ap in army:
		if ap.is_placed() and ap.slot.x < n:
			s.add(BoardState.PLAYER, ap.data, Vector2i(ap.slot.x, n - 1 - ap.slot.y), ap.spell, ap.status, ap)
	var entries := current_enemy.entries
	if current_enemy is BossData:
		entries = (current_enemy as BossData).entries_for(s.player_material())
	if endless:
		var base: Array[ArmyEntry] = []
		if current_enemy is BossData:
			base = EndlessArmy.centered(entries, current_enemy.ante, n)
		entries = EndlessArmy.build(base, EndlessArmy.target_material(s.player_material(), wave), n, wave,
				PIECES.pieces, SHOP_POOL.spells, rng)
		s.enemy_ai_level = maxi(current_enemy.ai_level, EndlessArmy.ai_level(wave))
	for e in entries:
		if e.cell.x >= n or e.cell.y >= ARMY_ROWS:
			push_warning("%s: клетка %s не помещается на доску %d×%d" % [current_enemy.display_name, e.cell, n, n])
			continue
		var spell := e.spell
		if e.random_spell:
			spell = random_fitting_spell(e.piece, e.status)
		s.add(BoardState.ENEMY, e.piece, Vector2i(e.cell.x, e.cell.y), spell, e.status)
	var boss := current_enemy as BossData
	if boss != null:
		s.boss = boss
		s.perfect_every = boss.perfect_every
		s.perfect_level = boss.perfect_level
	battle = s
	in_battle = true


const STAGE_ICONS := [
	"res://art/ui/battle/icon_small_blind.svg",
	"res://art/ui/battle/icon_big_blind.svg",
	"res://art/ui/battle/icon_boss.svg",
]


## Значок для медальона: свой у войска или заглушка по блайнду.
static func stage_icon_for(enemy: ArmyData, stage_blind: int) -> Texture2D:
	if enemy != null and enemy.icon != null:
		return enemy.icon
	if enemy is BossData:
		return load(STAGE_ICONS[Blind.BOSS])
	return load(STAGE_ICONS[clampi(stage_blind, 0, 2)])


## Случайное заклинание из магазинного списка, которое подходит фигуре (null — ни одно не подходит).
func random_fitting_spell(data: PieceData, status: StatusData) -> SpellData:
	var fits := Loadout.fitting_spells(data, SHOP_POOL.spells, status)
	return null if fits.is_empty() else fits[rng.randi_range(0, fits.size() - 1)]


## Тестовая партия из меню.
func start_debug_battle(setup: BattleSetup) -> void:
	battle = setup


## Партия закончилась (вызывает экран партии).
func finish_battle(result: Dictionary) -> void:
	last_result = result
	if battle != null and battle.is_debug:
		GameEvents.battle_finished.emit(result.won)
		return
	shop = null
	in_battle = false
	# Погибшие возвращаются, кроме кристальных и погибшего коронованного.
	for ap in result.get("lost", []):
		army.erase(ap)
	# Наследник подхватил корону — после партии он коронованный (статус «Наследник» уходит).
	var crowned: ArmyPiece = result.get("crowned")
	if crowned != null and army.has(crowned):
		crowned.status = CROWNED
	var reward := Economy.reward(result.won, result.get("time_left", 0.0), result.get("time_limit", 0.0),
			result.get("player_material", 0), result.get("enemy_material", 0))
	result.reward = reward
	money += reward.total
	result.stage_title = stage_title()
	report_battle_result(result.won)
	if result.won and not is_run_complete():
		# Сразу переходим к следующему блайнду: магазин и редактор — подготовка к нему,
		# между ними можно ходить сколько угодно до начала боя.
		var boss: BossData = current_enemy as BossData if blind == Blind.BOSS else null
		var had_egg := has_egg
		advance_blind()  # новое анте — новое яйцо
		if boss != null and had_egg:
			result.hatched = _hatch_piece()  # яйцо прошлого анте; на доске уже нового размера
		pick_enemy()
		open_shop(boss)


func report_battle_result(won: bool) -> void:
	last_battle_won = won
	run_won = won and not endless and ante == ANTE_COUNT and blind == Blind.BOSS
	endless_new_record = false
	if endless and not won and autosave_enabled:
		endless_new_record = GameSettings.record_endless(wave - 1)
	GameEvents.battle_finished.emit(won)
	if not won:
		run_active = false
		GameEvents.run_ended.emit(false)
	elif is_run_complete():
		run_active = false
		GameEvents.run_ended.emit(true)
	if not run_active and autosave_enabled:
		delete_save()  # забег окончен — продолжать нечего


## Победа над боссом последнего анте (запоминается в момент победы: блайнд потом переключается).
func is_run_complete() -> bool:
	return run_won


func advance_blind() -> void:
	if endless:
		wave += 1
		blind = ((blind + 1) % 3) as Blind
		if blind == Blind.SMALL:
			has_egg = true  # новый круг из трёх волн — новое яйцо
		current_enemy = null
		return
	if blind == Blind.BOSS:
		ante += 1
		blind = Blind.SMALL
		has_egg = true  # новое анте — новое яйцо
	else:
		blind = (blind + 1) as Blind
	current_enemy = null


## Размер доски: анте 1 — 6, анте 2 — 7, анте 3 — 8.
func board_size() -> int:
	return 5 + ante


func time_limit_seconds() -> float:
	return float(TIMER_SECONDS[ante - 1][blind])


func blind_name() -> String:
	return BLIND_NAMES[blind]


func stage_title() -> String:
	if endless:
		return "Бесконечный режим · волна %d — %s" % [wave, blind_name()]
	return "Этап %d / %d — %s" % [ante, ANTE_COUNT, blind_name()]


# --- Сохранение забега --------------------------------------------------------
# Забег сохраняется сам при каждом переходе между экранами (Screens.go), при сворачивании
# и закрытии окна. Закончился забег (победа или поражение) — сохранение удаляется.
# Выход из боя — поражение: сохранение, сделанное посреди боя (игру закрыли), продолжить нельзя.

const SAVE_VERSION := 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		autosave()


## Сохранить, если включено автосохранение и идёт забег. Без забега в памяти (игру только что
## открыли) файл не трогаем — его удаляет только конец забега (report_battle_result).
func autosave() -> void:
	if autosave_enabled and run_active:
		save_run()


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


## Сохранение сделано посреди боя (игру закрыли во время боя) — это поражение, продолжать нечего.
func save_abandoned_battle() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return false
	return cfg.get_value("run", "data", {}).get("in_battle", false)


## Подпись для кнопки «Продолжить»: этап и монеты (без загрузки всего забега).
func save_summary() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return ""
	return cfg.get_value("run", "summary", "")


func save_run() -> void:
	var d := {
		version = SAVE_VERSION,
		ante = ante,
		blind = int(blind),
		money = money,
		has_egg = has_egg,
		endless = endless,
		wave = wave,
		in_battle = in_battle,
		rng_seed = rng.seed,
		rng_state = rng.state,
		army = army.map(_piece_to_dict),
		waiting = _piece_to_dict(waiting_piece) if waiting_piece != null else {},
		status_cards = status_cards.map(_path),
		spell_cards = spell_cards.map(_path),
		enemy = _enemy_to_dict(current_enemy),
		shop = _shop_to_dict(shop),
	}
	var cfg := ConfigFile.new()
	cfg.set_value("run", "data", d)
	cfg.set_value("run", "summary", "%s · монет: %d" % [stage_title(), money])
	cfg.save(save_path)


## Загрузить забег. Возвращает экран, с которого продолжить (магазин или редактор войска),
## или "" если сохранения нет, оно не читается или сделано посреди боя (это поражение).
func load_run() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return ""
	var d: Dictionary = cfg.get_value("run", "data", {})
	if d.get("version", 0) != SAVE_VERSION or d.get("in_battle", false):
		return ""
	ante = d.ante
	blind = d.blind as Blind
	money = d.money
	has_egg = d.has_egg
	endless = d.get("endless", false)
	wave = d.get("wave", 0)
	last_battle_won = false
	run_won = false
	run_active = true
	battle = null
	last_result = {}
	army.clear()
	for pd in d.army:
		var ap := _piece_from_dict(pd)
		if ap != null:
			army.append(ap)
	waiting_piece = _piece_from_dict(d.waiting) if not d.waiting.is_empty() else null
	status_cards.clear()
	for path in d.status_cards:
		var st := _res(path) as StatusData
		if st != null:
			status_cards.append(st)
	spell_cards.clear()
	for path in d.spell_cards:
		var sp := _res(path) as SpellData
		if sp != null:
			spell_cards.append(sp)
	current_enemy = _enemy_from_dict(d.enemy)
	shop = _shop_from_dict(d.shop)
	# Случайность — после магазина: его конструктор тратит числа.
	rng.seed = d.rng_seed
	rng.state = d.rng_state
	if army.is_empty():
		return ""
	in_battle = false
	return "res://scenes/shop.tscn" if shop != null else "res://scenes/army_editor.tscn"


func _path(r: Resource) -> String:
	return r.resource_path if r != null else ""


func _res(path: String) -> Resource:
	return load(path) if path != "" and ResourceLoader.exists(path) else null


func _piece_to_dict(ap: ArmyPiece) -> Dictionary:
	return {data = _path(ap.data), slot = ap.slot, spell = _path(ap.spell), status = _path(ap.status)}


func _piece_from_dict(d: Dictionary) -> ArmyPiece:
	var data := _res(d.data) as PieceData
	if data == null:
		return null
	return ArmyPiece.new(data, d.slot, _res(d.spell) as SpellData, _res(d.status) as StatusData)


## Босс — путь к файлу; войско блайнда — целиком (оно случайно перемешано при выборе).
func _enemy_to_dict(enemy: ArmyData) -> Dictionary:
	if enemy == null:
		return {}
	if enemy is BossData:
		return {boss = enemy.resource_path}
	var entries := []
	for e in enemy.entries:
		entries.append({piece = _path(e.piece), cell = e.cell, spell = _path(e.spell), status = _path(e.status), random_spell = e.random_spell})
	return {name = enemy.display_name, ante = enemy.ante, blind = int(enemy.blind), ai_level = enemy.ai_level, icon = _path(enemy.icon), entries = entries}


func _enemy_from_dict(d: Dictionary) -> ArmyData:
	if d.is_empty():
		return null
	if d.has("boss"):
		return _res(d.boss) as BossData
	var a := ArmyData.new()
	a.display_name = d.name
	a.ante = d.ante
	a.blind = d.blind
	a.ai_level = d.ai_level
	a.icon = _res(d.icon) as Texture2D
	for ed in d.entries:
		var e := ArmyEntry.new()
		e.piece = _res(ed.piece) as PieceData
		if e.piece == null:
			continue
		e.cell = ed.cell
		e.spell = _res(ed.spell) as SpellData
		e.status = _res(ed.status) as StatusData
		e.random_spell = ed.random_spell
		a.entries.append(e)
	return a


func _shop_to_dict(s: ShopState) -> Dictionary:
	if s == null:
		return {}
	var items := []
	for it in s.items:
		items.append({kind = int(it.kind), piece = _path(it.piece), spell = _path(it.spell), status = _path(it.status), sold = it.sold, is_drop = it.is_drop})
	return {items = items, rerolls = s.rerolls}


func _shop_from_dict(d: Dictionary) -> ShopState:
	if d.is_empty():
		return null
	var s := ShopState.new(SHOP_POOL, PIECES.pieces, rng)
	s.items.clear()
	for idd in d.items:
		var it := ShopItem.new()
		it.kind = idd.kind as ShopItem.Kind
		it.piece = _res(idd.piece) as PieceData
		it.spell = _res(idd.spell) as SpellData
		it.status = _res(idd.status) as StatusData
		it.sold = idd.sold
		it.is_drop = idd.is_drop
		s.items.append(it)
	s.rerolls = d.rerolls
	return s