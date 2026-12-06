extends Camera2D

@export var target: Node2D = null
@export var speed: float = 5.0
@export var lock_x: bool = false
@export var lock_y: bool = false

@export var decay = 0.8  # How quickly the shaking stops [0, 1].
@export var max_offset = Vector2(100, 75)  # Maximum hor/ver shake in pixels.
@export var max_roll = 0.1  # Maximum rotation in radians (use sparingly).



var trauma = 0.0  # Current shake strength.
var trauma_power = 2  # Trauma exponent. Use [2, 3].



func add_trauma(amount):
	trauma = min(trauma + amount, 1.0)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if target == null:
		return
	var new_position: Vector2 = target.global_position
	if lock_x:
		new_position.x = global_position.x
	if lock_y:
		new_position.y = global_position.y
		
	global_position = lerp(global_position, new_position, speed*delta)
	if trauma:
		trauma = max(trauma - decay * delta, 0)
		shake()
	
	
func shake():
	print("shake")
	var amount = pow(trauma, trauma_power)
	rotation = max_roll * amount * randi_range(-1, 1)
	offset.x = max_offset.x * amount * randi_range(-1, 1)
	offset.y = max_offset.y * amount * randi_range(-1, 1)



func _ready() -> void:
	GlobalControl.camera = self
