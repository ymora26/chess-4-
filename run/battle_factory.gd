class_name BattleFactory
## Готовые расстановки. Временные: настоящие войска врагов появятся на этапе 6 (ArmyData).

const LIBRARY: PieceLibrary = preload("res://data/piece_library.tres")
const CROWNED: StatusData = preload("res://data/statuses/crowned.tres")

## Задний ряд «классики» для разных ширин доски.
const CLASSIC_BACK_ROWS := {
	6: [&"rook", &"knight", &"queen", &"king", &"knight", &"rook"],
	7: [&"rook", &"knight", &"bishop", &"queen", &"king", &"knight", &"rook"],
	8: [&"rook", &"knight", &"bishop", &"queen", &"king", &"bishop", &"knight", &"rook"],
}


static func piece(piece_id: StringName) -> PieceData:
	return LIBRARY.get_by_id(piece_id)


## Обычные шахматы на доске n×n (n = 6, 7, 8), обе стороны — люди.
static func classic(n: int) -> BattleSetup:
	var s := BattleSetup.new()
	s.title = "Тест: классика %d×%d" % [n, n]
	s.size = Vector2i(n, n)
	s.ante = clampi(n - 5, 1, 3)  # цвет как у анте с такой доской
	s.is_debug = true
	s.time_limit = 300.0
	var pawns: Array = []
	pawns.resize(n)
	pawns.fill(&"pawn")
	_add_rows(s, CLASSIC_BACK_ROWS[n], pawns)
	return s


## 8×8 со всеми фигурами: лучник, флюгер, блатные пешки.
static func all_pieces() -> BattleSetup:
	var s := BattleSetup.new()
	s.title = "Тест: все фигуры 8×8"
	s.size = Vector2i(8, 8)
	s.ante = 3
	s.is_debug = true
	s.time_limit = 300.0
	var back := [&"rook", &"archer", &"bishop", &"queen", &"king", &"vane", &"knight", &"rook"]
	var pawns := [&"pawn", &"blot_pawn", &"pawn", &"blot_pawn", &"pawn", &"blot_pawn", &"pawn", &"blot_pawn"]
	_add_rows(s, back, pawns)
	return s


## Классика 8×8, где у обеих сторон есть все заклинания и статусы.
static func effects_showcase() -> BattleSetup:
	var s := classic(8)
	s.title = "Тест: заклинания и статусы 8×8"
	var crystal: SpellData = load("res://data/spells/crystal.tres")
	var stone: SpellData = load("res://data/spells/stone.tres")
	var knight_step: SpellData = load("res://data/spells/knight_step.tres")
	var heir: StatusData = load("res://data/statuses/heir.tres")
	var provocateur: StatusData = load("res://data/statuses/provocateur.tres")
	_set_extras(s, 0, 7, knight_step, null)  # ладья с конским шагом
	_set_extras(s, 1, 7, crystal, null)      # кристальный конь
	_set_extras(s, 2, 7, stone, null)        # каменный слон
	_set_extras(s, 3, 7, null, heir)         # ферзь-наследник
	_set_extras(s, 4, 6, null, provocateur)  # пешка-провокатор перед королём
	_set_extras(s, 7, 6, stone, null)        # каменная пешка
	return s


## Тест босса: у игрока полная шахматная армия своего размера доски, у врага — войско босса.
static func boss_battle(boss: BossData) -> BattleSetup:
	var n: int = 5 + boss.ante
	var s := BattleSetup.new()
	s.title = "Тест: босс %s %d×%d" % [boss.display_name, n, n]
	s.stage_icon = boss.icon if boss.icon != null else load("res://art/ui/battle/icon_boss.svg")
	s.size = Vector2i(n, n)
	s.ante = boss.ante
	s.is_debug = true
	s.boss = boss
	s.time_limit = 600.0
	s.enemy_ai_level = boss.ai_level
	s.perfect_every = boss.perfect_every
	s.perfect_level = boss.perfect_level
	var pawns: Array = []
	pawns.resize(n)
	pawns.fill(&"pawn")
	for x in n:
		s.add(BoardState.PLAYER, piece(CLASSIC_BACK_ROWS[n][x]), Vector2i(x, n - 1), null,
				CROWNED if CLASSIC_BACK_ROWS[n][x] == &"king" else null)
		s.add(BoardState.PLAYER, piece(pawns[x]), Vector2i(x, n - 2))
	for e in boss.entries_for(s.player_material()):
		var spell := RunState.random_fitting_spell(e.piece, e.status) if e.random_spell else e.spell
		s.add(BoardState.ENEMY, e.piece, e.cell, spell, e.status)
	return s


## Дать заклинание/статус фигуре игрока на (x, y) и зеркальной фигуре врага.
static func _set_extras(s: BattleSetup, x: int, y: int, spell: SpellData, status: StatusData) -> void:
	var mirror_y := s.size.y - 1 - y
	for p in s.placements:
		if p.pos == Vector2i(x, y) and p.side == BoardState.PLAYER \
				or p.pos == Vector2i(x, mirror_y) and p.side == BoardState.ENEMY:
			if spell != null:
				p.spell = spell
			if status != null:
				p.status = status


## Временная партия забега: стартовое войско (конь, король, слон, 3 пешки) против такого же.
static func starter_battle(n: int) -> BattleSetup:
	var s := BattleSetup.new()
	s.size = Vector2i(n, n)
	var c := n / 2
	var back: Array = []
	back.resize(n)
	back[c - 1] = &"knight"
	back[c] = &"king"
	back[c + 1] = &"bishop"
	var pawns: Array = []
	pawns.resize(n)
	for x in [c - 1, c, c + 1]:
		pawns[x] = &"pawn"
	_add_rows(s, back, pawns)
	return s


## Ставит одинаковые ряды обеим сторонам: игрок внизу, враг вверху. null в ряду — пустая клетка.
## Король — коронованный.
static func _add_rows(s: BattleSetup, back: Array, front: Array) -> void:
	var h := s.size.y
	for side in [BoardState.PLAYER, BoardState.ENEMY]:
		var back_y := h - 1 if side == BoardState.PLAYER else 0
		var front_y := h - 2 if side == BoardState.PLAYER else 1
		for x in back.size():
			if back[x] != null:
				s.add(side, piece(back[x]), Vector2i(x, back_y), null, CROWNED if back[x] == &"king" else null)
		for x in front.size():
			if front[x] != null:
				s.add(side, piece(front[x]), Vector2i(x, front_y))
