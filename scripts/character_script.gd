extends CharacterBody2D

@onready var healthbar = preload("res://scenes/healthbar/healthbar.tscn").instantiate()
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

func _ready():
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

	
func _physics_process(delta: float)-> void:
	pass
