extends CharacterBody2D
## Player controller with motion-based input
## All movement and attacks use fighting game motion patterns

const WALK_SPEED: float = 200.0
const SPRINT_SPEED: float = 350.0
const JUMP_VELOCITY: float = -400.0
const AIR_CONTROL: float = 0.7
const DASH_SPEED: float = 400.0
const DASH_DURATION: float = 0.2
const AIR_DASH_SPEED: float = 350.0
const AIR_DASH_DURATION: float = 0.15
const DIVE_KICK_SPEED: Vector2 = Vector2(200.0, 400.0)
const SLIDE_SPEED: float = 450.0
const SLIDE_DURATION: float = 0.3

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var facing_right: bool = true

# Combat
var is_attacking: bool = false
var attack_timer: float = 0.0
const ATTACK_DURATION: float = 0.3
var current_damage: int = 1
var current_knockback: Vector2 = Vector2(150, -100)

# Dash
var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_direction_right: bool = true # Direction of current dash

# Air Dash
var is_air_dashing: bool = false
var air_dash_timer: float = 0.0
var has_air_dashed: bool = false # Reset on landing

# Slide
var is_sliding: bool = false
var slide_timer: float = 0.0

# Dive Kick
var is_dive_kicking: bool = false

# Sprint
var is_sprinting: bool = false

# Combo System - allows shortened inputs after certain moves
const COMBO_WINDOW: float = 0.3 # Time window to input combo follow-up
var combo_state: String = "" # Current combo enabler ("dash", "slide", "light_attack", etc.)
var combo_timer: float = 0.0

# Coyote Time & Jump Buffer
const COYOTE_TIME: float = 0.1
var coyote_timer: float = 0.0
const JUMP_BUFFER_TIME: float = 0.1
var jump_buffer_timer: float = 0.0

# Hitstun
var is_in_hitstun: bool = false
var hitstun_timer: float = 0.0
const HITSTUN_DURATION: float = 0.5

# Invincibility frames after hit
var is_invincible: bool = false
var invincible_timer: float = 0.0
const INVINCIBLE_DURATION: float = 1.0

# Wall mechanics
const WALL_SLIDE_SPEED: float = 50.0 # Slow descent while wall hanging
const WALL_CLIMB_SPEED: float = -200.0 # Upward velocity when climbing
const WALL_CLIMB_DURATION: float = 0.3 # How long wall climb lasts
const WALL_JUMP_VELOCITY: Vector2 = Vector2(300.0, -450.0) # Jump away from wall
var is_wall_climbing: bool = false
var wall_climb_timer: float = 0.0
var wall_direction: int = 0 # -1 = wall on left, 1 = wall on right, 0 = no wall

@onready var state_machine: Node = $PlayerStateMachine
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var health_bar: HBoxContainer = $HealthBar
@onready var hitbox: Area2D = $Hitbox
@onready var jump_sound: AudioStreamPlayer2D = $JumpSound
@onready var attack_sound: AudioStreamPlayer2D = $AttackSound
@onready var hurt_sound: AudioStreamPlayer2D = $HurtSound
@onready var wall_raycast_right: RayCast2D = $WallRaycastRight
@onready var wall_raycast_left: RayCast2D = $WallRaycastLeft

func _ready() -> void:
	add_to_group("player")
	# Clear any stale moves from previous instances
	MotionInputManager.clear_registered_moves()
	_register_moves()
	
	# Connect to damage signals
	GameManager.player_health_changed.connect(_on_health_changed)
	GameManager.player_died.connect(_on_player_died)
	
	# Setup hitbox
	if hitbox:
		hitbox.monitoring = false
		hitbox.monitorable = false
		hitbox.body_entered.connect(_on_hitbox_body_entered)

