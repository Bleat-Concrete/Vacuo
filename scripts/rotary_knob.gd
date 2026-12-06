extends Control

## Physical-looking rotary knob.
## Drag to turn (works outside the widget while held), or use the mouse wheel.

signal value_changed(value: float)

@export var min_value: float = 0.0
@export var max_value: float = 1.0
@export var step: float = 0.01
@export var value: float = 0.5:
	set(v):
		value = clampf(_quantize(v), min_value, max_value)
		queue_redraw()
@export var knob_label: String = "KNOB"
@export var accent: Color = Color(0.35, 0.9, 0.85)
## Pixels of drag that cover the full value range (lower = snappier).
@export var drag_pixels: float = 100.0

var _dragging: bool = false
var _precise: float = 0.5
const START_DEG := -225.0
const END_DEG := 45.0


func _ready() -> void:
	custom_minimum_size = Vector2(120, 140)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_precise = value


func set_value_silent(v: float) -> void:
	value = clampf(_quantize(v), min_value, max_value)
	_precise = value
	queue_redraw()


func _quantize(v: float) -> float:
	if step <= 0.0:
		return v
	return roundf(v / step) * step


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if mb.pressed:
				_precise = value
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_nudge(step * 3.0)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_nudge(-step * 3.0)
			accept_event()


func _input(event: InputEvent) -> void:
	## Keep receiving drag deltas even when the cursor leaves the knob rect.
	if not _dragging:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_dragging = false
			_precise = value
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var span := maxf(max_value - min_value, 0.0001)
		## Horizontal + slight vertical so circular “twist” gestures also turn the pot.
		var pixels := motion.relative.x - motion.relative.y * 0.35
		var delta := pixels / maxf(drag_pixels, 1.0) * span
		_nudge(delta)
		get_viewport().set_input_as_handled()


func _nudge(delta_v: float) -> void:
	_precise = clampf(_precise + delta_v, min_value, max_value)
	var next := _quantize(_precise)
	next = clampf(next, min_value, max_value)
	if not is_equal_approx(next, value):
		value = next
		value_changed.emit(value)
	else:
		queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.42)
	var radius := minf(size.x, size.y) * 0.32

	draw_circle(center + Vector2(2, 3), radius + 8.0, Color(0, 0, 0, 0.35))
	draw_circle(center, radius + 7.0, Color(0.18, 0.2, 0.22))
	draw_arc(center, radius + 7.0, 0.0, TAU, 48, Color(0.5, 0.52, 0.55), 2.0, true)
	draw_circle(center, radius, Color(0.27, 0.29, 0.31))
	draw_circle(center, radius * 0.82, Color(0.37, 0.39, 0.41))

	for i in range(11):
		var tt := float(i) / 10.0
		var ang := deg_to_rad(lerpf(START_DEG, END_DEG, tt))
		var dir := Vector2.from_angle(ang)
		var a := center + dir * (radius + 1.0)
		var b := center + dir * (radius + (6.0 if i % 5 == 0 else 3.5))
		draw_line(a, b, Color(0.72, 0.76, 0.8, 0.9), 1.5, true)

	var vt := 0.0 if max_value <= min_value else (value - min_value) / (max_value - min_value)
	var pang := deg_to_rad(lerpf(START_DEG, END_DEG, vt))
	var pdir := Vector2.from_angle(pang)
	draw_line(center - pdir * radius * 0.12, center + pdir * radius * 0.72, accent, 3.6, true)
	draw_circle(center, radius * 0.18, Color(0.14, 0.15, 0.17))
	draw_circle(center, radius * 0.08, accent)

	var font := get_theme_default_font()
	var fs := 13
	if font:
		var text_size := font.get_string_size(knob_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(
			font,
			Vector2(center.x - text_size.x * 0.5, size.y - 8.0),
			knob_label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			fs,
			Color(0.75, 0.85, 0.9)
		)
