extends Node2D

@onready var _clear_label: Label = $UILayer/ClearLabel
@onready var _hint_label: Label = $UILayer/HintLabel
@onready var _debug_label: Label = $UILayer/DebugLabel


func _ready() -> void:
	if _clear_label:
		_clear_label.visible = false
	if _hint_label:
		_hint_label.text = "Skim wells to slingshot — thrust harder near periapsis to escape  |  Return wormholes if lost  |  R restart"
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if not gs.stage_cleared.is_connected(_on_stage_cleared):
			gs.stage_cleared.connect(_on_stage_cleared)
		if not gs.stage_failed.is_connected(_on_stage_failed):
			gs.stage_failed.connect(_on_stage_failed)


func _process(_delta: float) -> void:
	var ship := get_tree().get_first_node_in_group("player_ship") as CharacterBody2D
	if _debug_label == null:
		return
	if ship == null:
		_debug_label.text = "DEBUG: ship missing"
		return
	_debug_label.text = "DEBUG pos=(%.0f, %.0f)  vel=(%.0f, %.0f)" % [
		ship.global_position.x,
		ship.global_position.y,
		ship.velocity.x,
		ship.velocity.y,
	]


func _unhandled_input(event: InputEvent) -> void:
	var gs := get_node_or_null("/root/GameState")
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		if gs != null and gs.has_method("restart_level"):
			gs.restart_level("manual")
	elif gs != null and bool(gs.get("is_cleared")) and event.is_action_pressed("ui_accept"):
		gs.load_current_level()


func _on_stage_cleared() -> void:
	if _clear_label:
		_clear_label.visible = true
		_clear_label.text = "SIGNAL RELAY REACHED\nPress Enter to fly again  |  R to restart"
	var ship := get_tree().get_first_node_in_group("player_ship") as CharacterBody2D
	if ship:
		ship.velocity = Vector2.ZERO


func _on_stage_failed(_reason: String) -> void:
	pass
