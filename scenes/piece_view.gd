class_name PieceView
extends Control
## Картинка одной фигуры на доске. Только рисует PieceInstance, логики нет.

@onready var body: TextureRect = $Body
@onready var status_icon: TextureRect = $StatusIcon
@onready var spell_icon: TextureRect = $SpellIcon
@onready var dir_arrow: TextureRect = $DirArrow
@onready var form_icon: TextureRect = $FormIcon

var piece_id: int = 0
## Магия заклинания: круг с рунами за фигурой и перед ней, искры.
var _aura_back := SpellAura.make(false)
var _aura_front := SpellAura.make(true)


func _ready() -> void:
	add_child(_aura_back)
	move_child(_aura_back, 0)
	add_child(_aura_front)
	move_child(_aura_front, body.get_index() + 1)


func refresh(piece: PieceInstance, cell_size: float) -> void:
	piece_id = piece.id
	_aura_back.set_spell(piece.spell)
	_aura_front.set_spell(piece.spell)
	size = Vector2(cell_size, cell_size)
	body.texture = piece.data.get_texture(piece.side)
	# Флюгер: сама картинка не поворачивается, направление показывает стрелка в углу
	# (стрелка нарисована вверх; у врага «вперёд» — вниз, поэтому +180°).
	dir_arrow.visible = piece.move_data().rotating_direction
	# Дндшник: что выпало на кубике — маленькая фигура в правом нижнем углу.
	form_icon.texture = piece.form.get_texture(piece.side) if piece.form != null else null
	form_icon.visible = form_icon.texture != null
	if dir_arrow.visible:
		dir_arrow.pivot_offset = Vector2.ONE * cell_size * dir_arrow.anchor_right / 2.0  # размер ещё может быть не пересчитан
		dir_arrow.rotation_degrees = piece.facing * 90.0 + (180.0 if piece.side == BoardState.ENEMY else 0.0)
	status_icon.texture = piece.status.icon if piece.status != null else null
	status_icon.visible = status_icon.texture != null
	spell_icon.texture = piece.spell.icon if piece.spell != null else null
	spell_icon.visible = spell_icon.texture != null
