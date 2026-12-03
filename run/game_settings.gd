extends Node
## Настройки игрока, сохраняются в user://settings.cfg: звук и какие подсказки обучения уже показаны.

const PATH := "user://settings.cfg"

var sound_on := true
var hints_on := true
var _seen: Dictionary = {}


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	sound_on = cfg.get_value("audio", "sound_on", true)
	hints_on = cfg.get_value("hints", "hints_on", true)
	for id in cfg.get_value("hints", "seen", PackedStringArray()):
		_seen[id] = true


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "sound_on", sound_on)
	cfg.set_value("hints", "hints_on", hints_on)
	cfg.set_value("hints", "seen", PackedStringArray(_seen.keys()))
	cfg.save(PATH)


## Подсказку id ещё надо показать?
func hint_needed(id: String) -> bool:
	return hints_on and not _seen.has(id)


func mark_hint_seen(id: String) -> void:
	_seen[id] = true
	save()


## «Показать обучение заново».
func reset_hints() -> void:
	_seen.clear()
	hints_on = true
	save()