extends Node
## Global motion input manager for fighting-game style stick inputs
##
## Tracks stick position history and detects motion patterns like:
## - Quarter circles (down, down-forward, forward)
## - Charge moves (hold back, then forward)
## - Double taps (forward, neutral, forward)
## - Simple directions (up for jump)
##
## Input Vocabulary:
## - R (RIGHT) - Direction is/was input
## - R_RELEASE (RIGHT_RELEASE) - Direction was held then released to neutral
## - R_CHARGE (RIGHT_CHARGE) - Direction was held for CHARGE_THRESHOLD time
##
## Pattern Matching Rules:
## - R_CHARGE can substitute for R in patterns (charged input counts as that direction)
## - Holding a direction produces one entry that upgrades to R_CHARGE after threshold
## - R_RELEASE is added when going from a direction to NEUTRAL

enum Direction {
	NEUTRAL,
	UP,
	DOWN,
	LEFT,
	RIGHT,
	UP_LEFT,
	UP_RIGHT,
	DOWN_LEFT,
	DOWN_RIGHT,
	# Charged versions (direction held for CHARGE_THRESHOLD)
	UP_CHARGE,
	DOWN_CHARGE,
	LEFT_CHARGE,
	RIGHT_CHARGE,
	UP_LEFT_CHARGE,
	UP_RIGHT_CHARGE,
	DOWN_LEFT_CHARGE,
	DOWN_RIGHT_CHARGE,
	# Release versions (direction followed by neutral)
	UP_RELEASE,
	DOWN_RELEASE,
	LEFT_RELEASE,
	RIGHT_RELEASE,
	UP_LEFT_RELEASE,
	UP_RIGHT_RELEASE,
	DOWN_LEFT_RELEASE,
	DOWN_RIGHT_RELEASE
}

signal motion_detected(motion_name: String)
signal direction_changed(direction: Direction)

## Input buffer configuration
const BUFFER_SIZE: int = 20
const INPUT_WINDOW: float = 0.8 # seconds to complete a motion
const DOUBLE_TAP_WINDOW: float = 0.25 # tighter window for double-tap moves like dash
const DEADZONE: float = 0.3
const CHARGE_THRESHOLD: float = 0.4 # seconds to hold for charge

## Direction thresholds for diagonal detection
const DIAGONAL_THRESHOLD: float = 0.5

## Input history
var input_buffer: Array[Dictionary] = []
var last_raw_direction: Direction = Direction.NEUTRAL # Raw direction (UP, DOWN, etc. not charged)
var charge_timer: float = 0.0 # Time current direction has been held
var direction_is_charged: bool = false # Whether current direction has reached charge threshold

## Move registry
var registered_moves: Array[Dictionary] = []

## Debug mode
var debug_mode: bool = false
var keyboard_mode: bool = false

## Current player state (from state machine)
var current_player_state: String = "standing"

func _ready() -> void:
	set_process(true)
	
func _process(delta: float) -> void:
	var current_raw_direction: Direction = _get_stick_direction()
	
	# Handle direction changes and charge timing
	if current_raw_direction != last_raw_direction:
		# Direction changed - handle the transition
		_handle_direction_change(current_raw_direction)
		last_raw_direction = current_raw_direction
	elif current_raw_direction != Direction.NEUTRAL:
		# Same non-neutral direction - accumulate charge time
		charge_timer += delta
		
		# Check if we just crossed the charge threshold
		if not direction_is_charged and charge_timer >= CHARGE_THRESHOLD:
			direction_is_charged = true
			# Upgrade the last buffer entry to charged version
			_upgrade_last_to_charged()
		
		# Keep the held direction fresh in buffer (prevent timeout while holding)
		_refresh_held_direction()
	
	# Clean old inputs from buffer
	_clean_buffer()

