extends CanvasLayer
# pause menu on P / Esc (autoload Pause), also the settings for the main menu

const Volume = preload("res://scripts/audio/volume.gd")

const LABELS := {
	"Master": "Master",
	"Music": "Music",
	"Ambience": "Ambience",
	"SFX": "Effects",
	"UI": "Menus",
}

@onready var main_panel: Control = %MainPanel
@onready var settings_panel: Control = %SettingsPanel
@onready var sliders_box: VBoxContainer = %Sliders

var _sliders := {}
var _from_menu := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_build_sliders()
	%Resume.pressed.connect(close)
	%Settings.pressed.connect(_show_settings)
	%MainMenu.pressed.connect(_go_to_main_menu)
	%Back.pressed.connect(_show_main)
	%Reset.pressed.connect(_on_reset_pressed)
	get_tree().scene_changed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("Esc") or event.is_echo():
		return
	if visible:
		if settings_panel.visible:
			_show_main()
		else:
			close()
		get_viewport().set_input_as_handled()
	elif _can_pause():
		open()
		get_viewport().set_input_as_handled()


func open() -> void:
	_show_main()
	show()
	get_tree().paused = true


# settings only, no pause (main menu)
func open_settings() -> void:
	_from_menu = true
	_show_settings()
	show()


func close() -> void:
	if not visible:
		return
	Volume.save()
	hide()
	if _from_menu:
		_from_menu = false
		return
	get_tree().paused = false


# only in a level while alive
func _can_pause() -> bool:
	if get_tree().paused:
		return false
	var player := get_tree().get_first_node_in_group("player")
	return player != null and not player.get("is_dead")


func _show_main() -> void:
	if settings_panel.visible:
		Volume.save()
	if _from_menu:
		close()
		return
	settings_panel.hide()
	main_panel.show()
	%Resume.grab_focus()


func _show_settings() -> void:
	for bus in _sliders:
		(_sliders[bus] as HSlider).set_value_no_signal(Volume.value(bus))
	main_panel.hide()
	settings_panel.show()
	%Back.grab_focus()


func _go_to_main_menu() -> void:
	var concentration = get_node("/root/GlobalControl").concentration_controller
	if concentration != null and Engine.time_scale < 1.0:
		concentration.end_slow_motion()
	close()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_reset_pressed() -> void:
	Volume.reset()
	_show_settings()


func _build_sliders() -> void:
	for bus in Volume.BUSES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		var label := Label.new()
		label.text = LABELS.get(bus, bus)
		label.custom_minimum_size.x = 260
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.custom_minimum_size = Vector2(420, 40)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var percent := Label.new()
		percent.custom_minimum_size.x = 140
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slider.value_changed.connect(func(amount: float) -> void:
			percent.text = "%d%%" % roundi(amount * 100.0)
			Volume.change(bus, amount))
		slider.drag_ended.connect(func(_changed: bool) -> void:
			Volume.save())
		slider.value = Volume.value(bus)
		percent.text = "%d%%" % roundi(slider.value * 100.0)
		row.add_child(label)
		row.add_child(slider)
		row.add_child(percent)
		sliders_box.add_child(row)
		_sliders[bus] = slider
