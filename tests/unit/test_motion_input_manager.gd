extends GutTest

# We load and instantiate the script directly rather than relying on autoload
const MotionInputManagerScript = preload("res://scripts/autoload/motion_input_manager.gd")
var motion_input_manager: Node
var Dir

# Track move detection in instance variable instead of closure
var move_detected: bool = false

func _mark_move_detected() -> void:
	move_detected = true

func before_all():
	Dir = MotionInputManagerScript.Direction

func before_each():
	motion_input_manager = MotionInputManagerScript.new()
	add_child_autofree(motion_input_manager)
	motion_input_manager.clear_registered_moves()
	motion_input_manager.clear_buffer()
	motion_input_manager.last_raw_direction = Dir.NEUTRAL
	motion_input_manager.charge_timer = 0.0
	motion_input_manager.direction_is_charged = false
	move_detected = false

func test_direction_detection():
	# Test _axes_to_direction directly
	assert_eq(motion_input_manager._axes_to_direction(0.0, 0.0), Dir.NEUTRAL, "Zero input should be neutral")
	assert_eq(motion_input_manager._axes_to_direction(0.0, -1.0), Dir.UP, "Negative Y should be up")
	assert_eq(motion_input_manager._axes_to_direction(0.0, 1.0), Dir.DOWN, "Positive Y should be down")
	assert_eq(motion_input_manager._axes_to_direction(1.0, 0.0), Dir.RIGHT, "Positive X should be right")
	assert_eq(motion_input_manager._axes_to_direction(-1.0, 0.0), Dir.LEFT, "Negative X should be left")
	assert_eq(motion_input_manager._axes_to_direction(1.0, -1.0), Dir.UP_RIGHT, "Up-right diagonal")
	assert_eq(motion_input_manager._axes_to_direction(-1.0, 1.0), Dir.DOWN_LEFT, "Down-left diagonal")

func test_register_and_detect_move():
	motion_input_manager.register_move("test_jump", [Dir.UP], _mark_move_detected)
	
	# Simulate input buffer with correct Direction enum values
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.NEUTRAL, "time": base_time})
	motion_input_manager.input_buffer.append({"direction": Dir.UP, "time": base_time + 0.1})
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Move should be detected")

func test_complex_motion():
	# Quarter circle forward
	var pattern = [Dir.DOWN, Dir.DOWN_RIGHT, Dir.RIGHT]
	motion_input_manager.register_move("hadoken", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN, "time": base_time})
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_RIGHT, "time": base_time + 0.1})
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time + 0.2})
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Complex move should be detected")

func test_buffer_clearing():
	motion_input_manager.register_move("jump", [Dir.UP], _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.UP, "time": base_time})
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "First move detected")
	assert_eq(motion_input_manager.input_buffer.size(), 0, "Buffer should be cleared after move")
	
	move_detected = false
	motion_input_manager._check_motion_matches()
	assert_false(move_detected, "Should not detect move again with empty buffer")

func test_state_restrictions():
	# Use typed array for state restrictions
	var allowed: Array[String] = ["standing"]
	motion_input_manager.register_move("ground_only", [Dir.UP], _mark_move_detected, allowed)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.set_player_state("jumping")
	motion_input_manager.input_buffer.append({"direction": Dir.UP, "time": base_time})
	motion_input_manager._check_motion_matches()
	
	assert_false(move_detected, "Should not detect move in wrong state")
	
	# Re-add to buffer since it was cleared or not matched
	motion_input_manager.input_buffer.append({"direction": Dir.UP, "time": base_time + 0.1})
	motion_input_manager.set_player_state("standing")
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Should detect move in correct state")

func test_pattern_match_with_held_final_direction():
	# Dragon punch motion: RIGHT, DOWN, DOWN_RIGHT
	# But player holds DOWN_RIGHT, causing buffer: [RIGHT, DOWN, DOWN_RIGHT, DOWN_RIGHT]
	var pattern = [Dir.RIGHT, Dir.DOWN, Dir.DOWN_RIGHT]
	motion_input_manager.register_move("dragon_punch", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time})
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN, "time": base_time + 0.1})
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_RIGHT, "time": base_time + 0.2})
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_RIGHT, "time": base_time + 0.3}) # Held direction
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Pattern should match even with held final direction")

func test_pattern_match_with_multiple_held_inputs():
	# Quarter circle: DOWN, DOWN_RIGHT, RIGHT
	# Player holds RIGHT: [DOWN, DOWN_RIGHT, RIGHT, RIGHT, RIGHT]
	var pattern = [Dir.DOWN, Dir.DOWN_RIGHT, Dir.RIGHT]
	motion_input_manager.register_move("fireball", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN, "time": base_time})
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_RIGHT, "time": base_time + 0.1})
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time + 0.2})
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time + 0.3}) # Held
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time + 0.4}) # Held
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Pattern should match with multiple held inputs at end")

