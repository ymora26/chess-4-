class_name PieceInfoPanel
extends PanelContainer
## Панель информации о фигуре: название, как ходит, заклинание, статус, общая стоимость.

const DIRECTION_NAMES := ["вверх", "вправо", "вниз", "влево"]


func _ready() -> void:
	clear()


func clear() -> void:
	%Portrait.texture = null
	%NameLabel.text = "Фигура не выбрана"
	%SideLabel.text = ""
	%CostLabel.text = ""
	%MovesLabel.text = "Нажмите на любую фигуру, чтобы узнать о ней."
	%SpellLabel.text = ""
	%StatusLabel.text = ""


## Показать не фигуру (карточку заклинания или статуса).
func show_text(icon: Texture2D, title: String, cost_text: String, text: String) -> void:
	clear()
	%Portrait.texture = icon
	%NameLabel.text = title
	%CostLabel.text = cost_text
	%MovesLabel.text = text


func show_piece(p: PieceInstance) -> void:
	%Portrait.texture = p.data.get_texture(p.side)
	var title := p.data.display_name
	if p.data != p.base_data:
		title += " (была: %s)" % p.base_data.display_name
	%NameLabel.text = title
	%SideLabel.text = "Ваша фигура" if p.side == BoardState.PLAYER else "Фигура врага"
	var parts := "фигура %d" % p.data.cost
	if p.spell != null:
		parts += " + заклинание %d" % p.spell.cost
	if p.status != null:
		parts += " + статус %d" % p.status.cost
	%CostLabel.text = "Общая стоимость: %d (%s)" % [p.total_cost(), parts]
	var moves := p.data.description
	if p.data.has_random_form():
		if p.form != null:
			moves += "\nСейчас ходит как %s: %s" % [p.form.display_name.to_lower(), p.form.description]
		else:
			moves += "\nКубик ещё не брошен."
	if not p.data.cycle_forms.is_empty() and p.form != null:
		moves += "\nСейчас ходит как %s." % p.form.display_name.to_lower()
	if p.move_data().rotating_direction:
		var screen_dir := (p.facing + (2 if p.side == BoardState.ENEMY else 0)) % 4
		moves += "\nСейчас стрелка смотрит %s." % DIRECTION_NAMES[screen_dir]
	%MovesLabel.text = moves
	%SpellLabel.text = "Заклинание: " + (p.spell.display_name + " — " + p.spell.description if p.spell != null else "нет")
	%StatusLabel.text = "Статус: " + (p.status.display_name + " — " + p.status.description if p.status != null else "нет")
