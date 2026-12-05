extends Node
## Музыка: Music.play("menu"). Файлы — res://art/music/<id>.ogg или .mp3 (CC0, OpenGameArt, см. art/music/CREDITS.txt).
## Треки зациклены; при смене трека старый плавно затихает, новый плавно нарастает.
## Тот же трек повторно не перезапускается (бой → бой продолжает играть).

const IDS := ["menu", "battle", "boss", "shop"]
## Громкость музыки: тише звуков, чтобы не заглушать ходы и взятия.
const VOLUME_DB := -12.0
const SILENT_DB := -60.0
const FADE := 1.2

var current := ""
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _tweens: Array[Tween] = [null, null]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in IDS:
		for ext in ["ogg", "mp3"]:
			var path := "res://art/music/%s.%s" % [id, ext]
			if ResourceLoader.exists(path):
				var s: AudioStream = load(path)
				if "loop" in s:
					s.loop = true
				_streams[id] = s
				break
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)


func has_track(id: String) -> bool:
	return _streams.has(id)


## Включить трек id (с плавным переходом). Пустой id — тишина.
func play(id: String) -> void:
	if id == current and (id == "" or _players[_active].playing or not GameSettings.music_on):
		return
	current = id
	_fade_out(_active)
	if id == "" or not GameSettings.music_on or not _streams.has(id):
		return
	_active = 1 - _active
	var p := _players[_active]
	p.stream = _streams[id]
	p.volume_db = SILENT_DB
	p.play()
	_fade(_active, VOLUME_DB)


## Музыку выключили или включили в настройках.
func refresh() -> void:
	if GameSettings.music_on:
		var id := current
		current = ""
		play(id)
	else:
		_fade_out(_active)


func _fade_out(i: int) -> void:
	if _players[i].playing:
		_fade(i, SILENT_DB, true)


func _fade(i: int, to_db: float, stop_after := false) -> void:
	if _tweens[i] != null:
		_tweens[i].kill()
	var t := create_tween()
	t.tween_property(_players[i], "volume_db", to_db, FADE).set_trans(Tween.TRANS_SINE)
	if stop_after:
		t.tween_callback(_players[i].stop)
	_tweens[i] = t