func _physics_process(delta: float) -> void:
	# Update timers
	_update_timers(delta)
	
	# Update state machine
	state_machine.update_state(delta)
	
	# If dead, do nothing else
	if state_machine.current_state == state_machine.State.DEATH:
		_update_sprite()
		return
	
	# Apply gravity (unless in air dash or dive kick)
	if not is_on_floor():
		if not is_air_dashing:
			velocity.y += gravity * delta
		coyote_timer -= delta
	else:
		coyote_timer = COYOTE_TIME
		# Reset air dash on landing
		has_air_dashed = false
		# End dive kick on landing
		if is_dive_kicking:
			is_dive_kicking = false
			is_attacking = false
			if hitbox:
				hitbox.monitoring = false
		
	# Handle jump buffer
	if jump_buffer_timer > 0:
		jump_buffer_timer -= delta
		if (is_on_floor() or coyote_timer > 0) and not is_attacking and not is_in_hitstun:
			_perform_jump()
	
	# Handle movement (if not in special move states)
	if not is_in_hitstun and not is_attacking and not is_dashing and not is_air_dashing and not is_sliding:
		_handle_movement()
	
	# Apply dash velocity (grounded)
	if is_dashing:
		velocity.x = DASH_SPEED if dash_direction_right else -DASH_SPEED
		velocity.y = 0
	
	# Apply air dash velocity
	if is_air_dashing:
		velocity.x = AIR_DASH_SPEED if facing_right else -AIR_DASH_SPEED
		velocity.y = 0
	
	# Apply slide velocity
	if is_sliding:
		velocity.x = SLIDE_SPEED if facing_right else -SLIDE_SPEED
	
	# Apply wall climb velocity
	if is_wall_climbing:
		velocity.y = WALL_CLIMB_SPEED
		velocity.x = 0 # Stick to wall during climb
	
	# Apply wall hang physics (slow descent)
	if state_machine.is_on_wall() and not is_wall_climbing:
		velocity.y = min(velocity.y, WALL_SLIDE_SPEED)
	
	# Update wall direction detection
	_update_wall_detection()
	
	move_and_slide()
	
	# Check for enemy contact
	_check_enemy_contact()
	
	# Update sprite
	_update_sprite()

