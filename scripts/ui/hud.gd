extends CanvasLayer

@onready var score_label: Label = $Control/ScoreLabel
@onready var health_container: HBoxContainer = $Control/HealthContainer

# Preload heart textures if available, otherwise use ColorRects
# For now we will use ColorRects as placeholders in the scene

func _ready() -> void:
	GameManager.score_changed.connect(_on_score_changed)
	GameManager.player_health_changed.connect(_on_health_changed)
	
	# Initialize
	_on_score_changed(GameManager.player_score)
	_on_health_changed(GameManager.player_health, GameManager.MAX_HEALTH)

func _on_score_changed(new_score: int) -> void:
	if score_label:
		score_label.text = "Score: " + str(new_score)

func _on_health_changed(current_health: int, max_health: int) -> void:
	if health_container:
		# Adjust child count to match max_health
		while health_container.get_child_count() < max_health:
			var heart = ColorRect.new()
			heart.custom_minimum_size = Vector2(32, 32)
			heart.color = Color.RED
			health_container.add_child(heart)
		
		# Update visibility/color based on current health
		for i in range(health_container.get_child_count()):
			var heart = health_container.get_child(i)
			if i < current_health:
				heart.modulate = Color(1, 1, 1, 1) # Full alpha
			else:
				heart.modulate = Color(0.2, 0.2, 0.2, 0.5) # Dimmed/Transparent
