#!/usr/bin/env -S godot --headless -s
extends SceneTree

# Simple test runner that runs GUT tests and exits
func _init() -> void:
	# Wait for next frame to ensure everything is initialized
	await process_frame
	
	var GutRunner = load("res://addons/gut/gui/GutRunner.tscn")
	var runner = GutRunner.instantiate()
	get_root().add_child(runner)
	
	# GutRunner uses gutconfig.json automatically
	# Just need to wait for it to complete
	await create_timer(1.0).timeout
	
	var gut = runner.get_gut()
	gut.end_run.connect(_on_tests_finished)

func _on_tests_finished() -> void:
	# Give it a moment to print results
	await create_timer(0.5).timeout
	quit()