func _register_moves() -> void:
	# Grounded moves
	var grounded_states: Array[String] = ["standing", "crouching"]
	# Jump allowed states (includes falling for coyote time/buffering)
	var jump_states: Array[String] = ["standing", "crouching", "falling", "landing", "jumping"]
	var Dir = MotionInputManager.Direction
	
	# Jump - up input (including diagonals for more responsive jumping)
	MotionInputManager.register_move("jump", [Dir.UP], _on_jump, jump_states)
	MotionInputManager.register_move("jump_left", [Dir.UP_LEFT], _on_jump, jump_states)
	MotionInputManager.register_move("jump_right", [Dir.UP_RIGHT], _on_jump, jump_states)
	
	# Light attack - quarter circle forward
	MotionInputManager.register_move("light_attack", [Dir.DOWN, Dir.DOWN_RIGHT, Dir.RIGHT], _on_light_attack)
	MotionInputManager.register_move("light_attack_left", [Dir.DOWN, Dir.DOWN_LEFT, Dir.LEFT], _on_light_attack)
	
	# Heavy attack - dragon punch motion (forward, down, down-forward)
	MotionInputManager.register_move("heavy_attack", [Dir.RIGHT, Dir.DOWN, Dir.DOWN_RIGHT], _on_heavy_attack, grounded_states)
	MotionInputManager.register_move("heavy_attack_left", [Dir.LEFT, Dir.DOWN, Dir.DOWN_LEFT], _on_heavy_attack, grounded_states)
	
	# Dash - double tap forward (grounded) - uses tighter timing window
	MotionInputManager.register_move("dash_right", [Dir.RIGHT, Dir.NEUTRAL, Dir.RIGHT], _on_dash_right, grounded_states, MotionInputManager.DOUBLE_TAP_WINDOW)
	MotionInputManager.register_move("dash_left", [Dir.LEFT, Dir.NEUTRAL, Dir.LEFT], _on_dash_left, grounded_states, MotionInputManager.DOUBLE_TAP_WINDOW)
	
	# Super jump - charge down then up
	MotionInputManager.register_move("super_jump", [Dir.DOWN_CHARGE, Dir.UP], _on_super_jump, grounded_states)
	
	# Slide - charge back then forward (ground only, goes under obstacles)
	MotionInputManager.register_move("slide_right", [Dir.LEFT_CHARGE, Dir.RIGHT], _on_slide_right, grounded_states)
	MotionInputManager.register_move("slide_left", [Dir.RIGHT_CHARGE, Dir.LEFT], _on_slide_left, grounded_states)
	
	# Rising attack - dragon punch motion going up (anti-air, grounded only)
	MotionInputManager.register_move("rising_attack", [Dir.RIGHT, Dir.DOWN, Dir.DOWN_RIGHT, Dir.UP], _on_rising_attack, grounded_states)
	MotionInputManager.register_move("rising_attack_left", [Dir.LEFT, Dir.DOWN, Dir.DOWN_LEFT, Dir.UP], _on_rising_attack, grounded_states)
	
	# Air moves
	var airborne_states: Array[String] = ["jumping", "falling"]
	
	# Air attack - simple down in air (replaced by dive kick for diagonal down-forward)
	MotionInputManager.register_move("air_attack", [Dir.DOWN], _on_air_attack, airborne_states)
	
	# Dive kick - down-forward in air (attack + movement)
	MotionInputManager.register_move("dive_kick_right", [Dir.DOWN_RIGHT], _on_dive_kick_right, airborne_states)
	MotionInputManager.register_move("dive_kick_left", [Dir.DOWN_LEFT], _on_dive_kick_left, airborne_states)
	
	# Air dash - double tap in air (once per jump) - uses tighter timing window
	MotionInputManager.register_move("air_dash_right", [Dir.RIGHT, Dir.NEUTRAL, Dir.RIGHT], _on_air_dash_right, airborne_states, MotionInputManager.DOUBLE_TAP_WINDOW)
	MotionInputManager.register_move("air_dash_left", [Dir.LEFT, Dir.NEUTRAL, Dir.LEFT], _on_air_dash_left, airborne_states, MotionInputManager.DOUBLE_TAP_WINDOW)
	
	# === COMBO MOVES ===
	# Shortened inputs that only work during combo window after specific moves
	
	# Dash → Rising Attack: After dash, just DP motion (no need to repeat the forward)
	# Normal: R,N,R (dash) then R,D,DR,U (rising). Combo: R,N,R (dash) then D,DR,U
	MotionInputManager.register_move("combo_rising_attack", [Dir.DOWN, Dir.DOWN_RIGHT, Dir.UP], _on_combo_rising_attack, grounded_states)
	MotionInputManager.register_move("combo_rising_attack_left", [Dir.DOWN, Dir.DOWN_LEFT, Dir.UP], _on_combo_rising_attack_left, grounded_states)
	
	# Slide → Light Attack: After slide, continue the quarter-circle to combo
	# Normal: back_charge,F (slide) then D,DF,F (light). Combo: just D,DF (slide momentum continues forward)
	MotionInputManager.register_move("combo_light_attack", [Dir.DOWN, Dir.DOWN_RIGHT], _on_combo_light_attack, grounded_states)
	MotionInputManager.register_move("combo_light_attack_left", [Dir.DOWN, Dir.DOWN_LEFT], _on_combo_light_attack_left, grounded_states)
	
	# Light Attack → Jump: After light attack, just press up to launch-follow
	# Creates a natural pop-up combo flow
	MotionInputManager.register_move("combo_jump", [Dir.UP], _on_combo_jump, grounded_states)
	
	# === WALL MOVES ===
	var wall_states: Array[String] = ["wall_hanging"]
	
	# Wall Jump - press away from wall to jump off (press opposite direction or diagonal)
	MotionInputManager.register_move("wall_jump_right", [Dir.RIGHT], _on_wall_jump_right, wall_states)
	MotionInputManager.register_move("wall_jump_right_up", [Dir.UP_RIGHT], _on_wall_jump_right, wall_states)
	MotionInputManager.register_move("wall_jump_left", [Dir.LEFT], _on_wall_jump_left, wall_states)
	MotionInputManager.register_move("wall_jump_left_up", [Dir.UP_LEFT], _on_wall_jump_left, wall_states)
	
	# Wall Climb - press up while wall hanging to climb up (including diagonals toward wall)
	MotionInputManager.register_move("wall_climb", [Dir.UP], _on_wall_climb, wall_states)
	MotionInputManager.register_move("wall_climb_right", [Dir.UP_RIGHT], _on_wall_climb_right, wall_states)
	MotionInputManager.register_move("wall_climb_left", [Dir.UP_LEFT], _on_wall_climb_left, wall_states)
	
	# Wall Drop - press down to let go of wall
	MotionInputManager.register_move("wall_drop", [Dir.DOWN], _on_wall_drop, wall_states)

