class_name GravitySource
extends Node2D

## Continuous Newtonian-style gravity (soft-capped 1/r^2).
## Static wells conserve energy on a pure flyby: you speed up near periapsis and
## slow again climbing out. Real "assist" comes from thrusting deep in the well
## (Oberth) or from path bending — not from a leave-trigger impulse.

@export var mass: float = 9000000.0
@export var gravity_strength: float = 1.0
@export var soft_radius: float = 120.0
@export var influence_radius: float = 1600.0
@export var lethal_on_body_hit: bool = true
@export var fail_reason: String = "planet_impact"

@onready var _pull_area: Area2D = $PullArea
@onready var _core_area: Area2D = $CoreArea


func _ready() -> void:
	add_to_group("gravity_sources")
	if _pull_area:
		var pull_shape := _pull_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if pull_shape and pull_shape.shape is CircleShape2D:
			(pull_shape.shape as CircleShape2D).radius = influence_radius
	if _core_area:
		_core_area.body_entered.connect(_on_core_body_entered)
		_sync_core_shapes()


func _physics_process(_delta: float) -> void:
	# High-speed flybys can tunnel through Area2D; keep a hard distance kill for event horizons.
	if fail_reason != "black_hole":
		return
	for node in get_tree().get_nodes_in_group("player_ship"):
		if node is Node2D and (node as Node2D).global_position.distance_to(global_position) <= soft_radius:
			_kill_ship()
			return


func _sync_core_shapes() -> void:
	for path in ["CoreArea/CollisionShape2D", "SolidBody/CollisionShape2D"]:
		var shape_node := get_node_or_null(path) as CollisionShape2D
		if shape_node and shape_node.shape is CircleShape2D:
			(shape_node.shape as CircleShape2D).radius = soft_radius


func get_acceleration_at(world_position: Vector2) -> Vector2:
	var offset := global_position - world_position
	var distance := offset.length()
	if distance > influence_radius or distance <= 0.001:
		return Vector2.ZERO
	# Soft core avoids singularity; inside soft_radius gravity is capped but still huge.
	var clamped := maxf(distance, soft_radius)
	var strength := gravity_strength * mass / (clamped * clamped)
	return offset.normalized() * strength


func _on_core_body_entered(body: Node2D) -> void:
	if not lethal_on_body_hit:
		return
	if body.is_in_group("player_ship"):
		_kill_ship()


func _kill_ship() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("restart_level"):
		gs.restart_level(fail_reason)