func _input(event: InputEvent) -> void:
	# Debug toggle
	if event is InputEventKey and event.pressed and event.keycode == KEY_QUOTELEFT: # ~ key
		debug_mode = !debug_mode
		get_tree().call_group("debug_ui", "set_visible", debug_mode)
	
	# Keyboard mode toggle
	if event is InputEventKey and event.pressed and event.keycode == KEY_K:
		keyboard_mode = !keyboard_mode
	
	# Hitbox visualization toggle
	if event is InputEventKey and event.pressed and event.keycode == KEY_H:
		_toggle_hitboxes()
	
	# Keyboard mode input simulation
	if keyboard_mode and event is InputEventKey:
		_handle_keyboard_input(event)

func _toggle_hitboxes() -> void:
	var new_state = !get_tree().debug_collisions_hint
	get_tree().debug_collisions_hint = new_state
	print("Debug collisions: ", new_state)
	
	# Force update existing nodes
	_update_collision_debug_recursive(get_tree().root)

func _update_collision_debug_recursive(node: Node) -> void:
	if node is CollisionShape2D or node is CollisionPolygon2D:
		node.queue_redraw()
	
	for child in node.get_children():
		_update_collision_debug_recursive(child)

func _get_stick_direction() -> Direction:
	if keyboard_mode:
		return _get_keyboard_direction()
	
	# Get stick axes (left stick by default)
	var input_vector: Vector2 = Vector2(
		Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	)
	
	# Apply circular deadzone
	if input_vector.length() < DEADZONE:
		input_vector = Vector2.ZERO
	
	# Convert to direction enum
	return _axes_to_direction(input_vector.x, input_vector.y)

func _get_keyboard_direction() -> Direction:
	var h_axis: float = 0.0
	var v_axis: float = 0.0
	
	if Input.is_key_pressed(KEY_D): # forward
		h_axis = 1.0
	elif Input.is_key_pressed(KEY_A): # back
		h_axis = -1.0
	
	if Input.is_key_pressed(KEY_SPACE): # up
		v_axis = -1.0
	elif Input.is_key_pressed(KEY_S): # down
		v_axis = 1.0
	
	return _axes_to_direction(h_axis, v_axis)

func _axes_to_direction(h: float, v: float) -> Direction:
	# Check for neutral
	if h == 0.0 and v == 0.0:
		return Direction.NEUTRAL
	
	# Determine if we have diagonal input (both axes strong enough)
	var h_strong: bool = abs(h) >= DIAGONAL_THRESHOLD
	var v_strong: bool = abs(v) >= DIAGONAL_THRESHOLD
	
	# Pure cardinals
	if v_strong and !h_strong:
		return Direction.UP if v < 0 else Direction.DOWN
	elif h_strong and !v_strong:
		return Direction.RIGHT if h > 0 else Direction.LEFT
	
	# Diagonals
	if h_strong and v_strong:
		if h > 0:
			return Direction.UP_RIGHT if v < 0 else Direction.DOWN_RIGHT
		else:
			return Direction.UP_LEFT if v < 0 else Direction.DOWN_LEFT
	
	# Fallback to dominant direction
	if abs(h) > abs(v):
		return Direction.RIGHT if h > 0 else Direction.LEFT
	else:
		return Direction.UP if v < 0 else Direction.DOWN

func _add_to_buffer(direction: Direction) -> void:
	input_buffer.push_back({
		"direction": direction,
		"time": Time.get_ticks_msec() / 1000.0
	})
	
	# Limit buffer size
	if input_buffer.size() > BUFFER_SIZE:
		input_buffer.pop_front()

## Handle direction change - add appropriate entries to buffer
func _handle_direction_change(new_direction: Direction) -> void:
	var old_direction: Direction = last_raw_direction
	
	# If we were holding a non-neutral direction and now releasing to neutral
	if old_direction != Direction.NEUTRAL and new_direction == Direction.NEUTRAL:
		# Add release version of the old direction
		var release_dir: Direction = _get_release_direction(old_direction)
		_add_to_buffer(release_dir)
	elif new_direction != Direction.NEUTRAL:
		# Starting to hold a new direction
		_add_to_buffer(new_direction)
	# Note: NEUTRAL itself is not added to buffer (only releases are)
	
	# Reset charge state for new direction
	charge_timer = 0.0
	direction_is_charged = false
	
	# Emit signal and check for matches
	direction_changed.emit(new_direction)
	_check_motion_matches()

