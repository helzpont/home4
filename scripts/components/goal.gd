extends Area2D
## Level goal that triggers victory

@export var next_level: String = ""

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameManager.level_complete(next_level)