func test_pattern_match_with_intermediate_inputs():
	# Dragon punch: RIGHT, DOWN, DOWN_RIGHT
	# But player passes through NEUTRAL: [RIGHT, NEUTRAL, DOWN, DOWN_RIGHT]
	var pattern = [Dir.RIGHT, Dir.DOWN, Dir.DOWN_RIGHT]
	motion_input_manager.register_move("dragon_punch_sloppy", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time})
	motion_input_manager.input_buffer.append({"direction": Dir.NEUTRAL, "time": base_time + 0.05}) # Intermediate
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN, "time": base_time + 0.1})
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_RIGHT, "time": base_time + 0.2})
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Pattern should match as subsequence with intermediate inputs")

func test_charge_move_pattern():
	# Super jump: DOWN_CHARGE, UP
	# The charged input should match the pattern
	var pattern = [Dir.DOWN_CHARGE, Dir.UP]
	motion_input_manager.register_move("super_jump", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_CHARGE, "time": base_time})
	motion_input_manager.input_buffer.append({"direction": Dir.UP, "time": base_time + 0.1})
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Charge move pattern should match")

func test_charge_move_with_release_in_between():
	# Super jump: DOWN_CHARGE, UP
	# Buffer might have: [DOWN_CHARGE, DOWN_RELEASE, UP]
	# Pattern should still match via subsequence matching
	var pattern = [Dir.DOWN_CHARGE, Dir.UP]
	motion_input_manager.register_move("super_jump_release", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_CHARGE, "time": base_time})
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_RELEASE, "time": base_time + 0.1})
	motion_input_manager.input_buffer.append({"direction": Dir.UP, "time": base_time + 0.15})
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Charge move should match with release in between")

func test_dash_pattern_with_release():
	# Dash: RIGHT, NEUTRAL, RIGHT
	# Buffer will have: [RIGHT, RIGHT_RELEASE, RIGHT]
	# RIGHT_RELEASE should match NEUTRAL
	var pattern = [Dir.RIGHT, Dir.NEUTRAL, Dir.RIGHT]
	motion_input_manager.register_move("dash_right", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time})
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT_RELEASE, "time": base_time + 0.1})
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time + 0.2})
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Dash pattern should match with RELEASE substituting for NEUTRAL")

func test_charged_input_matches_uncharged_pattern():
	# Pattern requires just DOWN, but buffer has DOWN_CHARGE
	# This should match (R_CHARGE can substitute for R)
	var pattern = [Dir.DOWN, Dir.DOWN_RIGHT, Dir.RIGHT]
	motion_input_manager.register_move("quarter_circle", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_CHARGE, "time": base_time}) # Charged, but should match DOWN
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_RIGHT, "time": base_time + 0.1})
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time + 0.2})
	
	motion_input_manager._check_motion_matches()
	
	assert_true(move_detected, "Charged input should match uncharged pattern element")

func test_direction_upgrade_to_charge():
	# Test that _upgrade_last_to_charged works correctly
	var base_time = Time.get_ticks_msec() / 1000.0
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN, "time": base_time})
	
	motion_input_manager._upgrade_last_to_charged()
	
	assert_eq(motion_input_manager.input_buffer[-1]["direction"], Dir.DOWN_CHARGE, "Direction should be upgraded to charged version")

func test_release_direction_generation():
	# Test that _get_release_direction returns correct release variants
	assert_eq(motion_input_manager._get_release_direction(Dir.DOWN), Dir.DOWN_RELEASE, "DOWN should become DOWN_RELEASE")
	assert_eq(motion_input_manager._get_release_direction(Dir.RIGHT), Dir.RIGHT_RELEASE, "RIGHT should become RIGHT_RELEASE")
	assert_eq(motion_input_manager._get_release_direction(Dir.DOWN_CHARGE), Dir.DOWN_RELEASE, "DOWN_CHARGE should become DOWN_RELEASE")

# =============================================================================
# FUZZ TESTS
# =============================================================================

# All base directions for fuzzing (excluding NEUTRAL, CHARGE, and RELEASE variants)
var _base_directions: Array = []

func _get_base_directions() -> Array:
	if _base_directions.is_empty():
		_base_directions = [
			Dir.UP, Dir.DOWN, Dir.LEFT, Dir.RIGHT,
			Dir.UP_LEFT, Dir.UP_RIGHT, Dir.DOWN_LEFT, Dir.DOWN_RIGHT
		]
	return _base_directions

