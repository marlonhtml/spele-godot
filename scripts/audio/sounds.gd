extends RefCounted
# every sound: file in res://audio/, variations as name_01, name_02...
# volume in dB (0 = as recorded, -6 = half), pitch = random pitch change, cooldown = min seconds between plays

const ROOT := "res://audio/"
const EXTENSIONS: Array[String] = ["ogg", "mp3", "wav"]
const MAX_TAKES := 8

const LIST := {
	# menu
	"hover":         {"file": "sfx/hover", "bus": "UI", "volume": -6.0, "pitch": 0.05, "cooldown": 0.04},
	"click":         {"file": "sfx/click", "bus": "UI"},
	"startgame":     {"file": "sfx/startgame", "bus": "UI"},
	"mission":       {"file": "sfx/mission", "bus": "UI"},
	"kill":          {"file": "sfx/kill", "bus": "UI", "volume": -3.0, "pitch": 0.03},

	# guns
	"shot":          {"file": "sfx/shot", "bus": "SFX", "pitch": 0.06},
	"dryfire":       {"file": "sfx/dryfire", "bus": "SFX", "pitch": 0.04, "cooldown": 0.3},
	"reload":        {"file": "sfx/reload", "bus": "SFX"},
	"lastbullet":    {"file": "sfx/lastbullet", "bus": "SFX", "volume": -3.0},
	"pickupgun":     {"file": "sfx/pickupgun", "bus": "SFX"},

	# enemies
	"enemyshot":     {"file": "sfx/enemyshot", "bus": "SFX", "volume": -2.0, "pitch": 0.07},
	"enemyshot_far": {"file": "sfx/enemyshot_far", "bus": "SFX", "volume": -4.0, "pitch": 0.07},

	# player
	"hurt":          {"file": "sfx/hurt", "bus": "SFX", "pitch": 0.05},
	"death":         {"file": "sfx/death", "bus": "SFX"},
	"heartbeat":     {"file": "sfx/heartbeat", "bus": "SFX"},
	"low_hp":        {"file": "sfx/low_hp", "bus": "SFX", "volume": -12.0},
	"step":          {"file": "sfx/step", "bus": "SFX", "volume": -6.0, "pitch": 0.08},
	"bulletdirt":    {"file": "sfx/bulletdirt", "bus": "SFX", "pitch": 0.08},
	"concentration": {"file": "sfx/concentration", "bus": "UI"},

	# music
	"menumusic":     {"file": "music/menumusic", "bus": "Music"},
	"levelmusic":    {"file": "music/levelmusic", "bus": "Music"},
	"fightmusic":    {"file": "music/fightmusic", "bus": "Music"},
	"levelstart":    {"file": "music/levelstart", "bus": "Music"},
	"gameover":      {"file": "music/gameover", "bus": "Music"},

	# ambience
	"wind":          {"file": "ambience/wind", "bus": "Ambience"},
	"insects":       {"file": "ambience/insects", "bus": "Ambience", "volume": -6.0},
	"hawk":          {"file": "ambience/hawk", "bus": "Ambience", "pitch": 0.05},
	"cattle":        {"file": "ambience/cattle", "bus": "Ambience", "volume": -4.0, "pitch": 0.05},
}

static var _cache := {}
static var _replaced := {}
static var _last := {}


# random variation, never the same one twice in a row
static func pick(id: String) -> AudioStream:
	var takes := _takes(id)
	if takes.is_empty():
		return null
	var index := randi() % takes.size()
	if takes.size() > 1 and index == _last.get(id, -1):
		index = (index + 1 + randi() % (takes.size() - 1)) % takes.size()
	_last[id] = index
	return takes[index]


static func has(id: String) -> bool:
	return not _takes(id).is_empty()


static func info(id: String) -> Dictionary:
	var entry: Dictionary = LIST.get(id, {})
	return {
		"bus": entry.get("bus", "SFX"),
		"volume": float(entry.get("volume", 0.0)),
		"pitch": float(entry.get("pitch", 0.0)),
		"cooldown": float(entry.get("cooldown", 0.0)),
	}


# use a sound made in code instead of the file (tests)
static func replace(id: String, stream: AudioStream) -> void:
	_replaced[id] = stream
	_cache.erase(id)


static func _takes(id: String) -> Array:
	if _cache.has(id):
		return _cache[id]
	var takes: Array = []
	if _replaced.has(id):
		takes.append(_replaced[id])
	elif LIST.has(id):
		var base: String = ROOT + LIST[id]["file"]
		var names: Array[String] = [base]
		for i in range(1, MAX_TAKES + 1):
			names.append("%s_%02d" % [base, i])
		for file_name in names:
			for ext in EXTENSIONS:
				var path := file_name + "." + ext
				if ResourceLoader.exists(path):
					var stream := load(path) as AudioStream
					if stream != null:
						takes.append(stream)
					break
	else:
		push_warning("Sounds: no sound called '%s'" % id)
	_cache[id] = takes
	return takes
