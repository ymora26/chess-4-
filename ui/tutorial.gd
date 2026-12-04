extends Node
## Обучение (автозагрузка Tutorial): Профессор Пешкин по частям объясняет экраны первого забега —
## меню, редактор войска, бой, награду и магазин (с карточками всех заклинаний и статусов).
## Фигуры боссов не раскрываются — это сюрприз. Каждая часть показывается один раз (отметки
## хранит GameSettings, как и подсказки); «Пропустить обучение» выключает всё, кнопка «Обучение»
## в меню начинает заново.

var _open: TutorialOverlay


## Идёт ли сейчас обучение (бой на это время стоит: таймер и ИИ ждут).
func is_open() -> bool:
	return is_instance_valid(_open) and _open.is_active()


func part_needed(part: String) -> bool:
	return GameSettings.hint_needed("tut_" + part)


## Показать часть обучения на экране host, если её ещё не показывали. Вернёт окно обучения
## (у него сигнал finished) или null.
func play(host: Control, part: String) -> TutorialOverlay:
	if not part_needed(part) or is_open():
		return null
	var o := TutorialOverlay.new()
	o.host = host
	o.steps = steps_for(part, host)
	o.finished.connect(func(skipped: bool) -> void:
		GameSettings.mark_hint_seen("tut_" + part)
		if skipped:
			skip_all())
	host.add_child(o)
	_open = o
	return o


## «Пропустить обучение»: больше никаких частей и подсказок.
func skip_all() -> void:
	GameSettings.hints_on = false
	GameSettings.save()


## Кнопка «Обучение» в меню: все части и подсказки — заново.
func restart() -> void:
	GameSettings.reset_hints()


