# Developer Guide - Extending the Motion System

## Architecture Overview

### Three-Layer System

1. **Input Layer** (`MotionInputManager`)

   - Captures analog stick/keyboard input
   - Converts to direction strings
   - Maintains input buffer with timestamps
   - Detects motion patterns

2. **State Layer** (`PlayerStateMachine`)

   - Tracks player orientation (standing, jumping, etc.)
   - Provides state-based move filtering
   - Updates based on physics state

3. **Action Layer** (`Player` script)
   - Registers moves with patterns
   - Implements move callbacks
   - Applies physics responses

## Adding New Moves

### Step 1: Define the Pattern

Choose your motion input pattern using absolute directions:

```gdscript
# Simple patterns (1-2 inputs)
var jump_pattern: Array = ["up"]
var crouch_attack: Array = ["down"]

# Medium complexity (3-4 inputs)
var uppercut_pattern: Array = ["down", "up"]
var special_kick: Array = ["down", "dr", "right", "ur"]

# Charge patterns
var charge_attack: Array = ["left_charge", "right"]
```

### Step 2: Register the Move

In `player.gd`, inside `_register_moves()`:

```gdscript
func _register_moves() -> void:
	# Define which states allow this move
	var grounded_states: Array[String] = ["standing", "crouching"]
	var airborne_states: Array[String] = ["jumping", "falling"]

	# Register the move
	MotionInputManager.register_move(
		"my_move_name",           # Unique identifier
		my_pattern,               # Array of directions
		_on_my_move,              # Callback function
		grounded_states           # Optional: state restrictions
	)
```

### Step 3: Implement the Callback

```gdscript
func _on_my_move() -> void:
	# Check if move is allowed
	if is_attacking or is_in_hitstun:
		return

	# Set move state
	is_attacking = true
	attack_timer = 0.5

	# Apply physics
	velocity.x = 300 * (1 if facing_right else -1)
	velocity.y = -200

	# Spawn effects (hitbox, particles, etc.)
	_spawn_hitbox(Vector2(50, 0), Vector2(40, 30), 2.0)

	# Play animation
	sprite.play("special_attack")
```

## Pattern Design Guidelines

### Complexity Hierarchy

**Simple Patterns** (1-2 inputs)

- Fast to execute
- Low barrier to entry
- Use for basic, frequent actions
- Examples: Jump, light attack, crouch

**Medium Patterns** (3-4 inputs)

- Moderate skill requirement
- Distinct from simple patterns
- Use for special moves, strong attacks
- Examples: Quarter circle, uppercut

**Complex Patterns** (5+ inputs)

- High skill requirement
- Very rewarding when executed
- Use for ultimate/super moves
- Examples: Full circle, dragon punch motion

### Avoid Pattern Conflicts

The system checks longest patterns first, but you should still avoid:

```gdscript
# BAD: These conflict!
register_move("move_a", ["right"], _callback_a)
register_move("move_b", ["right", "down"], _callback_b)
# Problem: "right" alone will trigger move_a before move_b completes

# GOOD: Distinct patterns
register_move("move_a", ["right", "neutral", "right"], _callback_a)  # Double tap
register_move("move_b", ["right", "down", "dr"], _callback_b)        # Different sequence
```

### Timing Considerations

All patterns must complete within `INPUT_WINDOW` (0.5 seconds):

```gdscript
# Easy to execute (2 inputs in 0.5s)
["up", "down"]

# Medium difficulty (4 inputs in 0.5s)
["down", "dr", "right", "ur"]

# Hard to execute (6 inputs in 0.5s)
["right", "down", "left", "up", "right", "down"]
```

## State-Based Move Design

### Understanding States

```gdscript
# Player states (from PlayerStateMachine)
"standing"   # On ground, neutral
"crouching"  # On ground, holding down
"jumping"    # In air, moving up
"falling"    # In air, moving down
"landing"    # Just touched ground (3 frames)
"hitstun"    # Taking damage, cannot act
```

