extends StaticBody2D
class_name Destructible
## Destructible object - breaks when hit by player attacks
## Provides visual feedback with shake, flash, and particles

signal destroyed

@export var max_health: float = 10.0
@export var hit_particles_count: int = 3
@export var destruction_particles_count: int = 8
@export var particle_color: Color = Color(0.8, 0.6, 0.4)
@export var score_value: int = 10

var _health: float

@onready var sprite: Node2D = get_node_or_null("Sprite") # Can be Sprite2D or ColorRect
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")
@onready var hitbox: Area2D = get_node_or_null("Hitbox")


func _ready() -> void:
	_health = max_health
	add_to_group("destructibles")
	
	if hitbox:
		hitbox.area_entered.connect(_on_hitbox_area_entered)


func take_damage(amount: float, _knockback: Vector2 = Vector2.ZERO) -> void:
	_health -= amount
	
	# Visual feedback - shake and flash
	_shake()
	_flash()
	_spawn_hit_particles()
	
	# Game effects
	GameEffects.apply_hit_effects(false)
	
	if _health <= 0:
		_destroy()


func _shake() -> void:
	var original_pos := position
	var tween := create_tween()
	tween.tween_property(self, "position", original_pos + Vector2(randf_range(-3, 3), randf_range(-3, 3)), 0.05)
	tween.tween_property(self, "position", original_pos, 0.05)


func _flash() -> void:
	if sprite:
		var original_modulate = sprite.modulate
		sprite.modulate = Color.WHITE
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", original_modulate, 0.1)


func _spawn_hit_particles() -> void:
	for i in range(hit_particles_count):
		_spawn_particle(randf_range(-20, 20), randf_range(-100, -50))


func _spawn_particle(vel_x: float, vel_y: float) -> void:
	var particle := ColorRect.new()
	particle.size = Vector2(4, 4)
	particle.color = particle_color
	particle.position = global_position + Vector2(randf_range(-8, 8), randf_range(-8, 8))
	
	get_parent().add_child(particle)
	
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(particle, "position", particle.position + Vector2(vel_x, vel_y + 50), 0.3)
	tween.tween_property(particle, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(particle.queue_free)


func _destroy() -> void:
	destroyed.emit()
	
	# Add score
	if score_value > 0:
		GameManager.add_score(score_value)
	
	# Spawn destruction particles
	for i in range(destruction_particles_count):
		var angle := randf() * TAU
		var speed := randf_range(50, 150)
		_spawn_particle(cos(angle) * speed, sin(angle) * speed - 100)
	
	# Disable collision
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hitbox:
		hitbox.set_deferred("monitoring", false)
		hitbox.set_deferred("monitorable", false)
	
	# Fade and remove
	if sprite:
		var tween := create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
		tween.tween_callback(queue_free)
	else:
		queue_free()


func _on_hitbox_area_entered(area: Area2D) -> void:
	# Check if hit by player attack
	var parent = area.get_parent()
	if parent and parent.is_in_group("player"):
		take_damage(10)
