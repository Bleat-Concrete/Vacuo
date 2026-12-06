extends CanvasLayer

## Standalone oscilloscope tuner.
## FREQ = how many cycles fit on screen (wavelength).
## AMP = peak height.
## Both waves share one slow drift clock — no fake "phase knob" feel.

signal locked
signal closed

@export var standalone: bool = false
@export var target_freq: float = 2.8
@export var target_amp: float = 0.55
@export var freq_min: float = 1.5
@export var freq_max: float = 4.2
## AMP is a fraction of the CRT usable half-height (1.0 = nearly full screen).
@export var amp_min: float = 0.2
@export var amp_max: float = 1.0
@export var freq_tol: float = 0.06
@export var amp_tol: float = 0.06
@export var hold_seconds: float = 0.7
## Shared visual drift (rad/sec). Same for both waves — slow, readable.
@export var drift_speed: float = 1.15

var player_freq: float = 1.8
var player_amp: float = 0.35

var _time: float = 0.0
var _hold: float = 0.0
var _is_match: bool = false
var _solved: bool = false

var _wave: Control
var _freq_knob: Control
var _amp_knob: Control
var _freq_value: Label
var _amp_value: Label
var _status: Label
var _lock_btn: Button
var _secondary_btn: Button


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("signal_tuner")
	_build_ui()
	if standalone:
		open_tuner()
	else:
		visible = false
		set_process(false)


func open_tuner(p_target_freq: float = -1.0, p_target_amp: float = -1.0) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("tuner_targets_for_stop"):
		var t: Vector2 = gs.tuner_targets_for_stop()
		target_freq = t.x
		target_amp = t.y
	if p_target_freq > 0.0:
		target_freq = p_target_freq
	if p_target_amp > 0.0:
		target_amp = p_target_amp
	## 每站初始拧偏，避免同一手感
	var stage: int = int(gs.get("stop")) if gs else 1
	player_freq = clampf(lerpf(freq_min, freq_max, 0.15 + 0.12 * float(stage)), freq_min, freq_max)
	player_amp = clampf(lerpf(amp_min, amp_max, 0.2 + 0.1 * float((stage + 1) % 3)), amp_min, amp_max)
	if _freq_knob and _freq_knob.has_method("set_value_silent"):
		_freq_knob.set_value_silent(player_freq)
	if _amp_knob and _amp_knob.has_method("set_value_silent"):
		_amp_knob.set_value_silent(player_amp)
	_hold = 0.0
	_is_match = false
	_solved = false
	_time = 0.0
	_update_labels()
	_update_status()
	_refresh_secondary()
	visible = true
	set_process(true)
	if not standalone:
		get_tree().paused = true
	if gs != null:
		gs.set("is_tuning", true)


func close_tuner() -> void:
	if standalone:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/hub/main_hub.tscn")
		return
	visible = false
	set_process(false)
	get_tree().paused = false
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("is_tuning", false)
	closed.emit()


func _reset_attempt() -> void:
	_solved = false
	_hold = 0.0
	_is_match = false
	player_freq = lerpf(freq_min, freq_max, 0.2)
	player_amp = lerpf(amp_min, amp_max, 0.25)
	if _freq_knob and _freq_knob.has_method("set_value_silent"):
		_freq_knob.set_value_silent(player_freq)
	if _amp_knob and _amp_knob.has_method("set_value_silent"):
		_amp_knob.set_value_silent(player_amp)
	_update_labels()
	_update_status()
	_refresh_secondary()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _solved:
		return
	if standalone:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		close_tuner()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	_eval_match(delta)
	if _wave:
		_wave.queue_redraw()


func _eval_match(delta: float) -> void:
	if _solved:
		return
	var freq_ok := absf(player_freq - target_freq) / maxf(target_freq, 0.001) <= freq_tol
	var amp_ok := absf(player_amp - target_amp) / maxf(target_amp, 0.001) <= amp_tol
	_is_match = freq_ok and amp_ok
	if _is_match:
		_hold += delta
	else:
		_hold = 0.0
	_update_status()
	if _lock_btn:
		_lock_btn.disabled = not (_hold >= hold_seconds)
	if _hold >= hold_seconds and not _solved:
		_complete_lock()


func _complete_lock() -> void:
	if _solved:
		return
	_solved = true
	_update_status()
	_refresh_secondary()
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("lock_frequency"):
		gs.lock_frequency()
	await get_tree().create_timer(0.5, true, false, true).timeout
	locked.emit()
	if standalone:
		if gs != null and gs.has_method("go_hub"):
			gs.go_hub()
		else:
			get_tree().change_scene_to_file("res://scenes/hub/main_hub.tscn")
	else:
		close_tuner()


func _refresh_secondary() -> void:
	if _secondary_btn == null:
		return
	if standalone:
		_secondary_btn.text = "返回舰桥"
		_secondary_btn.visible = true
	else:
		_secondary_btn.text = "ABORT  (Esc)"
		_secondary_btn.visible = true


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.06, 0.09, 1.0) if standalone else Color(0.02, 0.04, 0.07, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -390
	panel.offset_top = -290
	panel.offset_right = 390
	panel.offset_bottom = 290
	add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	var title := Label.new()
	title.text = "信号调频器"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.8, 0.95, 1.0))
	root.add_child(title)

	var hint := Label.new()
	hint.text = "虚线 = 目标   ·   实线 = 你的波   ·   先拧频率疏密，再拧振幅高低"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.62, 0.72, 0.82))
	root.add_child(hint)

	_wave = Control.new()
	_wave.custom_minimum_size = Vector2(720, 240)
	_wave.draw.connect(_draw_wave)
	root.add_child(_wave)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 16)
	root.add_child(_status)

	var knobs := HBoxContainer.new()
	knobs.alignment = BoxContainer.ALIGNMENT_CENTER
	knobs.add_theme_constant_override("separation", 64)
	root.add_child(knobs)

	knobs.add_child(_make_knob_column(true))
	knobs.add_child(_make_knob_column(false))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	root.add_child(buttons)

	_secondary_btn = Button.new()
	_secondary_btn.pressed.connect(close_tuner)
	buttons.add_child(_secondary_btn)

	_lock_btn = Button.new()
	_lock_btn.text = "锁定信号"
	_lock_btn.disabled = true
	_lock_btn.pressed.connect(_complete_lock)
	buttons.add_child(_lock_btn)
	_refresh_secondary()


