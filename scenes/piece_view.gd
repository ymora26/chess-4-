class_name PieceView
extends Control
## Картинка одной фигуры на доске. Только рисует PieceInstance, логики нет.

@onready var body: TextureRect = $Body
@onready var status_icon: TextureRect = $StatusIcon
@onready var spell_icon: TextureRect = $SpellIcon

var piece_id: int = 0


func refresh(piece: PieceInstance, cell_size: float) -> void:
	piece_id = piece.id
	size = Vector2(cell_size, cell_size)
	body.texture = piece.data.get_texture(piece.side)
	# Флюгер: картинка смотрит вверх, поворачиваем по направлению.
	# У врага «вперёд» — вниз, поэтому +180°.
	var angle := 0.0
	if piece.data.rotating_direction:
		angle = piece.facing * 90.0 + (180.0 if piece.side == BoardState.ENEMY else 0.0)
	body.pivot_offset = size / 2.0
	body.rotation_degrees = angle
	status_icon.texture = piece.status.icon if piece.status != null else null
	status_icon.visible = status_icon.texture != null
	spell_icon.texture = piece.spell.icon if piece.spell != null else null
	spell_icon.visible = spell_icon.texture != null
