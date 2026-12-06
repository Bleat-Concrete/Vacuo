extends CharacterBody2D

## Weak thrusters. Speed near planets comes from falling into the potential
## (you are faster at periapsis) and from burning there (Oberth), not from
## scripted leave-impulses.

@export var thrust_acceleration: float = 75.0
@export var powered_speed: float = 120.0
@export var absolute_speed_cap: float = 900.0
@export var coast_drag: float = 0.004
@export var initial_velocity: Vector2 = Vector2(42, 0)
@export var rotate_with_velocity: bool = true

var _invincible_time: float = 0.0


func _ready() -> void:
	add_to_group("player_ship")
	motion_mode = MOTION_MODE_FLOATING
	velocity = initial_velocity


func _physics_process(delta: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and bool(gs.get("is_cleared")):
		return

	if _invincible_time > 0.0:
		_invincible_time = maxf(_invincible_time - delta, 0.0)

	var gravity_accel := _sample_gravity()
	var input_vector := _read_move_vector()
	_apply_thrust(input_vector, delta)

	# Continuous field integration — this is the whole slingshot feel.
	velocity += gravity_accel * delta

	# Extremely light drag only in deep space so orbital energy near planets is preserved.
	if input_vector == Vector2.ZERO and gravity_accel.length() < 8.0 and coast_drag > 0.0:
		velocity = velocity.lerp(Vector2.ZERO, coast_drag * delta)

	if velocity.length() > absolute_speed_cap:
		velocity = velocity.limit_length(absolute_speed_cap)

	move_and_slide()

	if rotate_with_velocity and velocity.length_squared() > 16.0:
		rotation = velocity.angle()

	_resolve_hazard_collisions()


func grant_invincibility(duration: float = 0.6) -> void:
	_invincible_time = maxf(_invincible_time, duration)


func is_invincible() -> bool:
	return _invincible_time > 0.0


func _apply_thrust(input_vector: Vector2, delta: float) -> void:
	if input_vector == Vector2.ZERO:
		return
	var thrust := input_vector * thrust_acceleration * delta
	var speed := velocity.length()
	if speed >= powered_speed:
		# Above cruise: thrusters mainly redirect (and enable Oberth aiming).
		var forward := velocity / speed
		var accelerating_part := forward * maxf(thrust.dot(forward), 0.0)
		# Still allow a little prograde burn deep in a well (Oberth): if gravity is strong,
		# do not strip all accelerating thrust.
		if _sample_gravity().length() < 40.0:
			thrust -= accelerating_part
		else:
			thrust -= accelerating_part * 0.35
	velocity += thrust
	if speed < powered_speed and velocity.length() > powered_speed and _sample_gravity().length() < 10.0:
		velocity = velocity.limit_length(powered_speed)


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
		if collider.is_in_group("hazards"):
			var gs := get_node_or_null("/root/GameState")
			if gs != null and gs.has_method("apply_damage"):
				gs.apply_damage(1)
			grant_invincibility(0.8)
			velocity += collision.get_normal() * 30.0
			break
