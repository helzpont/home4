# Motion Platformer - Fighting Game Style Controls

A 2D platformer built in Godot 4.x that uses **fighting game motion inputs** for all actions. No button presses—everything is controlled through stick/analog movements!

The game balances platforming and fighting to give a natural feel for both, sometimes at the same time. Level will throw a mix of platforming sections and fighting sections, at first to demonstrate how different moves can be used for each. Bosses will provide unique combinations of challenge types.

Since there is only 1 source of input, difficulty can be increased by forcing the player to do more things in a short period of time or a longer sequence. On the other side of the coin, they only have to learn motions, and with one input, they'll naturally discover combos and tricks.

Ultimately, players will be able to navigate a challenging section of platforming that will drop them right into the middle of combat, where they can use the same moves effectively in both situations.

## Controls

### Using a Controller (Recommended)

- **Move left/right**: Hold stick in that direction
- **Jump**: Flick stick up
- **Light Attack**: Tap stick forward (→) or back (←)
- **Heavy Attack**: Quarter circle forward (↓ ↘ →) or back (↓ ↙ ←)
- **Dash**: Double tap forward (→ neutral →) or back (← neutral ←)
- **Super Jump**: Hold down for 0.4s, then up (↓_charge ↑)
- **Air Attack**: Press down while airborne

### Keyboard Mode (For Testing)

Press **K** in debug mode to toggle keyboard controls:

- **D** = Forward
- **A** = Back
- **Space** = Up (Jump)
- **S** = Down

### Debug Mode

Press **`~`** (tilde) to toggle debug overlay showing:

- FPS counter
- Stick position visualizer
- Input history
- Last detected motion
- Player health and state
- Keyboard mode status

## Game Rules

- **3 hits and you're out** - Contact with enemies deals 1 damage
- **Enemies patrol** - Green slimes walk back and forth
- **Score points** - Defeat enemies for 100 points each

## Motion Input Patterns

The game uses a sophisticated motion detection system inspired by fighting games:

### Simple Motions

- **Up** (`["up"]`) - Jump
- **Forward/Back tap** (`["right"]` or `["left"]`) - Light attack

### Complex Motions

- **Quarter Circle** (`["down", "dr", "right"]`) - Heavy attack (like Hadouken)
- **Double Tap** (`["right", "neutral", "right"]`) - Dash
- **Charge Move** (`["down_charge", "up"]`) - Super jump (hold 0.4s)

### Directional System

Uses absolute directions:

- **Cardinals**: `right`, `left`, `up`, `down`
- **Diagonals**: `ur`, `ul`, `dr`, `dl`
- **Neutral**: Stick in deadzone

## Architecture

### Core Systems

- **MotionInputManager** - Global autoload that tracks stick position and detects motion patterns
- **GameManager** - Handles health, score, and game state
- **PlayerStateMachine** - Tracks player orientation (standing, jumping, falling, etc.)

### Player Character

- Uses `CharacterBody2D` with motion-based controls
- Registers moves with specific motion patterns
- State-based move filtering (ground-only, air-only, etc.)

### Enemy AI

- Simple patrol behavior
- Deals contact damage to player
- Can be defeated (though hitboxes not fully implemented yet)

## Project Structure

```
hope5/
├── assets/               # Sprites, audio, tilesets
├── scenes/
│   ├── entities/        # Player, enemies
│   ├── levels/          # Game levels
│   └── ui/              # Debug overlay, HUD
└── scripts/
    ├── autoload/        # Global singletons
    ├── player/          # Player controller and state machine
    ├── enemies/         # Enemy AI
    └── ui/              # UI scripts
```

## Running the Game

1. Open the project in Godot 4.x
2. Press **F5** to run
3. Press **~** to toggle debug mode
4. Use analog stick or keyboard mode to play

## Future Enhancements

- [ ] Implement attack hitboxes
- [ ] Add more enemy types
- [ ] Create additional levels
- [ ] Add sound effects and music
- [ ] Implement combo system
- [ ] Add more complex motion patterns
- [ ] Create boss encounters
- [ ] Add particle effects for attacks

## Technical Details

### Motion Detection

- Buffer size: 20 inputs
- Input window: 0.5 seconds
- Deadzone: 0.3
- Charge threshold: 0.4 seconds
- Diagonal threshold: 0.5

### Physics

- Gravity: 980.0
- Walk speed: 200
- Jump velocity: -400
- Dash speed: 400

Enjoy the unique control scheme! 🎮
