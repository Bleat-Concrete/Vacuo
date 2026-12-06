extends Area2D

## 飞一段落后强吸；吸入后送到接收区并触发通关提示。

@export var pull_accel: float = 1200.0
@export var pull_radius: float = 280.0
@export var receive_path: NodePath = NodePath("../ReceiveZone")
@export var rift_size: Vector2 = Vector2(1200, 600)
@export var collision_scale: float = 0.88
@export var rift_texture: Texture2D

var _tripped: bool = false


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	if rift_texture == null:
		rift_texture = load("res://assets/vacuo/chongdong.png") as Texture2D
	body_entered.connect(_on_body_entered)
	set_physics_process(true)
	_rebuild()


func _rebuild() -> void:
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape:
		var rect := RectangleShape2D.new()
		rect.size = rift_size * collision_scale
		shape.shape = rect

	var visual := get_node_or_null("Visual") as Polygon2D
	if visual:
		visual.visible = rift_texture == null
		if visual.visible:
			var half := rift_size * 0.5
			visual.polygon = PackedVector2Array([
				Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
				Vector2(half.x, half.y), Vector2(-half.x, half.y),
			])
			visual.color = Color(0.65, 0.25, 1.0, 0.5)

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
		var tex_size := rift_texture.get_size()
		if tex_size.x > 1.0 and tex_size.y > 1.0:
			sprite.scale = Vector2(rift_size.x / tex_size.x, rift_size.y / tex_size.y)


func _physics_process(delta: float) -> void:
	if _tripped:
		return
	var ship := get_tree().get_first_node_in_group("player_ship") as CharacterBody2D
	if ship == null:
		return
	var offset := global_position - ship.global_position
	var dist := offset.length()
	if dist > pull_radius or dist < 1.0:
		return
	var dir := offset / dist
	var falloff := 1.0 - (dist / pull_radius)
	ship.velocity += dir * pull_accel * falloff * falloff * delta


func _on_body_entered(body: Node2D) -> void:
	if _tripped:
		return
	if body == null or not body.is_in_group("player_ship"):
		return
	_tripped = true
	var dest := get_node_or_null(receive_path) as Node2D
	if dest:
		body.global_position = dest.global_position
		if body is CharacterBody2D:
			(body as CharacterBody2D).velocity = Vector2.ZERO
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("clear_stage"):
		## 让关卡走“到达接收区 → 返回操作台”，再在 hub 里推进 stop
		gs.set("left_for_flight", true)
		gs.clear_stage()
