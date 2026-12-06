extends Area2D

@export var exit_path: NodePath
@export var exit_speed_scale: float = 1.0
@export var align_to_exit_rotation: bool = true

var _exit: Node2D
var _busy_bodies: Dictionary = {}


func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	if exit_path != NodePath():
		_exit = get_node_or_null(exit_path) as Node2D


func _on_body_entered(body: Node2D) -> void:
	if body == null or not body.is_in_group("player_ship"):
		return
	if _busy_bodies.get(body, false):
		return
	if _exit == null:
		_exit = get_node_or_null(exit_path) as Node2D
	if _exit == null:
		return

	_busy_bodies[body] = true
	body.global_position = _exit.global_position
	if body is CharacterBody2D:
		var ship := body as CharacterBody2D
		var speed := ship.velocity.length() * exit_speed_scale
		if align_to_exit_rotation:
			var direction := Vector2.RIGHT.rotated(_exit.global_rotation)
			if speed < 80.0:
				speed = 180.0
			ship.velocity = direction * speed
		else:
			ship.velocity *= exit_speed_scale
		if ship.has_method("grant_invincibility"):
			ship.grant_invincibility(0.5)

	# Prevent instant re-entry ping-pong for a short beat.
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		_busy_bodies.erase(body)
	)
