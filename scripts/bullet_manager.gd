extends Node2D

@export var bullet_scene: PackedScene

# Слои: 1 world, 2 player, 3 enemy, 4 playerbullet, 5 enemybullet, 6 props
const LAYER_WORLD := 1 << 0
const LAYER_PLAYER := 1 << 1
const LAYER_ENEMY := 1 << 2
const LAYER_PLAYER_BULLET := 1 << 3
const LAYER_ENEMY_BULLET := 1 << 4
const LAYER_PROPS := 1 << 5


func _ready() -> void:
	# По этой группе враги находят менеджер
	add_to_group("bullet_manager")
	get_parent().get_node("TestAirish").shoot.connect(_on_player_shoot)


func _on_player_shoot(bullet_position, bullet_direction):
	spawn_bullet(bullet_position, bullet_direction, "player")


func spawn_bullet(pos: Vector2, dir: Vector2, team: String, damage: int = 10) -> void:
	var bullet = bullet_scene.instantiate()
	bullet.direction = dir
	bullet.team = team
	bullet.damage = damage

	if team == "player":
		# Пуля игрока попадает во врагов, стены и пропсы
		bullet.collision_layer = LAYER_PLAYER_BULLET
		bullet.collision_mask = LAYER_WORLD | LAYER_ENEMY | LAYER_PROPS
	else:
		# Пуля врага попадает в игрока, стены и пропсы (но не в других врагов)
		bullet.collision_layer = LAYER_ENEMY_BULLET
		bullet.collision_mask = LAYER_WORLD | LAYER_PLAYER | LAYER_PROPS

	add_child(bullet)
	bullet.global_position = pos
