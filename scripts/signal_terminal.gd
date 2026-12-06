extends Area2D

## World beacon. Press E nearby to open the animated signal tuner.

signal signal_acquired

@export var interact_radius: float = 110.0
@export var target_freq: float = 2.4
@export var target_amp: float = 0.72
@export var label_text: String = "RELAY BEACON"

var _ship_near: bool = false
var _unlocked: bool = false
var _prompt: Label
var _tuner: CanvasLayer


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_rebuild_visual()
	_ensure_tuner()
	set_process(true)


func _process(_delta: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and bool(gs.get("is_tuning")):
		return
	if _unlocked:
		if _prompt:
			_prompt.visible = false
		return
	if _prompt:
		_prompt.visible = _ship_near
	if _ship_near and Input.is_action_just_pressed("interact"):
		_open()


func _ensure_tuner() -> void:
	_tuner = get_tree().get_first_node_in_group("signal_tuner") as CanvasLayer
	if _tuner != null:
		return
	var packed := load("res://scenes/ui/signal_tuner.tscn") as PackedScene
	_tuner = packed.instantiate() as CanvasLayer
	_tuner.add_to_group("signal_tuner")
	get_tree().current_scene.add_child(_tuner)
	if not _tuner.locked.is_connected(_on_locked):
		_tuner.locked.connect(_on_locked)


func _open() -> void:
	_ensure_tuner()
	if _tuner == null or not _tuner.has_method("open_tuner"):
		return
	if not _tuner.locked.is_connected(_on_locked):
		_tuner.locked.connect(_on_locked)
	_tuner.open_tuner(target_freq, target_amp)


func _on_locked() -> void:
	if _unlocked:
		return
	_unlocked = true
	_ship_near = false
	_rebuild_visual()
	signal_acquired.emit()
	var hint := get_tree().current_scene.get_node_or_null("UILayer/HintLabel") as Label
	if hint:
		hint.text = "Beacon locked — carrier online. Continue to the goal relay.  |  R restart"


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player_ship"):
		_ship_near = true


func _on_body_exited(body: Node2D) -> void:
	if body != null and body.is_in_group("player_ship"):
		_ship_near = false


func _rebuild_visual() -> void:
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape:
		var circle := CircleShape2D.new()
		circle.radius = interact_radius
		shape.shape = circle

	var outer := get_node_or_null("VisualOuter") as Polygon2D
	var inner := get_node_or_null("VisualInner") as Polygon2D
	var accent := Color(0.35, 1.0, 0.7) if _unlocked else Color(1.0, 0.75, 0.3)
	if outer:
		outer.color = Color(accent.r, accent.g, accent.b, 0.28)
		outer.polygon = _poly(interact_radius * 0.55)
	if inner:
		inner.color = Color(accent.r * 0.5, accent.g * 0.5, accent.b * 0.4, 0.95)
		inner.polygon = _poly(interact_radius * 0.22)

	var label := get_node_or_null("Label") as Label
	if label == null:
		label = Label.new()
		label.name = "Label"
		add_child(label)
	label.text = label_text + ("  [LOCKED]" if _unlocked else "")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-90, -interact_radius * 0.55 - 24)
	label.size = Vector2(180, 20)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", accent)

	_prompt = get_node_or_null("Prompt") as Label
	if _prompt == null:
		_prompt = Label.new()
		_prompt.name = "Prompt"
		add_child(_prompt)
	_prompt.text = "E  —  Tune Signal"
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(-80, interact_radius * 0.35)
	_prompt.size = Vector2(160, 20)
	_prompt.add_theme_font_size_override("font_size", 13)
	_prompt.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_prompt.visible = false


func _poly(radius: float) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in range(6):
		var ang := TAU * float(i) / 6.0 - PI / 2.0
		poly.append(Vector2(cos(ang), sin(ang)) * radius)
	return poly
