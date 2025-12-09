extends Node2D
## Base level script providing common level functionality
## Handles level completion, transitions, and goal detection

## Path to the next level (empty = return to menu)
@export var next_level_path: String = ""

## Level name for display
@export var level_name: String = "Level"

## Y position below which the player respawns (set to 0 to disable)
@export var fall_death_y: float = 0.0

## Goal area (Area2D that triggers level completion)
@onready var goal_area: Area2D = $GoalArea if has_node("GoalArea") else null

## Spawn point for respawning
@onready var spawn_point: Marker2D = $SpawnPoint if has_node("SpawnPoint") else null

## Reference to the player
var player: CharacterBody2D = null

func _ready() -> void:
	# Connect goal area if it exists
	if goal_area:
		goal_area.body_entered.connect(_on_goal_area_body_entered)
	
	# Find player reference
	player = get_node_or_null("Player")
	
	# Reset game state for fresh start (keeps score)
	GameManager.reset_health()

func _process(_delta: float) -> void:
	# Check for fall death
	if fall_death_y > 0.0 and player and player.global_position.y > fall_death_y:
		respawn_player()

func _on_goal_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		complete_level()

## Respawn player at spawn point
func respawn_player() -> void:
	if player:
		if spawn_point:
			player.global_position = spawn_point.global_position
		else:
			# Fallback to initial position if no spawn point
			player.global_position = Vector2(100, 350)
		
		# Reset velocity
		player.velocity = Vector2.ZERO
		
		# Reset camera to player position immediately (skip smoothing)
		var camera: Camera2D = player.get_node_or_null("Camera2D")
		if camera:
			camera.reset_smoothing()
		
		# Optional: take damage on fall
		# GameManager.take_damage()

## Called when player reaches the goal
func complete_level() -> void:
	# Add bonus points for level completion
	GameManager.add_score(500)
	
	# Transition to next level or victory screen
	if next_level_path != "":
		get_tree().change_scene_to_file(next_level_path)
	else:
		get_tree().change_scene_to_file("res://scenes/ui/victory_screen.tscn")

## Called when player dies
func on_player_died() -> void:
	# Reload current level
	get_tree().reload_current_scene()
