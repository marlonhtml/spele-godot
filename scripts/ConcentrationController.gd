
extends Node

@export_group("UI")
@export var enemy_spawner: Node
@export var concentration_bar: ProgressBar
@export var power_label: Label
@export var vignette: ColorRect

@export_group("Concentration")
@export var max_charge: float = 100.0
@export var max_power: float = 100.0

@export_group("Kill Rewards")
@export var charge_per_kill: float = 20.0
@export var power_per_kill: float = 10.0

@export_group("Power Decay")
@export var decay_delay: float = 4.0
@export var power_decay_rate: float = 5.0

@export_group("Slow Motion")
@export var min_time_scale: float = 0.25
@export var max_time_scale: float = 0.8
@export var min_duration: float = 5.0
@export var max_duration: float = 10.0

var charge: float = 0.0
var power: float = 0.0
var decay_timer: float = 0.0

var damage_bar: ProgressBar
var fill_tween: Tween
var vignette_tween: Tween

var is_active: bool = false
var slow_motion_timer: Timer


func _ready() -> void:
	GlobalControl.concentration_controller = self
	concentration_bar.show_percentage = false
	damage_bar = concentration_bar.get_node("DamageBar")
	
	if enemy_spawner != null:
		enemy_spawner.connect("enemy_killed", add_concentration)

	concentration_bar.max_value = max_charge
	damage_bar.max_value = max_charge

	update_ui()
	
	slow_motion_timer = Timer.new()
	slow_motion_timer.one_shot = true
	slow_motion_timer.ignore_time_scale = true
	slow_motion_timer.timeout.connect(end_slow_motion)
	add_child(slow_motion_timer)


func _process(delta: float) -> void:
	if power <= 0.0:
		return

	if decay_timer > 0.0:
		decay_timer -= delta
	else:
		power = maxf(0.0, power - power_decay_rate * delta)
		update_ui()


func add_concentration() -> void:
	charge = minf(max_charge, charge + charge_per_kill)
	power = minf(max_power, power + power_per_kill)

	decay_timer = decay_delay

	update_ui()



func update_ui() -> void:
	power_label.text = str(roundi(power))

	if fill_tween:
		fill_tween.kill()

	fill_tween = create_tween()
	fill_tween.set_trans(Tween.TRANS_QUAD)
	fill_tween.set_ease(Tween.EASE_OUT)

	fill_tween.tween_property(
		concentration_bar,
		"value",
		charge,
		0.7
	)

func activate_concentration() -> void:
	if charge < max_charge:
		return

	if is_active:
		return

	is_active = true

	var power_ratio = power / max_power

	var slow_amount = lerpf(
		max_time_scale,
		min_time_scale,
		power_ratio
	)

	var duration = lerpf(
		min_duration,
		max_duration,
		power_ratio
	)

	charge = 0.0
	power = 0.0
	decay_timer = 0.0

	update_ui()

	Engine.time_scale = slow_amount
	animate_vignette(0.65)
	slow_motion_timer.start(duration)


func end_slow_motion() -> void:
	Engine.time_scale = 1.0
	is_active = false
	animate_vignette(0.0)


func _exit_tree() -> void:
	if GlobalControl.concentration_controller == self:
		GlobalControl.concentration_controller = null
	Engine.time_scale = 1.0


func animate_vignette(target_strength: float) -> void:
	if vignette_tween:
		vignette_tween.kill()

	vignette_tween = create_tween()
	vignette_tween.tween_method(
		set_vignette_strength,
		vignette.material.get_shader_parameter("strength"),
		target_strength,
		0.8
	)


func set_vignette_strength(value: float) -> void:
	vignette.material.set_shader_parameter("strength", value)
