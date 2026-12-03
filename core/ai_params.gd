class_name AIParams
extends RefCounted
## Параметры ИИ, вычисленные из одного числа «ум» 1–100.

var level: int = 50
## Глубина поиска в полуходах.
var depth: int = 2
## Шанс сделать случайный ход (0..1).
var random_chance: float = 0.0
## Шанс не заметить, что можно съесть коронованного (0..1). Только у слабого ИИ (ум < 50).
var miss_win_chance: float = 0.0
## Шум в оценке позиции: случайно ± noise очков.
var noise: float = 0.0
## Лимит времени на ход, секунды. По истечении — лучший найденный ход.
var time_limit: float = 1.0
## Бонус за каждого своего защитника рядом с коронованным (ум от 60).
var guard_bonus: float = 0.0
## Повышенный вес кристальных фигур и наследника противника (ум от 80).
var heavy_weights: bool = false


static func from_level(value: int) -> AIParams:
	var p := AIParams.new()
	p.level = clampi(value, 1, 100)
	if p.level <= 33:
		p.depth = 1
	elif p.level <= 67:
		p.depth = 2
	else:
		p.depth = 3
	p.random_chance = maxf(0.0, 0.40 - p.level * 0.004)
	p.miss_win_chance = maxf(0.0, 0.40 - p.level * 0.008)
	p.noise = (100 - p.level) / 20.0
	p.time_limit = 0.3 + p.level * 0.015
	p.guard_bonus = 0.5 if p.level >= 60 else 0.0
	p.heavy_weights = p.level >= 80
	return p
