class_name GravitySource
extends Node2D

## Gameified gravity well. Soft-capped 1/r^2 so slingshots work and escape remains possible.

@export var mass: float = 12000.0
@export var gravity_strength: float = 1.0
@export var soft_radius: float = 80.0
@export var influence_radius: float = 900.0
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


func get_acceleration_at(world_position: Vector2) -> Vector2:
	var offset := global_position - world_position
	var distance := offset.length()
	if distance > influence_radius or distance <= 0.001:
		return Vector2.ZERO
	var clamped := maxf(distance, soft_radius)
	var strength := gravity_strength * mass / (clamped * clamped)
	return offset.normalized() * strength


func _on_core_body_entered(body: Node2D) -> void:
	if not lethal_on_body_hit:
		return
	if body.is_in_group("player_ship"):
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("restart_level"):
			gs.restart_level(fail_reason)
