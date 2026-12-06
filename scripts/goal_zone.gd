extends Area2D

@export var one_shot: bool = true

var _triggered: bool = false


func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _triggered and one_shot:
		return
	if body == null or not body.is_in_group("player_ship"):
		return
	_triggered = true
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("clear_stage"):
		gs.clear_stage()
