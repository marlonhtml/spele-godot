extends Node
# all game sounds go through here (autoload Audio)
# muffles sound on pause, slow motion and low hp

const Sounds = preload("res://scripts/audio/sounds.gd")
const Volume = preload("res://scripts/audio/volume.gd")
const Music = preload("res://scripts/audio/music.gd")
const Ambience = preload("res://scripts/audio/ambience.gd")

const PLAYERS := 16
const HEARING := 1600.0
const LOW_HP := 0.25           # below 25% hp
const OPEN := 20500.0
const FAR_SHOT := 700.0

var music: Music
var ambience: Ambience

var _sfx: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer2D] = []
var _ui: Array[AudioStreamPlayer] = []
var _heartbeat: AudioStreamPlayer
var _low_hp: AudioStreamPlayer
var _concentration: AudioStreamPlayer

var _was_paused := false
var _was_slow := false
var _low := false
var _dead := false
var _filter_tweens := {}
var _last_played := {}
var _no_click_frame := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	music = Music.new()
	music.name = "Music"
	add_child(music)
	ambience = Ambience.new()
	ambience.name = "Ambience"
	add_child(ambience)

	for i in PLAYERS:
		_sfx.append(_make_player(Node.PROCESS_MODE_PAUSABLE))
		var world := AudioStreamPlayer2D.new()
		world.process_mode = Node.PROCESS_MODE_PAUSABLE
		world.max_distance = HEARING
		add_child(world)
		_world.append(world)
	for i in 4:
		_ui.append(_make_player(Node.PROCESS_MODE_ALWAYS))
	_heartbeat = _make_player(Node.PROCESS_MODE_PAUSABLE)
	_heartbeat.finished.connect(func() -> void:
		if _low:
			_heartbeat.play())
	_concentration = _make_player(Node.PROCESS_MODE_ALWAYS)
	_low_hp = _make_player(Node.PROCESS_MODE_PAUSABLE)
	_low_hp.finished.connect(func() -> void:
		if _low:
			_low_hp.play())

	Volume.restore()
	get_tree().node_added.connect(_on_node_added)
	get_tree().scene_changed.connect(_on_scene_changed)
	_on_scene_changed.call_deferred()


func _process(_delta: float) -> void:
	var paused := get_tree().paused
	if paused != _was_paused:
		_was_paused = paused
		_update_filters()

	var slow := Engine.time_scale < 0.99
	if slow != _was_slow:
		_was_slow = slow
		_on_slow_changed(slow)


# always = keeps playing on pause
func play(id: String, always: bool = false) -> void:
	var stream := Sounds.pick(id)
	var info := Sounds.info(id)
	if stream == null or _on_cooldown(id, info):
		return
	var pool := _ui if always or info["bus"] == "UI" else _sfx
	var player := _free(pool) as AudioStreamPlayer
	player.stream = stream
	player.bus = info["bus"]
	player.volume_db = info["volume"]
	player.pitch_scale = 1.0 + randf_range(-info["pitch"], info["pitch"])
	player.play()


# menu sound instead of the normal click
func play_ui(id: String) -> void:
	_no_click_frame = Engine.get_process_frames()
	play(id, true)


# sound at a spot in the world
func play_at(id: String, spot: Vector2, delay: float = 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay, false).timeout.connect(play_at.bind(id, spot))
		return
	var camera := get_viewport().get_camera_2d()
	if camera and camera.get_screen_center_position().distance_to(spot) > HEARING:
		return
	var stream := Sounds.pick(id)
	var info := Sounds.info(id)
	if stream == null or _on_cooldown(id, info):
		return
	var player := _free(_world) as AudioStreamPlayer2D
	player.stream = stream
	player.bus = info["bus"]
	player.volume_db = info["volume"]
	player.pitch_scale = 1.0 + randf_range(-info["pitch"], info["pitch"])
	player.global_position = spot
	player.play()


func enemy_shot(spot: Vector2) -> void:
	var camera := get_viewport().get_camera_2d()
	var far := camera != null and camera.get_screen_center_position().distance_to(spot) > FAR_SHOT
	play_at("enemyshot_far" if far else "enemyshot", spot)


func step(spot: Vector2) -> void:
	play_at("step", spot)


# no sound when a bullet hits a person
func bullet_hit(body: Node, spot: Vector2, team: String) -> void:
	if body.has_method("take_damage") and body.get("team") != team:
		return
	play_at("bulletdirt", spot)


func hurt(hp: float) -> void:
	play("hurt")
	set_hp(hp)


