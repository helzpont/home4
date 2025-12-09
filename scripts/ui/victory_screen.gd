extends Control

func _ready() -> void:
	$VBoxContainer/ScoreLabel.text = "Final Score: " + str(GameManager.get_score())
	$VBoxContainer/MainMenuButton.grab_focus()

func _on_main_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_quit_button_pressed() -> void:
	get_tree().quit()
