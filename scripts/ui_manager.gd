extends CanvasLayer

const NEW_CLICK_SOUND : AudioStream = preload("res://sound/sfx/shuffle_02.ogg")

@onready var SETTINGS_SCREEN: PackedScene = preload("res://ui/settings_menu.tscn")

@onready var board : Node2D = %Board

func _ready() -> void:
	board.on_win.connect(_on_board_win)

func _on_new_button_pressed() -> void:
	restart()

func _on_play_again_button_pressed() -> void:
	restart()

func restart() -> void:
	Audio.play_stream(NEW_CLICK_SOUND)
	get_tree().reload_current_scene()

func _on_settings_button_pressed() -> void:
	var settings_screen = SETTINGS_SCREEN.instantiate()
	add_child(settings_screen)

func _on_quit_button_pressed() -> void:
	get_tree().quit()

func _on_board_win() -> void:
	Audio.play_jingle()
	%WinPopup.show()