# heartbeat and low_hp below LOW_HP
func set_hp(hp: float) -> void:
	var low := hp < LOW_HP
	if low == _low:
		return
	_low = low
	if low:
		_loop(_heartbeat, "heartbeat")
		_loop(_low_hp, "low_hp")
	else:
		_heartbeat.stop()
		_low_hp.stop()
	_update_filters()


func died() -> void:
	_dead = true
	_low = false
	_heartbeat.stop()
	_low_hp.stop()
	play("death", true)
	music.death("gameover")
	_update_filters()


func _update_filters() -> void:
	var paused := get_tree().paused
	var music_hz := OPEN
	var ambience_hz := OPEN
	var sfx_hz := OPEN
	if _low:
		music_hz = 1200.0
		ambience_hz = 1200.0
	if _was_slow:
		music_hz = minf(music_hz, 800.0)
		ambience_hz = minf(ambience_hz, 800.0)
	if paused:
		ambience_hz = 500.0
		sfx_hz = 500.0
		if not _dead:
			music_hz = 500.0
	_muffle("Music", music_hz)
	_muffle("Ambience", ambience_hz)
	_muffle("SFX", sfx_hz)


func _muffle(bus: String, hz: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus)
	if bus_index == -1 or AudioServer.get_bus_effect_count(bus_index) == 0:
		return
	var filter := AudioServer.get_bus_effect(bus_index, 0) as AudioEffectLowPassFilter
	if filter == null:
		return
	if _filter_tweens.has(bus):
		(_filter_tweens[bus] as Tween).kill()
	if hz < OPEN:
		AudioServer.set_bus_effect_enabled(bus_index, 0, true)
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_method(func(v: float) -> void: filter.cutoff_hz = exp(v),
		log(filter.cutoff_hz), log(hz), 0.35)
	if hz >= OPEN:
		tween.tween_callback(func() -> void: AudioServer.set_bus_effect_enabled(bus_index, 0, false))
	_filter_tweens[bus] = tween


# slow motion slows the audio too
func _on_slow_changed(slow: bool) -> void:
	if slow:
		AudioServer.playback_speed_scale = lerpf(1.0, Engine.time_scale, 0.6)
		_play_concentration()
	else:
		AudioServer.playback_speed_scale = 1.0
		if _concentration.playing:
			var fade := create_tween()
			fade.tween_property(_concentration, "volume_db", -60.0, 0.3)
			fade.tween_callback(_concentration.stop)
	_update_filters()


# concentration sound sped up to end with the slow motion
func _play_concentration() -> void:
	var stream := Sounds.pick("concentration")
	if stream == null:
		return
	var info := Sounds.info("concentration")
	var seconds := 0.0
	var controller = get_node("/root/GlobalControl").get("concentration_controller")
	if controller != null and controller.get("slow_motion_timer") != null:
		seconds = (controller.slow_motion_timer as Timer).time_left
	var speed := 1.0
	if seconds > 0.0:
		speed = clampf(stream.get_length() / (seconds * AudioServer.playback_speed_scale), 0.5, 2.0)
	_concentration.stream = stream
	_concentration.bus = info["bus"]
	_concentration.volume_db = info["volume"]
	_concentration.pitch_scale = speed
	_concentration.play()


func _on_scene_changed() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var scene_name := scene.scene_file_path.get_file().get_basename()
	for player in _sfx:
		player.stop()
	for player in _world:
		player.stop()
	_heartbeat.stop()
	_low_hp.stop()
	_concentration.stop()
	_low = false
	_dead = false
	_was_slow = Engine.time_scale < 0.99
	if not _was_slow:
		AudioServer.playback_speed_scale = 1.0
	_update_filters()

	music.new_scene(scene_name)
	ambience.new_scene(scene_name)


# hover and click on every button
func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("has_sound"):
		node.set_meta("has_sound", true)
		var button := node as BaseButton
		button.mouse_entered.connect(play.bind("hover"))
		button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	if Engine.get_process_frames() != _no_click_frame:
		play("click")


func _make_player(mode: Node.ProcessMode) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.process_mode = mode
	add_child(player)
	return player


func _loop(player: AudioStreamPlayer, id: String) -> void:
	var stream := Sounds.pick(id)
	if stream == null:
		return
	var info := Sounds.info(id)
	player.stream = stream
	player.bus = info["bus"]
	player.volume_db = info["volume"]
	player.play()


func _on_cooldown(id: String, info: Dictionary) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(id, -100.0)) < info["cooldown"]:
		return true
	_last_played[id] = now
	return false


func _free(pool: Array) -> Node:
	for player in pool:
		if not player.playing:
			return player
	return pool[0]
