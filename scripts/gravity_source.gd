class_name GravitySource
extends Node2D

## body_radius 控制贴图显示半径；碰撞略小于贴图。

@export var mass: float = 4000000.0
@export var gravity_strength: float = 1.0
@export var soft_radius: float = 140.0
@export var influence_radius: float = 1500.0
@export var body_radius: float = 56.0
@export var ship_radius: float = 14.0
@export var lethal_on_body_hit: bool = true
@export var fail_reason: String = "planet_impact"
@export var body_texture: Texture2D
## 0=圆（行星） 1=椭圆（黑洞，按贴图宽高比）
@export_enum("circle", "ellipse") var collision_kind: int = 0
## 碰撞相对贴图再缩一点（0.85~0.92）
@export var collision_scale: float = 0.88

@onready var _pull_area: Area2D = $PullArea
@onready var _core_area: Area2D = $CoreArea

var _half_extents: Vector2 = Vector2(56, 56)


func _ready() -> void:
	add_to_group("gravity_sources")
	add_to_group("lethal_bodies")
	_rebuild_body()
	if _pull_area:
		var pull_shape := _pull_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if pull_shape:
			var pull := CircleShape2D.new()
			pull.radius = influence_radius
			pull_shape.shape = pull
	if _core_area:
		_core_area.monitoring = true
		_core_area.monitorable = true
		_core_area.collision_layer = 0
		_core_area.collision_mask = 1
		if not _core_area.body_entered.is_connected(_on_core_body_entered):
			_core_area.body_entered.connect(_on_core_body_entered)


func _rebuild_body() -> void:
	var r := maxf(body_radius, 8.0)
	_half_extents = _compute_half_extents(r)
	var solid := get_node_or_null("SolidBody") as StaticBody2D
	if solid:
		solid.collision_layer = 2
		solid.collision_mask = 0
		solid.add_to_group("lethal_solids")
		_apply_collision_shape(solid.get_node_or_null("CollisionShape2D") as CollisionShape2D, _half_extents * collision_scale)
	if _core_area:
		var core_pad := _half_extents * collision_scale + Vector2(ship_radius + 2.0, ship_radius + 2.0)
		_apply_collision_shape(_core_area.get_node_or_null("CollisionShape2D") as CollisionShape2D, core_pad)
	_rebuild_visual(r)


func _compute_half_extents(r: float) -> Vector2:
	if collision_kind == 1 and body_texture != null:
		var tex_size := body_texture.get_size()
		var aspect := tex_size.x / maxf(tex_size.y, 1.0)
		## r = 半短轴（高度一半）；宽按贴图比例拉长
		return Vector2(r * aspect, r)
	return Vector2(r, r)


func _apply_collision_shape(shape_node: CollisionShape2D, half: Vector2) -> void:
	if shape_node == null:
		return
	if collision_kind == 1:
		var poly := ConvexPolygonShape2D.new()
		poly.points = _make_ellipse_polygon(half, 24)
		shape_node.shape = poly
	else:
		var circle := CircleShape2D.new()
		circle.radius = maxf(half.x, half.y)
		shape_node.shape = circle


func _rebuild_visual(r: float) -> void:
	## 旧程序多边形：有贴图时藏起来
	for name in ["Visual", "Horizon", "DiskInner", "DiskOuter"]:
		var poly := get_node_or_null(name) as CanvasItem
		if poly:
			poly.visible = body_texture == null

	if body_texture == null:
		var visual := get_node_or_null("Visual") as Polygon2D
		if visual:
			visual.visible = true
			visual.scale = Vector2.ONE
			visual.polygon = _make_circle_polygon(r, 28)
		var horizon := get_node_or_null("Horizon") as Polygon2D
		if horizon:
			horizon.visible = true
			horizon.scale = Vector2.ONE
			horizon.polygon = _make_circle_polygon(r, 28)
		var disk_inner := get_node_or_null("DiskInner") as Polygon2D
		if disk_inner:
			disk_inner.visible = true
			disk_inner.scale = Vector2.ONE
			disk_inner.polygon = _make_circle_polygon(r * 1.45, 28)
		var disk_outer := get_node_or_null("DiskOuter") as Polygon2D
		if disk_outer:
			disk_outer.visible = true
			disk_outer.scale = Vector2.ONE
			disk_outer.polygon = _make_circle_polygon(r * 1.9, 28)
		return

	var sprite := get_node_or_null("BodySprite") as Sprite2D
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = "BodySprite"
		sprite.z_index = 0
		add_child(sprite)
		move_child(sprite, 0)
	sprite.texture = body_texture
	sprite.centered = true
	sprite.visible = true
	var tex_size := body_texture.get_size()
	if tex_size.x < 1.0 or tex_size.y < 1.0:
		return
	## 贴图外接半尺寸 = _half_extents（略大于碰撞）
	sprite.scale = Vector2(
		(_half_extents.x * 2.0) / tex_size.x,
		(_half_extents.y * 2.0) / tex_size.y
	)


func _make_circle_polygon(radius: float, points: int) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in range(points):
		var ang := TAU * float(i) / float(points)
		poly.append(Vector2(cos(ang), sin(ang)) * radius)
	return poly


func _make_ellipse_polygon(half: Vector2, points: int) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in range(points):
		var ang := TAU * float(i) / float(points)
		poly.append(Vector2(cos(ang) * half.x, sin(ang) * half.y))
	return poly


func _physics_process(_delta: float) -> void:
	if not lethal_on_body_hit:
		return
	for node in get_tree().get_nodes_in_group("player_ship"):
		if node is Node2D and _overlaps_body((node as Node2D).global_position, ship_radius + 2.0):
			_kill_ship()
			return


func _overlaps_body(world_pos: Vector2, pad: float) -> bool:
	var local := to_local(world_pos)
	var half := _half_extents * collision_scale + Vector2(pad, pad)
	if collision_kind == 1:
		var nx := local.x / maxf(half.x, 0.001)
		var ny := local.y / maxf(half.y, 0.001)
		return (nx * nx + ny * ny) <= 1.0
	return local.length() <= maxf(half.x, half.y)


func get_acceleration_at(world_position: Vector2) -> Vector2:
	var offset := global_position - world_position
	var distance := offset.length()
	if distance > influence_radius or distance <= 0.001:
		return Vector2.ZERO
	var soft := maxf(soft_radius, 1.0)
	var strength := gravity_strength * mass / (distance * distance + soft * soft)
	return offset.normalized() * strength


func _on_core_body_entered(body: Node2D) -> void:
	if not lethal_on_body_hit:
		return
	if body != null and body.is_in_group("player_ship"):
		_kill_ship()


func _kill_ship() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("restart_level"):
		gs.restart_level(fail_reason)
