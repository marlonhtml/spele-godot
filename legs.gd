extends AnimatedSprite2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	frame_changed.connect(_on_frame_changed)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if get_parent().velocity.length() > 5:
		self.play("default")
		rotation = get_parent().velocity.angle()
	else:
		self.stop()


# step on frame 0 and halfway
func _on_frame_changed() -> void:
	if is_playing() and (frame == 0 or frame == int(sprite_frames.get_frame_count(animation) / 2.0)):
		Audio.step(get_parent().global_position)
