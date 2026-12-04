extends CharacterBody2D

@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var patrol_timer: Timer = $PatrolTimer

@export var speed: float = 150.0
@export var patrol_radius: float = 200.0
@export var patrol_wait_time: float = 2.0
@export var attack_range: float = 60.0     
@export var repath_interval: float = 0.25  

enum State { PATROL, ATTACK, DEAD }
var current_state: State = State.PATROL

var player: CharacterBody2D = null
var patrol_center: Vector2
var is_waiting: bool = false
var repath_timer: float = 0.0


func _ready() -> void:
	patrol_center = global_position
	patrol_timer.one_shot = true
	
	set_physics_process(false)
	
	actor_setup.call_deferred()


func actor_setup() -> void:
	
	await get_tree().physics_frame
	choose_patrol_target()
	set_physics_process(true)
	print("Enemy spawned")


func choose_patrol_target() -> void:
	var angle := randf_range(0.0, TAU)
	var distance := sqrt(randf()) * patrol_radius
	var point := patrol_center + Vector2.from_angle(angle) * distance
	
	
	var map := navigation_agent.get_navigation_map()
	navigation_agent.target_position = NavigationServer2D.map_get_closest_point(map, point)


func _physics_process(delta: float) -> void:
	match current_state:
		State.PATROL:
			patrol()
		State.ATTACK:
			attack(delta)
		State.DEAD:
			velocity = Vector2.ZERO

	move_and_slide()

	if current_state != State.DEAD:
		update_animation()


func patrol() -> void:
	if is_waiting:
		velocity = Vector2.ZERO
		return

	if navigation_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		is_waiting = true
		patrol_timer.start(patrol_wait_time)
		return

	move_along_path()


func attack(delta: float) -> void:
	if player == null:
		current_state = State.PATROL
		return

	if global_position.distance_to(player.global_position) <= attack_range:
		velocity = Vector2.ZERO
		sprite.rotation = global_position.direction_to(player.global_position).angle()
		repath_timer = 0.0
		return

	repath_timer -= delta
	if repath_timer <= 0.0:
		repath_timer = repath_interval
		navigation_agent.target_position = player.global_position

	move_along_path()


func move_along_path() -> void:
	if navigation_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		return

	var next_position := navigation_agent.get_next_path_position()
	var direction := global_position.direction_to(next_position)

	velocity = direction * speed
	sprite.rotation = direction.angle()


func update_animation() -> void:
	if velocity.length() > 0.0:
		sprite.play("walk_pistol")
	else:
		sprite.play("idle_pistol")


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body as CharacterBody2D
		current_state = State.ATTACK
		is_waiting = false
		patrol_timer.stop()
		repath_timer = 0.0  
		print("Player detected!")


func _on_detection_area_body_exited(body: Node2D) -> void:
	if body == player:
		player = null
		current_state = State.PATROL
		print("Player lost!")


func _on_patrol_timer_timeout() -> void:
	is_waiting = false
	choose_patrol_target()
