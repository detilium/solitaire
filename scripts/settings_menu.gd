extends Control

@onready var play_music_toggle: CheckButton = %PlayMusicButton
@onready var music_volume_slider: HSlider = %MusicVolumeSlider
@onready var sfx_volume_slider: HSlider = %SfxVolumeSlider

var music_bus_index: int
var sfx_bus_index: int

func _ready() -> void:
	music_bus_index = AudioServer.get_bus_index("Music")
	sfx_bus_index = AudioServer.get_bus_index("Sfx")
	
	var audio_settings = ConfigFileHandler.load_audio_settings()
	
	var music_volume = AudioServer.get_bus_volume_linear(music_bus_index)
	music_volume_slider.set_value_no_signal(audio_settings.music_volume)
	
	var sfx_volume = AudioServer.get_bus_volume_linear(sfx_bus_index)
	sfx_volume_slider.set_value_no_signal(audio_settings.sfx_volume)
	
	#play_music_toggle.set_pressed_no_signal(Audio.is_playing_music())
	play_music_toggle.set_pressed_no_signal(audio_settings.play_music)

func _input(_event) -> void:
	if Input.is_action_just_pressed("back"):
		close()

func _on_play_music_button_toggled(toggled_on: bool) -> void:
	ConfigFileHandler.save_audio_setting("play_music", toggled_on)
	if toggled_on:
		Audio.start_music()
	else:
		Audio.stop_music()

func _on_music_volume_slider_drag_ended(value_changed: bool) -> void:
	if value_changed:
		var value = music_volume_slider.value
		ConfigFileHandler.save_audio_setting("music_volume", music_volume_slider.value)
		AudioServer.set_bus_volume_linear(music_bus_index, value)

func _on_sfx_volume_slider_drag_ended(value_changed: bool) -> void:
	if value_changed:
		var value = sfx_volume_slider.value
		ConfigFileHandler.save_audio_setting("sfx_volume", value)
		AudioServer.set_bus_volume_linear(sfx_bus_index, value)

func _on_back_button_pressed() -> void:
	close()

func close() -> void:
	queue_free()
