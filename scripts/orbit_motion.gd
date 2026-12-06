extends Node2D

@export var orbit_center_path: NodePath
@export var orbit_radius: float = 180.0
@export var orbit_speed: float = 0.7
@export var start_angle: float = 0.0
@export var clockwise: bool = false

var _center: Node2D
var _angle: float = 0.0


func _ready() -> void:
	_angle = start_angle
	if orbit_center_path != NodePath():
		_center = get_node_or_null(orbit_center_path) as Node2D
	_update_position()


func _physics_process(delta: float) -> void:
	var direction := -1.0 if clockwise else 1.0
	_angle += orbit_speed * direction * delta
	_update_position()


func _update_position() -> void:
	var center_pos := Vector2.ZERO
	if _center != null and is_instance_valid(_center):
		center_pos = _center.global_position
	elif get_parent() is Node2D:
		# Fall back to initial parent-relative orbit around a fixed world point stored at ready.
		pass
	global_position = center_pos + Vector2(cos(_angle), sin(_angle)) * orbit_radius
