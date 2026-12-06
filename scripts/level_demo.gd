extends Node2D

@onready var _clear_label: Label = $UILayer/ClearLabel
@onready var _hint_label: Label = $UILayer/HintLabel
@onready var _debug_label: Label = $UILayer/DebugLabel

var _return_btn: Button


func _ready() -> void:
	if _clear_label:
		_clear_label.visible = false
	if _hint_label:
		_hint_label.visible = false
		_hint_label.text = ""
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if not gs.stage_cleared.is_connected(_on_stage_cleared):
			gs.stage_cleared.connect(_on_stage_cleared)
		if not gs.stage_failed.is_connected(_on_stage_failed):
			gs.stage_failed.connect(_on_stage_failed)
	_ensure_return_button()


func _ensure_return_button() -> void:
	var ui := get_node_or_null("UILayer")
	if ui == null:
		return
	_return_btn = ui.get_node_or_null("ReturnConsoleBtn") as Button
	if _return_btn:
		return
	_return_btn = Button.new()
	_return_btn.name = "ReturnConsoleBtn"
	_return_btn.visible = false
	_return_btn.text = "Return to console"
	_return_btn.add_theme_font_size_override("font_size", 22)
	_return_btn.set_anchors_preset(Control.PRESET_CENTER)
	_return_btn.offset_left = -120
	_return_btn.offset_top = 40
	_return_btn.offset_right = 120
	_return_btn.offset_bottom = 88
	_return_btn.pressed.connect(_return_to_hub)
	ui.add_child(_return_btn)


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
	if gs != null and bool(gs.get("is_cleared")) and event.is_action_pressed("ui_accept"):
		_return_to_hub()


func _return_to_hub() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("go_hub"):
		gs.go_hub()
	else:
		get_tree().change_scene_to_file("res://scenes/hub/main_hub.tscn")


func _on_stage_cleared() -> void:
	if _clear_label:
		_clear_label.visible = true
		_clear_label.text = "Signal receive zone reached"
		_clear_label.add_theme_font_size_override("font_size", 32)
	if _return_btn:
		_return_btn.visible = true
	var ship := get_tree().get_first_node_in_group("player_ship") as CharacterBody2D
	if ship:
		ship.velocity = Vector2.ZERO


func _on_stage_failed(_reason: String) -> void:
	pass