func _handle_movement() -> void:
	var direction = MotionInputManager.get_last_direction()
	var Dir = MotionInputManager.Direction
	
	# Check if crouching (down input) - no horizontal movement when crouching
	var is_crouching: bool = direction == Dir.DOWN or direction == Dir.DOWN_CHARGE
	if is_crouching and is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED * 0.5)
		is_sprinting = false
		return
	
	# Horizontal movement
	var move_dir: float = 0.0
	var was_facing_right: bool = facing_right
	
	match direction:
		Dir.RIGHT, Dir.UP_RIGHT, Dir.DOWN_RIGHT, \
		Dir.RIGHT_CHARGE, Dir.UP_RIGHT_CHARGE, Dir.DOWN_RIGHT_CHARGE:
			move_dir = 1.0
			facing_right = true
		
		Dir.LEFT, Dir.UP_LEFT, Dir.DOWN_LEFT, \
		Dir.LEFT_CHARGE, Dir.UP_LEFT_CHARGE, Dir.DOWN_LEFT_CHARGE:
			move_dir = -1.0
			facing_right = false
	
	# Stop sprinting if direction released or changed
	if move_dir == 0.0:
		is_sprinting = false
	elif is_sprinting and facing_right != was_facing_right:
		# Changed direction, stop sprinting
		is_sprinting = false
	
	# Reduce speed when crouch-walking (down-diagonal)
	var is_crouch_walking: bool = direction in [
		Dir.DOWN_RIGHT, Dir.DOWN_LEFT,
		Dir.DOWN_RIGHT_CHARGE, Dir.DOWN_LEFT_CHARGE
	]
	
	# Determine movement speed
	var target_speed: float = WALK_SPEED
	if is_sprinting and not is_crouch_walking:
		target_speed = SPRINT_SPEED
	elif is_crouch_walking:
		target_speed = WALK_SPEED * 0.5
	
	# Apply movement with air control
	if is_on_floor():
		velocity.x = move_dir * target_speed
	else:
		# Maintain sprint speed in air if still sprinting
		var air_target_speed: float = SPRINT_SPEED if is_sprinting else WALK_SPEED
		velocity.x = lerp(velocity.x, move_dir * air_target_speed, AIR_CONTROL * get_physics_process_delta_time() * 60.0)

func _on_jump() -> void:
	jump_buffer_timer = JUMP_BUFFER_TIME
	
	if (is_on_floor() or coyote_timer > 0) and not is_attacking and not is_in_hitstun:
		_perform_jump()

func _perform_jump() -> void:
	velocity.y = JUMP_VELOCITY
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	if jump_sound: jump_sound.play()

func _on_super_jump() -> void:
	if not state_machine.can_act(): return
	
	if is_on_floor() and not is_attacking:
		velocity.y = JUMP_VELOCITY * 1.5
		if jump_sound: jump_sound.play()

func _on_light_attack() -> void:
	if not state_machine.can_act(): return
	
	if not is_attacking:
		is_attacking = true
		attack_timer = ATTACK_DURATION
		current_damage = 1
		current_knockback = Vector2(150, -100)
		_activate_hitbox(Vector2(40, 0), Vector2(1.0, 1.0))
		if attack_sound: attack_sound.play()
		# Enable combo: Light Attack → Jump for pop-up follow-up
		combo_state = "light_attack"
		combo_timer = COMBO_WINDOW + ATTACK_DURATION

func _on_heavy_attack() -> void:
	if not state_machine.can_act(): return
	
	if not is_attacking and is_on_floor():
		is_attacking = true
		attack_timer = ATTACK_DURATION * 1.5
		current_damage = 2
		current_knockback = Vector2(400, -250)
		_activate_hitbox(Vector2(50, 0), Vector2(1.5, 1.2))
		if attack_sound: attack_sound.play()

