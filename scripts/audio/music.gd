extends Node
# music per scene, fight music when an enemy starts shooting at you

const Sounds = preload("res://scripts/audio/sounds.gd")

# track loops, start plays once, fight = fight music
const SCENES := {
	"main_menu": {"track": "menumusic"},
	"levels":    {"track": "menumusic"},
	"level1":    {"track": "levelmusic", "start": "levelstart", "fight": "fightmusic"},
	"level2":    {"track": "levelmusic", "start": "levelstart", "fight": "fightmusic"},
}

const FADE := 3.0
const FIGHT_END := 5.0   # s without attackers before the fight music stops
const SILENT := -80.0

enum Fight { OFF, ON, FADING }

var _player: AudioStreamPlayer
var _old_player: AudioStreamPlayer
var _once_player: AudioStreamPlayer
var _track := ""
var _attackers := {}
var _tweens := {}

var _fight_player: AudioStreamPlayer
var _fight_track := ""
var _fight := Fight.OFF
var _quiet := 0.0


func _ready() -> void:
	_player = _make_player()
	_old_player = _make_player()
	_once_player = _make_player()
	_fight_player = _make_player()


func new_scene(scene_name: String) -> void:
	_once_player.stop()
	fight_clear()
	_stop_fight(0.0)
	var setup: Dictionary = SCENES.get(scene_name, {})
	_fight_track = setup.get("fight", "")
	if setup.has("track"):
		play(setup["track"])
	else:
		stop()
	if setup.has("start"):
		play_once(setup["start"])


func play(id: String) -> void:
	if id == _track and _player.playing:
		_fade_in()
		return
	_track = id
	_crossfade(Sounds.pick(id))


func stop(fade: float = FADE) -> void:
	_track = ""
	_fade_out(_player, fade)
	_stop_fight(fade)


func play_once(id: String) -> void:
	var stream := Sounds.pick(id)
	if stream == null:
		return
	_once_player.stream = stream
	_once_player.volume_db = Sounds.info(id)["volume"]
	_once_player.play()


# music slows down like a tape, then plays the death music
func death(id: String) -> void:
	fight_clear()
	_fight_track = ""
	for player: AudioStreamPlayer in [_player, _fight_player]:
		if not player.playing:
			continue
		var slow := _tween_for(player)
		slow.set_parallel(true)
		slow.tween_property(player, "pitch_scale", 0.25, 1.2).set_ease(Tween.EASE_IN)
		slow.tween_property(player, "volume_db", -40.0, 1.2).set_ease(Tween.EASE_IN)
	var tween := _new_tween()
	tween.tween_interval(1.2)
	tween.tween_callback(func() -> void:
		stop(0.0)
		play_once(id))


func is_fight() -> bool:
	return _fight != Fight.OFF


func fight_on(enemy: Node) -> void:
	_attackers[enemy.get_instance_id()] = true
	_start_fight()


func fight_off(enemy: Node) -> void:
	_attackers.erase(enemy.get_instance_id())


func fight_clear() -> void:
	_attackers.clear()


func _process(delta: float) -> void:
	if _fight != Fight.ON or get_tree().paused:
		return
	if not _attackers.is_empty():
		_quiet = 0.0
		return
	_quiet += delta / maxf(Engine.time_scale, 0.001)
	if _quiet >= FIGHT_END:
		_end_fight()


func _start_fight() -> void:
	if _fight_track == "" or _fight == Fight.ON:
		return
	var volume: float = Sounds.info(_fight_track)["volume"]
	if _fight == Fight.FADING and _fight_player.playing:
		_tween_for(_fight_player).tween_property(_fight_player, "volume_db", volume, 0.6)
	else:
		var stream := Sounds.pick(_fight_track)
		if stream == null:
			return
		if _tweens.has(_fight_player):
			(_tweens[_fight_player] as Tween).kill()
		_fight_player.stream = stream
		_fight_player.pitch_scale = 1.0
		_fight_player.volume_db = volume
		_fight_player.play()
	_fight = Fight.ON
	_quiet = 0.0
	_fade_out_track()


func _end_fight() -> void:
	_fight = Fight.FADING
	var tween := _tween_for(_fight_player)
	tween.tween_property(_fight_player, "volume_db", SILENT, FADE)
	tween.tween_callback(func() -> void:
		_fight_player.stop()
		_fight = Fight.OFF)
	_fade_in()


func _stop_fight(fade: float) -> void:
	_fight = Fight.OFF
	_quiet = 0.0
	_fade_out(_fight_player, fade)


func _fade_out_track() -> void:
	if _player.playing:
		_tween_for(_player).tween_property(_player, "volume_db", SILENT, FADE)


func _fade_in() -> void:
	if _player.playing and _track != "":
		_tween_for(_player).tween_property(_player, "volume_db", 0.0, FADE)


func _crossfade(stream: AudioStream) -> void:
	var previous := _player
	_player = _old_player
	_old_player = previous
	_fade_out(_old_player, FADE)
	if stream == null:
		return
	_player.stream = stream
	_player.pitch_scale = 1.0
	_player.volume_db = SILENT
	_player.play()
	_tween_for(_player).tween_property(_player, "volume_db", 0.0, FADE)


func _fade_out(player: AudioStreamPlayer, fade: float) -> void:
	if not player.playing:
		return
	if fade <= 0.0:
		if _tweens.has(player):
			(_tweens[player] as Tween).kill()
		player.stop()
		return
	var tween := _tween_for(player)
	tween.tween_property(player, "volume_db", SILENT, fade)
	tween.tween_callback(player.stop)


func _tween_for(player: AudioStreamPlayer) -> Tween:
	if _tweens.has(player):
		(_tweens[player] as Tween).kill()
	var tween := _new_tween()
	_tweens[player] = tween
	return tween


func _make_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = "Music"
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.finished.connect(_on_finished.bind(player))
	add_child(player)
	return player


# loop even if the file isn't set to loop
func _on_finished(player: AudioStreamPlayer) -> void:
	if player == _player and _track != "":
		player.play()
	elif player == _fight_player and _fight == Fight.ON:
		player.play()


func _new_tween() -> Tween:
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	return tween
