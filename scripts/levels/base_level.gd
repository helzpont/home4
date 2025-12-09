extends Node2D
## Base level script providing common level functionality
## Handles level completion, transitions, and goal detection

## Path to the next level (empty = return to menu)
@export var next_level_path: String = ""

## Level name for display
@export var level_name: String = "Level"

## Goal area (Area2D that triggers level completion)
@onready var goal_area: Area2D = $GoalArea if has_node("GoalArea") else null

func _ready() -> void:
	# Connect goal area if it exists
	if goal_area:
		goal_area.body_entered.connect(_on_goal_area_body_entered)
	
	# Reset game state for fresh start (keeps score)
	GameManager.reset_health()

func _on_goal_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		complete_level()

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
