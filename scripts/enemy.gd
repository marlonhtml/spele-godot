extends CharacterBody2D

signal died
var rng = RandomNumberGenerator.new()

@export var head_color = Color(1, 1, 1)
@export var left_arm_color = Color(1, 1, 1)
@export var left_hand_color = Color(1, 1, 1)
@export var right_arm_color = Color(1, 1, 1)
@export var right_hand_color = Color(1, 1, 1)
@export var leg_color = Color(1, 1, 1)

@onready var gun_left = $UpperBody/LeftArm/LeftHand/Gun
@onready var gun_right = $UpperBody/RightArm/RightHand/Gun

@export var anim_torso = "default"
@export var anim_head = "default"
@export var anim_hair = "default"
@export var anim_hat = "default"

@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var patrol_timer: Timer = $PatrolTimer

@onready var upper_body = $UpperBody

var team: String = "enemy"

@export_group("Health")
@export var hp: int = 30

@export_group("Movement")
@export var speed: float = 150.0
@export var patrol_radius: float = 200.0
@export var patrol_wait_time: float = 2.0
@export var repath_interval: float = 0.25

@export_group("Combat")
@export var shoot_range: float = 450.0
@export var preferred_distance: float = 250.0
@export var min_distance: float = 120.0
@export var strafe_speed: float = 90.0
@export var retreat_speed: float = 140.0
@export var strafe_change_min: float = 0.5
@export var strafe_change_max: float = 1.5
@export_range(0.0, 1.0) var pause_chance: float = 0.2
@export var fire_cooldown: float = 0.8
@export var reaction_time: float = 0.4
@export var bullet_damage: int = 10
@export var aim_spread_deg: float = 4.0
@export var moving_spread_mult: float = 2.0
@export var muzzle_offset: float = 30.0
@export var lose_time: float = 3.0
@export var sight_range: float = 700.0
@export var chase_speed_mult: float = 0.85

const SIGHT_MASK := (1 << 0) | (1 << 1) | (1 << 5)

enum State { PATROL, ATTACK, DEAD }
var current_state: State = State.PATROL

var player: CharacterBody2D = null
var player_in_area: Node2D = null
var bullet_manager: Node = null

var patrol_center: Vector2
var is_waiting := false
var repath_timer := 0.0
var fire_timer := 0.0
var lost_timer := 0.0
var last_known_pos: Vector2
var strafe_dir := 1.0
var strafe_timer := 0.0
var bump_timer := 0.0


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
	
	patrol_center = global_position
	patrol_timer.one_shot = true
	navigation_agent.velocity_computed.connect(_on_velocity_computed)
	set_physics_process(false)
	actor_setup.call_deferred()
	
func update_looks():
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


func actor_setup() -> void:
	var map := navigation_agent.get_navigation_map()
	await get_tree().physics_frame
	while NavigationServer2D.map_get_iteration_id(map) == 0:
		await get_tree().physics_frame
	bullet_manager = get_tree().get_first_node_in_group("bullet_manager")
	if bullet_manager == null:
		push_warning("Enemy: BulletManager not found (group bullet_manager)")
	choose_patrol_target()
	set_physics_process(true)
	print("Enemy spawned")


func _physics_process(delta: float) -> void:
	match current_state:
		State.PATROL:
			patrol()
		State.ATTACK:
			attack(delta)

	if navigation_agent.avoidance_enabled:
		navigation_agent.velocity = velocity
	else:
		_on_velocity_computed(velocity)


func _on_velocity_computed(safe_velocity: Vector2) -> void:
	if current_state == State.DEAD:
		return
	velocity = safe_velocity
	move_and_slide()
	update_animation()


func choose_patrol_target() -> void:
	var angle := randf_range(0.0, TAU)
	var distance := sqrt(randf()) * patrol_radius
	var point := patrol_center + Vector2.from_angle(angle) * distance
	var map := navigation_agent.get_navigation_map()
	navigation_agent.target_position = NavigationServer2D.map_get_closest_point(map, point)


func patrol() -> void:
	if player_in_area != null and not player_in_area.get("is_dead") \
			and has_line_of_sight(player_in_area):
		start_attack(player_in_area)
		return

	if is_waiting:
		velocity = Vector2.ZERO
		return

	if navigation_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		is_waiting = true
		patrol_timer.start(patrol_wait_time)
		return

	move_along_path()


func _on_patrol_timer_timeout() -> void:
	is_waiting = false
	choose_patrol_target()


func start_attack(target: Node2D) -> void:
	player = target as CharacterBody2D
	current_state = State.ATTACK
	is_waiting = false
	patrol_timer.stop()
	repath_timer = 0.0
	lost_timer = 0.0
	last_known_pos = player.global_position
	fire_timer = max(fire_timer, reaction_time)
	print("Player detected!")


