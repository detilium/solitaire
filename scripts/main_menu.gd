extends Control

const BUTTON_CLICK_STREAM = preload("res://sound/sfx/button.ogg")

func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file("res://main.tscn")
	Audio.play_stream(BUTTON_CLICK_STREAM)

func _on_settings_button_pressed() -> void:
	var settings_menu = load("res://ui/settings_menu.tscn").instantiate()
	add_child(settings_menu)

func _on_quit_button_pressed() -> void:
	get_tree().quit()
	Audio.play_stream(BUTTON_CLICK_STREAM)
