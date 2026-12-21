extends Node
# level background sounds

const Sounds = preload("res://scripts/audio/sounds.gd")

# loops play all the time, random = [sound, min s, max s]
const SCENES := {
	"level1": {"loops": ["wind", "insects"], "random": [["hawk", 20.0, 60.0], ["cattle", 40.0, 90.0]]},
	"level2": {"loops": ["wind", "insects"], "random": [["hawk", 20.0, 60.0], ["cattle", 40.0, 90.0]]},
}

const FADE := 4.0
const SILENT := -80.0

var _loops: Array[AudioStreamPlayer] = []
var _randoms: Array = []
var _random_player: AudioStreamPlayer


func _ready() -> void:
	_random_player = AudioStreamPlayer.new()
	_random_player.bus = "Ambience"
	add_child(_random_player)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	for entry in _randoms:
		entry[3] -= delta
		if entry[3] <= 0.0:
			entry[3] = randf_range(entry[1], entry[2])
			_play_random(entry[0])


func new_scene(scene_name: String) -> void:
	stop()
	var setup: Dictionary = SCENES.get(scene_name, {})
	for id in setup.get("loops", []):
		_start_loop(id)
	for entry in setup.get("random", []):
		_randoms.append([entry[0], entry[1], entry[2], randf_range(entry[1], entry[2])])


func stop(fade: float = FADE) -> void:
	for player in _loops:
		var tween := create_tween()
		tween.tween_property(player, "volume_db", SILENT, fade)
		tween.tween_callback(player.queue_free)
	_loops.clear()
	_randoms.clear()


func _start_loop(id: String) -> void:
	var stream := Sounds.pick(id)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.bus = Sounds.info(id)["bus"]
	player.stream = stream
	player.volume_db = SILENT
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.finished.connect(player.play)
	add_child(player)
	player.play()
	create_tween().tween_property(player, "volume_db", Sounds.info(id)["volume"], FADE)
	_loops.append(player)


func _play_random(id: String) -> void:
	var stream := Sounds.pick(id)
	if stream == null:
		return
	var info := Sounds.info(id)
	_random_player.stream = stream
	_random_player.volume_db = info["volume"]
	_random_player.pitch_scale = 1.0 + randf_range(-info["pitch"], info["pitch"])
	_random_player.play()