func death_anim():
	$Corpse.play("Dead")
	$Corpse.frame = rng.randi_range(0, 17)
	$UpperBody.modulate.a = 0
	$Legs.modulate.a = 0
	$Corpse.global_rotation = $UpperBody.global_rotation - 90
	$Corpse/AnimDeath.play("Death")

func attack(delta: float) -> void:
	if not is_instance_valid(player) or player.get("is_dead"):
		lose_player()
		return

	var to_player := player.global_position - global_position
	var distance := to_player.length()
	var dir_to_player := to_player.normalized()
	var can_see := has_line_of_sight(player)

	if can_see:
		last_known_pos = player.global_position
		lost_timer = 0.0
	else:
		lost_timer += delta
		if lost_timer >= lose_time:
			lose_player()
			return

	if not can_see:
		chase(delta, last_known_pos)
	elif distance > preferred_distance:
		chase(delta, player.global_position)
	else:
		strafe(delta, dir_to_player, distance)

	fire_timer -= delta
	if can_see and distance <= shoot_range:
		upper_body.rotation = dir_to_player.angle()
		upper_body.get_node("LeftArm").global_rotation = dir_to_player.angle()
		upper_body.get_node("RightArm").global_rotation = dir_to_player.angle()
		if fire_timer <= 0.0:
			fire_timer = fire_cooldown * randf_range(0.7, 1.3)
			shoot(dir_to_player)


func chase(delta: float, target: Vector2) -> void:
	repath_timer -= delta
	if repath_timer <= 0.0:
		repath_timer = repath_interval
		navigation_agent.target_position = target
	move_along_path()
	velocity *= chase_speed_mult


func strafe(delta: float, dir_to_player: Vector2, distance: float) -> void:
	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(strafe_change_min, strafe_change_max)
		if randf() < pause_chance:
			strafe_dir = 0.0
		else:
			strafe_dir = 1.0 if randf() < 0.5 else -1.0

	bump_timer -= delta
	if get_slide_collision_count() > 0 and bump_timer <= 0.0:
		bump_timer = 0.3
		strafe_dir = -strafe_dir if strafe_dir != 0.0 else (1.0 if randf() < 0.5 else -1.0)

	var side := dir_to_player.orthogonal() * strafe_dir * strafe_speed

	var back := Vector2.ZERO
	if distance < min_distance:
		var closeness := 1.0 - distance / min_distance
		back = -dir_to_player * lerpf(retreat_speed * 0.5, retreat_speed, closeness)

	velocity = side + back
	repath_timer = 0.0


func lose_player() -> void:
	var player_died: bool = is_instance_valid(player) and player.get("is_dead")
	player = null
	current_state = State.PATROL
	is_waiting = false
	if player_died:
		choose_patrol_target()
	else:
		navigation_agent.target_position = last_known_pos
	print("Player lost!")


func shoot(dir: Vector2) -> void:
	if bullet_manager == null:
		return
	var spread := aim_spread_deg
	if velocity.length() > 10.0:
		spread *= moving_spread_mult
	dir = dir.rotated(deg_to_rad(randf_range(-spread, spread)))
	bullet_manager.spawn_bullet(global_position + dir * muzzle_offset, dir, team, bullet_damage)


func has_line_of_sight(target: Node2D) -> bool:
	if global_position.distance_to(target.global_position) > sight_range:
		return false
	var query := PhysicsRayQueryParameters2D.create(
		global_position, target.global_position, SIGHT_MASK, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.collider == target


func take_damage(damage: int) -> void:
	if current_state == State.DEAD:
		return

	hp -= damage
	if hp <= 0:
		die()
		return

	if current_state == State.PATROL:
		var p := get_tree().get_first_node_in_group("player")
		if p != null:
			start_attack(p)


func die() -> void:
	current_state = State.DEAD
	velocity = Vector2.ZERO
	patrol_timer.stop()
	set_physics_process(false)
	navigation_agent.avoidance_enabled = false

	for child in get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			child.set_deferred("disabled", true)
	var area := get_node_or_null("DetectionArea")
	if area != null:
		area.set_deferred("monitoring", false)

	var corpses := get_tree().get_first_node_in_group("corpses")
	if corpses != null:
		reparent.call_deferred(corpses)
	else:
		get_parent().move_child.call_deferred(self, 0)
	death_anim()
	died.emit()
	print("Enemy died")


func move_along_path() -> void:
	if navigation_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		return

	var next_position := navigation_agent.get_next_path_position()
	var direction := global_position.direction_to(next_position)
	velocity = direction * speed
	upper_body.rotation = direction.angle()


func update_animation() -> void:
	## WALK ANIM HERE
	pass


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_area = body


func _on_detection_area_body_exited(body: Node2D) -> void:
	if body == player_in_area:
		player_in_area = null
