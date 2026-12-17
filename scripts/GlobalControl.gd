extends Node

var player_body = null
var gun_left = null
var gun_right = null
var camera = null
var concentration_controller = null


func change_controller(body):
	if player_body != null:
		player_body.controller = 0
		player_body.effects["controlled"] = 0
	player_body = body
	body.controller = 1
	body.effects["controlled"] = -1

func get_input():
	var input_direction = Input.get_vector("Left", "Right", "Up", "Down")
	player_body.velocity = input_direction * player_body.speed
	if Input.is_action_just_pressed("Esc"):
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	if Input.is_action_just_pressed("activate_concentration"):
		if concentration_controller != null:
			concentration_controller.activate_concentration()
	



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
