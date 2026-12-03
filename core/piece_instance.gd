class_name PieceInstance
extends RefCounted
## Конкретная фигура на доске.

var id: int = 0
## Текущий тип (после превращения — ферзь и т.п.).
var data: PieceData
## Исходный тип (после партии фигура возвращается к нему).
var base_data: PieceData
var side: int = BoardState.PLAYER
var pos: Vector2i = Vector2i.ZERO
var spell: SpellData = null
var status: StatusData = null
var has_moved: bool = false
## Флюгер: сколько раз повёрнут на 90° по часовой (0..3), 0 — смотрит вперёд.
var facing: int = 0
## Дндшник: фигура, которая выпала на кубике в этот ход (null — ещё не бросал).
var form: PieceData = null


## Чьими ходами ходит фигура: выпавшей на кубике или своими.
func move_data() -> PieceData:
	return form if form != null else data


func clone() -> PieceInstance:
	var c := PieceInstance.new()
	c.id = id
	c.data = data
	c.base_data = base_data
	c.side = side
	c.pos = pos
	c.spell = spell
	c.status = status
	c.has_moved = has_moved
	c.facing = facing
	c.form = form
	return c


## Общая стоимость = фигура + заклинание + статус. Единственное место подсчёта.
func total_cost() -> int:
	var total := data.cost
	if spell != null:
		total += spell.cost
	if status != null:
		total += status.cost
	return total


func is_crowned() -> bool:
	return status != null and status.id == &"crowned"


func has_status(status_id: StringName) -> bool:
	return status != null and status.id == status_id


func has_spell(spell_id: StringName) -> bool:
	return spell != null and spell.id == spell_id


## Правила хода: тип фигуры + ходы от заклинания.
func get_rules() -> Array[MoveRule]:
	var own := move_data().moves
	if spell == null or spell.extra_moves.is_empty():
		return own
	var rules: Array[MoveRule] = own.duplicate()
	rules.append_array(spell.extra_moves)
	return rules


func has_effects() -> bool:
	return (spell != null and spell.effect != null) or (status != null and status.effect != null)


## Эффекты (заклинание, статус), подписанные на события партии.
func get_effects() -> Array[PieceEffect]:
	var effects: Array[PieceEffect] = []
	if spell != null and spell.effect != null:
		effects.append(spell.effect)
	if status != null and status.effect != null:
		effects.append(status.effect)
	return effects
