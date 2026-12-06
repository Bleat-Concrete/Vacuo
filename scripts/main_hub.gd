extends Control


const DialogueDataScript = preload("res://scripts/dialogue_data.gd")
const PANEL_WIDTH := 440.0
const MARGIN := 22.0
const CONSOLE_H := 200.0
const FUEL_CELLS := 12
const FUEL_FILLED := 8
const TX_DOTS := 13
const SIDE_RAIL := 64.0
const SECTION_GAP := 14.0
const PORTHOLE_TEX := "res://assets/porthole_concept.jpg"

const C_BG := Color(0.03, 0.04, 0.08)
const C_PANEL := Color(0.06, 0.08, 0.14)
const C_CYAN := Color(0.2, 0.9, 1.0)
const C_MAGENTA := Color(0.95, 0.25, 0.7)
const C_PURPLE := Color(0.55, 0.3, 0.95)
const C_ORANGE := Color(1.0, 0.55, 0.18)
const C_GREEN := Color(0.35, 1.0, 0.55)
const C_TEXT := Color(0.82, 0.9, 0.95)
const C_ERR := Color(1.0, 0.35, 0.35)

var _gs: Node
var _thread: Dictionary = {}
var _panel_open: bool = false
var _has_unread: bool = false
var _mission_open: bool = false
var _fuel: int = FUEL_FILLED

var _receiver: Control
var _panel: Control
var _log: VBoxContainer
var _choices: VBoxContainer
var _scroll: ScrollContainer
var _receiver_glow: ColorRect
var _badge: Label
var _mission_popup: Control
var _tune_error: Label
var _tuner_wave: Control
var _wave_t: float = 0.0
var _fuel_cells: Array[ColorRect] = []
var _intro_box: PanelContainer
var _intro_label: Label
var _intro_btn: Button
var _intro_index: int = 0
var _intro_lines: PackedStringArray = PackedStringArray()

var _tx: Control
var _tx_dots: Array[Panel] = []
var _tx_antenna: Control
var _tx_mic: Button
var _tx_blink_t: float = 0.0
var _tx_animating: bool = false
var _tx_anim_step: int = 0
var _tx_foot: Label
var _tx_antenna_green: bool = false
var _mission_shell: PanelContainer
var _mission_btn: Button
var _guide_pulse: float = 0.0


func _ready() -> void:
	_gs = get_node_or_null("/root/GameState")
	if _gs and _gs.has_method("mark_returned_from_flight"):
		_gs.mark_returned_from_flight()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_chrome()
	_reload_thread_from_state()
	_rebuild_log()
	_rebuild_choices()
	_set_panel_open(false, false)
	_fuel = _gs.fuel_filled_for_stop() if _gs and _gs.has_method("fuel_filled_for_stop") else FUEL_FILLED
	_refresh_fuel()
	_refresh_receiver()
	_refresh_transmitter()
	_refresh_tune_error()
	set_process(true)
	if _gs and not bool(_gs.get("intro_seen")):
		_show_intro()


func _process(delta: float) -> void:
	_wave_t += delta
	if _tuner_wave:
		_tuner_wave.queue_redraw()
	_update_tx_blink(delta)
	if _tx_animating:
		_update_tx_anim(delta)
	_update_mission_guide(delta)


func _build_chrome() -> void:
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_build_porthole_deck()
	_build_fuel_rail()
	_build_transmitter()
	_build_console()
	_build_dialogue_panel()
	_build_mission_popup()
	_build_intro_box()
	_build_tune_error()


func _porthole_band_top() -> float:
	return MARGIN


func _porthole_band_bottom() -> float:
	return CONSOLE_H + MARGIN + SECTION_GAP


func _build_porthole_deck() -> void:
	var frame := PanelContainer.new()
	frame.name = "PortholeFrame"
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = MARGIN + SIDE_RAIL + SECTION_GAP
	frame.offset_top = _porthole_band_top()
	frame.offset_right = -(MARGIN + SIDE_RAIL + SECTION_GAP)
	frame.offset_bottom = -_porthole_band_bottom()
	add_child(frame)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.06)
	sb.border_color = C_CYAN
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	frame.add_theme_stylebox_override("panel", sb)

	var tr := TextureRect.new()
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var base_tex := _load_porthole_texture()
	if base_tex:
		tr.texture = base_tex
	frame.add_child(tr)


func _load_porthole_texture() -> Texture2D:
	if ResourceLoader.exists(PORTHOLE_TEX):
		return load(PORTHOLE_TEX) as Texture2D
	return null


