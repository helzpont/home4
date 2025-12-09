extends Area2D
## A zone that instantly kills the player (pits, spikes, etc.)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Deal massive damage to ensure death
		GameManager.damage_player(999)
