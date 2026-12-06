extends Node2D

@export var weapon = "left"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if weapon == "left" and GlobalControl.gun_left != null:
		$"Name+AmmoCount".text = GlobalControl.gun_left.gun_type + "\n" + str(GlobalControl.gun_left.current_ammo) + "/" + str(GlobalControl.gun_left.spare_ammo)
	elif weapon == "right" and GlobalControl.gun_right != null:
		$"Name+AmmoCount".text = GlobalControl.gun_right.gun_type + "\n" + str(GlobalControl.gun_right.current_ammo) + "/" + str(GlobalControl.gun_right.spare_ammo)