## Upgrade the most recent buffer entry to its charged version
func _upgrade_last_to_charged() -> void:
	if input_buffer.size() == 0:
		return
	
	var last_entry: Dictionary = input_buffer[-1]
	var charged: Direction = _get_charged_direction(last_entry["direction"])
	if charged != last_entry["direction"]:
		input_buffer[-1]["direction"] = charged
		# Check for motion matches after upgrade
		_check_motion_matches()

## Keep the currently held direction fresh in the buffer (update timestamp)
## This prevents charged directions from timing out while still being held
func _refresh_held_direction() -> void:
	if input_buffer.size() == 0:
		return
	
	# Only refresh if the last entry matches what we're currently holding
	var last_entry: Dictionary = input_buffer[-1]
	var expected_dir: Direction = last_raw_direction
	if direction_is_charged:
		expected_dir = _get_charged_direction(last_raw_direction)
	
	# Check if the last buffer entry is our held direction (or its charged version)
	var last_base: Direction = _get_base_direction(last_entry["direction"])
	var expected_base: Direction = _get_base_direction(expected_dir)
	
	if last_base == expected_base:
		# Update timestamp to keep it fresh
		input_buffer[-1]["time"] = Time.get_ticks_msec() / 1000.0

func _get_charged_direction(direction: Direction) -> Direction:
	match direction:
		Direction.UP: return Direction.UP_CHARGE
		Direction.DOWN: return Direction.DOWN_CHARGE
		Direction.LEFT: return Direction.LEFT_CHARGE
		Direction.RIGHT: return Direction.RIGHT_CHARGE
		Direction.UP_LEFT: return Direction.UP_LEFT_CHARGE
		Direction.UP_RIGHT: return Direction.UP_RIGHT_CHARGE
		Direction.DOWN_LEFT: return Direction.DOWN_LEFT_CHARGE
		Direction.DOWN_RIGHT: return Direction.DOWN_RIGHT_CHARGE
		_: return direction

func _get_release_direction(direction: Direction) -> Direction:
	match direction:
		Direction.UP: return Direction.UP_RELEASE
		Direction.DOWN: return Direction.DOWN_RELEASE
		Direction.LEFT: return Direction.LEFT_RELEASE
		Direction.RIGHT: return Direction.RIGHT_RELEASE
		Direction.UP_LEFT: return Direction.UP_LEFT_RELEASE
		Direction.UP_RIGHT: return Direction.UP_RIGHT_RELEASE
		Direction.DOWN_LEFT: return Direction.DOWN_LEFT_RELEASE
		Direction.DOWN_RIGHT: return Direction.DOWN_RIGHT_RELEASE
		# Handle charged directions releasing
		Direction.UP_CHARGE: return Direction.UP_RELEASE
		Direction.DOWN_CHARGE: return Direction.DOWN_RELEASE
		Direction.LEFT_CHARGE: return Direction.LEFT_RELEASE
		Direction.RIGHT_CHARGE: return Direction.RIGHT_RELEASE
		Direction.UP_LEFT_CHARGE: return Direction.UP_LEFT_RELEASE
		Direction.UP_RIGHT_CHARGE: return Direction.UP_RIGHT_RELEASE
		Direction.DOWN_LEFT_CHARGE: return Direction.DOWN_LEFT_RELEASE
		Direction.DOWN_RIGHT_CHARGE: return Direction.DOWN_RIGHT_RELEASE
		_: return direction

