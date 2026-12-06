extends Node

signal hp_changed(current_hp: int, max_hp: int)
signal stage_cleared
signal stage_failed(reason: String)

const DEFAULT_LEVEL := "res://scenes/levels/level_demo.tscn"
const MAX_HP := 3

var current_level_path: String = DEFAULT_LEVEL
var hp: int = MAX_HP
var is_cleared: bool = false
var is_restarting: bool = false
var is_tuning: bool = false


func _ready() -> void:
	_ensure_input_actions()
	reset_run_state()


func _ensure_input_actions() -> void:
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("move_up", [KEY_W, KEY_UP])
	_bind_keys("move_down", [KEY_S, KEY_DOWN])
	_bind_keys("restart", [KEY_R])
	_bind_keys("interact", [KEY_E])


func _bind_keys(action: String, keycodes: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	for keycode in keycodes:
		var event := InputEventKey.new()
		event.physical_keycode = keycode as Key
		InputMap.action_add_event(action, event)


func reset_run_state() -> void:
	hp = MAX_HP
	is_cleared = false
	is_restarting = false
	is_tuning = false
	hp_changed.emit(hp, MAX_HP)


func set_level(path: String) -> void:
	current_level_path = path


func load_current_level() -> void:
	reset_run_state()
	get_tree().call_deferred("change_scene_to_file", current_level_path)


func restart_level(reason: String = "restart") -> void:
	if is_restarting or is_cleared:
		return
	is_restarting = true
	stage_failed.emit(reason)
	call_deferred("_deferred_restart")


func _deferred_restart() -> void:
	load_current_level()


func apply_damage(amount: int = 1) -> void:
	if is_cleared or is_restarting or amount <= 0:
		return
	hp = maxi(hp - amount, 0)
	hp_changed.emit(hp, MAX_HP)
	if hp <= 0:
		restart_level("hull_destroyed")


func clear_stage() -> void:
	if is_cleared or is_restarting:
		return
	is_cleared = true
	stage_cleared.emit()
