class_name StatusCard
extends PanelContainer
## Одноразовая карточка статуса или заклинания. Перетащите её на фигуру.
## Данные перетаскивания: {type = "card", status = StatusData или null, spell = SpellData или null}.

var status: StatusData
var spell: SpellData


## holder — фигура, у которой этот статус уже есть (он перейдёт на новую), или null.
func setup(st: StatusData, holder: ArmyPiece) -> void:
	status = st
	spell = null
	%Icon.texture = st.icon
	%NameLabel.text = "%s (+%d)" % [st.display_name, st.cost]
	%HolderLabel.text = "заберёт у: " + holder.data.display_name if holder != null else "статус"
	tooltip_text = st.description


func setup_spell(sp: SpellData) -> void:
	spell = sp
	status = null
	%Icon.texture = sp.icon
	%NameLabel.text = "%s (+%d)" % [sp.display_name, sp.cost]
	%HolderLabel.text = "заклинание"
	tooltip_text = sp.description + "\nЗаменит прежнее заклинание фигуры."


func _get_drag_data(_at: Vector2) -> Variant:
	var preview := TextureRect.new()
	preview.texture = %Icon.texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.size = Vector2(48, 48)
	set_drag_preview(preview)
	return {type = "card", status = status, spell = spell}