## Get the base direction (strips charge/release modifiers)
func _get_base_direction(direction: Direction) -> Direction:
	match direction:
		Direction.UP_CHARGE, Direction.UP_RELEASE: return Direction.UP
		Direction.DOWN_CHARGE, Direction.DOWN_RELEASE: return Direction.DOWN
		Direction.LEFT_CHARGE, Direction.LEFT_RELEASE: return Direction.LEFT
		Direction.RIGHT_CHARGE, Direction.RIGHT_RELEASE: return Direction.RIGHT
		Direction.UP_LEFT_CHARGE, Direction.UP_LEFT_RELEASE: return Direction.UP_LEFT
		Direction.UP_RIGHT_CHARGE, Direction.UP_RIGHT_RELEASE: return Direction.UP_RIGHT
		Direction.DOWN_LEFT_CHARGE, Direction.DOWN_LEFT_RELEASE: return Direction.DOWN_LEFT
		Direction.DOWN_RIGHT_CHARGE, Direction.DOWN_RIGHT_RELEASE: return Direction.DOWN_RIGHT
		_: return direction

## Check if buffer_dir matches pattern_dir (with substitution rules)
## Substitution rules:
## - R_CHARGE matches R (charged input satisfies non-charged pattern)
## - R_RELEASE matches NEUTRAL (release counts as neutral in patterns)
func _direction_matches(buffer_dir: Direction, pattern_dir: Direction) -> bool:
	if buffer_dir == pattern_dir:
		return true
	# R_CHARGE can substitute for R in patterns
	if _get_base_direction(buffer_dir) == pattern_dir and _is_charged_direction(buffer_dir):
		return true
	# R_RELEASE matches NEUTRAL in patterns (for dash: R, NEUTRAL, R)
	if pattern_dir == Direction.NEUTRAL and _is_release_direction(buffer_dir):
		return true
	return false

func _is_charged_direction(direction: Direction) -> bool:
	return direction in [
		Direction.UP_CHARGE, Direction.DOWN_CHARGE,
		Direction.LEFT_CHARGE, Direction.RIGHT_CHARGE,
		Direction.UP_LEFT_CHARGE, Direction.UP_RIGHT_CHARGE,
		Direction.DOWN_LEFT_CHARGE, Direction.DOWN_RIGHT_CHARGE
	]

func _is_release_direction(direction: Direction) -> bool:
	return direction in [
		Direction.UP_RELEASE, Direction.DOWN_RELEASE,
		Direction.LEFT_RELEASE, Direction.RIGHT_RELEASE,
		Direction.UP_LEFT_RELEASE, Direction.UP_RIGHT_RELEASE,
		Direction.DOWN_LEFT_RELEASE, Direction.DOWN_RIGHT_RELEASE
	]

func _clean_buffer() -> void:
	var current_time: float = Time.get_ticks_msec() / 1000.0
	var i: int = 0
	while i < input_buffer.size():
		if current_time - input_buffer[i]["time"] > INPUT_WINDOW:
			input_buffer.remove_at(i)
		else:
			i += 1

func _check_motion_matches() -> void:
	# Sort by priority (more complex patterns first)
	registered_moves.sort_custom(func(a, b): return a["pattern"].size() > b["pattern"].size())
	
	for move in registered_moves:
		# Check if player is in allowed state for this move
		if move["allowed_states"].size() > 0:
			if current_player_state not in move["allowed_states"]:
				continue
		
		var time_window: float = move.get("time_window", INPUT_WINDOW)
		if _matches_pattern(move["pattern"], time_window):
			if move["callback"].is_valid():
				motion_detected.emit(move["name"])
				move["callback"].call()
				# Clear buffer after successful move
				input_buffer.clear()
				return
			else:
				# Remove invalid move (object freed)
				registered_moves.erase(move)

func _matches_pattern(pattern: Array, time_window: float = INPUT_WINDOW) -> bool:
	if pattern.size() > input_buffer.size():
		return false
	
	# Subsequence matching: find the pattern as a subsequence within the buffer
	# This allows extra inputs between pattern elements
	# Uses _direction_matches for flexible matching (R_CHARGE matches R)
	var current_time: float = Time.get_ticks_msec() / 1000.0
	var pattern_idx: int = 0
	
	for i in range(input_buffer.size()):
		var entry: Dictionary = input_buffer[i]
		
		# Skip entries outside the time window for this move
		if current_time - entry["time"] > time_window:
			continue
		
		if _direction_matches(entry["direction"], pattern[pattern_idx]):
			pattern_idx += 1
			if pattern_idx >= pattern.size():
				return true
	
	return false

