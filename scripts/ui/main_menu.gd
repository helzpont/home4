extends Control

@onready var menu_panel: Control = $MenuPanel
@onready var options_panel: Control = $OptionsPanel
@onready var start_button: Button = $MenuPanel/VBoxContainer/StartButton
@onready var master_slider: HSlider = $OptionsPanel/VBoxContainer/MasterContainer/MasterSlider
@onready var bgm_slider: HSlider = $OptionsPanel/VBoxContainer/BGMContainer/BGMSlider
@onready var sfx_slider: HSlider = $OptionsPanel/VBoxContainer/SFXContainer/SFXSlider

func _ready() -> void:
	# Focus the start button for keyboard/gamepad support
	start_button.grab_focus()
	
	# Load current settings into sliders
	_update_sliders_from_settings()

func _update_sliders_from_settings() -> void:
	if has_node("/root/SettingsManager"):
		var settings = get_node("/root/SettingsManager")
		master_slider.value = settings.master_volume
		bgm_slider.value = settings.bgm_volume
		sfx_slider.value = settings.sfx_volume

func _on_start_button_pressed() -> void:
	GameManager.reset_game()
	get_tree().change_scene_to_file("res://scenes/levels/level_1_1.tscn")

func _on_options_button_pressed() -> void:
	menu_panel.visible = false
	options_panel.visible = true
	master_slider.grab_focus()
	_update_sliders_from_settings()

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
	menu_panel.visible = true
	start_button.grab_focus()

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
