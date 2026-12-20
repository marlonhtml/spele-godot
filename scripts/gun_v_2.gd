extends AnimatedSprite2D

signal shoot(bullet_position, bullet_direction)

var reload_time = 3.0
var shoot_time = 0.2
var shooting = 0

var bullet_damage = 50
var bullet_speed = 1000

var max_ammo = 6
var current_ammo = 6
var spare_ammo = 24

var gun_type = "Revolver"
var drawn = 1


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func reload():
	$ReloadTimer.wait_time = reload_time
	$ReloadTimer.start()
	Audio.play_at("reload", global_position)

func shoot_timer():
	shooting = 1
	$ShootTimer.wait_time = shoot_time
	$ShootTimer.start()

func shoot_gun():
	if current_ammo > 0 and shooting == 0:
		print("shoot")
		var dir = (get_global_mouse_position() - global_position).normalized()
		shoot.emit($ShotMarker.global_position, dir)
		Audio.play_at("shot", global_position)
		current_ammo -= 1
		if current_ammo == 1:
			Audio.play_at("lastbullet", global_position)
		if current_ammo <= 0:
			reload()
		else:
			shoot_timer()
			
		if (GlobalControl.gun_left == self or GlobalControl.gun_right == self) and GlobalControl.camera != null:
			GlobalControl.camera.add_trauma(0.25)
	elif current_ammo <= 0:
		Audio.play_at("dryfire", global_position)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_reload_timer_timeout() -> void:
	while current_ammo < max_ammo and (spare_ammo > 0 or GlobalControl.gun_left == self or GlobalControl.gun_right == self): ##Ja sitas ir npc ierocis, tam nelimitē ammo
		current_ammo += 1
		spare_ammo -= 1


func _on_shoot_timer_timeout() -> void:
	shooting = 0
