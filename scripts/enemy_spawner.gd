extends Node2D

signal enemy_killed

@export var enemy_scene: PackedScene
@export var spawn_on_start: bool = true
@export var respawn: bool = true
@export var respawn_delay: float = 10.0
@export var max_alive: int = 4
@export var min_distance_from_player: float = 600.0
@export var patrol_radius: float = 1200.0

@export_group("Level Objective")
@export var kill_goal: int = 10
@export var exit_marker: Area2D

signal level_cleared

var kills: int = 0
var level_completed: bool = false
var respawn_timer: Timer

var rng = RandomNumberGenerator.new()

var alive: int = 0
var spawn_points: Array[Marker2D] = []


func _ready() -> void:
	for child in get_children():
		if child is Marker2D:
			spawn_points.append(child)

	if enemy_scene == null:
		push_error("EnemySpawner: Enemy Scene is not assigned in the Inspector!")
		return
	if spawn_points.is_empty():
		push_warning("EnemySpawner: add Marker2D children as spawn points")
		return

	if spawn_on_start:
		for point in spawn_points:
			if alive >= max_alive:
				break
			spawn_at(point)

	if respawn:
		respawn_timer = Timer.new()
		respawn_timer.wait_time = respawn_delay
		respawn_timer.autostart = true
		respawn_timer.timeout.connect(_on_respawn_timer_timeout)
		add_child(respawn_timer)


func _on_respawn_timer_timeout() -> void:
	if level_completed:
		return
	if alive >= max_alive:
		return
	var point := pick_spawn_point()
	if point != null:
		spawn_at(point)


func pick_spawn_point() -> Marker2D:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var candidates: Array[Marker2D] = []
	for point in spawn_points:
		if player == null or point.global_position.distance_to(player.global_position) >= min_distance_from_player:
			candidates.append(point)
	if candidates.is_empty():
		return null
	return candidates.pick_random()


func spawn_at(point: Marker2D) -> void:
	var enemy = enemy_scene.instantiate()
	enemy.position = point.position
	enemy.patrol_radius = patrol_radius
	enemy.died.connect(_on_enemy_died)
	enemy.anim_torso = "Enemy1"
	match randi_range(0, 5):
		1:
			enemy.anim_torso = "Enemy1"
		2:
			enemy.anim_torso = "Enemy2"
		3:
			enemy.anim_torso = "Fancy1"
		4:
			enemy.anim_torso = "Green1"
		5:
			enemy.anim_torso = "Rags1"
	match randi_range(0, 4):
		1:
			enemy.anim_hair = "Balding1"
		2:
			enemy.anim_head = "Blonde1"
		3:
			enemy.anim_head = "Blonde2"
		4:
			enemy.anim_head = "Orange1"
	enemy.anim_hat = "default"
	match randi_range(0, 8):
		1:
			enemy.anim_hat = "Cowboy"
		2:
			enemy.anim_hat = "Straw"
		3:
			enemy.anim_hat = "White"
		4:
			enemy.anim_hat= "Tophat"
	enemy.update_looks()

	add_child(enemy)

	alive += 1


func _on_enemy_died() -> void:
	alive -= 1

	if level_completed:
		return

	kills += 1
	enemy_killed.emit()
	print("Kills: ", kills, " / ", kill_goal)

	if kills >= kill_goal:
		kills = kill_goal
		level_completed = true
		if respawn_timer != null:
			respawn_timer.stop()

		level_cleared.emit()
		if exit_marker != null:
			exit_marker.activate()
			
		print("LEVEL COMPLETED!")
