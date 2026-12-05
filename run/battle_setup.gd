class_name BattleSetup
extends RefCounted
## Описание партии: размер доски, расстановка обеих сторон, таймер, кто играет за каждую сторону.
## По нему экран партии строит BoardState. Расстановку врага пишут в его координатах доски (он вверху).

var title: String = ""
## Значок блайнда или босса в медальоне над доской (null — медальон пустой).
var stage_icon: Texture2D
## Анте партии (1–3): от него цвет экрана боя (AnteTheme).
var ante: int = 1
var size: Vector2i = Vector2i(6, 6)
## Каждая запись: {side, data, pos, spell, status, ref}. ref — фигура войска игрока (ArmyPiece) или null.
var placements: Array[Dictionary] = []
## Время на все ходы игрока за партию, в секундах.
var time_limit: float = 180.0
## Ум ИИ за каждую сторону (1–100). 0 — ходит человек.
var player_ai_level: int = 0
var enemy_ai_level: int = 50
## Тестовая партия из меню (не часть забега).
var is_debug: bool = false
## После build_board(): id фигуры на доске → ref из расстановки.
var piece_refs: Dictionary = {}
## Ардан: каждый perfect_every-й ход врага считается с умом perfect_level (0 — правила нет).
var perfect_every: int = 0
var perfect_level: int = 100
## Босс партии (для его появления в начале боя) или null.
var boss: BossData


## Ум врага на его k-м ходу (k с 1).
func enemy_level_for_move(k: int) -> int:
	if perfect_every > 0 and k % perfect_every == 0:
		return perfect_level
	return enemy_ai_level


## Сколько обычных ходов врага осталось до идеального, если следующий ход врага — k-й (0 — идеальный сейчас).
func moves_until_perfect(k: int) -> int:
	return (perfect_every - k % perfect_every) % perfect_every


func add(side: int, data: PieceData, pos: Vector2i, spell: SpellData = null, status: StatusData = null, ref: Variant = null) -> void:
	placements.append({side = side, data = data, pos = pos, spell = spell, status = status, ref = ref})


## Материал игрока в расстановке (без коронованного) — как BoardState.material.
func player_material() -> int:
	var total := 0
	for p in placements:
		if p.side != BoardState.PLAYER or (p.status != null and p.status.id == &"crowned"):
			continue
		total += p.data.cost + (p.spell.cost if p.spell != null else 0) + (p.status.cost if p.status != null else 0)
	return total


func ai_level(side: int) -> int:
	return player_ai_level if side == BoardState.PLAYER else enemy_ai_level


func build_board() -> BoardState:
	var board := BoardState.new(size.x, size.y)
	piece_refs.clear()
	for p in placements:
		var piece := board.add_piece(p.data, p.side, p.pos, p.spell, p.status)
		if p.ref != null:
			piece_refs[piece.id] = p.ref
	return board


## Фигуры войска, которые погибли в партии и исчезают навсегда:
## кристальные и коронованный (если корону подхватил наследник).
func lost_refs(board: BoardState) -> Array:
	var lost: Array = []
	for id in piece_refs:
		var ref = piece_refs[id]
		if board.get_piece(id) != null:
			continue
		if (ref.spell != null and ref.spell.lost_on_death) or (ref.status != null and ref.status.id == &"crowned"):
			lost.append(ref)
	return lost


## Фигура войска, которая в конце партии коронована (наследник, подхвативший корону), или null.
func crowned_ref(board: BoardState) -> Variant:
	for id in piece_refs:
		var piece := board.get_piece(id)
		if piece != null and piece.side == BoardState.PLAYER and piece.is_crowned():
			return piece_refs[id]
	return null