func _build_fuel_rail() -> void:
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	host.offset_left = MARGIN
	host.offset_right = MARGIN + SIDE_RAIL
	host.offset_top = _porthole_band_top()
	host.offset_bottom = -_porthole_band_bottom()
	add_child(host)

	var rail := VBoxContainer.new()
	rail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := (SIDE_RAIL - 32.0) * 0.5
	rail.offset_left = inset
	rail.offset_right = -inset
	rail.add_theme_constant_override("separation", 4)
	host.add_child(rail)

	_fuel_cells.clear()
	for i in range(FUEL_CELLS):
		var cell := ColorRect.new()
		cell.custom_minimum_size = Vector2(28, 12)
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rail.add_child(cell)
		_fuel_cells.append(cell)
	_refresh_fuel()

	var foot := Label.new()
	foot.text = "Fuel"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", C_GREEN)
	rail.add_child(foot)


func _refresh_fuel() -> void:
	for i in range(_fuel_cells.size()):
		var from_bottom := _fuel_cells.size() - 1 - i
		_fuel_cells[i].color = C_GREEN if from_bottom < _fuel else Color(0.12, 0.18, 0.14)


func _build_transmitter() -> void:
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	host.offset_left = -(MARGIN + SIDE_RAIL)
	host.offset_right = -MARGIN
	host.offset_top = _porthole_band_top()
	host.offset_bottom = -_porthole_band_bottom()
	add_child(host)

	_tx = Control.new()
	_tx.name = "SignalTransmitter"
	_tx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := (SIDE_RAIL - 44.0) * 0.5
	_tx.offset_left = inset
	_tx.offset_right = -inset
	_tx.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(_tx)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 5)
	_tx.add_child(col)

	_tx_antenna = Control.new()
	_tx_antenna.custom_minimum_size = Vector2(44, 52)
	_tx_antenna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tx_antenna.draw.connect(_draw_tx_antenna)
	col.add_child(_tx_antenna)

	var dots_box := VBoxContainer.new()
	dots_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_box.add_theme_constant_override("separation", 4)
	col.add_child(dots_box)

	_tx_dots.clear()
	for i in range(TX_DOTS):
		if i > 0:
			var spacer := Control.new()
			spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			spacer.custom_minimum_size = Vector2(1, 4)
			dots_box.add_child(spacer)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = Color(0.12, 0.16, 0.18)
		dsb.set_corner_radius_all(7)
		dot.add_theme_stylebox_override("panel", dsb)
		dots_box.add_child(dot)
		_tx_dots.append(dot)

	_tx_mic = Button.new()
	_tx_mic.custom_minimum_size = Vector2(44, 44)
	_tx_mic.focus_mode = Control.FOCUS_NONE
	_tx_mic.pressed.connect(_try_transmit)
	var mic_sb := StyleBoxFlat.new()
	mic_sb.bg_color = Color(0.18, 0.22, 0.28)
	mic_sb.border_color = C_CYAN
	mic_sb.set_border_width_all(2)
	mic_sb.set_corner_radius_all(22)
	_tx_mic.add_theme_stylebox_override("normal", mic_sb)
	var mic_sb_h := mic_sb.duplicate() as StyleBoxFlat
	mic_sb_h.bg_color = Color(0.22, 0.3, 0.36)
	_tx_mic.add_theme_stylebox_override("hover", mic_sb_h)
	_tx_mic.add_theme_stylebox_override("pressed", mic_sb_h)
	col.add_child(_tx_mic)
	var mic_art := Control.new()
	mic_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mic_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mic_art.draw.connect(_draw_mic.bind(mic_art))
	_tx_mic.add_child(mic_art)

	_tx_foot = Label.new()
	_tx_foot.text = "Transmit"
	_tx_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tx_foot.add_theme_font_size_override("font_size", 12)
	_tx_foot.add_theme_color_override("font_color", C_CYAN)
	col.add_child(_tx_foot)


