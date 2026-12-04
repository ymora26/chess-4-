extends Node
## Звуки: Sfx.play("move"). Файлы — res://art/sounds/<id>.ogg, .mp3 или .wav (берётся первый найденный).
## Каждая кнопка в игре сама щёлкает при нажатии (подключаемся к новым кнопкам в дереве).

const IDS := ["move", "capture", "select", "click", "buy", "sell", "reroll", "error",
	"dice", "promote", "win", "lose", "run_win"]
const VOICES := 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in IDS:
		for ext in ["ogg", "mp3", "wav"]:
			var path := "res://art/sounds/%s.%s" % [id, ext]
			if ResourceLoader.exists(path):
				_streams[id] = load(path)
				break
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	get_tree().node_added.connect(_on_node_added)


func play(id: String, pitch_jitter := 0.0, volume_db := 0.0) -> void:
	if not GameSettings.sound_on or not _streams.has(id):
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = _streams[id]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("no_click_sound"):
		node.pressed.connect(play.bind("click", 0.0, -4.0))