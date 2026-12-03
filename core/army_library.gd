class_name ArmyLibrary
extends Resource
## Все войска врагов (res://data/army_library.tres). Новое войско добавляйте сюда.

@export var armies: Array[ArmyData] = []


func candidates(ante: int, blind: int) -> Array[ArmyData]:
	var result: Array[ArmyData] = []
	for a in armies:
		if a.ante == ante and a.blind == blind:
			result.append(a)
	return result
