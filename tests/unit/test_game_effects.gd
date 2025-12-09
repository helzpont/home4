extends GutTest
## Tests for GameEffects - hitstop, screen shake, combo tracking

const GameEffectsScript = preload("res://scripts/autoload/game_effects.gd")
var game_effects: Node


func before_each():
	game_effects = GameEffectsScript.new()
	add_child_autofree(game_effects)


func after_each():
	# Reset time scale in case test left it modified
	Engine.time_scale = 1.0


func test_game_effects_exists():
	assert_not_null(game_effects)


# === Combo System Tests ===

func test_combo_count_starts_at_zero():
	assert_eq(game_effects.get_combo_count(), 0)


func test_register_hit_increments_combo():
	game_effects.register_hit()
	assert_eq(game_effects.get_combo_count(), 1)


func test_multiple_hits_build_combo():
	game_effects.register_hit()
	game_effects.register_hit()
	game_effects.register_hit()
	assert_eq(game_effects.get_combo_count(), 3)


func test_register_hit_emits_signal():
	watch_signals(game_effects)
	game_effects.register_hit()
	assert_signal_emitted_with_parameters(game_effects, "combo_updated", [1])


func test_reset_combo_clears_count():
	game_effects.register_hit()
	game_effects.register_hit()
	game_effects.reset_combo()
	assert_eq(game_effects.get_combo_count(), 0)


func test_combo_timeout_constant():
	assert_eq(game_effects.COMBO_TIMEOUT, 1.5)


# === Hitstop Tests ===

func test_hitstop_pauses_time():
	game_effects.apply_hitstop(0.1)
	assert_eq(Engine.time_scale, 0.0)


func test_hitstop_restores_time_after_duration():
	game_effects.apply_hitstop(0.01)
	# Manually call _process to simulate time passing
	game_effects._process(0.02)
	# Time scale should be restored
	assert_eq(Engine.time_scale, 1.0)


func test_hitstop_default_duration():
	# Default is 0.05 seconds
	game_effects.apply_hitstop()
	assert_eq(Engine.time_scale, 0.0)


# === Screen Shake Tests ===

func test_screen_shake_no_crash_without_camera():
	# In headless mode there's no camera, but it shouldn't crash
	game_effects.apply_screen_shake(10.0, 0.5)
	pass_test("apply_screen_shake didn't crash without camera")


func test_screen_shake_default_values():
	game_effects.apply_screen_shake()
	pass_test("apply_screen_shake with defaults didn't crash")


# === Hit Effects Combined ===

func test_apply_hit_effects_light():
	game_effects.apply_hit_effects(false)
	assert_eq(Engine.time_scale, 0.0, "Light hit should apply hitstop")
	assert_eq(game_effects.get_combo_count(), 1, "Light hit should register in combo")


func test_apply_hit_effects_heavy():
	game_effects.apply_hit_effects(true)
	assert_eq(Engine.time_scale, 0.0, "Heavy hit should apply hitstop")
	assert_eq(game_effects.get_combo_count(), 1, "Heavy hit should register in combo")


# === Signal Tests ===

func test_signals_exist():
	assert_true(game_effects.has_signal("combo_updated"))
	assert_true(game_effects.has_signal("combo_ended"))
