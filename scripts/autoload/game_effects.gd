extends Node
## Global game effects manager for hitstop, screen shake, and combo tracking

signal combo_updated(count: int)
signal combo_ended(final_count: int)

## Hitstop
var _hitstop_timer: float = 0.0
var _original_time_scale: float = 1.0

## Screen shake
var _shake_intensity: float = 0.0
var _shake_duration: float = 0.0
var _shake_timer: float = 0.0
var _camera: Camera2D = null

## Combo tracking
var _combo_count: int = 0
var _combo_timer: float = 0.0
const COMBO_TIMEOUT: float = 1.5 # Time window to continue combo


func _process(delta: float) -> void:
	# Handle hitstop
	if _hitstop_timer > 0:
		_hitstop_timer -= delta / Engine.time_scale if Engine.time_scale > 0 else delta
		if _hitstop_timer <= 0:
			Engine.time_scale = _original_time_scale
	
	# Handle screen shake
	if _shake_timer > 0:
		_shake_timer -= delta
		if _camera:
			var shake_amount := _shake_intensity * (_shake_timer / _shake_duration)
			_camera.offset = Vector2(
				randf_range(-shake_amount, shake_amount),
				randf_range(-shake_amount, shake_amount)
			)
		if _shake_timer <= 0 and _camera:
			_camera.offset = Vector2.ZERO
	
	# Handle combo timeout
	if _combo_count > 0:
		_combo_timer -= delta
		if _combo_timer <= 0:
			var final_count := _combo_count
			_combo_count = 0
			combo_ended.emit(final_count)


## Apply hitstop (brief freeze on hit)
func apply_hitstop(duration: float = 0.05) -> void:
	_original_time_scale = Engine.time_scale if _hitstop_timer <= 0 else _original_time_scale
	Engine.time_scale = 0.0
	_hitstop_timer = duration


## Apply screen shake
func apply_screen_shake(intensity: float = 4.0, duration: float = 0.15) -> void:
	if not _camera:
		_camera = get_viewport().get_camera_2d()
	if not _camera:
		return
	
	_shake_intensity = intensity
	_shake_duration = duration
	_shake_timer = duration


## Register a hit for combo tracking
func register_hit() -> void:
	_combo_count += 1
	_combo_timer = COMBO_TIMEOUT
	combo_updated.emit(_combo_count)


## Get current combo count
func get_combo_count() -> int:
	return _combo_count


## Reset combo
func reset_combo() -> void:
	if _combo_count > 0:
		var final_count := _combo_count
		_combo_count = 0
		combo_ended.emit(final_count)


## Apply hit effects (combines hitstop and screen shake)
func apply_hit_effects(is_heavy: bool = false) -> void:
	if is_heavy:
		apply_hitstop(0.1)
		apply_screen_shake(8.0, 0.2)
	else:
		apply_hitstop(0.05)
		apply_screen_shake(4.0, 0.1)
	register_hit()
