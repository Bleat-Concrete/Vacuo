extends Area2D

## Bidirectional rift. 方形碰撞；贴图 chongdong，略大于碰撞。

@export var pair_name: String = ""
@export var pair_color: Color = Color(0.35, 0.85, 1.0, 1.0)
## 贴图显示尺寸（宽×高）；碰撞再略小
@export var rift_size: Vector2 = Vector2(180, 90)
@export var collision_scale: float = 0.88
@export var cooldown: float = 0.75
@export var exit_speed: float = 170.0
@export var label_text: String = ""
@export var rift_texture: Texture2D

var _pair: Area2D
var _cooldown_left: float = 0.0


func _ready() -> void:
	add_to_group("wormholes")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	if rift_texture == null:
		rift_texture = load("res://assets/vacuo/chongdong.png") as Texture2D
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
	var half := rift_size * 0.5 * collision_scale
	var local := to_local(ship.global_position)
	if absf(local.x) > half.x or absf(local.y) > half.y:
		return false
	_teleport(ship)
	return true


func arm_cooldown(duration: float = -1.0) -> void:
	_cooldown_left = cooldown if duration < 0.0 else duration


func _rebuild_shape_and_art() -> void:
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node:
		var rect := RectangleShape2D.new()
		rect.size = rift_size * collision_scale
		shape_node.shape = rect

	for name in ["VisualOuter", "VisualInner"]:
		var poly := get_node_or_null(name) as CanvasItem
		if poly:
			poly.visible = rift_texture == null

	if rift_texture != null:
		var sprite := get_node_or_null("RiftSprite") as Sprite2D
		if sprite == null:
			sprite = Sprite2D.new()
			sprite.name = "RiftSprite"
			add_child(sprite)
			move_child(sprite, 0)
		sprite.texture = rift_texture
		sprite.centered = true
		sprite.visible = true
		## 贴图本体不染色；pair_color 只给标签/备用多边形
		sprite.modulate = Color(1, 1, 1, 1)
		var tex_size := rift_texture.get_size()
		if tex_size.x > 1.0 and tex_size.y > 1.0:
			sprite.scale = Vector2(rift_size.x / tex_size.x, rift_size.y / tex_size.y)
	else:
		var outer := get_node_or_null("VisualOuter") as Polygon2D
		if outer:
			outer.visible = true
			outer.color = Color(pair_color.r, pair_color.g, pair_color.b, 0.32)
			outer.polygon = _rect_poly(rift_size * 0.5)
		var inner := get_node_or_null("VisualInner") as Polygon2D
		if inner:
			inner.visible = true
			inner.color = Color(pair_color.r * 0.35, pair_color.g * 0.4, pair_color.b * 0.95, 0.9)
			inner.polygon = _rect_poly(rift_size * 0.22)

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
		label.position = Vector2(-60, -rift_size.y * 0.5 - 22)
		label.size = Vector2(120, 20)
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", pair_color)


func _rect_poly(half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y),
	])


func _resolve_pair() -> void:
	_pair = null
	if pair_name == "":
		return
	for node in get_tree().get_nodes_in_group("wormholes"):
		if node == self:
			continue
		if node is Area2D and str(node.get("pair_name")) == pair_name:
			_pair = node
			break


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
