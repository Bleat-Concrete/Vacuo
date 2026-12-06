extends Area2D

## Bidirectional wormhole gate. Both ends use the same portal look.

@export var pair_name: String = ""
@export var pair_color: Color = Color(0.35, 0.85, 1.0, 1.0)
@export var trigger_radius: float = 70.0
@export var cooldown: float = 0.75
@export var exit_speed: float = 170.0
@export var label_text: String = ""

var _pair: Area2D
var _cooldown_left: float = 0.0


func _ready() -> void:
	add_to_group("wormholes")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	_rebuild_shape_and_art()
	body_entered.connect(_on_body_entered)
	call_deferred("_resolve_pair")


func _physics_process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)


func can_accept_ship() -> bool:
	return _cooldown_left <= 0.0 and _get_pair() != null


func try_teleport_ship(ship: Node2D) -> bool:
	if ship == null or not ship.is_in_group("player_ship"):
		return false
	if not can_accept_ship():
		return false
	if ship.global_position.distance_to(global_position) > trigger_radius:
		return false
	_teleport(ship)
	return true


func arm_cooldown(duration: float = -1.0) -> void:
	_cooldown_left = cooldown if duration < 0.0 else duration


func _rebuild_shape_and_art() -> void:
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node:
		var circle := CircleShape2D.new()
		circle.radius = trigger_radius
		shape_node.shape = circle

	var outer := get_node_or_null("VisualOuter") as Polygon2D
	if outer:
		outer.color = Color(pair_color.r, pair_color.g, pair_color.b, 0.38)
		outer.polygon = _circle(trigger_radius)
	var inner := get_node_or_null("VisualInner") as Polygon2D
	if inner:
		inner.color = Color(pair_color.r * 0.4, pair_color.g * 0.45, pair_color.b * 0.95, 0.92)
		inner.polygon = _circle(trigger_radius * 0.48)

	var label := get_node_or_null("Label") as Label
	if label_text == "":
		if label:
			label.visible = false
	else:
		if label == null:
			label = Label.new()
			label.name = "Label"
			add_child(label)
		label.visible = true
		label.text = label_text
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(-70, -trigger_radius - 22)
		label.size = Vector2(140, 20)
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", pair_color)


func _circle(radius: float) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in range(24):
		var ang := TAU * float(i) / 24.0
		poly.append(Vector2(cos(ang), sin(ang)) * radius)
	return poly


func _resolve_pair() -> void:
	_pair = null
	if pair_name == "":
		push_warning("Wormhole '%s' missing pair_name" % name)
		return
	for node in get_tree().get_nodes_in_group("wormholes"):
		if node == self:
			continue
		if node is Area2D and str(node.get("pair_name")) == pair_name:
			_pair = node
			break
	if _pair == null:
		push_warning("Wormhole '%s' could not find pair '%s'" % [name, pair_name])


func _get_pair() -> Area2D:
	if _pair == null or not is_instance_valid(_pair):
		_resolve_pair()
	return _pair


func _on_body_entered(body: Node2D) -> void:
	try_teleport_ship(body)


func _teleport(body: Node2D) -> void:
	var other := _get_pair()
	if other == null:
		return
	arm_cooldown()
	if other.has_method("arm_cooldown"):
		other.arm_cooldown()

	body.global_position = other.global_position
	if body is CharacterBody2D:
		var ship := body as CharacterBody2D
		var direction := Vector2.RIGHT.rotated(other.global_rotation)
		var speed := maxf(ship.velocity.length(), exit_speed)
		ship.velocity = direction * speed
		if ship.has_method("grant_invincibility"):
			ship.grant_invincibility(0.5)