func _set_dot_color(dot: Panel, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(8)
	dot.add_theme_stylebox_override("panel", sb)


func _draw_tx_antenna() -> void:
	var s := _tx_antenna.size
	var cx := s.x * 0.5
	var armed := false
	if _gs and not _tx_antenna_green:
		armed = bool(_gs.get("transmit_armed")) or bool(_gs.get("optional_transmit"))
	var success := _tx_antenna_green or (_gs != null and bool(_gs.get("transmit_lights_on")))
	var col: Color
	if success:
		col = C_GREEN
	elif armed:
		var blink := 0.45 + 0.55 * absf(sin(_tx_blink_t * 5.0))
		col = Color(C_ORANGE.r, C_ORANGE.g, C_ORANGE.b, blink)
	else:
		col = Color(0.28, 0.32, 0.36)

	var top := Vector2(cx, s.y * 0.38)
	var bl := Vector2(cx - 14, s.y * 0.88)
	var br := Vector2(cx + 14, s.y * 0.88)
	_tx_antenna.draw_line(top, bl, col, 3.2, true)
	_tx_antenna.draw_line(top, br, col, 3.2, true)
	_tx_antenna.draw_line(Vector2(cx - 7, s.y * 0.64), Vector2(cx + 7, s.y * 0.64), col, 2.6, true)
	_tx_antenna.draw_line(top, Vector2(cx, s.y * 0.1), col, 2.4, true)
	_tx_antenna.draw_line(Vector2(cx, s.y * 0.16), Vector2(cx - 9, s.y * 0.28), col, 2.0, true)
	_tx_antenna.draw_line(Vector2(cx, s.y * 0.16), Vector2(cx + 9, s.y * 0.28), col, 2.0, true)
	_tx_antenna.draw_circle(Vector2(cx, s.y * 0.1), 2.4, col)


func _draw_mic(canvas: Control) -> void:
	var s := canvas.size
	var c := s * 0.5
	var col := C_CYAN
	canvas.draw_circle(c + Vector2(0, -4), 7.0, col)
	canvas.draw_rect(Rect2(c.x - 7, c.y - 4, 14, 10), col)
	canvas.draw_arc(c + Vector2(0, 2), 11.0, PI * 0.1, PI * 0.9, 16, col, 2.0, true)
	canvas.draw_line(c + Vector2(0, 12), c + Vector2(0, 16), col, 2.0, true)
	canvas.draw_line(c + Vector2(-6, 16), c + Vector2(6, 16), col, 2.0, true)


func _update_tx_blink(delta: float) -> void:
	var armed := false
	if _gs and not _tx_antenna_green:
		armed = bool(_gs.get("transmit_armed")) or bool(_gs.get("optional_transmit"))
	if armed:
		_tx_blink_t += delta
	else:
		_tx_blink_t = 0.0
	if _tx_antenna:
		_tx_antenna.queue_redraw()


func _refresh_transmitter() -> void:
	var lit := false
	var armed := false
	if _gs:
		lit = bool(_gs.get("transmit_lights_on"))
		armed = bool(_gs.get("transmit_armed")) or bool(_gs.get("optional_transmit"))
	_tx_antenna_green = lit
	for i in range(_tx_dots.size()):
		if lit:
			_set_dot_color(_tx_dots[i], C_CYAN)
		else:
			_set_dot_color(_tx_dots[i], Color(0.12, 0.16, 0.18))
	if _tx_foot:
		_tx_foot.text = "Transmit"
		if armed:
			_tx_foot.add_theme_color_override("font_color", C_ORANGE)
		elif lit:
			_tx_foot.add_theme_color_override("font_color", C_GREEN)
		else:
			_tx_foot.add_theme_color_override("font_color", Color(0.5, 0.65, 0.7))
	if _tx_mic:
		var mic_sb := StyleBoxFlat.new()
		mic_sb.set_corner_radius_all(22)
		mic_sb.set_border_width_all(2)
		mic_sb.bg_color = Color(0.2, 0.28, 0.34)
		mic_sb.border_color = C_CYAN
		_tx_mic.add_theme_stylebox_override("normal", mic_sb)
		var mic_h := mic_sb.duplicate() as StyleBoxFlat
		mic_h.bg_color = Color(0.26, 0.36, 0.42)
		_tx_mic.add_theme_stylebox_override("hover", mic_h)
		_tx_mic.add_theme_stylebox_override("pressed", mic_h)
		_tx_mic.disabled = false
	if _tx_antenna:
		_tx_antenna.queue_redraw()


func _try_transmit() -> void:
	if _gs == null:
		return
	if _gs.has_method("can_use_transmitter"):
		if not bool(_gs.can_use_transmitter()):
			return
	elif not bool(_gs.get("transmit_armed")):
		return
	if _tx_animating:
		return
	_tx_animating = true
	_tx_anim_step = 0
	_tx_antenna_green = false
	for d in _tx_dots:
		_set_dot_color(d, Color(0.12, 0.16, 0.18))
	if _tx_antenna:
		_tx_antenna.queue_redraw()


func _update_tx_anim(_delta: float) -> void:
	_tx_anim_step += 1
	var lit_count := mini(_tx_anim_step / 4, TX_DOTS)
	for i in range(TX_DOTS):
		var from_bottom := TX_DOTS - 1 - i
		_set_dot_color(_tx_dots[i], C_CYAN if from_bottom < lit_count else Color(0.12, 0.16, 0.18))
	if lit_count >= TX_DOTS:
		_tx_animating = false
		_tx_antenna_green = true
		if _gs and _gs.has_method("complete_transmit"):
			_gs.complete_transmit()
		_refresh_transmitter()
		_append_bridge_note("Signal sent through the transmitter. No immediate result — listen again after some time back at the station.")


func _build_console() -> void:
	var console := PanelContainer.new()
	console.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	console.offset_left = MARGIN
	console.offset_right = -MARGIN
	console.offset_top = -(CONSOLE_H + MARGIN)
	console.offset_bottom = -MARGIN
	add_child(console)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.12)
	sb.border_color = Color(0.15, 0.55, 0.7)
	sb.border_width_top = 3
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	console.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console.add_child(row)
	row.add_child(_make_radar_module())
	row.add_child(_make_stick_module())
	row.add_child(_make_mission_module())
	row.add_child(_make_tuner_module())
	row.add_child(_make_comm_module())


