extends Control

## Bottom-left compass radar: ship at center, goal as a rim blip by bearing.

@export var goal_path: NodePath
@export var radar_radius: float = 54.0
@export var range_pixels: float = 2200.0

var _goal: Node2D
var _ship: Node2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if goal_path != NodePath():
		_goal = get_node_or_null(goal_path) as Node2D
	custom_minimum_size = Vector2(radar_radius * 2.0 + 16.0, radar_radius * 2.0 + 16.0)


func _process(_delta: float) -> void:
	if _ship == null or not is_instance_valid(_ship):
		_ship = get_tree().get_first_node_in_group("player_ship") as Node2D
	if _goal == null or not is_instance_valid(_goal):
		if goal_path != NodePath():
			_goal = get_node_or_null(goal_path) as Node2D
		if _goal == null:
			_goal = get_tree().get_first_node_in_group("goal_beacon") as Node2D
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	# Panel
	draw_circle(center, radar_radius + 6.0, Color(0.05, 0.08, 0.12, 0.75))
	draw_arc(center, radar_radius, 0.0, TAU, 48, Color(0.45, 0.75, 0.95, 0.7), 2.0, true)
	draw_arc(center, radar_radius * 0.55, 0.0, TAU, 36, Color(0.35, 0.55, 0.7, 0.35), 1.0, true)
	# Crosshair
	draw_line(center + Vector2(-radar_radius, 0), center + Vector2(radar_radius, 0), Color(0.4, 0.6, 0.75, 0.25), 1.0)
	draw_line(center + Vector2(0, -radar_radius), center + Vector2(0, radar_radius), Color(0.4, 0.6, 0.75, 0.25), 1.0)
	# Ship
	draw_circle(center, 3.5, Color(0.75, 0.9, 1.0, 1.0))

	if _ship == null or _goal == null:
		return

	var offset := _goal.global_position - _ship.global_position
	var dist := offset.length()
	if dist < 0.001:
		draw_circle(center, 5.0, Color(0.3, 1.0, 0.55, 1.0))
		return

	var dir := offset / dist
	var plot_r := clampf(dist / range_pixels, 0.12, 1.0) * (radar_radius - 8.0)
	var blip := center + dir * plot_r
	draw_circle(blip, 5.0, Color(0.25, 0.95, 0.45, 1.0))
	draw_arc(blip, 8.0, 0.0, TAU, 16, Color(0.4, 1.0, 0.6, 0.55), 1.5, true)