func steps_for(part: String, host: Control) -> Array:
	match part:
		"menu":
			return [
				{text = "Привет! Я — [b]Профессор Пешкин[/b], ваш наставник. Здесь шахматы, но с секретами: вы собираете своё войско и ведёте его через забег. Давайте я всё покажу!"},
				{text = "Забег — это [b]3 этапа[/b]. На каждом три партии: [b]малая[/b], [b]большая[/b] и [b]босс[/b]. С каждым этапом доска растёт: 6×6, 7×7, 8×8. Проиграли партию — забег окончен.",
					target = "%PieceRow"},
				{text = "Правила целиком всегда можно перечитать здесь.", target = "Center/VBox/MenuCenter/MenuPanel/MenuBox/HowToButton"},
				{text = "А если захотите послушать меня ещё раз — эта кнопка начнёт обучение заново.", target = "%HintsButton"},
				{text = "Жмите [b]«Новый забег»[/b] — я буду рядом и подскажу на каждом новом экране.", target = "%NewRunButton"},
			]
		"editor":
			return [
				{text = "Это [b]ваше войско[/b]. Перед боем фигуры стоят в два нижних ряда доски. Перетаскивайте их мышкой, как вам удобно.",
					target = "Layout/Main/Left/GridCenter"},
				{text = "Фигура [color=#b8860b][b]с короной[/b][/color] — главная. Съедят её — партия проиграна. Короля в обычном смысле тут нет: у врага корона тоже может оказаться не на короле!",
					target = _crowned_slot.bind(host)},
				{text = "[b]Буфер[/b] — место для перестановки и для лишних фигур из магазина и инкубатора. Кто останется в буфере к началу боя — исчезнет.",
					target = "%ReserveZone"},
				{text = "Нажмите на любую фигуру — здесь появится её описание: как ходит и сколько стоит. Отсюда же фигуру можно продать.",
					target = "Layout/Main/Right"},
				{text = "Здесь — ваш противник: его [b]материал[/b] (сумма стоимостей фигур) и сила ИИ. Чем больше материал, тем сильнее войско.",
					target = "%EnemyLabel"},
				{text = "Это [b]инкубатор[/b]. В начале этапа в него кладут яйцо, за каждую победу загорается лампочка, а после босса вылупляется новая фигура с заклинанием.",
					target = ["%Incubator", "%EggLabel"]},
				{text = "Сюда попадут [b]карточки[/b] из магазина — заклинания и статусы. О них расскажу в магазине.",
					target = "Layout/Main/Left/CardsZone"},
				{text = "Готовы? Жмите [b]«В бой»[/b]!", target = "%FightButton"},
			]
		"battle":
			return [
				{text = "Это поле боя. Ваши фигуры — внизу, ходят как в шахматах. Цель — съесть вражескую фигуру [color=#b8860b][b]с короной[/b][/color]. Свою берегите!",
					target = "Layout/BoardMask"},
				{text = "Медальон показывает, с кем бой: малая партия, большая или босс.", target = ["Layout/Medallion", "%StageIcon"]},
				{text = "[b]Таймер[/b] идёт только в ваш ход. Успеете — получите бонус монет. Время вышло — бой не кончается, но у вас останется %d ходов." % MoveLimits.OVERTIME_MOVES,
					target = "%TimerLabel"},
				{text = "[b]Материал[/b] — сумма стоимостей фигур. Если корону так никто и не съест (кончились ходы после таймера или %d ходов подряд без взятий), побеждает тот, у кого материала больше." % MoveLimits.NO_CAPTURE_MOVES,
					target = "%MaterialLabel"},
				{text = "Нажмите на фигуру — на свитке появится её описание. Нажимайте и на фигуры врага, чтобы узнать, как они ходят.",
					target = "Layout/Scroll"},
				{text = "Выйти в меню можно здесь, но бой тогда засчитают как поражение.", target = "%MenuButton"},
			]
		"result":
			return [
				{text = "Победа! За неё платят [b]монетами[/b]: за саму победу, за оставшееся время и за перевес в материале.",
					target = ["%RewardPanel", "%TotalRow"]},
				{text = "Забирайте монеты — и в магазин!", target = "%ContinueButton"},
			]
		"shop":
			return [
				{text = "Добро пожаловать в [b]магазин[/b]! Тут продаются фигуры и карточки. Нажмите на товар — справа будет описание.",
					target = "%Items"},
				{text = "[b]Заклинания[/b] дают фигуре новый ход или особое свойство. У фигуры может быть только одно заклинание:",
					rows = _rows(RunState.SHOP_POOL.spells)},
				{text = "[b]Статусы[/b] — особые роли. У фигуры может быть один статус, а каждый статус — только у одной фигуры: наложите карточку на другую — он уйдёт с прежней.",
					rows = _rows(RunState.SHOP_POOL.statuses)},
				{text = "Купленная карточка ложится сюда. Перетащите её на фигуру — здесь или в редакторе войска.",
					target = "Layout/Main/Left/CardsZone"},
				{text = "Не нравится выбор? [b]Переброс[/b] меняет товары, но стоит монет.", target = "%RerollButton"},
				{text = "Нажмите на свою фигуру — её можно продать за полцены. Коронованного продать нельзя.",
					target = "Layout/Main/Left/ArmyPanel"},
				{text = "Когда закончите — к войску и в бой. Особые фигуры боссов я заранее не выдам — пусть будут сюрпризом. Удачи!",
					target = "Layout/BottomPanel/BottomBar/NextButton"},
			]
	return []


## Строки-карточки для заклинаний или статусов: иконка, название, описание.
func _rows(list: Array) -> Array:
	var rows := []
	for d in list:
		rows.append([d.icon, d.display_name, d.description])
	return rows


## Клетка редактора с коронованной фигурой (если её не нашли — вся сетка).
func _crowned_slot(host: Control) -> Control:
	var grid := host.get_node_or_null("%Grid")
	if grid == null:
		return null
	for slot in grid.get_children():
		if slot is ArmySlot and slot.piece != null and slot.piece.status == RunState.CROWNED:
			return slot
	return grid
