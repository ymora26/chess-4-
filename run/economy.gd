class_name Economy
## Награда за партию. Все числа экономики — здесь.

const WIN_REWARD := 3
## Бонус за время: [доля оставшегося таймера, монеты] — берётся первый подходящий.
const TIME_BONUS := [[0.5, 2], [0.25, 1]]
## +1 монета за каждые столько очков преимущества в материале.
const MATERIAL_STEP := 3
const MATERIAL_BONUS_MAX := 3


## Награда за партию: {total, lines: [[текст, монеты], ...]}. За поражение — 0.
static func reward(won: bool, time_left: float, time_limit: float, player_material: int, enemy_material: int) -> Dictionary:
	var lines: Array = []
	if not won:
		return {total = 0, lines = lines}
	lines.append(["Победа", WIN_REWARD])
	var share := time_left / time_limit if time_limit > 0.0 else 0.0
	for tb in TIME_BONUS:
		if share >= tb[0]:
			lines.append(["Осталось ≥ %d%% времени" % int(tb[0] * 100), tb[1]])
			break
	var advantage := player_material - enemy_material
	var mat := mini(MATERIAL_BONUS_MAX, maxi(0, advantage) / MATERIAL_STEP)
	if mat > 0:
		lines.append(["Преимущество в материале +%d" % advantage, mat])
	var total := 0
	for l in lines:
		total += l[1]
	return {total = total, lines = lines}
