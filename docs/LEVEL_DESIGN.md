# Hope5 Level Design Framework

Based on the Smith, Cha & Whitehead framework for 2D platformer analysis, adapted for Hope5's motion-input mechanics.

## Overview

Hope5 is a **motion-input platformer** where all actions are performed through fighting-game style stick gestures. This fundamentally changes how we think about rhythm and challenge compared to traditional button-based platformers.

---

## Part 1: Level Components

### 1.1 The Avatar

The player character has unique movement abilities tied to motion inputs:

#### Basic Movement

| Action      | Motion Input             | Properties                      |
| ----------- | ------------------------ | ------------------------------- |
| Walk        | Hold LEFT/RIGHT          | 200 speed                       |
| Sprint      | Dash + hold direction    | 350 speed (requires dash first) |
| Jump        | UP (or UP_LEFT/UP_RIGHT) | 400 velocity                    |
| Crouch      | DOWN                     | Stops movement                  |
| Crouch Walk | DOWN_LEFT/DOWN_RIGHT     | 100 speed (50%)                 |

#### Dash Moves

| Action   | Motion Input                  | Properties                            |
| -------- | ----------------------------- | ------------------------------------- |
| Dash     | RIGHT → NEUTRAL → RIGHT       | 400 speed, 0.2s, grounded only        |
| Air Dash | RIGHT → NEUTRAL → RIGHT (air) | 350 speed, 0.15s, once per jump       |
| Slide    | LEFT_CHARGE → RIGHT           | 450 speed, 0.3s, low profile + attack |

#### Jump Moves

| Action        | Motion Input                   | Properties                     |
| ------------- | ------------------------------ | ------------------------------ |
| Super Jump    | DOWN_CHARGE → UP               | 600 velocity (1.5x normal)     |
| Rising Attack | RIGHT → DOWN → DOWN_RIGHT → UP | Jump + upward attack, anti-air |
| Dive Kick     | DOWN_RIGHT (while airborne)    | Diagonal dive + attack         |

#### Attack Moves

| Action       | Motion Input              | Properties                       |
| ------------ | ------------------------- | -------------------------------- |
| Light Attack | DOWN → DOWN_RIGHT → RIGHT | Quarter circle, 1 damage         |
| Heavy Attack | RIGHT → DOWN → DOWN_RIGHT | Dragon punch, 2 damage, grounded |
| Air Attack   | DOWN (while airborne)     | Straight down dive, 1 damage     |

#### Wall Moves

| Action     | Motion Input              | Properties                                     |
| ---------- | ------------------------- | ---------------------------------------------- |
| Wall Hang  | Hold toward wall (in air) | Slow descent (50 speed), cling to wall         |
| Wall Jump  | Press AWAY from wall      | 300 horizontal + 350 vertical, resets air dash |
| Wall Climb | UP (while wall hanging)   | Climb up briefly (0.3s, -200 velocity)         |
| Wall Drop  | DOWN (while wall hanging) | Release wall, fall normally                    |

---

### Move Applications: Combat vs Platforming

Each move serves dual purposes in combat and platforming:

#### Dash (RIGHT → NEUTRAL → RIGHT)

- **Combat**: Close distance quickly, escape danger, position for attacks
- **Platforming**: Cross gaps too wide for walking, build speed for sprint sections
- **Chains into**: Sprint (hold direction), attacks

#### Air Dash (RIGHT → NEUTRAL → RIGHT in air)

- **Combat**: Escape aerial threats, reposition mid-jump, cross over enemies
- **Platforming**: Extend horizontal reach, correct failed jumps, reach distant platforms
- **Limitation**: Once per jump (resets on landing)

#### Slide (LEFT_CHARGE → RIGHT)

- **Combat**: Attack while moving, approach low, dodge high attacks
- **Platforming**: Pass under low obstacles, fast traversal with attack protection
- **Unique**: Low profile hitbox, can go under barriers

#### Super Jump (DOWN_CHARGE → UP)

- **Combat**: Escape ground threats, position for dive kick
- **Platforming**: Reach high platforms, vertical level traversal
- **Requires**: 0.4s charge time—need safe space to prepare

#### Rising Attack (RIGHT → DOWN → DOWN_RIGHT → UP)

- **Combat**: Anti-air, catch enemies above, launches enemies upward
- **Platforming**: Vertical traversal + attack combo, clear enemies while ascending
- **Complex input**: High commitment, high reward

#### Dive Kick (DOWN_RIGHT in air)