# All possible directions including variants
func _get_all_directions() -> Array:
	return [
		Dir.NEUTRAL,
		Dir.UP, Dir.DOWN, Dir.LEFT, Dir.RIGHT,
		Dir.UP_LEFT, Dir.UP_RIGHT, Dir.DOWN_LEFT, Dir.DOWN_RIGHT,
		Dir.UP_CHARGE, Dir.DOWN_CHARGE, Dir.LEFT_CHARGE, Dir.RIGHT_CHARGE,
		Dir.UP_LEFT_CHARGE, Dir.UP_RIGHT_CHARGE, Dir.DOWN_LEFT_CHARGE, Dir.DOWN_RIGHT_CHARGE,
		Dir.UP_RELEASE, Dir.DOWN_RELEASE, Dir.LEFT_RELEASE, Dir.RIGHT_RELEASE,
		Dir.UP_LEFT_RELEASE, Dir.UP_RIGHT_RELEASE, Dir.DOWN_LEFT_RELEASE, Dir.DOWN_RIGHT_RELEASE
	]

func _random_direction() -> int:
	var all_dirs = _get_all_directions()
	return all_dirs[randi() % all_dirs.size()]

func _random_base_direction() -> int:
	var base_dirs = _get_base_directions()
	return base_dirs[randi() % base_dirs.size()]

func _fill_buffer_randomly(count: int, time_gap: float = 0.05) -> void:
	var base_time = Time.get_ticks_msec() / 1000.0
	for i in range(count):
		motion_input_manager.input_buffer.append({
			"direction": _random_direction(),
			"time": base_time + (i * time_gap)
		})

func test_fuzz_buffer_never_crashes_on_pattern_match():
	# Fill buffer with random inputs and ensure pattern matching never crashes
	seed(12345) # Reproducible randomness
	
	for iteration in range(100):
		motion_input_manager.clear_buffer()
		motion_input_manager.clear_registered_moves()
		
		# Random buffer size 1-30
		var buffer_size = (randi() % 30) + 1
		_fill_buffer_randomly(buffer_size)
		
		# Register a random pattern
		var pattern_size = (randi() % 5) + 1
		var pattern: Array = []
		for i in range(pattern_size):
			pattern.append(_random_base_direction())
		
		motion_input_manager.register_move("fuzz_move_%d" % iteration, pattern, _mark_move_detected)
		
		# This should never crash
		motion_input_manager._check_motion_matches()
	
	pass_test("100 random buffer configurations did not crash")

func test_fuzz_pattern_found_in_buffer_when_present():
	# Generate random patterns, insert them into random buffers, verify detection
	seed(54321)
	var found_count = 0
	
	for iteration in range(50):
		motion_input_manager.clear_buffer()
		motion_input_manager.clear_registered_moves()
		move_detected = false
		
		# Create a random pattern of 2-4 directions
		var pattern_size = (randi() % 3) + 2
		var pattern: Array = []
		for i in range(pattern_size):
			pattern.append(_random_base_direction())
		
		# Insert the pattern into a buffer with some noise before/after
		var base_time = Time.get_ticks_msec() / 1000.0
		var noise_before = randi() % 5
		var noise_after = randi() % 5
		
		# Noise before
		for i in range(noise_before):
			motion_input_manager.input_buffer.append({
				"direction": _random_direction(),
				"time": base_time + (i * 0.05)
			})
		
		# The pattern itself
		for i in range(pattern.size()):
			motion_input_manager.input_buffer.append({
				"direction": pattern[i],
				"time": base_time + ((noise_before + i) * 0.05)
			})
		
		# Noise after
		for i in range(noise_after):
			motion_input_manager.input_buffer.append({
				"direction": _random_direction(),
				"time": base_time + ((noise_before + pattern.size() + i) * 0.05)
			})
		
		motion_input_manager.register_move("fuzz_pattern_%d" % iteration, pattern, _mark_move_detected)
		motion_input_manager._check_motion_matches()
		
		if move_detected:
			found_count += 1
	
	# Should find the pattern in most cases (may fail if noise accidentally matches first)
	assert_gt(found_count, 40, "Should detect embedded patterns in most cases (got %d/50)" % found_count)

func test_fuzz_empty_buffer_never_matches():
	seed(11111)
	
	for iteration in range(50):
		motion_input_manager.clear_buffer()
		motion_input_manager.clear_registered_moves()
		move_detected = false
		
		# Random pattern
		var pattern_size = (randi() % 4) + 1
		var pattern: Array = []
		for i in range(pattern_size):
			pattern.append(_random_base_direction())
		
		motion_input_manager.register_move("empty_test_%d" % iteration, pattern, _mark_move_detected)
		motion_input_manager._check_motion_matches()
		
		assert_false(move_detected, "Empty buffer should never match pattern (iteration %d)" % iteration)