func _module_shell(title: String, accent: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(100, 150)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.1)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var lab := Label.new()
	lab.text = title
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 13)
	lab.add_theme_color_override("font_color", accent)
	col.add_child(lab)
	panel.set_meta("body", col)
	return panel


func _make_radar_module() -> Control:
	var shell := _module_shell("Radar", C_CYAN)
	var body: VBoxContainer = shell.get_meta("body")
	var radar := Control.new()
	radar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	radar.custom_minimum_size = Vector2(0, 88)
	radar.draw.connect(_draw_radar.bind(radar))
	body.add_child(radar)
	return shell


func _draw_radar(canvas: Control) -> void:
	var s := canvas.size
	var c := s * 0.5
	var r := minf(s.x, s.y) * 0.42
	canvas.draw_circle(c, r, Color(0.05, 0.12, 0.14))
	canvas.draw_arc(c, r, 0, TAU, 48, C_CYAN, 1.5, true)
	canvas.draw_arc(c, r * 0.66, 0, TAU, 40, Color(0.2, 0.6, 0.7, 0.6), 1.0, true)
	canvas.draw_circle(c + Vector2(r * 0.42, -r * 0.28), 4.0, C_ORANGE)
	canvas.draw_circle(c, 3.0, C_CYAN)


func _make_stick_module() -> Control:
	var shell := _module_shell("Control stick", C_MAGENTA)
	var body: VBoxContainer = shell.get_meta("body")
	var btn := Button.new()
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 88)
	btn.pressed.connect(_enter_spaceflight)
	body.add_child(btn)
	var art := Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_stick.bind(art))
	btn.add_child(art)
	var tip := Label.new()
	tip.text = "Enter spaceflight"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", C_MAGENTA.lightened(0.2))
	body.add_child(tip)
	return shell


func _draw_stick(canvas: Control) -> void:
	var s := canvas.size
	var base := Vector2(s.x * 0.5, s.y * 0.78)
	var top := Vector2(s.x * 0.5, s.y * 0.22)
	canvas.draw_circle(base, minf(s.x, s.y) * 0.18, Color(0.18, 0.18, 0.22))
	canvas.draw_line(base, top, Color(0.55, 0.2, 0.7), 8.0, true)
	canvas.draw_circle(top, 14.0, C_PURPLE)
	canvas.draw_circle(top, 7.0, C_MAGENTA)


func _make_mission_module() -> Control:
	var shell := _module_shell("Mission screen", Color(0.95, 0.9, 0.35))
	_mission_shell = shell
	var body: VBoxContainer = shell.get_meta("body")
	_mission_btn = Button.new()
	_mission_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mission_btn.custom_minimum_size = Vector2(0, 88)
	_mission_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_mission_btn.add_theme_font_size_override("font_size", 18)
	_mission_btn.pressed.connect(_toggle_mission_popup)
	body.add_child(_mission_btn)
	_refresh_mission_text()
	return shell


func _refresh_mission_text() -> void:
	if _mission_btn == null or _gs == null:
		return
	var s: int = int(_gs.get("stop"))
	match s:
		1:
			_mission_btn.text = "Stop 1 — Relay\n· Civ A distress\n· Place receiver\n· Fire laser"
		2:
			_mission_btn.text = "Stop 2 — Border\n· Watcher chatter\n· Reply / receiver\n· Fire laser"
		3:
			_mission_btn.text = "Stop 3 — Return to A\n· Civ A follow-up\n· Then depart again"
		_:
			_mission_btn.text = "Stop 4 — Timeline\n· Watcher playback\n· Prototype close"


func _update_mission_guide(delta: float) -> void:
	if _mission_shell == null or _gs == null:
		return
	if bool(_gs.get("guide_mission")):
		_guide_pulse += delta * 4.0
		var a := 0.55 + 0.45 * absf(sin(_guide_pulse))
		_mission_shell.modulate = Color(1.0, 0.95, 0.4, 1.0) * Color(1, 1, 1, 0.75 + 0.25 * a)
	else:
		_mission_shell.modulate = Color(1, 1, 1, 1)


