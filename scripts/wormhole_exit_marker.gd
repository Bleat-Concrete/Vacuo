extends Node2D

## Exit pad — looks different from entrances so players don't try to "enter" it.

@export var pair_color: Color = Color(0.35, 0.85, 1.0, 1.0)
@export var label_text: String = "EXIT"
@export var marker_radius: float = 28.0


func _ready() -> void:
	queue_redraw()
	var label := get_node_or_null("Label") as Label
	if label == null:
		label = Label.new()
		label.name = "Label"
		add_child(label)
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-50, -marker_radius - 18)
	label.size = Vector2(100, 18)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", pair_color)


func _draw() -> void:
	draw_arc(Vector2.ZERO, marker_radius, 0.0, TAU, 24, Color(pair_color.r, pair_color.g, pair_color.b, 0.8), 2.5, true)
	draw_circle(Vector2.ZERO, 6.0, pair_color)
