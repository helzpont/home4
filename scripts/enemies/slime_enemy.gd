extends CharacterBody2D
## Simple enemy AI that patrols and deals contact damage

const WALK_SPEED: float = 80.0
const PATROL_DISTANCE: float = 200.0

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var start_position: Vector2
var move_direction: int = 1
var health: int = 3
var is_dying: bool = false
var is_hurt: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health_bar: ProgressBar = $HealthBar
@onready var hurt_sound: AudioStreamPlayer2D = $HurtSound
@onready var death_sound: AudioStreamPlayer2D = $DeathSound

func _ready() -> void:
	add_to_group("enemies")
	start_position = global_position
	if sprite:
		sprite.animation_finished.connect(_on_animation_finished)

func _physics_process(delta: float) -> void:
	# Apply gravity
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0
	
	if is_dying:
		velocity.x = 0
		move_and_slide()
		return
		
	if is_hurt:
		# Apply friction to knockback
		velocity.x = move_toward(velocity.x, 0, 500 * delta)
		move_and_slide()
		return
	
	# Patrol logic
	var distance_from_start: float = global_position.x - start_position.x
	
	# Turn around at patrol distance
	if abs(distance_from_start) > PATROL_DISTANCE:
		move_direction = -1 if distance_from_start > 0 else 1
	
	# Move
	velocity.x = move_direction * WALK_SPEED
	
	# Turn around at walls
	if is_on_wall():
		move_direction *= -1
	
	move_and_slide()
	
	# Update sprite
	if sprite:
		sprite.flip_h = move_direction < 0
		if abs(velocity.x) > 10:
			sprite.play("walk")
		else:
			sprite.play("idle")

func take_damage(amount: int = 1, source_position: Vector2 = Vector2.ZERO, knockback_force: Vector2 = Vector2(150, -100)) -> void:
	if is_dying:
		return
		
	health -= amount
	if health_bar:
		health_bar.value = health
		
	if health <= 0:
		die()
	else:
		is_hurt = true
		if sprite:
			sprite.play("hurt")
		if hurt_sound:
			hurt_sound.play()
		
		# Apply knockback
		if source_position != Vector2.ZERO:
			var direction = sign(global_position.x - source_position.x)
			if direction == 0: direction = 1
			velocity.x = direction * knockback_force.x
			velocity.y = knockback_force.y

func die() -> void:
	is_dying = true
	if death_sound:
		death_sound.play()
	if sprite:
		sprite.play("death")
	else:
		_on_death_complete()

func _on_animation_finished() -> void:
	if sprite.animation == "death":
		_on_death_complete()
	elif sprite.animation == "hurt":
		is_hurt = false
		# Resume patrol behavior
		sprite.play("idle")

func _on_death_complete() -> void:
	GameManager.add_score(100)
	queue_free()
