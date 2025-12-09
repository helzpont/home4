# Motion Input Reference

# Visual guide to all motion patterns in the game

## Cardinal Directions

```
        UP (↑)
         |
         |
LEFT (←)-+-→ RIGHT
         |
         |
      DOWN (↓)
```

## Diagonal Directions

```
    UL (↖)    UP (↑)    UR (↗)
         \     |     /
          \    |    /
LEFT (←)---NEUTRAL---→ RIGHT
          /    |    \
         /     |     \
    DL (↙)   DOWN (↓)   DR (↘)
```

## Motion Patterns

### 1. JUMP (Simple)

```
Pattern: [↑]

    START (neutral)
         |
         ↑ (up)
```

### 2. LIGHT ATTACK (Tap)

```
Pattern: [→] or [←]

    START (neutral)
         |
         → (forward)
```

### 3. HEAVY ATTACK (Quarter Circle)

```
Pattern: [↓] → [↘] → [→]

    START (neutral)
         |
         ↓ (down)
          \
           ↘ (down-right)
            \
             → (right)

Or mirror for left side:
[↓] → [↙] → [←]
```

### 4. DASH (Double Tap)

```
Pattern: [→] → [neutral] → [→]

    START (neutral)
         |
         → (right)
         |
    return to neutral
         |
         → (right again)
```

### 5. SUPER JUMP (Charge)

```
Pattern: [↓_charge] → [↑]

    START (neutral)
         |
         ↓ (hold down for 0.4s)
         |
    [CHARGING...]
         |
         ↑ (up)
```

### 6. AIR ATTACK (Airborne Only)

```
Pattern: [↓]
State Required: jumping or falling

    START (in air)
         |
         ↓ (down)

    Result: Dive attack
```

## Timing Windows

- **Input Window**: 0.5 seconds to complete a pattern
- **Charge Time**: 0.4 seconds holding a direction
- **Deadzone**: 0.3 (stick must move beyond this to register)
- **Diagonal Threshold**: 0.5 (both axes must be this strong)

## Direction Names in Code

When reading debug output or code:

- `right`, `left`, `up`, `down` = Cardinals
- `ur`, `ul`, `dr`, `dl` = Diagonals
- `neutral` = Stick in deadzone
- `{dir}_charge` = Charged direction (e.g., `down_charge`)

## Pattern Complexity Priority

The system checks more complex patterns first:

1. Longest patterns (most inputs) checked first
2. Shorter patterns checked after
3. Only ONE pattern triggers per motion

Example:

```
If input is: [↓] [↘] [→]

✓ Matches "Heavy Attack" [↓, ↘, →] - This triggers!
✗ Does NOT also match "Light Attack" [→]
```

## State-Based Restrictions

Some moves only work in specific states:

### Grounded Only

- Heavy Attack
- Dash
- Jump
- Super Jump

### Airborne Only

- Air Attack

### Universal (Any State)

- Light Attack
- Walking

## Creating Custom Patterns

Want to add your own moves? Use these building blocks:

### Simple (1 input)

```gdscript
["up"]           # Jump
["down"]         # Air attack
["right"]        # Light attack
```

### Medium (2-3 inputs)

```gdscript
["down", "up"]                    # Quick uppercut?
["right", "neutral", "right"]     # Dash
["left", "right"]                 # Spinning attack?
```

### Complex (4+ inputs)

```gdscript
["down", "dr", "right", "ur", "up"]    # Dragon punch!
["right", "down", "left", "up"]        # Full circle
```

### Charge Moves

```gdscript
["left_charge", "right"]    # Flash kick style
["down_charge", "up"]       # Super jump
```

## Visual Motion Execution

Press **~** to see the debug overlay with:

- Real-time stick position circle
- Input history trail
- Last detected motion name
- Current player state

This helps you understand:

1. What directions are being registered
2. If your motion timing is correct
3. Why a pattern might not be matching

## Practice Exercises

### Beginner

1. Walk left and right smoothly
2. Jump 10 times in a row
3. Perform 5 light attacks

### Intermediate

4. Execute 3 heavy attacks (quarter circles)
5. Dash across the screen
6. Land an air attack on an enemy

### Advanced

7. Perform a super jump
8. Chain: Jump → Air Attack → Land → Heavy Attack
9. Dash → Jump → Air Attack combo

## Fighting Game Terminology

If you're familiar with fighting games:

- **QCF** (Quarter Circle Forward) = ↓ ↘ → (Heavy Attack)
- **QCB** (Quarter Circle Back) = ↓ ↙ ← (Heavy Attack Left)
- **Charge** = Hold direction, then opposite (Super Jump)
- **Double Tap** = → neutral → (Dash)
- **DP** (Dragon Punch) = Not implemented, but could be: → ↓ ↘

This game uses **absolute directions** (not relative to facing), which simplifies things!