### Move State Patterns

**Grounded Attacks** (most attacks)

```gdscript
var grounded: Array[String] = ["standing", "crouching"]
MotionInputManager.register_move("ground_special", pattern, callback, grounded)
```

**Aerial Attacks**

```gdscript
var airborne: Array[String] = ["jumping", "falling"]
MotionInputManager.register_move("air_special", pattern, callback, airborne)
```

**Universal Moves** (work anywhere)

```gdscript
# Leave state array empty
MotionInputManager.register_move("universal_move", pattern, callback)
```

**Grounded-Only Recovery**

```gdscript
var only_standing: Array[String] = ["standing"]
MotionInputManager.register_move("taunt", pattern, callback, only_standing)
```

## Advanced Pattern Types

### Charge Moves

Require holding a direction for `CHARGE_THRESHOLD` (0.4s):

```gdscript
# Implementation is automatic in MotionInputManager
# Pattern uses "_charge" suffix
var super_jump: Array = ["down_charge", "up"]

# The system tracks hold times and adds the suffix
# You just define the pattern with "_charge"
```

**Custom Charge Times**

To change charge requirements, modify `MotionInputManager`:

```gdscript
# In motion_input_manager.gd
const CHARGE_THRESHOLD: float = 0.6  # Longer charge (harder)
const CHARGE_THRESHOLD: float = 0.2  # Shorter charge (easier)
```

### Directional Variants

Support both left and right facing:

```gdscript
func _register_moves() -> void:
	# Forward versions
	MotionInputManager.register_move(
		"heavy_attack_right",
		["down", "dr", "right"],
		_on_heavy_attack
	)

	# Back versions
	MotionInputManager.register_move(
		"heavy_attack_left",
		["down", "dl", "left"],
		_on_heavy_attack
	)

func _on_heavy_attack() -> void:
	# Same callback handles both directions
	# Use facing_right to determine direction
	var direction: int = 1 if facing_right else -1
	velocity.x = 300 * direction
```

### Multi-Hit Combos

Chain moves together:

```gdscript
var combo_state: int = 0

func _on_light_attack() -> void:
	combo_state += 1

	match combo_state:
		1:
			_do_jab()
		2:
			_do_cross()
		3:
			_do_finisher()
			combo_state = 0

	# Reset combo after delay
	get_tree().create_timer(0.5).timeout.connect(func():
		combo_state = 0
	)
```

## Motion Input System API

### Core Functions

```gdscript
# Register a move
MotionInputManager.register_move(
	name: String,
	pattern: Array,
	callback: Callable,
	allowed_states: Array[String] = []
)

# Unregister a move
MotionInputManager.unregister_move(name: String)

# Get current stick position
var stick: Vector2 = MotionInputManager.get_stick_position()

# Get last direction
var dir: String = MotionInputManager.get_last_direction()

# Get input history
var history: Array[Dictionary] = MotionInputManager.get_input_history()

# Set player state (called by state machine)
MotionInputManager.set_player_state(state_name: String)

# Clear input buffer
MotionInputManager.clear_buffer()
```

### Signals

```gdscript
# Emitted when any motion pattern is detected
MotionInputManager.motion_detected.connect(_on_motion)

func _on_motion(motion_name: String) -> void:
	print("Detected: ", motion_name)

# Emitted when stick direction changes
MotionInputManager.direction_changed.connect(_on_direction_changed)

func _on_direction_changed(direction: String) -> void:
	print("New direction: ", direction)
```

## Debugging Your Moves

### Use Debug Overlay

```gdscript
# Enable in game
Press ~ key

# Shows:
# - Input history (see what's being registered)
# - Last detected motion (verify your pattern triggered)
# - Current state (check state restrictions)
```

### Add Debug Prints

