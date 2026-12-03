class_name StatusCard
extends PanelContainer
## Одноразовая карточка статуса в редакторе войска. Перетащите её на фигуру, чтобы дать статус.

var status: StatusData


## holder — фигура, у которой этот статус уже есть (он перейдёт на новую), или null.
func setup(st: StatusData, holder: ArmyPiece) -> void:
	status = st
	%Icon.texture = st.icon
	%NameLabel.text = "%s (+%d)" % [st.display_name, st.cost]
	%HolderLabel.text = "заберёт у: " + holder.data.display_name if holder != null else "одноразовая"
	tooltip_text = st.description


func _get_drag_data(_at: Vector2) -> Variant:
	var preview := TextureRect.new()
	preview.texture = status.icon
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.size = Vector2(48, 48)
	set_drag_preview(preview)
	return {type = "card", status = status}
