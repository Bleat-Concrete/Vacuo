extends AnimatableBody2D

@export var orbit_center_path: NodePath
@export var orbit_radius: float = 180.0
@export var orbit_speed: float = 0.7
@export var start_angle: float = 0.0
@export var clockwise: bool = false
@export var lethal: bool = true

var _center: Node2D
var _angle: float = 0.0
var _armed: bool = false


func _ready() -> void:
	add_to_group("hazards")
	_angle = start_angle
	if orbit_center_path != NodePath():
		_center = get_node_or_null(orbit_center_path) as Node2D
	sync_to_physics = true

	# Move to orbit FIRST so we never overlap the ship at (0,0), then arm kill trigger.
	_update_position()
	var kill_area := get_node_or_null("KillArea") as Area2D
	if kill_area:
		kill_area.monitoring = false
		kill_area.body_entered.connect(_on_kill_area_body_entered)
		# Arm on next frame after physics settles.
		call_deferred("_arm_kill_area")


func _arm_kill_area() -> void:
	var kill_area := get_node_or_null("KillArea") as Area2D
	if kill_area:
		kill_area.monitoring = true
	_armed = true


func _on_kill_area_body_entered(body: Node2D) -> void:
	if not lethal or not _armed:
		return
	if body != null and body.is_in_group("player_ship"):
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("restart_level"):
			gs.restart_level("satellite_impact")


func _physics_process(delta: float) -> void:
	var direction := -1.0 if clockwise else 1.0
	_angle += orbit_speed * direction * delta
	_update_position()


func _update_position() -> void:
	if _center == null or not is_instance_valid(_center):
		if orbit_center_path != NodePath():
			_center = get_node_or_null(orbit_center_path) as Node2D
	if _center == null:
		return
	global_position = _center.global_position + Vector2(cos(_angle), sin(_angle)) * orbit_radius