- **Combat**: Fast aerial approach, hit grounded enemies, pressure tool
- **Platforming**: Fast descent to platforms, diagonal movement option
- **Ends on**: Landing (automatically cancels)

#### Wall Hang (Hold toward wall in air)

- **Combat**: Escape ground-based enemies, reposition for aerial attacks
- **Platforming**: Essential for vertical traversal, extend jump reach via walls
- **Passive**: Just hold toward the wall—no special input needed

#### Wall Jump (Press AWAY from wall)

- **Combat**: Escape corner pressure, cross over enemies, gain height for dive kick
- **Platforming**: Climb vertical shafts, reach otherwise impossible platforms
- **Resets**: Air dash is reset, allowing wall jump → air dash combos

#### Wall Climb (UP while wall hanging)

- **Combat**: Quickly ascend to escape or reach elevated enemies
- **Platforming**: Gain extra height on a wall, reach ledges just out of reach
- **Duration**: Brief climb (0.3s), then transitions to jump/fall

#### Wall Drop (DOWN while wall hanging)

- **Combat**: Fake out enemies expecting wall jump, descend quickly
- **Platforming**: Controlled descent, drop to lower platforms

---

### Combo System

Players can discover **combo routes** where one move flows into another with shortened inputs. These reward skilled players with faster, more fluid gameplay.

#### Dash → Rising Attack

- **Normal inputs**: `R,N,R` (dash) then `R,D,DR,U` (rising attack) = 7 inputs
- **Combo shortcut**: `R,N,R` (dash) then `D,DR,U` = 6 inputs
- **Window**: 0.5s after dash starts
- **Use case**: Close distance then immediately anti-air, or launch for aerial follow-up

#### Slide → Light Attack

- **Normal inputs**: `L_charge,R` (slide) then `D,DR,R` (light) = 5 inputs
- **Combo shortcut**: `L_charge,R` (slide) then `D,DR` = 4 inputs
- **Window**: 0.6s after slide starts
- **Use case**: Low approach under projectiles, cancel into attack for pressure

#### Light Attack → Jump

- **Normal inputs**: `D,DR,R` (light) then `U` (jump) = 4 inputs
- **Combo shortcut**: Same, but jump has boosted height during combo window
- **Window**: 0.6s after light attack starts
- **Use case**: Pop-up combo—hit enemy, jump to follow with air attack or dive kick

#### Full Combo Example: Slide → Light Attack → Jump → Dive Kick

1. `LEFT_CHARGE, RIGHT` - Slide under obstacle/attack
2. `DOWN, DOWN_RIGHT` - Cancel slide into light attack (combo shortcut)
3. `UP` - Boosted jump for follow-up (combo shortcut)
4. `DOWN_RIGHT` - Dive kick to finish

This 5-input combo deals 3 damage and covers significant ground!

---

**Design Implications:**

- Motion inputs take TIME to execute (0.2-0.4s for complex motions)
- Charge moves require HOLDING a direction (0.4s minimum)
- Players can't instantly react—challenge must account for input execution time
- Sprint requires a dash first, creating commitment to direction
- Air dash gives one "second chance" per jump for platforming mistakes
- **Combos reward mastery**: Players who learn combo routes can move faster and deal more damage
- **Combo windows are generous**: 0.5-0.6s windows allow deliberate play, not frame-perfect execution

### 1.2 Platforms

Surfaces the player can safely traverse.

**Platform Types for Hope5:**

- **Ground** - Standard floor tiles
- **Floating platforms** - Elevated surfaces requiring jumps
- **Moving platforms** - Require timing with motion inputs
- **Charge platforms** - Positioned to encourage charge buildup while waiting
- **Sprint ramps** - Long stretches rewarding maintained sprint

**Platform Properties:**

- Size (width affects landing difficulty)
- Height difference from previous platform
- Gap width to next platform
- Safe zones (places to charge or plan next motion)

### 1.3 Obstacles

Objects that damage the player (3 hits = death).

**Obstacle Types:**

- **Static hazards** - Spikes, pits (test precision)
- **Enemies** - Slimes, moving threats (test timing + combat)
- **Timed hazards** - Fireballs, crushers (test rhythm)

**Key Consideration:** Since attacks require motion inputs, players need SPACE and TIME to execute attack patterns. A charging enemy leaves no time for a quarter-circle motion.

### 1.4 Movement Aids

Objects that enhance traversal beyond walking/jumping.

**Movement Aids for Hope5:**