func _make_tuner_module() -> Control:
	var shell := _module_shell("Tuner", C_CYAN)
	var body: VBoxContainer = shell.get_meta("body")
	var btn := Button.new()
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 88)
	btn.pressed.connect(_enter_tuner)
	body.add_child(btn)
	_tuner_wave = Control.new()
	_tuner_wave.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tuner_wave.offset_left = 8
	_tuner_wave.offset_top = 8
	_tuner_wave.offset_right = -8
	_tuner_wave.offset_bottom = -8
	_tuner_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tuner_wave.draw.connect(_draw_mini_wave)
	btn.add_child(_tuner_wave)
	var tip := Label.new()
	tip.text = "Match the band"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", C_CYAN)
	body.add_child(tip)
	return shell


func _draw_mini_wave() -> void:
	var s := _tuner_wave.size
	_tuner_wave.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.08, 0.1))
	_tuner_wave.draw_rect(Rect2(Vector2.ZERO, s), C_CYAN, false, 1.5)
	var pts := PackedVector2Array()
	var mid := s.y * 0.5
	var amp := s.y * 0.28
	for i in range(0, int(s.x) + 1, 3):
		var x := float(i)
		pts.append(Vector2(x, mid - amp * sin(x * 0.085 - _wave_t * 2.2)))
	if pts.size() >= 2:
		_tuner_wave.draw_polyline(pts, C_GREEN, 2.0, true)


func _make_comm_module() -> Control:
	var shell := _module_shell("Communicator", C_ORANGE)
	var body: VBoxContainer = shell.get_meta("body")
	_receiver = Control.new()
	_receiver.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_receiver.custom_minimum_size = Vector2(0, 72)
	_receiver.mouse_filter = Control.MOUSE_FILTER_STOP
	_receiver.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_receiver.gui_input.connect(_on_receiver_gui_input)
	body.add_child(_receiver)

	_receiver_glow = ColorRect.new()
	_receiver_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_receiver_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_receiver.add_child(_receiver_glow)

	var gem := Control.new()
	gem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem.draw.connect(_draw_receiver.bind(gem))
	_receiver.add_child(gem)
	_receiver.set_meta("gem", gem)

	_badge = Label.new()
	_badge.text = "NEW"
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_badge.offset_top = -24
	_badge.offset_bottom = -2
	_badge.offset_left = -28
	_badge.offset_right = 28
	_badge.add_theme_font_size_override("font_size", 12)
	_badge.add_theme_color_override("font_color", Color(0.05, 0.05, 0.08))
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_receiver.add_child(_badge)
	return shell


func _draw_receiver(gem: Control) -> void:
	var s := gem.size
	var c := s * 0.5 + Vector2(0, -8)
	var r := minf(s.x, s.y) * 0.26
	var pts := PackedVector2Array([
		c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0),
	])
	var locked := _gs != null and bool(_gs.get("frequency_locked"))
	var fill: Color
	if not locked:
		fill = C_ERR if _has_unread else Color(0.55, 0.18, 0.18)
	else:
		fill = C_ORANGE if _has_unread else Color(0.25, 0.3, 0.35)
	gem.draw_colored_polygon(pts, fill)
	for i in range(pts.size()):
		gem.draw_line(pts[i], pts[(i + 1) % pts.size()], Color.WHITE, 1.5, true)


func _refresh_receiver() -> void:
	if _receiver_glow:
		_receiver_glow.color = Color(1.0, 0.35, 0.1, 0.25) if _has_unread else Color(0, 0, 0, 0)
	if _badge:
		_badge.visible = _has_unread
	var gem := _receiver.get_meta("gem") as Control if _receiver else null
	if gem:
		gem.queue_redraw()


func _on_receiver_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _gs and not bool(_gs.get("frequency_locked")):
				_has_unread = false
				_refresh_receiver()
				_set_panel_open(true)
				_refresh_tune_error()
				accept_event()
				return
			_has_unread = false
			_refresh_receiver()
			_set_panel_open(not _panel_open)
			_refresh_tune_error()
			accept_event()


func _enter_spaceflight() -> void:
	if _gs == null:
		return
	if _gs.has_method("can_start_flight") and not bool(_gs.can_start_flight()):
		if bool(_gs.get("transmit_armed")):
			_append_bridge_note("A signal still needs to go out from the transmitter on the right.")
		else:
			_append_bridge_note("Cannot depart yet. Finish the communicator or mission screen first.")
		return
	if _gs.has_method("go_flight"):
		_gs.go_flight()


func _enter_tuner() -> void:
	get_tree().change_scene_to_file("res://scenes/levels/tuner_lab.tscn")


func _toggle_mission_popup() -> void:
	_mission_open = not _mission_open
	if _mission_popup:
		_mission_popup.visible = _mission_open