```gdscript
func _on_my_move() -> void:
	print("MY MOVE TRIGGERED!")
	print("Current state: ", state_machine.get_state_name())
	print("Velocity before: ", velocity)

	# ... move logic ...

	print("Velocity after: ", velocity)
```

### Test Pattern Matching

```gdscript
# In unit tests
func test_my_pattern():
	var mgr = MotionInputManager
	mgr.input_buffer.clear()

	# Simulate inputs
	mgr._add_to_buffer("down")
	mgr._add_to_buffer("dr")
	mgr._add_to_buffer("right")

	# Check pattern
	assert_true(mgr._matches_pattern(["down", "dr", "right"]))
```

## Performance Considerations

### Buffer Management

- Buffer limited to 20 inputs (configurable)
- Old inputs auto-removed after 0.5s
- Cleared after successful move

### Pattern Matching Optimization

```gdscript
# System automatically sorts by pattern length
# Longer patterns checked first (prevents false matches)

# If you have many moves, consider:
# 1. Grouping by state
# 2. Using move priorities
# 3. Disabling unused moves dynamically
```

### Example: Dynamic Move Sets

```gdscript
var basic_moves_registered: bool = false
var advanced_moves_registered: bool = false

func unlock_advanced_moves() -> void:
	if advanced_moves_registered:
		return

	# Register complex moves only when unlocked
	MotionInputManager.register_move("ultimate",
		["down", "dr", "right", "down", "dr", "right"],
		_on_ultimate
	)
	advanced_moves_registered = true
```

## Common Patterns Library

Copy-paste these proven patterns:

```gdscript
# === MOBILITY ===
var jump: Array = ["up"]
var dash_forward: Array = ["right", "neutral", "right"]
var dash_back: Array = ["left", "neutral", "left"]
var roll_forward: Array = ["right", "down"]
var backdash: Array = ["left", "left"]

# === ATTACKS ===
var jab: Array = ["right"]
var strong: Array = ["down", "dr", "right"]
var uppercut: Array = ["down", "up"]
var sweep: Array = ["down", "dr"]

# === SPECIAL MOVES ===
var hadouken: Array = ["down", "dr", "right"]  # Quarter circle forward
var shoryuken: Array = ["right", "down", "dr"]  # Dragon punch
var sonic_boom: Array = ["left_charge", "right"]  # Charge move
var flash_kick: Array = ["down_charge", "up"]  # Charge kick

# === AERIAL ===
var air_dash: Array = ["right", "neutral", "right"]  # Same as ground, but airborne states
var dive_kick: Array = ["down"]
var air_grab: Array = ["down", "up"]

# === COMMAND GRABS ===
var grab: Array = ["right", "neutral", "down"]
var super_grab: Array = ["right", "down", "dr", "right"]

# === SUPERS ===
var level_1_super: Array = ["down", "dr", "right", "down", "dr", "right"]
var level_3_super: Array = ["left", "down", "left", "down", "right"]
```

## Testing Your Moves

Create unit tests in `tests/unit/`:

```gdscript
extends GutTest

func test_my_move_pattern():
	var mgr = MotionInputManager
	var callback_called = false

	mgr.register_move("test", ["down", "up"], func(): callback_called = true)

	mgr._add_to_buffer("down")
	mgr._add_to_buffer("up")
	mgr._check_motion_matches()

	assert_true(callback_called)

func test_state_restriction():
	var mgr = MotionInputManager
	var grounded: Array[String] = ["standing"]
	var called = false

	mgr.register_move("grounded_only", ["up"], func(): called = true, grounded)
	mgr.set_player_state("jumping")

	mgr._add_to_buffer("up")
	mgr._check_motion_matches()

	assert_false(called, "Should not trigger in air")
```

## Next Steps

1. Study `scripts/player/player.gd` for move registration examples
2. Experiment with patterns in debug mode
3. Create unit tests for your moves
4. Balance move properties (damage, speed, priority)
5. Add visual feedback (animations, particles, screen shake)

Happy developing! 🎮
