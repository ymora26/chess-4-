extends Node
## Настройки игрока, сохраняются в user://settings.cfg: звук, режим отладки и какие подсказки обучения уже показаны.

const PATH := "user://settings.cfg"

var sound_on := true
var music_on := true
## Рекорд бесконечного режима: больше всего пройденных волн.
var endless_best := 0
var hints_on := true
## Режим отладки: тестовые партии в меню и кнопки «Победа/Поражение» в бою. По умолчанию выключен.
var debug_on := false
var _seen: Dictionary = {}


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	sound_on = cfg.get_value("audio", "sound_on", true)
	music_on = cfg.get_value("audio", "music_on", true)
	endless_best = cfg.get_value("records", "endless_best", 0)
	hints_on = cfg.get_value("hints", "hints_on", true)
	debug_on = cfg.get_value("debug", "debug_on", false)
	for id in cfg.get_value("hints", "seen", PackedStringArray()):
		_seen[id] = true


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "sound_on", sound_on)
	cfg.set_value("audio", "music_on", music_on)
	cfg.set_value("records", "endless_best", endless_best)
	cfg.set_value("hints", "hints_on", hints_on)
	cfg.set_value("debug", "debug_on", debug_on)
	cfg.set_value("hints", "seen", PackedStringArray(_seen.keys()))
	cfg.save(PATH)


## F11 или Alt+Enter — переключить полный экран и окно (по умолчанию игра на весь экран, см. project.godot).
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or OS.has_feature("web"):
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()


## Подсказку id ещё надо показать?
func hint_needed(id: String) -> bool:
	return hints_on and not _seen.has(id)


func mark_hint_seen(id: String) -> void:
	_seen[id] = true
	save()


## Бесконечный режим окончен: пройдено waves волн. true — новый рекорд.
func record_endless(waves: int) -> bool:
	if waves <= endless_best:
		return false
	endless_best = waves
	save()
	return true


## «Показать обучение заново».
func reset_hints() -> void:
	_seen.clear()
	hints_on = true
	save()