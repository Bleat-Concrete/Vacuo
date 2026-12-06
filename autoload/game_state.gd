extends Node

signal hp_changed(current_hp: int, max_hp: int)
signal stage_cleared
signal stage_failed(reason: String)

const HUB_SCENE := "res://scenes/hub/main_hub.tscn"
const LEVEL_EAST := "res://scenes/levels/level_demo.tscn"
const LEVEL_WEST := "res://scenes/levels/level_west.tscn"
const LEVEL_FORCE := "res://scenes/levels/level_force_wh.tscn"
const MAX_HP := 3
const MAX_RECEIVERS := 3

var current_level_path: String = LEVEL_EAST
var hp: int = MAX_HP
var is_cleared: bool = false
var is_restarting: bool = false
var is_tuning: bool = false

var stop: int = 1
var intro_seen: bool = false
var frequency_locked: bool = false
var left_for_flight: bool = false

var a_reply_id: String = ""
var a_transmitted: bool = false
var a_receiver: bool = false
var a_lasered: bool = false
var a_dialogue_done: bool = false

var w_chat_index: int = 0
var w_chat_finished: bool = false
var w_transmitted: bool = false
var w_receiver: bool = false
var w_lasered: bool = false
var w_offer_done: bool = false

var transmit_armed: bool = false
var transmit_lights_on: bool = false
var transmit_target: String = ""
var receiver_count: int = MAX_RECEIVERS
var guide_mission: bool = false
var can_depart: bool = false
var optional_transmit: bool = false


func fuel_filled_for_stop() -> int:
	match stop:
		1:
			return 10
		2:
			return 7
		3:
			return 4
		_:
			return 2


func tuner_targets_for_stop() -> Vector2:
	match stop:
		1:
			return Vector2(2.8, 0.55)
		2:
			return Vector2(1.9, 0.78)
		3:
			return Vector2(3.6, 0.42)
		_:
			return Vector2(2.3, 0.66)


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


func reset_story() -> void:
	stop = 1
	intro_seen = false
	frequency_locked = false
	left_for_flight = false
	a_reply_id = ""
	a_transmitted = false
	a_receiver = false
	a_lasered = false
	a_dialogue_done = false
	w_chat_index = 0
	w_chat_finished = false
	w_transmitted = false
	w_receiver = false
	w_lasered = false
	w_offer_done = false
	transmit_armed = false
	transmit_lights_on = false
	transmit_target = ""
	receiver_count = MAX_RECEIVERS
	guide_mission = false
	can_depart = false


func go_hub() -> void:
	is_tuning = false
	get_tree().paused = false
	get_tree().call_deferred("change_scene_to_file", HUB_SCENE)


func flight_scene_for_current_stop() -> String:
	match stop:
		1:
			return LEVEL_EAST
		2:
			return LEVEL_WEST
		3:
			return LEVEL_FORCE
		_:
			return LEVEL_EAST


func can_start_flight() -> bool:
	if stop >= 4:
		return false
	if transmit_armed:
		return false
	if stop == 1:
		return a_dialogue_done
	if stop == 2:
		return w_offer_done
	if stop == 3:
		return true
	return false


func go_flight() -> void:
	if not can_start_flight():
		return
	left_for_flight = true
	guide_mission = false
	transmit_armed = false
	transmit_lights_on = false
	current_level_path = flight_scene_for_current_stop()
	reset_run_state()
	get_tree().call_deferred("change_scene_to_file", current_level_path)


func mark_returned_from_flight() -> void:
	if not left_for_flight:
		return
	left_for_flight = false
	transmit_lights_on = false
	transmit_armed = false
	transmit_target = ""
	if stop < 4:
		stop += 1
	frequency_locked = false
	guide_mission = false
	can_depart = false
	if stop == 2:
		w_chat_index = 0
		w_chat_finished = false
		w_offer_done = false


func lock_frequency() -> void:
	frequency_locked = true


func arm_transmit(target: String) -> void:
	transmit_target = target
	transmit_armed = true
	optional_transmit = false
	transmit_lights_on = false


func can_use_transmitter() -> bool:
	return transmit_armed or optional_transmit


func complete_transmit() -> void:
	if not can_use_transmitter():
		return
	transmit_armed = false
	optional_transmit = false
	transmit_lights_on = true
	if transmit_target == "a" or stop == 1:
		a_transmitted = true
		guide_mission = true
		can_depart = true
	elif transmit_target == "w" or stop == 2:
		w_transmitted = true
		guide_mission = true
		can_depart = true
	transmit_target = ""


func try_place_receiver() -> String:
	if receiver_count <= 0:
		return "fail"
	if stop == 1:
		if a_receiver:
			return "fail"
		receiver_count -= 1
		a_receiver = true
		guide_mission = false
		can_depart = true
		return "a"
	if stop == 2:
		if w_receiver:
			return "fail"
		receiver_count -= 1
		w_receiver = true
		guide_mission = false
		can_depart = true
		return "w"
	return "fail"


func fire_laser() -> String:
	if stop == 1:
		a_lasered = true
		can_depart = true
		return "a"
	if stop == 2:
		w_lasered = true
		guide_mission = false
		can_depart = true
		return "w"
	return ""


func finish_a_dialogue(reply_id: String, should_transmit: bool) -> void:
	a_reply_id = reply_id
	a_dialogue_done = true
	if should_transmit:
		arm_transmit("a")
		guide_mission = false
		can_depart = false
	else:
		guide_mission = true
		can_depart = true


func finish_w_offer() -> void:
	w_offer_done = true
	w_chat_finished = true
	transmit_target = "w"
	optional_transmit = true
	transmit_armed = false
	guide_mission = true
	can_depart = true


func restart_level(reason: String = "restart") -> void:
	if is_restarting or is_cleared:
		return
	is_restarting = true
	stage_failed.emit(reason)
	call_deferred("_deferred_restart")


func _deferred_restart() -> void:
	reset_run_state()
	var path := current_level_path
	if path == "" or not ResourceLoader.exists(path):
		path = flight_scene_for_current_stop()
		current_level_path = path
	get_tree().call_deferred("change_scene_to_file", path)


func load_current_level() -> void:
	var path := current_level_path
	if path == "" or not ResourceLoader.exists(path):
		path = flight_scene_for_current_stop()
		current_level_path = path
	get_tree().call_deferred("change_scene_to_file", path)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		var tree := get_tree()
		if tree == null:
			return
		var scene := tree.current_scene
		if scene == null:
			return
		var path := str(scene.scene_file_path)
		if path.begins_with("res://scenes/levels/"):
			restart_level("manual_restart")
			get_viewport().set_input_as_handled()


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


func force_arrive_next_stop() -> void:
	left_for_flight = true
	mark_returned_from_flight()
	go_hub()
