# Quick Start Guide - Motion Platformer

## First Time Setup

1. **Open in Godot 4.x**

   - Launch Godot 4.3 or later
   - Click "Import" and select this folder
   - Let Godot import all assets

2. **Test the Game**
   - Press `F5` or click the "Run Project" button
   - The test level will load automatically

## Understanding the Controls

### Core Concept

This game uses **fighting game motion inputs** - all actions are performed by moving the analog stick in specific patterns. There are NO button presses!

### Basic Motions (Try These First)

#### 1. Walking

- Hold stick **left** or **right**
- Your character will walk in that direction

#### 2. Jump

- Flick stick **up** quickly
- This is the simplest motion - just push up!

#### 3. Light Attack

- Tap stick **forward** (right if facing right, left if facing left)
- Quick tap and release

### Advanced Motions (Once Comfortable)

#### 4. Heavy Attack (Quarter Circle)

- Roll the stick: **down → down-right → right** (like a Hadouken!)
- Or if facing left: **down → down-left → left**

#### 5. Dash (Double Tap)

- Tap **right**, return to **neutral**, tap **right** again quickly
- Or same with left

#### 6. Super Jump (Charge Move)

- Hold stick **down** for about half a second
- Then quickly push **up**
- You'll jump much higher!

#### 7. Air Attack

- While in the air (jumping or falling)
- Press stick **down**
- You'll dive down with an attack

## Debug Mode

Press **`~`** (tilde key, usually top-left of keyboard) to toggle debug mode.

### Debug Overlay Shows:

- **FPS Counter** - Performance monitoring
- **Stick Position** - Visual circle showing where stick is pointing
- **Input History** - Last 8 stick positions recorded
- **Last Motion** - What move was just detected
- **Player Health** - Current HP (3 max)
- **Player State** - standing, jumping, falling, etc.

### Keyboard Mode

If you don't have a controller:

1. Press **~** to open debug mode
2. Press **K** to enable keyboard mode
3. Use these keys to simulate stick directions:
   - **D** = Forward (right)
   - **A** = Back (left)
   - **Space** = Up
   - **S** = Down

#### Keyboard Motion Examples:

- **Jump**: Press Space
- **Heavy Attack**: Press S, D quickly in sequence
- **Dash**: Press D, release, press D again
- **Super Jump**: Hold S for 0.5 seconds, then press Space

## Game Objectives

### Survival

- You have **3 health points**
- Contact with green slimes deals **1 damage**
- After taking damage, you have 1 second of invincibility (use it!)
- At 0 health, game over → auto restarts after 2 seconds

### Combat

- Enemies patrol back and forth
- Attack them to defeat them (though hitboxes aren't fully implemented yet)
- Each defeated enemy = **100 points**

## Tips for Success

1. **Start Simple**

   - Master walking and jumping first
   - Get comfortable with the stick/keyboard controls

2. **Practice in Debug Mode**

   - Watch the input history to see what motions you're making
   - The stick visualizer helps you see deadzone vs active input

3. **Timing is Key**

   - Motions must be completed within **0.5 seconds**
   - Too slow and the pattern won't register

4. **Charge Moves**

   - Hold direction for **0.4 seconds** before releasing
   - Watch for the "\_charge" indicator in debug mode

5. **Use Invincibility**
   - After getting hit, you're invincible for 1 second
   - Use this time to escape or position yourself

## Common Issues

### "My motions aren't being detected"

- Make sure you're completing the motion within 0.5 seconds
- Check debug mode to see what directions are being registered
- Try exaggerating the motion (push stick fully in each direction)

### "Character won't jump"

- Jump only works when on the ground
- Check the State indicator in debug - must be "standing" or "crouching"

### "Dash isn't working"

- Double tap requires returning to neutral between taps
- Check input history - should see: right, neutral, right

### "Keyboard controls aren't responding"

- Make sure you enabled keyboard mode (K in debug mode)
- Check that "Keyboard Mode: ON" appears in debug overlay

## Next Steps

Once you're comfortable:

1. Try chaining motions together
2. Experiment with air attacks and landing combos
3. Master the charge moves for maximum jump height
4. Check out the code in `scripts/` to add your own moves!

## Adding Your Own Moves

Edit `scripts/player/player.gd` and add to `_register_moves()`:

```gdscript
# Example: Add a special move
MotionInputManager.register_move(
    "my_special",                      # Move name
    ["right", "down", "right"],        # Motion pattern
    _on_my_special,                    # Callback function
    ["standing"]                        # Allowed states (optional)
)
```

Then create the callback:

```gdscript
func _on_my_special() -> void:
    # Your move logic here
    velocity.x = 500
    velocity.y = -300
```

Have fun! 🎮✨