func _build_mission_popup() -> void:
	_mission_popup = PanelContainer.new()
	_mission_popup.visible = false
	_mission_popup.set_anchors_preset(Control.PRESET_CENTER)
	_mission_popup.offset_left = -220
	_mission_popup.offset_top = -150
	_mission_popup.offset_right = 220
	_mission_popup.offset_bottom = 150
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.12, 0.98)
	sb.border_color = Color(0.95, 0.9, 0.35)
	sb.set_border_width_all(2)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_mission_popup.add_theme_stylebox_override("panel", sb)
	add_child(_mission_popup)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_mission_popup.add_child(col)
	var title := Label.new()
	title.text = "Bridge ops"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.95, 0.9, 0.45))
	col.add_child(title)

	var info := Label.new()
	info.text = "Placing a receiver or firing the laser costs no fuel. If you laser a contact, they may not answer next time."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 16)
	info.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8))
	col.add_child(info)

	var b1 := Button.new()
	b1.text = "Place signal receiver"
	b1.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b1.add_theme_font_size_override("font_size", 18)
	b1.pressed.connect(_mission_deploy_receiver)
	col.add_child(b1)

	var b2 := Button.new()
	b2.text = "Fire laser"
	b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b2.add_theme_font_size_override("font_size", 18)
	b2.pressed.connect(_mission_fire_laser)
	col.add_child(b2)

	var b3 := Button.new()
	b3.text = "Close"
	b3.add_theme_font_size_override("font_size", 16)
	b3.pressed.connect(_toggle_mission_popup)
	col.add_child(b3)


func _mission_deploy_receiver() -> void:
	if _gs and _gs.has_method("try_place_receiver"):
		var which := str(_gs.try_place_receiver())
		if which == "a":
			_append_bridge_note("Receiver placed at the relay. Stock is limited; return later to hear the recording.")
		elif which == "w":
			_append_bridge_note("Receiver placed by the border channel. The Watcher's monologue will be recorded.")
		else:
			_append_bridge_note("Cannot place: none left, not needed here, or already placed.")
	_refresh_transmitter()
	_mission_open = false
	_mission_popup.visible = false


func _mission_fire_laser() -> void:
	if _gs and _gs.has_method("fire_laser"):
		var which := str(_gs.fire_laser())
		if which == "a":
			_append_bridge_note("Laser fired toward Civilization A. They may not answer next contact.")
		elif which == "w":
			_append_bridge_note("Laser fired at the border channel. Next time the Watcher side will be silent.")
		else:
			_append_bridge_note("Laser fired. No matching target at this stop.")
	_refresh_transmitter()
	_mission_open = false
	_mission_popup.visible = false


func _append_bridge_note(text: String) -> void:
	var entries: Array = _thread.get("entries", [])
	entries.append({"speaker": "Bridge", "color": Color(0.95, 0.85, 0.4), "text": text})
	_thread["entries"] = entries
	_has_unread = true
	_refresh_receiver()
	_rebuild_log()


func _build_intro_box() -> void:
	_intro_box = PanelContainer.new()
	_intro_box.visible = false
	_intro_box.set_anchors_preset(Control.PRESET_CENTER)
	_intro_box.offset_left = -280
	_intro_box.offset_top = -110
	_intro_box.offset_right = 280
	_intro_box.offset_bottom = 110
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.1, 0.96)
	sb.border_color = C_CYAN
	sb.set_border_width_all(2)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	_intro_box.add_theme_stylebox_override("panel", sb)
	add_child(_intro_box)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_intro_box.add_child(col)

	var tag := Label.new()
	tag.text = "Aside"
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", C_CYAN)
	col.add_child(tag)

	_intro_label = Label.new()
	_intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_label.add_theme_font_size_override("font_size", 16)
	_intro_label.add_theme_color_override("font_color", C_TEXT)
	_intro_label.custom_minimum_size = Vector2(500, 60)
	col.add_child(_intro_label)

	_intro_btn = Button.new()
	_intro_btn.text = "Continue"
	_intro_btn.pressed.connect(_advance_intro)
	col.add_child(_intro_btn)


func _show_intro() -> void:
	_intro_lines = DialogueDataScript.intro_lines()
	_intro_index = 0
	_intro_box.visible = true
	_intro_label.text = _intro_lines[0]
	_intro_btn.text = "Continue"


func _advance_intro() -> void:
	_intro_index += 1
	if _intro_index >= _intro_lines.size():
		_intro_box.visible = false
		if _gs:
			_gs.set("intro_seen", true)
			if str(_gs.get("story_phase")) == "boot":
				_gs.set("story_phase", "need_tune")
		_reload_thread_from_state()
		_rebuild_log()
		_rebuild_choices()
		_has_unread = false
		_refresh_receiver()
		_refresh_tune_error()
		return
	_intro_label.text = _intro_lines[_intro_index]
	if _intro_index == _intro_lines.size() - 1:
		_intro_btn.text = "Enter bridge"


