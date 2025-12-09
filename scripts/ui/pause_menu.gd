extends CanvasLayer
## Pause menu with options

@onready var pause_panel: Control = $PausePanel
@onready var options_panel: Control = $OptionsPanel
@onready var resume_button: Button = $PausePanel/VBoxContainer/ResumeButton
@onready var bgm_slider: HSlider = $OptionsPanel/VBoxContainer/BGMContainer/BGMSlider
@onready var sfx_slider: HSlider = $OptionsPanel/VBoxContainer/SFXContainer/SFXSlider
@onready var master_slider: HSlider = $OptionsPanel/VBoxContainer/MasterContainer/MasterSlider

var is_paused: bool = false

func _ready() -> void:
	# Start hidden
	visible = false
	pause_panel.visible = true
	options_panel.visible = false
	
	# Load current settings into sliders
	_update_sliders_from_settings()

func _input(event: InputEvent) -> void:
	# Check for pause input (Start button on controller, Escape on keyboard)
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		if options_panel.visible:
			_on_back_button_pressed()
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	is_paused = !is_paused
	visible = is_paused
	get_tree().paused = is_paused
	
	if is_paused:
		pause_panel.visible = true
		options_panel.visible = false
		resume_button.grab_focus()

func _update_sliders_from_settings() -> void:
	if has_node("/root/SettingsManager"):
		var settings = get_node("/root/SettingsManager")
		master_slider.value = settings.master_volume
		bgm_slider.value = settings.bgm_volume
		sfx_slider.value = settings.sfx_volume

func _on_resume_button_pressed() -> void:
	toggle_pause()

func _on_options_button_pressed() -> void:
	pause_panel.visible = false
	options_panel.visible = true
	master_slider.grab_focus()
	_update_sliders_from_settings()

func _on_main_menu_button_pressed() -> void:
	get_tree().paused = false
	is_paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_quit_button_pressed() -> void:
	# Save settings before quitting
	if has_node("/root/SettingsManager"):
		get_node("/root/SettingsManager").save_settings()
	get_tree().quit()

func _on_back_button_pressed() -> void:
	# Save settings when leaving options
	if has_node("/root/SettingsManager"):
		get_node("/root/SettingsManager").save_settings()
	
	options_panel.visible = false
	pause_panel.visible = true
	resume_button.grab_focus()

func _on_master_slider_value_changed(value: float) -> void:
	if has_node("/root/SettingsManager"):
		get_node("/root/SettingsManager").set_master_volume(value)

func _on_bgm_slider_value_changed(value: float) -> void:
	if has_node("/root/SettingsManager"):
		get_node("/root/SettingsManager").set_bgm_volume(value)

func _on_sfx_slider_value_changed(value: float) -> void:
	if has_node("/root/SettingsManager"):
		get_node("/root/SettingsManager").set_sfx_volume(value)

func _on_reset_button_pressed() -> void:
	if has_node("/root/SettingsManager"):
		get_node("/root/SettingsManager").reset_to_defaults()
		_update_sliders_from_settings()
