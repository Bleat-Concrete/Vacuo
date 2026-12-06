extends Camera2D

## Soft follow with deadzone. Disabled lock-to-center so world motion stays readable.

@export var target_path: NodePath
@export var deadzone_size: Vector2 = Vector2(160, 110)
@export var follow_lerp: float = 2.4
@export var lookahead: Vector2 = Vector2(140, 0)
@export var camera_fixed: bool = false

var _target: Node2D


func _ready() -> void:
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node2D
	if _target == null:
		_target = get_tree().get_first_node_in_group("player_ship") as Node2D
	make_current()
	# Start a bit behind so rightward drift is immediately obvious.
	if _target:
		global_position = _target.global_position + Vector2(-40, 0)


func _physics_process(delta: float) -> void:
	if camera_fixed:
		return
	if _target == null or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("player_ship") as Node2D
		if _target == null:
			return

	var desired := _target.global_position + lookahead
	var half := deadzone_size * 0.5
	var offset := desired - global_position

	var correction := Vector2.ZERO
	if offset.x > half.x:
		correction.x = offset.x - half.x
	elif offset.x < -half.x:
		correction.x = offset.x + half.x

	if offset.y > half.y:
		correction.y = offset.y - half.y
	elif offset.y < -half.y:
		correction.y = offset.y + half.y

	if correction != Vector2.ZERO:
		global_position = global_position.lerp(global_position + correction, clampf(follow_lerp * delta, 0.0, 1.0))