func _make_knob_column(is_freq: bool) -> Control:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)

	var value_l := Label.new()
	value_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_l.add_theme_font_size_override("font_size", 16)
	value_l.add_theme_color_override("font_color", Color(0.55, 1.0, 0.85))
	col.add_child(value_l)

	var knob_script := load("res://scripts/rotary_knob.gd") as Script
	var knob := Control.new()
	knob.set_script(knob_script)
	knob.custom_minimum_size = Vector2(130, 150)
	if is_freq:
		knob.set("min_value", freq_min)
		knob.set("max_value", freq_max)
		knob.set("step", 0.02)
		knob.set("drag_pixels", 110.0)
		knob.set("value", player_freq)
		knob.set("knob_label", "频率")
		knob.set("accent", Color(0.45, 0.95, 1.0))
		_freq_knob = knob
		_freq_value = value_l
		knob.connect("value_changed", _on_freq_changed)
	else:
		knob.set("min_value", amp_min)
		knob.set("max_value", amp_max)
		knob.set("step", 0.01)
		knob.set("drag_pixels", 90.0)
		knob.set("value", player_amp)
		knob.set("knob_label", "振幅")
		knob.set("accent", Color(1.0, 0.75, 0.4))
		_amp_knob = knob
		_amp_value = value_l
		knob.connect("value_changed", _on_amp_changed)
	col.add_child(knob)
	return col


func _on_freq_changed(v: float) -> void:
	player_freq = v
	_update_labels()


func _on_amp_changed(v: float) -> void:
	player_amp = v
	_update_labels()


func _update_labels() -> void:
	if _freq_value:
		_freq_value.text = "%.2f 周期" % player_freq
	if _amp_value:
		_amp_value.text = "%.2f" % player_amp


func _update_status() -> void:
	if _status == null:
		return
	if _solved:
		_status.text = "已锁定  ·  载波捕获"
		_status.add_theme_color_override("font_color", Color(0.45, 1.0, 0.7))
	elif _is_match:
		_status.text = "频段内  ·  保持 %.0f%%" % clampf(_hold / hold_seconds * 100.0, 0.0, 100.0)
		_status.add_theme_color_override("font_color", Color(0.85, 1.0, 0.45))
	else:
		_status.text = "搜寻中  ·  先对齐疏密，再对齐高度"
		_status.add_theme_color_override("font_color", Color(1.0, 0.5, 0.42))


func _draw_wave() -> void:
	var size := _wave.size
	_wave.draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.1, 1.0))
	for i in range(1, 8):
		var x := size.x * float(i) / 8.0
		_wave.draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.14, 0.2, 0.26, 0.65), 1.0)
	for i in range(1, 4):
		var y := size.y * float(i) / 4.0
		_wave.draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.14, 0.2, 0.26, 0.65), 1.0)
	_wave.draw_line(Vector2(0, size.y * 0.5), Vector2(size.x, size.y * 0.5), Color(0.28, 0.36, 0.42, 0.9), 1.0)

	# Shared drift — identical clock for both traces.
	var drift := _time * drift_speed
	_draw_sine(size, target_amp, target_freq, drift, Color(0.92, 0.94, 1.0, 0.8), true)
	_draw_sine(size, player_amp, player_freq, drift, Color(0.25, 1.0, 0.82, 1.0), false)


func _draw_sine(size: Vector2, amp: float, cycles: float, drift: float, color: Color, dashed: bool) -> void:
	var mid_y := size.y * 0.5
	## amp=1.0 reaches ~84% of half-height so peaks stay inside the CRT.
	var amp_px := size.y * 0.42 * amp
	# Frequency = spatial cycle count across the CRT. Drift is shared, not tied to freq.
	var k := TAU * cycles / size.x
	var points := PackedVector2Array()
	var step := 4.0
	var x := 0.0
	while x <= size.x + 0.1:
		var y := mid_y - amp_px * sin(k * x - drift)
		points.append(Vector2(x, y))
		x += step
	if dashed:
		_draw_dashed_polyline(points, color, 2.2, 10.0, 7.0)
	else:
		_wave.draw_polyline(points, color, 2.8, true)


func _draw_dashed_polyline(points: PackedVector2Array, color: Color, width: float, dash: float, gap: float) -> void:
	if points.size() < 2:
		return
	var draw_on := true
	var budget := dash
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var seg := b - a
		var seg_len := seg.length()
		if seg_len <= 0.001:
			continue
		var dir := seg / seg_len
		var consumed := 0.0
		while consumed < seg_len:
			var take := minf(budget, seg_len - consumed)
			var p0 := a + dir * consumed
			var p1 := a + dir * (consumed + take)
			if draw_on:
				_wave.draw_line(p0, p1, color, width, true)
			consumed += take
			budget -= take
			if budget <= 0.0:
				draw_on = not draw_on
				budget = dash if draw_on else gap
