extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_texture_button_pressed() -> void:
	var current_level = get_tree().current_scene.scene_file_path

	get_tree().paused = false
	get_tree().change_scene_to_file(current_level)