func _on_air_attack() -> void:
	if not state_machine.can_act(): return
	
	if not is_attacking and not is_on_floor():
		is_attacking = true
		attack_timer = ATTACK_DURATION
		velocity.y = 300 # Dive attack
		current_damage = 1
		current_knockback = Vector2(150, -100)
		_activate_hitbox(Vector2(30, 30), Vector2(1.2, 1.2))
		if attack_sound: attack_sound.play()

func _activate_hitbox(offset: Vector2, scale_mod: Vector2) -> void:
	if hitbox:
		hitbox.monitoring = true
		# Flip offset based on facing direction
		var final_offset = offset
		if not facing_right:
			final_offset.x = - offset.x
		
		hitbox.position = final_offset
		hitbox.scale = scale_mod

func _on_hitbox_body_entered(body: Node) -> void:
	if body.has_method("take_damage"):
		body.take_damage(current_damage, global_position, current_knockback)
		# Apply hit effects (hitstop, screen shake, combo tracking)
		# TODO: Create GameEffects autoload singleton
		#var is_heavy := current_damage >= 2
		#GameEffects.apply_hit_effects(is_heavy)

func _on_dash_right() -> void:
	if not is_dashing and is_on_floor():
		is_dashing = true
		dash_timer = DASH_DURATION
		dash_direction_right = true
		facing_right = true
		# Enable combo: Dash → Rising Attack with shortened input
		combo_state = "dash_right"
		combo_timer = COMBO_WINDOW + DASH_DURATION

func _on_dash_left() -> void:
	if not is_dashing and is_on_floor():
		is_dashing = true
		dash_timer = DASH_DURATION
		dash_direction_right = false
		facing_right = false
		# Enable combo: Dash → Rising Attack with shortened input
		combo_state = "dash_left"
		combo_timer = COMBO_WINDOW + DASH_DURATION

## Slide - low profile dash that goes under obstacles
func _on_slide_right() -> void:
	if not state_machine.can_act(): return
	if not is_sliding and is_on_floor() and not is_attacking:
		is_sliding = true
		slide_timer = SLIDE_DURATION
		facing_right = true
		is_sprinting = false
		# Slide has a hitbox
		is_attacking = true
		attack_timer = SLIDE_DURATION
		current_damage = 1
		current_knockback = Vector2(200, -50)
		_activate_hitbox(Vector2(30, 10), Vector2(1.5, 0.5))
		if attack_sound: attack_sound.play()
		# Enable combo: Slide → Light Attack with shortened input
		combo_state = "slide_right"
		combo_timer = COMBO_WINDOW + SLIDE_DURATION

func _on_slide_left() -> void:
	if not state_machine.can_act(): return
	if not is_sliding and is_on_floor() and not is_attacking:
		is_sliding = true
		slide_timer = SLIDE_DURATION
		facing_right = false
		is_sprinting = false
		is_attacking = true
		attack_timer = SLIDE_DURATION
		current_damage = 1
		current_knockback = Vector2(200, -50)
		_activate_hitbox(Vector2(30, 10), Vector2(1.5, 0.5))
		if attack_sound: attack_sound.play()
		# Enable combo: Slide → Light Attack with shortened input
		combo_state = "slide_left"
		combo_timer = COMBO_WINDOW + SLIDE_DURATION

## Rising attack - anti-air move that launches upward while attacking
func _on_rising_attack() -> void:
	if not state_machine.can_act(): return
	if not is_attacking and is_on_floor():
		is_attacking = true
		attack_timer = ATTACK_DURATION * 1.2
		current_damage = 2
		current_knockback = Vector2(100, -300) # Launches enemies up
		velocity.y = JUMP_VELOCITY * 0.8 # Rise while attacking
		_activate_hitbox(Vector2(25, -20), Vector2(1.0, 1.5)) # Vertical hitbox
		if attack_sound: attack_sound.play()

## Dive kick - diagonal air attack that hits on the way down
func _on_dive_kick_right() -> void:
	if not state_machine.can_act(): return
	if not is_attacking and not is_on_floor() and not is_dive_kicking:
		is_dive_kicking = true
		is_attacking = true
		attack_timer = 1.0 # Long duration, ends on landing
		facing_right = true
		velocity.x = DIVE_KICK_SPEED.x
		velocity.y = DIVE_KICK_SPEED.y
		current_damage = 1
		current_knockback = Vector2(150, 50) # Pushes down
		_activate_hitbox(Vector2(20, 20), Vector2(1.0, 1.0))
		if attack_sound: attack_sound.play()

