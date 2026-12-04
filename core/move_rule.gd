class_name MoveRule
extends Resource
## Одно правило хода фигуры.
##
## Направление задаётся с точки зрения владельца:
##   x+ — вправо, y+ — ВПЕРЁД (к противнику).
## Пример: (0, 1) — шаг вперёд, (1, 1) — по диагонали вперёд-вправо, (1, 2) — ход коня.
## Для врага ход отражается по вертикали автоматически.

enum Mode {
	MOVE_AND_CAPTURE,  ## Ходит и бьёт.
	MOVE_ONLY,         ## Только ходит на пустую клетку (шаг пешки).
	CAPTURE_ONLY,      ## Только бьёт (взятие пешки).
}

enum Symmetry {
	NONE,       ## Только dir.
	MIRROR_X,   ## dir и его зеркало по x: (1,1) → (1,1), (-1,1).
	ROTATE_4,   ## dir и его 3 поворота на 90°: (0,1) → все 4 ортогонали.
	ALL_8,      ## Повороты + зеркала: (1,2) → все 8 ходов коня.
}

## Направление (шаг) в координатах владельца.
@export var dir: Vector2i = Vector2i(0, 1)
## Размножение направления, чтобы не писать 4–8 одинаковых правил.
@export var symmetry: Symmetry = Symmetry.NONE
## Скользит по направлению до препятствия (как ладья) или делает один шаг (как конь).
@export var slide: bool = false
## Ограничение скольжения в шагах (0 — без ограничения). Работает только при slide.
@export_range(0, 32) var max_steps: int = 0
## Проходит сквозь фигуры (лучник).
@export var ignore_blockers: bool = false
## Бьёт только по свободной линии: между фигурой и жертвой не должно быть фигур
## (сквозь фигуры — только ход на пустую клетку). Лучник.
@export var capture_needs_clear_path: bool = false
## Прыжок на 2 клетки не сквозь фигуры: нужна хотя бы одна свободная клетка, соседняя и с фигурой,
## и с целью, — через неё фигура «шагает» (как два шага короля). Годзилла.
@export var needs_free_step: bool = false
@export var mode: Mode = Mode.MOVE_AND_CAPTURE
## Если фигура ещё не ходила, можно сделать 2 шага (пешка).
@export var double_first_step: bool = false
## Всегда можно сделать 2 шага (блатная пешка).
@export var always_double_step: bool = false

var _dirs_cache: Array[Vector2i] = []


## Все направления правила с учётом symmetry (в координатах владельца).
func get_dirs() -> Array[Vector2i]:
	if not _dirs_cache.is_empty():
		return _dirs_cache
	# Собираем в локальный массив и подменяем кэш одним присваиванием:
	# get_dirs могут вызвать одновременно ИИ в потоке и подсветка ходов.
	var dirs: Array[Vector2i] = []
	var base: Array[Vector2i] = [dir]
	match symmetry:
		Symmetry.MIRROR_X:
			base.append(Vector2i(-dir.x, dir.y))
		Symmetry.ROTATE_4:
			base = _rotations(dir)
		Symmetry.ALL_8:
			base = _rotations(dir)
			base.append_array(_rotations(Vector2i(-dir.x, dir.y)))
	for d in base:
		if not dirs.has(d):
			dirs.append(d)
	_dirs_cache = dirs
	return dirs


static func _rotations(d: Vector2i) -> Array[Vector2i]:
	return [d, Vector2i(d.y, -d.x), -d, Vector2i(-d.y, d.x)]
