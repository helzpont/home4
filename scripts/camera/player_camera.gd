extends Camera2D
class_name PlayerCamera
## Camera that follows the player smoothly with optional lookahead

@export var target_path: NodePath = ""
@export var smoothing_speed: float = 5.0
@export var lookahead_distance: float = 50.0
@export var lookahead_speed: float = 3.0

var _target: Node2D
var _lookahead_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	if target_path:
		_target = get_node_or_null(target_path)
	
	if not _target:
		# Try to find player in scene
		await get_tree().process_frame
		_target = get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	if not _target:
		return
	
	# Calculate lookahead based on target velocity
	var target_velocity := Vector2.ZERO
	if _target is CharacterBody2D:
		target_velocity = _target.velocity
	
	# Update lookahead offset
	var target_lookahead := Vector2.ZERO
	if target_velocity.length() > 10:
		target_lookahead = target_velocity.normalized() * lookahead_distance
	
	_lookahead_offset = _lookahead_offset.lerp(target_lookahead, lookahead_speed * delta)
	
	# Smoothly move camera to target position + lookahead
	var target_pos := _target.global_position + _lookahead_offset
	global_position = global_position.lerp(target_pos, smoothing_speed * delta)


## Snap camera immediately to target (useful for scene transitions)
func snap_to_target() -> void:
	if _target:
		global_position = _target.global_position
		_lookahead_offset = Vector2.ZERO
