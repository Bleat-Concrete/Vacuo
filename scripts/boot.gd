extends Node


func _ready() -> void:
	call_deferred("_boot_load")


func _boot_load() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		push_error("GameState autoload missing")
		get_tree().change_scene_to_file("res://scenes/levels/level_demo.tscn")
		return
	gs.set_level("res://scenes/levels/level_demo.tscn")
	gs.load_current_level()
