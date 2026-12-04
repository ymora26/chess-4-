class_name BattleNewsDialog
extends AcceptDialog
## Окно после партии: что вылупилось из яйца и какие фигуры потеряны навсегда.

const LOST_ROW_HEIGHT := 48.0


## hatched — вылупившаяся фигура или null; where — где она теперь; lost — погибшие навсегда ArmyPiece.
## Возвращает false, если показывать нечего.
func show_news(hatched: ArmyPiece, where: String, lost: Array) -> bool:
	if hatched == null and lost.is_empty():
		return false
	%HatchBox.visible = hatched != null
	if hatched != null:
		%Portrait.texture = hatched.data.get_texture(BoardState.PLAYER)
		%SpellIcon.texture = hatched.spell.icon if hatched.spell != null else null
		%HatchName.text = hatched.title()
		var text := "Общая стоимость: %d\n%s" % [hatched.total_cost(), hatched.data.description]
		if hatched.spell != null:
			text += "\n%s: %s" % [hatched.spell.display_name, hatched.spell.description]
		%HatchInfo.text = text + "\n\n" + where
	%LostBox.visible = not lost.is_empty()
	for child in %LostList.get_children():
		child.queue_free()
	for ap in lost:
		var row := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = ap.data.get_texture(BoardState.PLAYER)
		icon.custom_minimum_size = Vector2(LOST_ROW_HEIGHT, LOST_ROW_HEIGHT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var label := Label.new()
		var crowned: bool = ap.status != null and ap.status.id == &"crowned"
		label.text = ap.title() + (" — погиб в бою, корона перешла к наследнику" if crowned
				else " — погибла в бою: кристальные фигуры не возвращаются")
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		%LostList.add_child(row)
	title = "Инкубатор: вылупилась фигура!" if hatched != null else "Потери"
	reset_size()  # подогнать высоту под содержимое
	popup_centered()
	return true
