# ADR 001: Input Buffer Implementation

## Status

**Accepted** - December 2024

## Context

The motion input system uses a buffer to track recent stick directions for pattern matching (quarter circles, charge moves, double taps, etc.). We needed to decide between two implementations:

1. **Dynamic Array (current)**: Standard GDScript array with push/pop operations
2. **Circular Buffer**: Fixed-size buffer with head/tail pointers and sliding window

## Decision

We chose to keep the **dynamic array implementation** with explicit combo state tracking.

## Rationale

### Performance Considerations

The circular buffer would provide O(1) operations vs O(n) for the dynamic array's `pop_front()` and `remove_at()`. However:

- The buffer is small (20 elements max)
- Operations happen at most once per frame
- The performance difference is negligible in practice

### Combo System Design

The key architectural difference is how combos work:

**Circular Buffer Approach:**

- Keep full input history in a sliding window
- Pattern matching looks back through recent inputs
- Combos emerge "naturally" from overlapping input sequences
- Harder to control which combos exist—any overlapping sequence could trigger

**Explicit Combo State Approach (chosen):**

- Clear buffer after each successful move
- Track `combo_state` variable to enable shortened follow-up inputs
- Deliberately define which moves chain into which
- Easier to balance and design around specific combo routes

### Why Explicit Combos Are Better for This Game

1. **Design Control**: We can precisely define combo routes (Dash → Rising Attack, Slide → Light Attack → Jump)
2. **Discoverability**: Players learn specific combos rather than stumbling into accidental chains
3. **Balance**: Easier to tune damage/timing when combos are explicit
4. **Debugging**: Clear state machine is easier to debug than emergent buffer behavior
5. **Intentionality**: Fighting games traditionally have deliberate combo systems, not freeform input chaining

## Consequences

### Positive

- Simple, readable implementation
- Explicit control over combo routes
- Easy to add/remove specific combos
- Clear mental model for players to learn

### Negative

- Combo moves require duplicate registration (normal + combo variants)
- `combo_state` and `combo_timer` add state to track
- Can't easily support "freeform" input chaining if desired later

### Neutral

- Buffer still uses time-based expiration (`INPUT_WINDOW = 0.8s`)
- Pattern matching uses subsequence search (allows sloppy inputs)

## Alternatives Considered

### Circular Buffer with Combo Marker

Instead of clearing the buffer, mark the position where the last move was detected. Pattern matching for combos would start from this marker, allowing input overlap.

**Why rejected**: More complex indexing logic, and the explicit combo system gives us the design control we want.

### Hybrid Approach

Use circular buffer internally but still clear on move detection for non-combo moves.

**Why rejected**: Added complexity without clear benefit over the simpler dynamic array.

## Future Considerations

If we later want:

- **Freeform combos**: Revisit circular buffer with sliding window
- **Input replay/recording**: Circular buffer would be useful for storing longer history
- **Performance issues**: Profile first—unlikely to be the bottleneck

## References

- `scripts/autoload/motion_input_manager.gd` - Current implementation
- `scripts/player/player.gd` - Combo state tracking (`combo_state`, `combo_timer`)
- `docs/LEVEL_DESIGN.md` - Combo system documentation