## Register a new motion pattern
## @param name: Unique identifier for the move
## @param pattern: Array of Direction enums
## @param callback: Function to call when pattern is detected
## @param allowed_states: Array of state names where move is allowed (empty = all states)
## @param time_window: Custom time window for this move (defaults to INPUT_WINDOW)
func register_move(_name: String, pattern: Array, callback: Callable, allowed_states: Array[String] = [], time_window: float = INPUT_WINDOW) -> void:
	registered_moves.push_back({
		"name": _name,
		"pattern": pattern,
		"callback": callback,
		"allowed_states": allowed_states,
		"time_window": time_window
	})

## Unregister a move by name
func unregister_move(_name: String) -> void:
	for i in range(registered_moves.size()):
		if registered_moves[i]["name"] == _name:
			registered_moves.remove_at(i)
			return

## Clear all registered moves
func clear_registered_moves() -> void:
	registered_moves.clear()

## Get current stick position for debug display
func get_stick_position() -> Vector2:
	if keyboard_mode:
		var h: float = 0.0
		var v: float = 0.0
		if Input.is_key_pressed(KEY_D):
			h = 1.0
		elif Input.is_key_pressed(KEY_A):
			h = -1.0
		if Input.is_key_pressed(KEY_SPACE):
			v = -1.0
		elif Input.is_key_pressed(KEY_S):
			v = 1.0
		return Vector2(h, v)
	
	return Vector2(
		Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	)

## Get input history for debug display
func get_input_history() -> Array[Dictionary]:
	return input_buffer.duplicate()

## Get last detected direction (returns charged version if currently charged)
func get_last_direction() -> Direction:
	if direction_is_charged:
		return _get_charged_direction(last_raw_direction)
	return last_raw_direction

## Helper to convert Direction enum to string
func direction_to_string(dir: Direction) -> String:
	match dir:
		Direction.NEUTRAL: return "neutral"
		Direction.UP: return "up"
		Direction.DOWN: return "down"
		Direction.LEFT: return "left"
		Direction.RIGHT: return "right"
		Direction.UP_LEFT: return "ul"
		Direction.UP_RIGHT: return "ur"
		Direction.DOWN_LEFT: return "dl"
		Direction.DOWN_RIGHT: return "dr"
		Direction.UP_CHARGE: return "up_charge"
		Direction.DOWN_CHARGE: return "down_charge"
		Direction.LEFT_CHARGE: return "left_charge"
		Direction.RIGHT_CHARGE: return "right_charge"
		Direction.UP_LEFT_CHARGE: return "ul_charge"
		Direction.UP_RIGHT_CHARGE: return "ur_charge"
		Direction.DOWN_LEFT_CHARGE: return "dl_charge"
		Direction.DOWN_RIGHT_CHARGE: return "dr_charge"
		Direction.UP_RELEASE: return "up_release"
		Direction.DOWN_RELEASE: return "down_release"
		Direction.LEFT_RELEASE: return "left_release"
		Direction.RIGHT_RELEASE: return "right_release"
		Direction.UP_LEFT_RELEASE: return "ul_release"
		Direction.UP_RIGHT_RELEASE: return "ur_release"
		Direction.DOWN_LEFT_RELEASE: return "dl_release"
		Direction.DOWN_RIGHT_RELEASE: return "dr_release"
	return "unknown"

## Set current player state for state-based move filtering
func set_player_state(state: String) -> void:
	current_player_state = state

func _handle_keyboard_input(_event: InputEventKey) -> void:
	# Keyboard events are handled in _get_keyboard_direction()
	pass

## Clear input buffer (useful after performing a move)
func clear_buffer() -> void:
	input_buffer.clear()
