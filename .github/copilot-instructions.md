# Copilot Instructions for hope4

## Project Overview

- **Type**: 2D Platformer with Fighting Game Motion Controls
- **Engine/Framework**: Godot 4.x
- **Language(s)**: GDScript
- **Art Style**: Pixel art (placeholder graphics until assets created)

## Core Concept

A single-stick platformer where all actions are performed through motion inputs (like fighting game commands). No button presses—movement and attacks are all gesture-based.

- **Simple motions** → Basic moves (walk, jump, light attack)
- **Complex motions** → Powerful moves (dashes, heavy attacks, special moves)
- **3 hits = game over** — Contact with enemies causes damage

## Architecture

- `scripts/` - Game logic and systems
  - `autoload/` - Global singletons (MotionInputManager, GameManager)
  - `player/` - Player character scripts
  - `enemies/` - Enemy AI and behaviors
  - `systems/` - Move definitions
  - `ui/` - Debug overlay scripts
- `scenes/` - Godot scene files (.tscn)
  - `entities/` - Player, enemies, interactive objects
  - `levels/` - Level scenes
  - `ui/` - HUD, debug overlays, menus
- `assets/` - Sprites, audio, and other resources

## Key Patterns

- **Motion Input System**: `MotionInputManager` (autoload) tracks stick position history and detects gestures
- **Relative Directions**: Uses fighting game notation (f/b/u/d) relative to player facing, not absolute (N/E/S/W)
- **Move Registry**: Moves are registered with motion patterns and callbacks
- **Debug Mode**: Toggle with `~` key to show input visualization and detected moves
- **Keyboard Mode**: Toggle with `K` in debug mode (D=forward, A=back, Space=up, S=down)
- **Signals**: Use `signal_name` snake_case naming
- **Scene structure**: Root node named after the file

## Motion Input Notation

Uses **absolute direction names** that match what the input buffer stores. The buffer records stick directions as:

- `"right"`, `"left"`, `"up"`, `"down"` - Cardinal directions
- `"ur"`, `"ul"`, `"dr"`, `"dl"` - Diagonal directions
- `"neutral"` - Stick in deadzone
- `"{direction}_charge"` - Charged direction (e.g., `"down_charge"`)

```gdscript
# Motion patterns are arrays of directional inputs
# Simple jump
["up"]

# Quarter circle forward (like a fireball)
["down", "dr", "right"]

# Quarter circle back (like a projectile)
["down", "dl", "left"]

# Double tap (dash)
["right", "neutral", "right"]

# Charge move (hold down, then up)
["down_charge", "up"]
```

### Charge Moves

Charge moves require holding a direction for `CHARGE_THRESHOLD` (0.4s). The pattern uses `{direction}_charge`:

```gdscript
# Super jump: hold down, then up
["down_charge", "up"]

# Flash kick: hold back, then forward
["left_charge", "right"]
```

## Player State Machine

The player has a `PlayerStateMachine` that tracks orientation (not actions). Moves can specify which states they're allowed in.

### Orientation States

- `standing` - On ground, neutral position
- `crouching` - On ground, holding down
- `jumping` - Rising in air (velocity.y < 0)
- `falling` - Descending in air (velocity.y >= 0)
- `landing` - Brief state when touching ground from air (3 frames)
- `hitstun` - Taking damage, cannot act

### Registering State-Specific Moves

```gdscript
# Grounded-only move (jump, heavy attack)
var grounded_states: Array[String] = ["standing", "crouching"]
MotionInputManager.register_move("jump", ["u"], _on_jump, grounded_states)

# Airborne-only move (air special, dive kick)
var airborne_states: Array[String] = ["jumping", "falling"]
MotionInputManager.register_move("air_special", ["d", "db", "b"], _on_air_special, airborne_states)

# Universal move (works in any state) - leave states empty
MotionInputManager.register_move("light_attack", ["d", "df", "f"], _on_light_attack)
```

### State Machine API

```gdscript
# Get current state
player.get_state_machine().get_state()        # Returns PlayerStateMachine.State enum
player.get_state_machine().get_state_name()   # Returns "standing", "jumping", etc.

# Query helpers
player.get_state_machine().is_grounded()      # standing, crouching, or landing
player.get_state_machine().is_airborne()      # jumping or falling
player.get_state_machine().can_act()          # not in hitstun
```

## Controls

### Stick/Analog Controls (default)

- Hold left/right to walk
- Motion inputs for all actions

### Keyboard Mode (toggle with K in debug)

- `D` = forward
- `A` = back
- `Space` = up (jump)
- `S` = down

## Build & Run

```bash
# Run the project
godot --path .

# Run with debug overlay enabled
godot --path . -- --debug-input

# Run headless (for CI)
godot --headless --path .
```

## Important Files

- `project.godot` - Project configuration
- `scripts/autoload/motion_input_manager.gd` - Core input detection system
- `scripts/autoload/game_manager.gd` - Global game state
- `scripts/player/player.gd` - Player controller
- `scripts/player/player_state_machine.gd` - Player orientation state machine
- `scripts/systems/move_definition.gd` - Move resource class

## Debug Mode

Press `~` to toggle debug overlay showing:

- FPS counter
- Current stick position (visual + numeric)
- Input history trail
- Last detected motion
- Current move being executed
- Player health
- Keyboard mode status

Debug hotkeys:

- `K` - Toggle keyboard mode
- `H` - Toggle hitbox visualization

## Testing

Uses the [GUT (Godot Unit Test)](https://github.com/bitwes/Gut) framework.

### Test Structure

- `tests/unit/` - Unit tests for isolated components
- `tests/integration/` - Integration tests for system interactions

### Running Tests

```bash
# Run all tests
godot --headless -s addons/gut/gut_cmdln.gd

# Run specific test file
godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/unit/test_motion_input_manager.gd

# Run tests matching a pattern
godot --headless -s addons/gut/gut_cmdln.gd -gtest=test_motion

# Run with verbose output
godot --headless -s addons/gut/gut_cmdln.gd -glog=3
```

### Test Coverage

The motion input system is the core mechanism and has comprehensive tests:

- **Direction detection**: Stick-to-direction conversion, deadzone handling
- **Relative directions**: f/b/u/d conversion based on facing direction
- **Pattern matching**: Simple patterns, complex sequences, partial matches
- **Move registration**: Priority handling, callback execution
- **Keyboard mode**: Input simulation for keyboard controls
- **Edge cases**: Buffer clearing, rapid inputs, neutral positions

### Writing Tests

Test files must:

- Be in `tests/unit/` or `tests/integration/`
- Extend `GutTest`
- Have filenames prefixed with `test_`
- Have test functions prefixed with `test_`

```gdscript
extends GutTest

func before_each():
    # Setup before each test
    pass

func after_each():
    # Cleanup after each test
    pass

func test_example():
    assert_eq(1 + 1, 2, "Math should work")
```

## Notes for AI Agents

- All player actions use motion inputs—-never add button-based controls
- Motion detection uses a buffer of recent inputs with timing windows
- Directions are ABSOLUTE (right/left/up/down, not f/b/u/d relative notation)
- When adding new moves, register them in `PlayerWarriorController._register_moves()` using absolute direction names
- Prefer composition over inheritance for game entities
- Enemies must be added to the "enemies" group for contact damage to work
- Player has 3 health, contact with enemies = 1 damage
- Run tests after making changes to motion input system