func test_fuzz_buffer_size_limit_respected():
	seed(22222)
	
	# Overfill the buffer
	for i in range(100):
		motion_input_manager._add_to_buffer(_random_direction())
	
	assert_lte(motion_input_manager.input_buffer.size(), motion_input_manager.BUFFER_SIZE,
		"Buffer should not exceed BUFFER_SIZE (%d)" % motion_input_manager.BUFFER_SIZE)

func test_fuzz_subsequence_matching_with_noise():
	# Test that subsequence matching works with lots of noise between pattern elements
	seed(33333)
	
	var pattern = [Dir.DOWN, Dir.DOWN_RIGHT, Dir.RIGHT]
	motion_input_manager.register_move("qcf_noisy", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	var time_idx = 0
	
	# DOWN with noise after
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN, "time": base_time + (time_idx * 0.02)})
	time_idx += 1
	for i in range(randi() % 3):
		motion_input_manager.input_buffer.append({"direction": Dir.NEUTRAL, "time": base_time + (time_idx * 0.02)})
		time_idx += 1
	
	# DOWN_RIGHT with noise after
	motion_input_manager.input_buffer.append({"direction": Dir.DOWN_RIGHT, "time": base_time + (time_idx * 0.02)})
	time_idx += 1
	for i in range(randi() % 3):
		motion_input_manager.input_buffer.append({"direction": Dir.NEUTRAL, "time": base_time + (time_idx * 0.02)})
		time_idx += 1
	
	# RIGHT
	motion_input_manager.input_buffer.append({"direction": Dir.RIGHT, "time": base_time + (time_idx * 0.02)})
	
	motion_input_manager._check_motion_matches()
	assert_true(move_detected, "Pattern should match despite noise between elements")

func test_fuzz_charge_substitution_randomized():
	# Test that R_CHARGE correctly substitutes for R across many random cases
	seed(44444)
	var substitution_worked = 0
	
	for iteration in range(30):
		motion_input_manager.clear_buffer()
		motion_input_manager.clear_registered_moves()
		move_detected = false
		
		# Pick a random base direction
		var base_dir = _random_base_direction()
		var charged_dir = motion_input_manager._get_charged_direction(base_dir)
		
		# Pattern uses base direction
		var pattern = [base_dir]
		motion_input_manager.register_move("charge_sub_%d" % iteration, pattern, _mark_move_detected)
		
		# Buffer has charged version
		var base_time = Time.get_ticks_msec() / 1000.0
		motion_input_manager.input_buffer.append({"direction": charged_dir, "time": base_time})
		
		motion_input_manager._check_motion_matches()
		
		if move_detected:
			substitution_worked += 1
	
	assert_eq(substitution_worked, 30, "All charged inputs should substitute for base direction")

func test_fuzz_old_inputs_cleaned():
	# Verify that old inputs are properly cleaned from buffer
	var old_time = (Time.get_ticks_msec() / 1000.0) - 2.0 # 2 seconds ago (beyond INPUT_WINDOW)
	
	for i in range(10):
		motion_input_manager.input_buffer.append({
			"direction": _random_base_direction(),
			"time": old_time + (i * 0.05)
		})
	
	var initial_size = motion_input_manager.input_buffer.size()
	motion_input_manager._clean_buffer()
	
	assert_eq(motion_input_manager.input_buffer.size(), 0,
		"All old inputs should be cleaned (had %d, expected 0)" % initial_size)

func test_fuzz_direction_to_string_all_directions():
	# Ensure every direction has a valid string representation
	var all_dirs = _get_all_directions()
	
	for dir in all_dirs:
		var dir_string = motion_input_manager.direction_to_string(dir)
		assert_ne(dir_string, "unknown", "Direction %d should have a name" % dir)
		assert_ne(dir_string, "", "Direction %d name should not be empty" % dir)

func test_fuzz_rapid_direction_changes():
	# Simulate very rapid direction changes (stick waggling)
	seed(55555)
	
	var pattern = [Dir.LEFT, Dir.RIGHT, Dir.LEFT]
	motion_input_manager.register_move("waggle", pattern, _mark_move_detected)
	
	var base_time = Time.get_ticks_msec() / 1000.0
	var directions = [Dir.LEFT, Dir.RIGHT, Dir.LEFT, Dir.RIGHT, Dir.LEFT, Dir.RIGHT]
	
	for i in range(directions.size()):
		motion_input_manager.input_buffer.append({
			"direction": directions[i],
			"time": base_time + (i * 0.01) # Very rapid - 10ms apart
		})
	
	motion_input_manager._check_motion_matches()
	assert_true(move_detected, "Rapid waggle pattern should be detected")
