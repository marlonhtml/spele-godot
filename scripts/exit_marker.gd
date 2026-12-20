extends Area2D

@export var next_level: PackedScene

func _ready() -> void:
	hide()
	monitoring = false

func activate() -> void:
	show()
	monitoring = true

func _on_body_entered(body: Node2D) -> void:
	print("player entered ExitMarker: ", body.name)
	if body.is_in_group("player"):
		print("this is player")
		if next_level != null:
			get_tree().paused = false
			get_tree().change_scene_to_packed(next_level)
