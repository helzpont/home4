extends Resource
class_name MoveDefinition
## Defines a move with its motion pattern and properties
## Can be used for data-driven move registration

## Move type categories
enum Type {
	MOVEMENT, ## Walking, jumping, crouching
	ATTACK, ## Standard attacks
	SPECIAL, ## Special moves (projectiles, divekicks)
}

@export var move_name: String = "" ## Move identifier
@export var pattern: Array[String] = [] ## Motion pattern using direction names (e.g., ["down", "dr", "right"])
@export var type: Type = Type.MOVEMENT
@export var description: String = ""

## State requirements (empty = any state)
@export var allowed_states: Array[String] = []

## Timing
@export var duration: float = 0.3
@export var is_continuous: bool = false ## True for moves like walk/crouch that persist while held

## Cancel properties
@export var cancelable_after: float = 0.0 ## Time after move starts before it can be canceled
@export var cancel_into: Array[String] = [] ## List of move names this can cancel into (empty = none)
@export var cancel_on_hit: bool = false ## If true, can only cancel if the attack hit something

## Attack properties (only for attack moves)
@export var is_attack: bool = false
@export var damage: int = 1
@export var knockback: Vector2 = Vector2(100, -50)

## Movement modifiers (applied when move triggers)
@export var velocity_x_multiplier: float = 0.0 ## Multiplied by run_speed
@export var velocity_y: float = 0.0 ## Direct y velocity (negative = up)

## Visual feedback
@export var startup_frames: int = 3
@export var active_frames: int = 4
@export var recovery_frames: int = 5


## Convert pattern strings to Direction enums
func get_pattern_as_directions() -> Array:
	var Dir = MotionInputManager.Direction
	var directions: Array = []
	
	for dir_name in pattern:
		match dir_name.to_lower():
			"up": directions.append(Dir.UP)
			"down": directions.append(Dir.DOWN)
			"left": directions.append(Dir.LEFT)
			"right": directions.append(Dir.RIGHT)
			"ul", "up_left": directions.append(Dir.UP_LEFT)
			"ur", "up_right": directions.append(Dir.UP_RIGHT)
			"dl", "down_left": directions.append(Dir.DOWN_LEFT)
			"dr", "down_right": directions.append(Dir.DOWN_RIGHT)
			"neutral": directions.append(Dir.NEUTRAL)
			# Charged versions
			"up_charge": directions.append(Dir.UP_CHARGE)
			"down_charge": directions.append(Dir.DOWN_CHARGE)
			"left_charge": directions.append(Dir.LEFT_CHARGE)
			"right_charge": directions.append(Dir.RIGHT_CHARGE)
			"ul_charge", "up_left_charge": directions.append(Dir.UP_LEFT_CHARGE)
			"ur_charge", "up_right_charge": directions.append(Dir.UP_RIGHT_CHARGE)
			"dl_charge", "down_left_charge": directions.append(Dir.DOWN_LEFT_CHARGE)
			"dr_charge", "down_right_charge": directions.append(Dir.DOWN_RIGHT_CHARGE)
			# Release versions
			"up_release": directions.append(Dir.UP_RELEASE)
			"down_release": directions.append(Dir.DOWN_RELEASE)
			"left_release": directions.append(Dir.LEFT_RELEASE)
			"right_release": directions.append(Dir.RIGHT_RELEASE)
			"ul_release", "up_left_release": directions.append(Dir.UP_LEFT_RELEASE)
			"ur_release", "up_right_release": directions.append(Dir.UP_RIGHT_RELEASE)
			"dl_release", "down_left_release": directions.append(Dir.DOWN_LEFT_RELEASE)
			"dr_release", "down_right_release": directions.append(Dir.DOWN_RIGHT_RELEASE)
	
	return directions
