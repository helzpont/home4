extends Node
## Global game state manager
## Tracks player health, score, game state, and handles game over conditions

signal player_health_changed(new_health: int, max_health: int)
signal player_died()
signal game_over()
signal level_completed()
signal score_changed(new_score: int)

const MAX_HEALTH: int = 3

var player_health: int = MAX_HEALTH
var player_score: int = 0
var is_game_over: bool = false

func _ready() -> void:
	pass

## Handle level completion
func level_complete(next_level_path: String = "") -> void:
	if is_game_over:
		return
		
	level_completed.emit()
	
	if next_level_path != "":
		call_deferred("_change_scene", next_level_path)
	else:
		# Default to victory screen or main menu if no next level
		call_deferred("_change_scene", "res://scenes/ui/victory_screen.tscn")

func _change_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)

## Damage the player
func damage_player(amount: int = 1) -> void:
	if is_game_over:
		return
	
	player_health = max(0, player_health - amount)
	player_health_changed.emit(player_health, MAX_HEALTH)
	
	if player_health <= 0:
		_handle_player_death()

## Heal the player
func heal_player(amount: int = 1) -> void:
	if is_game_over:
		return
	
	player_health = min(MAX_HEALTH, player_health + amount)
	player_health_changed.emit(player_health, MAX_HEALTH)

## Add to player score
func add_score(points: int) -> void:
	player_score += points
	score_changed.emit(player_score)

## Reset game state
func reset_game() -> void:
	player_health = MAX_HEALTH
	player_score = 0
	is_game_over = false
	player_health_changed.emit(player_health, MAX_HEALTH)
	score_changed.emit(player_score)

## Reset health only (for level transitions, keeps score)
func reset_health() -> void:
	player_health = MAX_HEALTH
	is_game_over = false
	player_health_changed.emit(player_health, MAX_HEALTH)

## Get current health
func get_health() -> int:
	return player_health

## Get current score
func get_score() -> int:
	return player_score

func _handle_player_death() -> void:
	player_died.emit()
	is_game_over = true
	game_over.emit()
	
	# Auto-restart after delay
	await get_tree().create_timer(1.0).timeout
	get_tree().reload_current_scene()
	reset_game()
