extends CanvasLayer
## Debug overlay for visualizing motion inputs and game state

@onready var fps_label: Label = $Panel/VBox/FPSLabel
@onready var stick_label: Label = $Panel/VBox/StickLabel
@onready var direction_label: Label = $Panel/VBox/DirectionLabel
@onready var motion_label: Label = $Panel/VBox/MotionLabel
@onready var health_label: Label = $Panel/VBox/HealthLabel
@onready var state_label: Label = $Panel/VBox/StateLabel
@onready var keyboard_label: Label = $Panel/VBox/KeyboardLabel
@onready var input_history_label: Label = $Panel/VBox/InputHistoryLabel
@onready var stick_visual: Control = $StickVisualizer

var last_motion: String = ""

func _ready() -> void:
	add_to_group("debug_ui")
	visible = MotionInputManager.debug_mode
	
	# Connect signals
	MotionInputManager.motion_detected.connect(_on_motion_detected)
	GameManager.player_health_changed.connect(_on_health_changed)

func _process(_delta: float) -> void:
	if not visible:
		return
	
	# Update FPS
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	
	# Update stick position
	var stick_pos: Vector2 = MotionInputManager.get_stick_position()
	stick_label.text = "Stick: (%.2f, %.2f)" % [stick_pos.x, stick_pos.y]
	
	# Update direction
	var direction = MotionInputManager.get_last_direction()
	direction_label.text = "Direction: %s" % MotionInputManager.direction_to_string(direction)
	
	# Update motion
	motion_label.text = "Last Motion: %s" % last_motion
	
	# Update health
	health_label.text = "Health: %d/%d" % [GameManager.get_health(), GameManager.MAX_HEALTH]
	
	# Update keyboard mode
	keyboard_label.text = "Keyboard Mode: %s (press K to toggle)" % ("ON" if MotionInputManager.keyboard_mode else "OFF")
	
	# Update input history
	var history: Array[Dictionary] = MotionInputManager.get_input_history()
	var history_str: String = "Input History: "
	for i in range(min(8, history.size())):
		var idx: int = history.size() - 1 - i
		history_str += MotionInputManager.direction_to_string(history[idx]["direction"]) + " "
	input_history_label.text = history_str
	
	# Update player state
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_method("get_state_machine"):
		state_label.text = "State: %s" % player.get_state_machine().get_state_name()
	
	# Update stick visualizer
	_update_stick_visual(stick_pos)

func _on_motion_detected(motion_name: String) -> void:
	last_motion = motion_name

func _on_health_changed(new_health: int, _max_health: int) -> void:
	# Flash red on damage
	if new_health < GameManager.get_health():
		$Panel.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		$Panel.modulate = Color.WHITE

func _update_stick_visual(_stick_pos: Vector2) -> void:
	if stick_visual:
		stick_visual.queue_redraw()

func _draw_stick_visual() -> void:
	var stick_pos: Vector2 = MotionInputManager.get_stick_position()
	var center: Vector2 = Vector2(50, 50)
	var radius: float = 40.0
	
	# Draw deadzone circle
	stick_visual.draw_circle(center, radius * MotionInputManager.DEADZONE, Color(0.3, 0.3, 0.3, 0.5))
	
	# Draw outer circle
	stick_visual.draw_arc(center, radius, 0, TAU, 32, Color.WHITE, 2.0)
	
	# Draw stick position
	var stick_display: Vector2 = center + stick_pos * radius
	stick_visual.draw_circle(stick_display, 5, Color.YELLOW)
	
	# Draw line from center to stick
	stick_visual.draw_line(center, stick_display, Color.YELLOW, 2.0)