func _on_dive_kick_left() -> void:
	if not state_machine.can_act(): return
	if not is_attacking and not is_on_floor() and not is_dive_kicking:
		is_dive_kicking = true
		is_attacking = true
		attack_timer = 1.0
		facing_right = false
		velocity.x = - DIVE_KICK_SPEED.x
		velocity.y = DIVE_KICK_SPEED.y
		current_damage = 1
		current_knockback = Vector2(150, 50)
		_activate_hitbox(Vector2(20, 20), Vector2(1.0, 1.0))
		if attack_sound: attack_sound.play()

## Air dash - horizontal burst of speed in air (once per jump)
func _on_air_dash_right() -> void:
	if not state_machine.can_act(): return
	if not has_air_dashed and not is_on_floor() and not is_air_dashing:
		is_air_dashing = true
		has_air_dashed = true
		air_dash_timer = AIR_DASH_DURATION
		facing_right = true
		velocity.y = 0 # Cancel vertical momentum
		if jump_sound: jump_sound.play()

func _on_air_dash_left() -> void:
	if not state_machine.can_act(): return
	if not has_air_dashed and not is_on_floor() and not is_air_dashing:
		is_air_dashing = true
		has_air_dashed = true
		air_dash_timer = AIR_DASH_DURATION
		facing_right = false
		velocity.y = 0
		if jump_sound: jump_sound.play()

# === COMBO MOVE CALLBACKS ===
# These only trigger when the appropriate combo_state is active

## Combo: Dash → Rising Attack (shortened input: D, DF, U instead of full DP)
func _on_combo_rising_attack() -> void:
	if combo_state != "dash_right": return
	_perform_rising_attack(true)

func _on_combo_rising_attack_left() -> void:
	if combo_state != "dash_left": return
	_perform_rising_attack(false)

func _perform_rising_attack(face_right: bool) -> void:
	if not state_machine.can_act(): return
	if not is_attacking and is_on_floor():
		is_attacking = true
		attack_timer = ATTACK_DURATION * 1.2
		current_damage = 2
		current_knockback = Vector2(100, -300)
		velocity.y = JUMP_VELOCITY * 0.8
		facing_right = face_right
		_activate_hitbox(Vector2(25, -20), Vector2(1.0, 1.5))
		if attack_sound: attack_sound.play()
		combo_state = "" # Consume combo

## Combo: Slide → Light Attack (shortened input: D, DF instead of full QCF)
func _on_combo_light_attack() -> void:
	if combo_state != "slide_right": return
	_perform_combo_light_attack(true)

func _on_combo_light_attack_left() -> void:
	if combo_state != "slide_left": return
	_perform_combo_light_attack(false)

func _perform_combo_light_attack(face_right: bool) -> void:
	if not state_machine.can_act(): return
	# Can chain even during slide animation (cancel)
	is_sliding = false
	is_attacking = true
	attack_timer = ATTACK_DURATION
	current_damage = 1
	current_knockback = Vector2(150, -100)
	facing_right = face_right
	_activate_hitbox(Vector2(40, 0), Vector2(1.0, 1.0))
	if attack_sound: attack_sound.play()
	# Enable follow-up combo: Light Attack → Jump
	combo_state = "light_attack"
	combo_timer = COMBO_WINDOW + ATTACK_DURATION

## Combo: Light Attack → Jump (simple up input for pop-up follow)
func _on_combo_jump() -> void:
	if combo_state != "light_attack": return
	if not state_machine.can_act(): return
	# Boosted jump after attack for aerial follow-up
	velocity.y = JUMP_VELOCITY * 0.9 # Slightly lower than normal
	combo_state = "" # Consume combo
	if jump_sound: jump_sound.play()

# === WALL MOVE CALLBACKS ===

## Wall Jump - jump away from wall (must press AWAY from wall)
func _on_wall_jump_right() -> void:
	# Only works if wall is on the LEFT (we're pressing right to jump away)
	if wall_direction != -1: return
	_perform_wall_jump(true)