func _build_tune_error() -> void:
	_tune_error = Label.new()
	_tune_error.name = "TuneError"
	_tune_error.visible = false
	_tune_error.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tune_error.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tune_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tune_error.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tune_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tune_error.add_theme_font_size_override("font_size", 28)
	_tune_error.add_theme_color_override("font_color", C_ERR)
	_tune_error.text = "Error\nTune the band on the tuner first"
	if _panel:
		_panel.add_child(_tune_error)
	else:
		add_child(_tune_error)


func _refresh_tune_error() -> void:
	if _tune_error == null or _gs == null:
		return
	var need := bool(_gs.get("intro_seen")) and not bool(_gs.get("frequency_locked"))
	var show := need and _panel_open and not (_intro_box != null and _intro_box.visible)
	_tune_error.visible = show
	if _scroll:
		_scroll.visible = not show
	if _choices:
		_choices.visible = not show
	if _panel:
		var choice_title := _panel.find_child("ChoiceTitle", true, false) as CanvasItem
		if choice_title:
			choice_title.visible = not show


func _build_dialogue_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -PANEL_WIDTH
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.12, 0.98)
	sb.border_color = C_CYAN
	sb.border_width_left = 3
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	_panel.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "Signal log"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", C_CYAN)
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(func() -> void: _set_panel_open(false))
	head.add_child(close_btn)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)
	_log = VBoxContainer.new()
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_constant_override("separation", 14)
	_scroll.add_child(_log)

	var choice_title := Label.new()
	choice_title.name = "ChoiceTitle"
	choice_title.text = "Reply"
	choice_title.add_theme_font_size_override("font_size", 13)
	choice_title.add_theme_color_override("font_color", C_GREEN)
	root.add_child(choice_title)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	root.add_child(_choices)


func _set_panel_open(open: bool, animate: bool = true) -> void:
	_panel_open = open
	if _panel == null:
		return
	var target_left := -PANEL_WIDTH if open else 0.0
	var target_right := 0.0 if open else PANEL_WIDTH
	_panel.visible = true
	if animate:
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel, "offset_left", target_left, 0.28)
		tw.parallel().tween_property(_panel, "offset_right", target_right, 0.28)
	else:
		_panel.offset_left = target_left
		_panel.offset_right = target_right
	if open:
		_scroll_to_end()
	_refresh_tune_error()


func _reload_thread_from_state() -> void:
	if _gs == null:
		_thread = {"entries": [], "choices": []}
		_has_unread = false
		_refresh_tune_error()
		return
	_refresh_mission_text()
	_refresh_tune_error()
	if not bool(_gs.get("frequency_locked")):
		_thread = {"entries": [], "choices": []}
		_has_unread = false
		return

	var s: int = int(_gs.get("stop"))
	match s:
		1:
			if bool(_gs.get("a_dialogue_done")):
				_thread = {
					"entries": [
						{"kind": "aside", "text": "Civilization A's exchange is logged. Results will take a while."},
						{"kind": "aside", "text": "Place a receiver or fire the laser on the mission screen, then depart with the control stick."},
					],
					"choices": [],
				}
				_has_unread = bool(_gs.get("guide_mission")) or bool(_gs.get("transmit_armed"))
			else:
				_thread = DialogueDataScript.a_opening()
				_has_unread = true
		2:
			if bool(_gs.get("w_offer_done")):
				_thread = {
					"entries": [
						{"kind": "aside", "text": DialogueDataScript.watcher_offer_aside()},
					],
					"choices": [],
				}
				_has_unread = bool(_gs.get("guide_mission")) or bool(_gs.get("optional_transmit"))
			else:
				_thread = DialogueDataScript.watcher_line(int(_gs.get("w_chat_index")))
				_has_unread = true
		3:
			_thread = DialogueDataScript.a_return(
				str(_gs.get("a_reply_id")),
				bool(_gs.get("a_transmitted")),
				bool(_gs.get("a_lasered")),
				bool(_gs.get("a_receiver"))
			)
			_gs.set("can_depart", true)
			_has_unread = true
		_:
			_thread = DialogueDataScript.watcher_return(
				bool(_gs.get("w_lasered")),
				bool(_gs.get("w_receiver")),
				bool(_gs.get("w_transmitted"))
			)
			_has_unread = true


func _rebuild_log() -> void:
	if _log == null:
		return
	for child in _log.get_children():
		child.queue_free()
	for entry in _thread.get("entries", []):
		_log.add_child(_make_entry_block(entry))
	call_deferred("_scroll_to_end")


