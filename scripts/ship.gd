extends CharacterBody2D

## Weak in open space; in a well you get full burn so periapsis escape (Oberth) is possible.

@export var thrust_acceleration: float = 105.0
@export var well_thrust_multiplier: float = 1.55
@export var powered_speed: float = 130.0
@export var absolute_speed_cap: float = 380.0
@export var coast_drag: float = 0.012
@export var excess_bleed: float = 3.0
@export var excess_bleed_in_well: float = 0.45
@export var initial_velocity: Vector2 = Vector2(48, 0)
@export var rotate_with_velocity: bool = true

var _invincible_time: float = 0.0


func _ready() -> void:
	add_to_group("player_ship")
	motion_mode = MOTION_MODE_FLOATING
	velocity = initial_velocity


func _physics_process(delta: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and (bool(gs.get("is_cleared")) or bool(gs.get("is_tuning"))):
		return

	if _invincible_time > 0.0:
		_invincible_time = maxf(_invincible_time - delta, 0.0)

	var gravity_accel := _sample_gravity()
	var input_vector := _read_move_vector()
	_apply_thrust(input_vector, gravity_accel, delta)
	velocity += gravity_accel * delta
	_bleed_excess_speed(gravity_accel, delta)

	if input_vector == Vector2.ZERO and gravity_accel.length() < 8.0 and coast_drag > 0.0:
		velocity = velocity.lerp(Vector2.ZERO, coast_drag * delta)

	if velocity.length() > absolute_speed_cap:
		velocity = velocity.limit_length(absolute_speed_cap)

	move_and_slide()
	_check_lethal_contact()
	_check_wormholes()

	if rotate_with_velocity and velocity.length_squared() > 16.0:
		rotation = velocity.angle()

	_resolve_hazard_collisions()


func grant_invincibility(duration: float = 0.6) -> void:
	_invincible_time = maxf(_invincible_time, duration)


func is_invincible() -> bool:
	return _invincible_time > 0.0


func _bleed_excess_speed(gravity_accel: Vector2, delta: float) -> void:
	var speed := velocity.length()
	if speed <= powered_speed:
		return
	var bleed := excess_bleed_in_well if gravity_accel.length() >= 50.0 else excess_bleed
	var new_speed := lerpf(speed, powered_speed, clampf(bleed * delta, 0.0, 1.0))
	velocity = velocity.normalized() * new_speed


func _apply_thrust(input_vector: Vector2, gravity_accel: Vector2, delta: float) -> void:
	if input_vector == Vector2.ZERO:
		return
	var in_well := gravity_accel.length() >= 35.0
	var accel := thrust_acceleration * (well_thrust_multiplier if in_well else 1.0)
	var thrust := input_vector * accel * delta
	var speed := velocity.length()
	if speed >= powered_speed and not in_well:
		# Open space: thrusters mostly redirect once at cruise.
		var forward := velocity / speed
		var accelerating_part := forward * maxf(thrust.dot(forward), 0.0)
		thrust -= accelerating_part
	# In a well: keep full thrust (escape / Oberth).
	velocity += thrust
	if not in_well and speed < powered_speed and velocity.length() > powered_speed:
		velocity = velocity.limit_length(powered_speed)


func _check_lethal_contact() -> void:
	for i in range(get_slide_collision_count()):
		var collider := get_slide_collision(i).get_collider()
		if collider == null:
			continue
		if collider.is_in_group("lethal_solids") or _is_under_gravity_source(collider):
			var source := _find_gravity_source(collider)
			var reason := "planet_impact"
			if source != null and source.get("fail_reason") != null:
				reason = str(source.fail_reason)
			var gs := get_node_or_null("/root/GameState")
			if gs != null and gs.has_method("restart_level"):
				gs.restart_level(reason)
			return


func _check_wormholes() -> void:
	for node in get_tree().get_nodes_in_group("wormholes"):
		if node != null and node.has_method("try_teleport_ship"):
			if node.try_teleport_ship(self):
				return


func _is_under_gravity_source(node: Object) -> bool:
	return _find_gravity_source(node) != null


func _find_gravity_source(node: Object) -> Node:
	var current := node as Node
	while current != null:
		if current.is_in_group("gravity_sources"):
			return current
		current = current.get_parent()
	return null


func _read_move_vector() -> Vector2:
	var x := 0.0
	var y := 0.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		x += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		y += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		y -= 1.0
	var raw := Vector2(x, y)
	if raw != Vector2.ZERO:
		return raw.normalized()
	if InputMap.has_action("move_left"):
		return Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return Vector2.ZERO


func _sample_gravity() -> Vector2:
	var total := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("gravity_sources"):
		if node != null and node.has_method("get_acceleration_at"):
			total += node.get_acceleration_at(global_position)
	return total


func _resolve_hazard_collisions() -> void:
	if is_invincible():
		return
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		if collider == null:
			continue
		if collider.is_in_group("hazards") and not _is_under_gravity_source(collider):
			var gs := get_node_or_null("/root/GameState")
			if gs != null and gs.has_method("apply_damage"):
				gs.apply_damage(1)
			grant_invincibility(0.8)
			velocity += collision.get_normal() * 30.0
			break