func _on_wall_jump_left() -> void:
	# Only works if wall is on the RIGHT (we're pressing left to jump away)
	if wall_direction != 1: return
	_perform_wall_jump(false)

func _perform_wall_jump(jump_right: bool) -> void:
	velocity.x = WALL_JUMP_VELOCITY.x if jump_right else -WALL_JUMP_VELOCITY.x
	velocity.y = WALL_JUMP_VELOCITY.y
	facing_right = jump_right
	has_air_dashed = false # Reset air dash on wall jump
	state_machine.set_state(state_machine.State.JUMPING)
	if jump_sound: jump_sound.play()

## Wall Climb - climb up the wall briefly
func _on_wall_climb() -> void:
	if not state_machine.can_act(): return
	is_wall_climbing = true
	wall_climb_timer = WALL_CLIMB_DURATION
	state_machine.set_state(state_machine.State.WALL_CLIMBING)
	if jump_sound: jump_sound.play()

## Wall Climb Right - UP_RIGHT diagonal, only works if wall is on the right
func _on_wall_climb_right() -> void:
	if wall_direction != 1: return # Wall must be on the right
	_on_wall_climb()

## Wall Climb Left - UP_LEFT diagonal, only works if wall is on the left
func _on_wall_climb_left() -> void:
	if wall_direction != -1: return # Wall must be on the left
	_on_wall_climb()

## Wall Drop - let go of the wall and fall
func _on_wall_drop() -> void:
	# Simply stop holding toward the wall - transition to falling
	velocity.x = 0
	state_machine.set_state(state_machine.State.FALLING)

## Check if player is holding dash direction when dash ends -> start sprinting
func _check_sprint_after_dash() -> void:
	var direction = MotionInputManager.get_last_direction()
	var Dir = MotionInputManager.Direction
	
	# Check if holding the direction we dashed
	var holding_right: bool = direction in [
		Dir.RIGHT, Dir.UP_RIGHT, Dir.DOWN_RIGHT,
		Dir.RIGHT_CHARGE, Dir.UP_RIGHT_CHARGE, Dir.DOWN_RIGHT_CHARGE
	]
	var holding_left: bool = direction in [
		Dir.LEFT, Dir.UP_LEFT, Dir.DOWN_LEFT,
		Dir.LEFT_CHARGE, Dir.UP_LEFT_CHARGE, Dir.DOWN_LEFT_CHARGE
	]
	
	if dash_direction_right and holding_right:
		is_sprinting = true
	elif not dash_direction_right and holding_left:
		is_sprinting = true

func _update_timers(delta: float) -> void:
	if is_attacking:
		attack_timer -= delta
		if attack_timer <= 0:
			is_attacking = false
			is_dive_kicking = false
			is_sliding = false
			if hitbox:
				hitbox.monitoring = false
	
	if is_dashing:
		dash_timer -= delta
		if dash_timer <= 0:
			is_dashing = false
			# Check if still holding dash direction -> start sprinting
			_check_sprint_after_dash()
	
	if is_air_dashing:
		air_dash_timer -= delta
		if air_dash_timer <= 0:
			is_air_dashing = false
	
	if is_sliding:
		slide_timer -= delta
		if slide_timer <= 0:
			is_sliding = false
	
	if combo_timer > 0:
		combo_timer -= delta
		if combo_timer <= 0:
			combo_state = ""
	
	if is_wall_climbing:
		wall_climb_timer -= delta
		if wall_climb_timer <= 0:
			is_wall_climbing = false
			# After climb, transition to falling/jumping based on velocity
			if velocity.y < 0:
				state_machine.set_state(state_machine.State.JUMPING)
			else:
				state_machine.set_state(state_machine.State.FALLING)
	
	if is_in_hitstun:
		hitstun_timer -= delta
		if hitstun_timer <= 0:
			is_in_hitstun = false
			state_machine.set_state(state_machine.State.STANDING if is_on_floor() else state_machine.State.FALLING)
	
	if is_invincible:
		invincible_timer -= delta
		if invincible_timer <= 0:
			is_invincible = false