func _make_entry_block(entry: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if str(entry.get("kind", "")) == "aside" or entry.has("aside_only"):
		var aside := Label.new()
		aside.text = str(entry.get("text", ""))
		aside.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aside.custom_minimum_size = Vector2(PANEL_WIDTH - 56, 0)
		aside.add_theme_font_size_override("font_size", 14)
		aside.add_theme_color_override("font_color", Color(0.55, 0.62, 0.7))
		box.add_child(aside)
		return box
	var speaker_row := HBoxContainer.new()
	speaker_row.add_theme_constant_override("separation", 8)
	box.add_child(speaker_row)
	var speaker := Label.new()
	speaker.text = str(entry.get("speaker", "Signal"))
	speaker.add_theme_font_size_override("font_size", 13)
	speaker.add_theme_color_override("font_color", entry.get("color", C_CYAN))
	speaker_row.add_child(speaker)
	if str(entry.get("year", "")) != "":
		var year := Label.new()
		year.text = "（%s）" % str(entry.get("year", ""))
		year.add_theme_font_size_override("font_size", 13)
		year.add_theme_color_override("font_color", C_GREEN)
		speaker_row.add_child(year)
	var body := Label.new()
	body.text = str(entry.get("text", ""))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size = Vector2(PANEL_WIDTH - 56, 0)
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", C_TEXT)
	box.add_child(body)
	return box


func _rebuild_choices() -> void:
	if _choices == null:
		return
	for child in _choices.get_children():
		child.queue_free()
	var choices: Array = _thread.get("choices", [])
	if choices.is_empty():
		var done := Label.new()
		var locked := _gs != null and bool(_gs.get("frequency_locked"))
		if not locked:
			done.text = "— Go to the tuner first —"
		elif _gs and bool(_gs.get("transmit_armed")):
			done.text = "— Send from the transmitter (right of porthole) —"
		elif _gs and bool(_gs.get("guide_mission")):
			done.text = "— Mission screen: place receiver or fire laser —"
		elif _gs and bool(_gs.get("can_depart")):
			done.text = "— Use the control stick for the next stop —"
		else:
			done.text = "— No options —"
		done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		done.custom_minimum_size = Vector2(PANEL_WIDTH - 56, 0)
		done.add_theme_color_override("font_color", Color(0.5, 0.55, 0.6))
		_choices.add_child(done)
		return
	var idx := 1
	for choice in choices:
		var btn := Button.new()
		btn.text = "%d.  %s" % [idx, str(choice.get("text", ""))]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, 0)
		btn.pressed.connect(_on_choice_pressed.bind(str(choice.get("id", ""))))
		_choices.add_child(btn)
		idx += 1


func _on_choice_pressed(choice_id: String) -> void:
	if _gs == null:
		return
	var s: int = int(_gs.get("stop"))
	var entries: Array = _thread.get("entries", [])

	if s == 1:
		var pack: Dictionary = DialogueDataScript.a_reply(choice_id)
		entries.append({"speaker": "You", "color": C_GREEN, "text": str(pack.get("player", ""))})
		entries.append({"speaker": "Unknown signal", "color": C_CYAN, "text": str(pack.get("alien", ""))})
		if str(pack.get("aside", "")) != "":
			entries.append({"kind": "aside", "text": str(pack.get("aside", ""))})
		_thread["entries"] = entries
		_thread["choices"] = pack.get("choices", [])
		if bool(pack.get("done", false)):
			_gs.finish_a_dialogue(str(pack.get("reply_id", "")), bool(pack.get("transmit", false)))
		_rebuild_log()
		_rebuild_choices()
		_refresh_transmitter()
		return

	if s == 2:
		if choice_id == "w_continue" or choice_id == "w_end_chat":
			var idx: int = int(_gs.get("w_chat_index"))
			var cur: Dictionary = DialogueDataScript.watcher_line(idx)
			if bool(cur.get("last", false)) or choice_id == "w_end_chat":
				_gs.finish_w_offer()
				entries.append({"kind": "aside", "text": DialogueDataScript.watcher_offer_aside()})
				_thread["entries"] = entries
				_thread["choices"] = []
				_has_unread = true
			else:
				_gs.set("w_chat_index", idx + 1)
				var nxt: Dictionary = DialogueDataScript.watcher_line(idx + 1)
				entries.append_array(nxt.get("entries", []))
				_thread["entries"] = entries
				_thread["choices"] = nxt.get("choices", [])
			_rebuild_log()
			_rebuild_choices()
			_refresh_transmitter()
			return

	_rebuild_log()
	_rebuild_choices()
	_refresh_transmitter()


func _scroll_to_end() -> void:
	if _scroll == null:
		return
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
