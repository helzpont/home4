extends GutTest
## Unit tests for PlayerStateMachine

const PlayerStateMachineScript = preload("res://scripts/player/player_state_machine.gd")
var _state_machine: Node


func before_each() -> void:
	_state_machine = PlayerStateMachineScript.new()
	add_child_autofree(_state_machine)
	# Note: player is null in tests, so we test set_state/get_state directly


# =============================================================================
# Initial State Tests
# =============================================================================

func test_initial_state_is_standing() -> void:
	assert_eq(_state_machine.get_state(), _state_machine.State.STANDING)


func test_initial_state_name_is_standing() -> void:
	assert_eq(_state_machine.get_state_name(), "standing")


# =============================================================================
# State Setting Tests
# =============================================================================

func test_set_state_to_jumping() -> void:
	_state_machine.set_state(_state_machine.State.JUMPING)
	assert_eq(_state_machine.get_state(), _state_machine.State.JUMPING)


func test_set_state_to_falling() -> void:
	_state_machine.set_state(_state_machine.State.FALLING)
	assert_eq(_state_machine.get_state(), _state_machine.State.FALLING)


func test_set_state_to_crouching() -> void:
	_state_machine.set_state(_state_machine.State.CROUCHING)
	assert_eq(_state_machine.get_state(), _state_machine.State.CROUCHING)


func test_set_state_to_hitstun() -> void:
	_state_machine.set_state(_state_machine.State.HITSTUN)
	assert_eq(_state_machine.get_state(), _state_machine.State.HITSTUN)


func test_set_state_to_landing() -> void:
	_state_machine.set_state(_state_machine.State.LANDING)
	assert_eq(_state_machine.get_state(), _state_machine.State.LANDING)


func test_set_state_to_death() -> void:
	_state_machine.set_state(_state_machine.State.DEATH)
	assert_eq(_state_machine.get_state(), _state_machine.State.DEATH)


# =============================================================================
# State Query Tests
# =============================================================================

func test_is_grounded_when_standing() -> void:
	_state_machine.set_state(_state_machine.State.STANDING)
	assert_true(_state_machine.is_grounded())


func test_is_grounded_when_crouching() -> void:
	_state_machine.set_state(_state_machine.State.CROUCHING)
	assert_true(_state_machine.is_grounded())


func test_is_grounded_when_landing() -> void:
	_state_machine.set_state(_state_machine.State.LANDING)
	assert_true(_state_machine.is_grounded())


func test_not_grounded_when_jumping() -> void:
	_state_machine.set_state(_state_machine.State.JUMPING)
	assert_false(_state_machine.is_grounded())


func test_not_grounded_when_falling() -> void:
	_state_machine.set_state(_state_machine.State.FALLING)
	assert_false(_state_machine.is_grounded())


func test_is_airborne_when_jumping() -> void:
	_state_machine.set_state(_state_machine.State.JUMPING)
	assert_true(_state_machine.is_airborne())


func test_is_airborne_when_falling() -> void:
	_state_machine.set_state(_state_machine.State.FALLING)
	assert_true(_state_machine.is_airborne())


func test_not_airborne_when_standing() -> void:
	_state_machine.set_state(_state_machine.State.STANDING)
	assert_false(_state_machine.is_airborne())


func test_can_act_when_standing() -> void:
	_state_machine.set_state(_state_machine.State.STANDING)
	assert_true(_state_machine.can_act())


func test_can_act_when_jumping() -> void:
	_state_machine.set_state(_state_machine.State.JUMPING)
	assert_true(_state_machine.can_act())


func test_cannot_act_when_hitstun() -> void:
	_state_machine.set_state(_state_machine.State.HITSTUN)
	assert_false(_state_machine.can_act())


# =============================================================================
# Signal Tests
# =============================================================================

var _signal_data: Dictionary = {}

func test_state_changed_signal_emitted() -> void:
	_signal_data.clear()
	_signal_data["received"] = false
	
	_state_machine.state_changed.connect(func(new_state, old_state):
		_signal_data["received"] = true
		_signal_data["old"] = old_state
		_signal_data["new"] = new_state
	)
	
	_state_machine.set_state(_state_machine.State.JUMPING)
	
	assert_true(_signal_data.get("received", false), "Signal should be emitted")
	assert_eq(_signal_data.get("old"), _state_machine.State.STANDING)
	assert_eq(_signal_data.get("new"), _state_machine.State.JUMPING)


var _signal_count: int = 0

func test_state_changed_signal_not_emitted_for_same_state() -> void:
	_signal_count = 0
	_state_machine.state_changed.connect(func(_new, _old): _signal_count += 1)
	
	# Set to same state twice
	_state_machine.set_state(_state_machine.State.STANDING)
	_state_machine.set_state(_state_machine.State.STANDING)
	
	# Should not emit for same state
	assert_eq(_signal_count, 0, "Should not emit for same state")


# =============================================================================
# State Name Tests
# =============================================================================

func test_all_states_have_names() -> void:
	for state in _state_machine.State.values():
		_state_machine.set_state(state)
		var state_name = _state_machine.get_state_name()
		assert_ne(state_name, "unknown", "State %s should have a name" % state)
		assert_ne(state_name, "", "State %s name should not be empty" % state)


func test_state_name_standing() -> void:
	_state_machine.set_state(_state_machine.State.STANDING)
	assert_eq(_state_machine.get_state_name(), "standing")


func test_state_name_jumping() -> void:
	_state_machine.set_state(_state_machine.State.JUMPING)
	assert_eq(_state_machine.get_state_name(), "jumping")


func test_state_name_falling() -> void:
	_state_machine.set_state(_state_machine.State.FALLING)
	assert_eq(_state_machine.get_state_name(), "falling")


func test_state_name_crouching() -> void:
	_state_machine.set_state(_state_machine.State.CROUCHING)
	assert_eq(_state_machine.get_state_name(), "crouching")


func test_state_name_hitstun() -> void:
	_state_machine.set_state(_state_machine.State.HITSTUN)
	assert_eq(_state_machine.get_state_name(), "hitstun")


func test_state_name_death() -> void:
	_state_machine.set_state(_state_machine.State.DEATH)
	assert_eq(_state_machine.get_state_name(), "death")
