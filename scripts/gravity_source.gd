class_name GravitySource
extends Node2D

## body_radius is the single source of truth for art + solid + crash.

@export var mass: float = 4000000.0
@export var gravity_strength: float = 1.0
@export var soft_radius: float = 140.0
@export var influence_radius: float = 1500.0
@export var body_radius: float = 56.0
@export var ship_radius: float = 14.0
@export var lethal_on_body_hit: bool = true
@export var fail_reason: String = "planet_impact"

@onready var _pull_area: Area2D = $PullArea
@onready var _core_area: Area2D = $CoreArea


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
	# Solid matches body exactly.
	var solid := get_node_or_null("SolidBody") as StaticBody2D
	if solid:
		solid.collision_layer = 2
		solid.collision_mask = 0
		solid.add_to_group("lethal_solids")
		var solid_shape := solid.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if solid_shape:
			var circle := CircleShape2D.new()
			circle.radius = r
			solid_shape.shape = circle
	# Crash sensor slightly larger so contact always overlaps.
	if _core_area:
		var core_shape := _core_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if core_shape:
			var circle := CircleShape2D.new()
			circle.radius = r + ship_radius + 2.0
			core_shape.shape = circle
	_rebuild_visual(r)


func _rebuild_visual(r: float) -> void:
	var visual := get_node_or_null("Visual") as Polygon2D
	if visual:
		visual.scale = Vector2.ONE
		visual.polygon = _make_circle_polygon(r, 28)
	# Black hole layered art
	var horizon := get_node_or_null("Horizon") as Polygon2D
	if horizon:
		horizon.scale = Vector2.ONE
		horizon.polygon = _make_circle_polygon(r, 28)
	var disk_inner := get_node_or_null("DiskInner") as Polygon2D
	if disk_inner:
		disk_inner.scale = Vector2.ONE
		disk_inner.polygon = _make_circle_polygon(r * 1.45, 28)
	var disk_outer := get_node_or_null("DiskOuter") as Polygon2D
	if disk_outer:
		disk_outer.scale = Vector2.ONE
		disk_outer.polygon = _make_circle_polygon(r * 1.9, 28)


func _make_circle_polygon(radius: float, points: int) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in range(points):
		var ang := TAU * float(i) / float(points)
		poly.append(Vector2(cos(ang), sin(ang)) * radius)
	return poly


func _physics_process(_delta: float) -> void:
	if not lethal_on_body_hit:
		return
	var kill_r := body_radius + ship_radius + 2.0
	for node in get_tree().get_nodes_in_group("player_ship"):
		if node is Node2D and (node as Node2D).global_position.distance_to(global_position) <= kill_r:
			_kill_ship()
			return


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
