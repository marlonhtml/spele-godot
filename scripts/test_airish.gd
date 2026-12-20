extends CharacterBody2D

var rng = RandomNumberGenerator.new()
signal shoot(bullet_position, bullet_direction)
var can_shoot : bool
var is_dead : bool
var current_weapon : String = "none"
@export var controller = 0

@onready var upper_body = $UpperBody

@onready var healthbar = $"../Camera2D/UI/Healthbar"
@onready var gun_left = $UpperBody/LeftArm/LeftHand/Gun
@onready var gun_right = $UpperBody/RightArm/RightHand/Gun

@export var head_color = Color(1, 1, 1)
@export var left_arm_color = Color(1, 1, 1)
@export var left_hand_color = Color(1, 1, 1)
@export var right_arm_color = Color(1, 1, 1)
@export var right_hand_color = Color(1, 1, 1)
@export var leg_color = Color(1, 1, 1)

@export var anim_torso = "default"
@export var anim_head = "default"
@export var anim_hair = "default"
@export var anim_hat = "default"

@export var tags = ["character", "important"]
@export var team = "player"

var enemy_target = null

#0 health, 1 energy, 2 shields
@export var hp = 40.0
@export var hp_max = 100.0

# slow hp regen after a few s without damage
@export var regen_delay = 10.0
@export var regen_per_second = 1.0
var time_since_damage = 0.0

@export var effects = {
	"alive": -1.0,
	"immobile": 0.0,
	"attacking": 0.0,
	"controlled": 0.0,
	"downed": 0.0	
}

@export var speed = 300.0
const JUMP_VELOCITY = -400.0

func die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	can_shoot = false
	
	## anim here

func _ready() -> void:
	$UpperBody/Head.self_modulate = head_color
	$UpperBody/RightArm.self_modulate = right_arm_color
	$UpperBody/RightArm/RightHand.self_modulate = right_hand_color
	$UpperBody/LeftArm.self_modulate = left_arm_color
	$UpperBody/LeftArm/LeftHand.self_modulate = left_hand_color
	$Legs.self_modulate = leg_color
	
	$UpperBody/Torso.play(anim_torso)
	$UpperBody/Head.play(anim_head)
	$UpperBody/Head/Hair.play(anim_hair)
	$UpperBody/Head/Hat.play(anim_hat)
	
	GlobalControl.gun_left = gun_left
	GlobalControl.gun_right = gun_right
	
	await healthbar.ready
	healthbar.init_health(hp, hp_max)
	can_shoot = true
	

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	regen(delta)

	if controller != 0: GlobalControl.get_input()

	upper_body.look_at(get_global_mouse_position())
	
	if gun_left.drawn != 0:
		upper_body.get_node("LeftArm").look_at(get_global_mouse_position())
	
	if gun_right.drawn != 0:
		upper_body.get_node("RightArm").look_at(get_global_mouse_position())

		
	if Input.is_action_pressed("Left_Mouse") and can_shoot and current_weapon != "none":
		var dir = (get_global_mouse_position() - global_position).normalized()
		gun_left.shoot_gun()
		
		
		can_shoot = false
		$ShotTimer.start()
	# Handle jump.
	if Input.is_action_pressed("Right_Mouse") and can_shoot:
		gun_right.shoot_gun()

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.

	move_and_slide()
	
func death_anim():
	$Corpse.play("Dead")
	$Corpse.frame = rng.randi_range(0, 17)
	$UpperBody.modulate.a = 0
	$Legs.modulate.a = 0
	$Corpse.global_rotation = $UpperBody.global_rotation - 90
	$Corpse/AnimDeath.play("Death")
	var game_over = preload("res://scenes/game_over.tscn").instantiate()
	get_tree().current_scene.add_child(game_over)
	get_tree().paused = true
	Audio.died()

func take_damage(damage:int):
	if is_dead:
		return
		
	time_since_damage = 0.0
	hp = clamp(hp - damage, 0, hp_max)
	healthbar.change_health(-damage)
	if hp > 0:
		Audio.hurt(hp / hp_max)

	if hp == 0:
		death_anim()
		die()


func regen(delta: float) -> void:
	time_since_damage += delta
	var target = hp_max * Audio.LOW_HP
	if time_since_damage < regen_delay or hp >= target:
		return
	var old_hp = hp
	hp = minf(hp + regen_per_second * delta, target)
	healthbar.change_health(hp - old_hp)
	Audio.set_hp(hp / hp_max)


func _on_shot_timer_timeout() -> void:
	can_shoot = true
