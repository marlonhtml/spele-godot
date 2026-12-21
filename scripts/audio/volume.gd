extends RefCounted
# volume sliders, 0 to 1 per bus, saved between sessions

const SAVE_PATH := "user://volume.cfg"
const BUSES: Array[String] = ["Master", "Music", "Ambience", "SFX", "UI"]

# first launch and reset
const DEFAULTS := {
	"Master": 1.0,
	"Music": 0.8,
	"Ambience": 0.2,
	"SFX": 1.0,
	"UI": 0.8,
}


static func change(bus: String, amount: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		push_warning("Volume: no bus called '%s'" % bus)
		return
	amount = clampf(amount, 0.0, 1.0)
	AudioServer.set_bus_volume_linear(index, amount)
	AudioServer.set_bus_mute(index, amount <= 0.0)


static func value(bus: String) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return 0.0
	return AudioServer.get_bus_volume_linear(index)


static func save() -> void:
	var config := ConfigFile.new()
	for bus in BUSES:
		config.set_value("volume", bus, value(bus))
	config.save(SAVE_PATH)


static func restore() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for bus in BUSES:
		change(bus, float(config.get_value("volume", bus, DEFAULTS[bus])))


static func reset() -> void:
	for bus in BUSES:
		change(bus, DEFAULTS[bus])
	save()
