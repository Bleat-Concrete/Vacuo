extends Area2D

@export var drift_velocity: Vector2 = Vector2(-12, 6)
@export var spin_degrees: float = 18.0
@export var damage: int = 1


func _ready() -> void:
	add_to_group("hazards")
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += drift_velocity * delta
	rotation_degrees += spin_degrees * delta


func _on_body_entered(body: Node2D) -> void:
	if body == null or not body.is_in_group("player_ship"):
		return
	if body.has_method("is_invincible") and body.is_invincible():
		return
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("apply_damage"):
		gs.apply_damage(damage)
	if body.has_method("grant_invincibility"):
		body.grant_invincibility(0.8)
	if body is CharacterBody2D:
		var away := (body.global_position - global_position).normalized()
		if away == Vector2.ZERO:
			away = Vector2.LEFT
		(body as CharacterBody2D).velocity += away * 28.0
