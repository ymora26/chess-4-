class_name Loadout
## Правила наложения заклинаний и статусов на фигуры войска. Пустая строка — можно, иначе — причина.
## Используется редактором войска и магазином.

## Максимум фигур со статусом в войске.
const MAX_STATUS_PIECES := 3


## Можно ли фигуре data со статусом status иметь заклинание spell.
static func spell_error(data: PieceData, spell: SpellData, status: StatusData) -> String:
	if spell == null:
		return ""
	if spell.forbid_crowned and status != null and status.id == &"crowned":
		return "«%s» нельзя наложить на коронованного" % spell.display_name
	if spell.forbid_heir and status != null and status.id == &"heir":
		return "«%s» нельзя наложить на наследника" % spell.display_name
	if spell.max_base_cost >= 0:
		var base := data.cost + (status.cost if status != null else 0)
		if base > spell.max_base_cost:
			return "«%s» — только для фигур с общей стоимостью до %d (у этой %d)" % [spell.display_name, spell.max_base_cost, base]
	return ""


## Заклинание ничего не добавляет фигуре: все его ходы у неё уже есть (конский шаг на коне).
## Наложить такое можно, но случайный выбор (магазин, яйцо, войска боссов) его не предлагает.
static func spell_useless(data: PieceData, spell: SpellData) -> bool:
	if spell.extra_moves.is_empty() or spell.effect != null:
		return false
	for r in spell.extra_moves:
		var found := false
		for m in data.moves:
			if m.dir == r.dir and m.symmetry == r.symmetry and m.slide == r.slide and m.mode == r.mode:
				found = true
				break
		if not found:
			return false
	return true


## Заклинания из списка, которые можно наложить на фигуру и которые ей что-то дают.
static func fitting_spells(data: PieceData, spells: Array, status: StatusData = null) -> Array[SpellData]:
	var fits: Array[SpellData] = []
	for s in spells:
		if spell_error(data, s, status) == "" and not spell_useless(data, s):
			fits.append(s)
	return fits


## Можно ли дать статус status фигуре data с заклинанием spell (статус может сломать ограничения заклинания).
static func status_error(data: PieceData, spell: SpellData, status: StatusData) -> String:
	return spell_error(data, spell, status)


## Проверка всего войска: сколько фигур со статусами и нет ли повторов.
## statuses — статусы фигур войска (null — без статуса).
static func army_status_error(statuses: Array) -> String:
	var count := 0
	var seen := {}
	for s in statuses:
		if s == null:
			continue
		count += 1
		if seen.has(s.id):
			return "Статус «%s» может быть только у одной фигуры" % s.display_name
		seen[s.id] = true
	if count > MAX_STATUS_PIECES:
		return "Статусы можно дать максимум %d фигурам" % MAX_STATUS_PIECES
	if not seen.has(&"crowned"):
		return "В войске должен быть коронованный"
	return ""