func _check_enemy_contact() -> void:
	if is_invincible:
		return
	
	for i in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = collision.get_collider()
		
		if collider is Node and collider.is_in_group("enemies"):
			# Don't take damage if the enemy is hurt or dying
			if collider.get("is_hurt") or collider.get("is_dying"):
				continue
			
			_take_damage()
			return

func _take_damage() -> void:
	GameManager.damage_player(1)
	
	if hurt_sound: hurt_sound.play()
	
	# Stop sprinting when hurt
	is_sprinting = false
	
	if GameManager.player_health <= 0:
		return
	
	is_in_hitstun = true
	hitstun_timer = HITSTUN_DURATION
	is_invincible = true
	invincible_timer = INVINCIBLE_DURATION
	
	state_machine.set_state(state_machine.State.HITSTUN)
	
	# Knockback
	velocity.x = -300 if facing_right else 300
	velocity.y = -200

func _on_health_changed(new_health: int, _max_health: int) -> void:
	if health_bar:
		for i in range(health_bar.get_child_count()):
			var dot = health_bar.get_child(i)
			dot.visible = i < new_health

func _on_player_died() -> void:
	state_machine.current_state = state_machine.State.DEATH
	velocity = Vector2.ZERO
	# Disable collision with enemies but keep collision with floor
	# Layer 1 (1) is World, Layer 3 (4) is Enemy
	collision_layer = 0 # No longer collideable by others
	collision_mask = 1 # Only collide with World

func _update_sprite() -> void:
	if not sprite:
		return
	
	# Flip sprite based on facing direction
	sprite.flip_h = not facing_right
	
	# Update animation based on state
	if state_machine.current_state == state_machine.State.DEATH:
		if sprite.animation != "death":
			sprite.play("death")
		return
	
	if is_in_hitstun:
		if sprite.animation != "hurt":
			sprite.play("hurt")
	elif is_attacking:
		sprite.play("attack")
	elif is_dashing:
		sprite.play("dash")
	elif state_machine.is_on_wall():
		# Wall hanging/climbing - use fall animation for now (or create wall anim later)
		# Flip sprite to face away from wall for wall hang
		if wall_direction == 1: # Wall on right, face left
			sprite.flip_h = true
		elif wall_direction == -1: # Wall on left, face right
			sprite.flip_h = false
		sprite.play("fall") # TODO: Add wall_hang animation
	elif not is_on_floor():
		if velocity.y < 0:
			sprite.play("jump")
		else:
			sprite.play("fall")
	elif abs(velocity.x) > 10:
		sprite.play("walk")
	elif state_machine.get_state_name() == "crouching":
		if sprite.animation != "crouch":
			sprite.play("crouch")
	else:
		sprite.play("idle")

func get_state_machine() -> Node:
	return state_machine

## Wall detection - checks if player is touching a wall and holding toward it
func _update_wall_detection() -> void:
	wall_direction = 0
	
	if wall_raycast_right and wall_raycast_right.is_colliding():
		wall_direction = 1
	elif wall_raycast_left and wall_raycast_left.is_colliding():
		wall_direction = -1

## Check if player should be wall hanging (touching wall + holding toward it + in air)
func is_on_wall_hanging() -> bool:
	if is_on_floor():
		return false
	if wall_direction == 0:
		return false
	
	# Must be holding toward the wall to hang
	var direction = MotionInputManager.get_last_direction()
	var Dir = MotionInputManager.Direction
	
	var holding_right: bool = direction in [
		Dir.RIGHT, Dir.UP_RIGHT, Dir.DOWN_RIGHT,
		Dir.RIGHT_CHARGE, Dir.UP_RIGHT_CHARGE, Dir.DOWN_RIGHT_CHARGE
	]
	var holding_left: bool = direction in [
		Dir.LEFT, Dir.UP_LEFT, Dir.DOWN_LEFT,
		Dir.LEFT_CHARGE, Dir.UP_LEFT_CHARGE, Dir.DOWN_LEFT_CHARGE
	]
	
	# Wall on right, holding right = hang. Wall on left, holding left = hang.
	if wall_direction == 1 and holding_right:
		return true
	if wall_direction == -1 and holding_left:
		return true
	
	return false
