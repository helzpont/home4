extends Node
class_name WarriorAnimations
## Animation data for Warrior sprite sheets (WarriorMan, WarriorWoman)
## Frame size: 80x64, Sheet: 1280x1600 (16 frames per row, 25 rows)

const FRAME_WIDTH := 80
const FRAME_HEIGHT := 64
const FRAMES_PER_ROW := 16

## Animation definitions - one row per animation
const ANIMATIONS: Array[Dictionary] = [
	{"name": "idle", "start": 0, "count": 8, "fps": 10, "loop": true},
	{"name": "idle2", "start": 16, "count": 8, "fps": 10, "loop": true},
	{"name": "walk", "start": 32, "count": 8, "fps": 12, "loop": true},
	{"name": "run", "start": 48, "count": 8, "fps": 14, "loop": true},
	{"name": "jump", "start": 64, "count": 12, "fps": 12, "loop": false},
	{"name": "attack", "start": 80, "count": 8, "fps": 15, "loop": false},
	{"name": "attack2", "start": 96, "count": 8, "fps": 15, "loop": false},
	{"name": "crouch", "start": 112, "count": 3, "fps": 10, "loop": false},
	{"name": "attack3", "start": 128, "count": 8, "fps": 15, "loop": false},
	{"name": "crouch_attack", "start": 144, "count": 8, "fps": 15, "loop": false},
	{"name": "jump_attack", "start": 160, "count": 8, "fps": 15, "loop": false},
	{"name": "spell", "start": 176, "count": 16, "fps": 12, "loop": false},
	{"name": "spell2", "start": 192, "count": 16, "fps": 12, "loop": false},
	{"name": "slide", "start": 208, "count": 8, "fps": 12, "loop": false},
	{"name": "idle_block", "start": 224, "count": 8, "fps": 10, "loop": true},
	{"name": "block", "start": 240, "count": 6, "fps": 12, "loop": false},
	{"name": "hit", "start": 256, "count": 4, "fps": 8, "loop": false},
	{"name": "death", "start": 272, "count": 8, "fps": 8, "loop": false},
	{"name": "hp_recovery", "start": 288, "count": 8, "fps": 10, "loop": false},
	{"name": "mp_recovery", "start": 304, "count": 8, "fps": 10, "loop": false},
	{"name": "wall_hang", "start": 320, "count": 8, "fps": 8, "loop": true},
	{"name": "wall_climb", "start": 336, "count": 8, "fps": 10, "loop": true},
	{"name": "ladder_climb", "start": 352, "count": 8, "fps": 10, "loop": true},
	{"name": "getting_up", "start": 368, "count": 8, "fps": 10, "loop": false},
	{"name": "jump_attack2", "start": 384, "count": 8, "fps": 15, "loop": false},
]

## Map game states to animation names
const STATE_TO_ANIMATION: Dictionary = {
	"standing": "idle",
	"walking": "walk",
	"crouching": "crouch",
	"jumping": "jump",
	"falling": "jump",
	"landing": "idle",
	"hitstun": "hit",
	"death": "death",
}

## Map move names to animation names
const MOVE_TO_ANIMATION: Dictionary = {
	"light_attack": "attack",
	"heavy_attack": "attack3",
	"air_attack": "jump_attack",
	"dash_right": "run",
	"dash_left": "run",
	"super_jump": "jump",
}


## Get frame rect for a given frame index
static func get_frame_rect(frame_index: int) -> Rect2:
	@warning_ignore("integer_division")
	var row := frame_index / FRAMES_PER_ROW
	var col := frame_index % FRAMES_PER_ROW
	return Rect2(col * FRAME_WIDTH, row * FRAME_HEIGHT, FRAME_WIDTH, FRAME_HEIGHT)


## Get animation data by name
static func get_animation(animation_name: String) -> Dictionary:
	for animation in ANIMATIONS:
		if animation.name == animation_name:
			return animation
	return {}


## Get animation name for a given state
static func get_animation_for_state(state_name: String) -> String:
	return STATE_TO_ANIMATION.get(state_name, "idle")


## Get animation name for a given move
static func get_animation_for_move(move_name: String) -> String:
	return MOVE_TO_ANIMATION.get(move_name, "")
