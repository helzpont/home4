extends Node
## Player state machine for tracking orientation states
## States represent physical orientation, not actions

enum State {
	STANDING,
	CROUCHING,
	JUMPING,
	FALLING,
	LANDING,
	WALL_HANGING,
	WALL_CLIMBING,
	HITSTUN,
	DEATH
}

signal state_changed(new_state: State, old_state: State)

var current_state: State = State.STANDING
var landing_frames: int = 0
const LANDING_DURATION: int = 3

var player: CharacterBody2D

func _ready() -> void:
	player = get_parent() as CharacterBody2D

func update_state(_delta: float) -> void:
	var old_state: State = current_state
	
	match current_state:
		State.STANDING:
			_update_standing()
		State.CROUCHING:
			_update_crouching()
		State.JUMPING:
			_update_jumping()
		State.FALLING:
			_update_falling()
		State.LANDING:
			_update_landing()
		State.WALL_HANGING:
			_update_wall_hanging()
		State.WALL_CLIMBING:
			_update_wall_climbing()
		State.HITSTUN:
			pass # Handled by hitstun timer
		State.DEATH:
			pass # No updates in death state
	
	if old_state != current_state:
		state_changed.emit(current_state, old_state)
		MotionInputManager.set_player_state(get_state_name())

func _update_standing() -> void:
	if not player.is_on_floor():
		if player.velocity.y < 0:
			current_state = State.JUMPING
		else:
			current_state = State.FALLING
	elif _is_crouching_input():
		current_state = State.CROUCHING

func _update_crouching() -> void:
	if not player.is_on_floor():
		if player.velocity.y < 0:
			current_state = State.JUMPING
		else:
			current_state = State.FALLING
	elif not _is_crouching_input():
		current_state = State.STANDING

func _update_jumping() -> void:
	if player.velocity.y >= 0:
		current_state = State.FALLING
	elif player.is_on_wall_hanging():
		current_state = State.WALL_HANGING

func _update_falling() -> void:
	if player.is_on_floor():
		current_state = State.LANDING
		landing_frames = 0
	elif player.is_on_wall_hanging():
		current_state = State.WALL_HANGING

func _update_landing() -> void:
	landing_frames += 1
	if landing_frames >= LANDING_DURATION:
		if _is_crouching_input():
			current_state = State.CROUCHING
		else:
			current_state = State.STANDING

func _update_wall_hanging() -> void:
	# Exit wall hang if no longer on wall or landed
	if player.is_on_floor():
		current_state = State.LANDING
		landing_frames = 0
	elif not player.is_on_wall_hanging():
		# Released wall or jumped off
		if player.velocity.y < 0:
			current_state = State.JUMPING
		else:
			current_state = State.FALLING
	# Wall climbing is set externally by the climb move

func _update_wall_climbing() -> void:
	# Exit wall climb when it ends (handled by player.gd timer)
	# Or if no longer on wall
	if player.is_on_floor():
		current_state = State.LANDING
		landing_frames = 0
	elif not player.is_on_wall_hanging():
		if player.velocity.y < 0:
			current_state = State.JUMPING
		else:
			current_state = State.FALLING

func _is_crouching_input() -> bool:
	var direction = MotionInputManager.get_last_direction()
	var Dir = MotionInputManager.Direction
	return direction == Dir.DOWN or \
		   direction == Dir.DOWN_LEFT or \
		   direction == Dir.DOWN_RIGHT or \
		   direction == Dir.DOWN_CHARGE or \
		   direction == Dir.DOWN_LEFT_CHARGE or \
		   direction == Dir.DOWN_RIGHT_CHARGE

## Force a specific state (used for hitstun, attacks, etc.)
func set_state(new_state: State) -> void:
	var old_state: State = current_state
	current_state = new_state
	if old_state != current_state:
		state_changed.emit(current_state, old_state)
		MotionInputManager.set_player_state(get_state_name())

## Get current state
func get_state() -> State:
	return current_state

## Get state name as string
func get_state_name() -> String:
	match current_state:
		State.STANDING:
			return "standing"
		State.CROUCHING:
			return "crouching"
		State.JUMPING:
			return "jumping"
		State.FALLING:
			return "falling"
		State.LANDING:
			return "landing"
		State.WALL_HANGING:
			return "wall_hanging"
		State.WALL_CLIMBING:
			return "wall_climbing"
		State.HITSTUN:
			return "hitstun"
		State.DEATH:
			return "death"
	return "unknown"

## Query helpers
func is_grounded() -> bool:
	return current_state in [State.STANDING, State.CROUCHING, State.LANDING]

func is_airborne() -> bool:
	return current_state in [State.JUMPING, State.FALLING]

func is_on_wall() -> bool:
	return current_state in [State.WALL_HANGING, State.WALL_CLIMBING]

func can_act() -> bool:
	return current_state != State.HITSTUN