- **Springs** - Instant vertical boost
- **Dash pads** - Auto-trigger dash without motion input
- **Charge zones** - Visual areas indicating "charge here"
- **Walls** - Boundaries that prevent falling off level

### 1.5 Collectible Items

Rewards for exploration and skill.

**Collectible Types:**

- **Health pickups** - Restore lost hearts
- **Score items** - Points/coins
- **Power-ups** - Enhance abilities
- **Secret tokens** - Hidden rewards for exploration

**Placement Principles:**

- Place collectibles along OPTIMAL motion paths
- Reward successful complex motions (e.g., coins at apex of super jump)
- Guide players through level with visual breadcrumbs
- Compensate risk with reward (dangerous jump = valuable item)

### 1.6 Triggers

Interactive elements that change level state.

**Trigger Types:**

- **Switches** - Activate platforms, open doors
- **Checkpoints** - Save progress
- **Portals/Pipes** - Transport to other cells

---

## Part 2: Structural Framework

### 2.1 Rhythm Groups

A **rhythm group** is a non-overlapping set of components that encapsulates an area of challenge. In Hope5, rhythm is defined by the MOTION INPUTS the player must execute.

#### Defining Rhythm Groups

A rhythm group begins and ends at **cadence points**—places where:

- The player's input rhythm significantly changes
- There's a safe moment to rest and plan
- A charge can be built up
- The pattern of required motions shifts

#### Motion Rhythm Categories

| Rhythm Type        | Description                | Example                |
| ------------------ | -------------------------- | ---------------------- |
| **Walking rhythm** | Simple left/right holding  | Traversing flat ground |
| **Jump rhythm**    | Repeated UP inputs         | Platform hopping       |
| **Combat rhythm**  | Attack motion patterns     | Enemy gauntlet         |
| **Charge rhythm**  | Hold → release patterns    | Super jump sequences   |
| **Sprint rhythm**  | Dash + sustained direction | Speed sections         |
| **Mixed rhythm**   | Alternating motion types   | Complex challenges     |

#### Example Rhythm Group Analysis

```
[CHARGE ZONE] → [PLATFORM] → [ENEMY] → [PLATFORM] → [SAFE ZONE]
     ↓              ↓           ↓           ↓            ↓
  Hold DOWN      Jump UP    QCF Attack   Jump UP     Rest/Charge
   (0.4s)                   (0.3s)
```

This rhythm group requires:

1. Charge buildup (pause in movement)
2. Super jump execution
3. Mid-air attack timing
4. Landing precision
5. Ends at safe zone (cadence)

### 2.2 Cells

A **cell** is a section of linear gameplay containing one or more rhythm groups. Cells are connected by portals.

**Cell Design Principles:**

- Each cell should have a clear PURPOSE (combat, platforming, exploration)
- Cells should be completable in 10-30 seconds
- Include at least one safe zone between cells
- Difficulty should escalate within a cell, then reset at cell boundary

### 2.3 Portals

**Portals** are transition points between cells, representing:

- Forks in the path (player choice)
- Secret area entrances
- Vertical transitions (pipes, doors)
- Multiple routes through the level

---

## Part 3: Hope5 Design Process

### Step 1: Define Level Goals

Before placing any components, answer:

1. **What motion inputs should this level teach/test?**

   - Early levels: Single directions, basic jump
   - Mid levels: Charge moves, dashes
   - Late levels: Complex motion chains, sprint combat

2. **What's the primary challenge type?**

   - Platforming precision
   - Combat encounters
   - Time pressure
   - Exploration

3. **What's the pacing?**
   - Fast (sprint-focused)
   - Measured (charge-focused)
   - Mixed

### Step 2: Sketch Cell Structure

Draw a rough layout showing:

- Cell boundaries
- Portal connections
- Primary path vs. optional paths
- Secret areas

```
Example Level Structure:

[CELL A: Tutorial] ──portal──> [CELL B: Combat] ──portal──> [CELL C: Platforming]
                                    │
                                    └──secret──> [CELL D: Bonus]
```

### Step 3: Design Rhythm Groups

For each cell, break down into rhythm groups:

1. **Identify the INPUT SEQUENCE** players must execute
2. **Place platforms** to support those motions
3. **Add obstacles** that test timing within the rhythm
4. **Insert collectibles** that reward optimal execution
5. **Create safe zones** at cadence points

### Step 4: Calibrate Difficulty

Use the **Motion Execution Time** (MET) rule:

| Motion     | Minimum Time | Safe Buffer |
| ---------- | ------------ | ----------- |
| Walk       | Instant      | N/A         |
| Jump       | ~0.1s        | +0.2s       |
| Dash       | ~0.3s        | +0.3s       |
| Charge     | 0.4s         | +0.2s       |
| QCF Attack | ~0.3s        | +0.3s       |
| DP Attack  | ~0.4s        | +0.4s       |

**Always give players MET + Safe Buffer** to execute motions before consequences.

### Step 5: Place Rewards

Follow the **Risk-Reward Principle**:

- Higher risk = better reward
- Complex motion required = visible reward beforehand
- Failed attempts = consolation prize nearby
- Secret paths = best rewards

### Step 6: Playtest & Iterate

Test each rhythm group in isolation:

- Can the motions be executed in time?
- Is the rhythm learnable?
- Are safe zones sufficient for planning?
- Does difficulty feel fair?

---

## Part 4: Motion-Specific Design Patterns

### Pattern: Charge Platform

A platform positioned to encourage charging while waiting.

```
                    [HIGH PLATFORM]
                          ↑
                      super jump
                          ↑
[START] ─────────── [CHARGE ZONE]
                    (visual indicator)
```

**Implementation:** Place player where DOWN can be held while watching the target. Height requires super jump.

### Pattern: Dash Commitment

Force player to commit to a direction through dash.

```
[PLATFORM] ──dash──> [GAP] ──sprint──> [ENEMY] ──attack──> [SAFE]
```

**Implementation:** Gap too wide for normal jump, enemy requires attack while maintaining sprint momentum.

### Pattern: Combat Arena

Enclosed space for enemy encounters.

```
    ┌─────────────────────────────┐
    │  [E]       [E]       [E]    │
    │                             │
    │         [PLAYER]            │
    │                             │
    │  [E]       [E]       [E]    │
    └─────────────────────────────┘
```

**Implementation:** Walls prevent escape, enemies approach from multiple angles, space allows motion input execution.

### Pattern: Vertical Climb

Super jump sequence ascending through the level.

```
    [TOP]
      ↑
  [PLAT] ← charge zone
      ↑
  [PLAT] ← charge zone
      ↑
  [PLAT] ← charge zone
      ↑
  [START]
```

**Implementation:** Each platform allows charging before next super jump. Height differences require super jump, not normal jump.

### Pattern: Sprint Gauntlet

Long horizontal stretch rewarding maintained sprint.

```
[START] ──dash──> [SPRINT ZONE with gaps and enemies] ──> [FINISH with bonus]
```

**Implementation:** Gaps jumpable at sprint speed, enemies defeatable with maintained momentum. Breaking sprint means losing bonus.

---

## Part 5: Level Difficulty Guidelines

### Tutorial Levels (World 1)

- Focus on ONE motion type per rhythm group
- Long safe zones between challenges
- Forgiving platform sizes
- Visual indicators for charge zones
- No time pressure
- Health pickups frequent

### Intermediate Levels (World 2-3)

- Combine 2-3 motion types per rhythm group
- Moderate safe zones
- Standard platform sizes
- Some time pressure (enemies, moving platforms)
- Health pickups at cell boundaries

### Advanced Levels (World 4+)

- Full motion vocabulary required
- Brief safe zones
- Small/moving platforms
- Constant time pressure
- Health pickups as rewards only
- Multiple paths with difficulty variance

---

## Appendix: Component Checklist

When designing a level, verify:

### Platforms

- [ ] Sizes appropriate for motion execution time
- [ ] Heights reachable with available jump types
- [ ] Safe zones at rhythm group boundaries
- [ ] Charge zones clearly indicated

### Obstacles

- [ ] Damage avoidable with proper motion timing
- [ ] Attack motions have space to execute
- [ ] Not overwhelming (remember: 3 hits = death)
- [ ] Variety in obstacle types

### Rewards

- [ ] Placed along optimal paths
- [ ] Difficulty matches reward value
- [ ] Guide player through level
- [ ] Secret areas have discoverable hints

### Structure

- [ ] Clear cell boundaries
- [ ] Portals offer meaningful choice
- [ ] Rhythm groups have identifiable cadences
- [ ] Difficulty escalates appropriately

---

## References

- Smith, G., Cha, M., & Whitehead, J. (2008). A Framework for Analysis of 2D Platformer Levels. _Proceedings of the 2008 ACM SIGGRAPH Symposium on Video Games_.
- Compton, K., & Mateas, M. (2006). Procedural Level Design for Platform Games.
- Nicollet, V. (2004). Difficulty in Dexterity-Based Platform Games.
