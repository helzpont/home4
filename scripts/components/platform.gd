@tool
extends StaticBody2D
class_name Platform
## A reusable platform with configurable size
## Works in editor with @tool for visual editing

@export var size: Vector2 = Vector2(120, 16):
	set(value):
		size = value
		_update_size()

@export var color: Color = Color(0.4, 0.35, 0.3, 1):
	set(value):
		color = value
		_update_color()

var _sprite: ColorRect
var _collision: CollisionShape2D


func _ready() -> void:
	_ensure_children()
	_update_size()
	_update_color()


func _ensure_children() -> void:
	# Create sprite if it doesn't exist
	_sprite = get_node_or_null("Sprite") as ColorRect
	if not _sprite:
		_sprite = ColorRect.new()
		_sprite.name = "Sprite"
		add_child(_sprite)
		if Engine.is_editor_hint():
			_sprite.owner = get_tree().edited_scene_root
	
	# Create collision if it doesn't exist
	_collision = get_node_or_null("Collision") as CollisionShape2D
	if not _collision:
		_collision = CollisionShape2D.new()
		_collision.name = "Collision"
		_collision.shape = RectangleShape2D.new()
		add_child(_collision)
		if Engine.is_editor_hint():
			_collision.owner = get_tree().edited_scene_root


func _update_size() -> void:
	if not is_inside_tree():
		return
	
	_ensure_children()
	
	# Update sprite
	if _sprite:
		_sprite.position = -size / 2
		_sprite.size = size
	
	# Update collision
	if _collision and _collision.shape:
		var shape := _collision.shape as RectangleShape2D
		if shape:
			# Create a unique shape to avoid sharing
			if not shape.resource_local_to_scene:
				_collision.shape = shape.duplicate()
			_collision.shape.size = size


func _update_color() -> void:
	_ensure_children()
	if _sprite:
		_sprite.color = color
