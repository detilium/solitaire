extends Node2D

@export var tracks : Array[AudioStream]

var current_track_index := 0

func _ready() -> void:
	tracks.shuffle()
	
	var audio_settings = ConfigFileHandler.load_audio_settings()
	if audio_settings.play_music:
		play_current_track()

func is_playing_music() -> bool:
	return %Music.playing

# Stop music playback
func stop_music() -> void:
	%Music.stop()

# Start music playback
func start_music() -> void:
	play_current_track()

# Play the given audio stream
func play_stream(stream: AudioStream) -> void:
	if stream:
		%Sfx.stream = stream
		%Sfx.play()

func play_jingle() -> void:
	%Jingle.play()

func play_current_track() -> void:
	var track = tracks[current_track_index]
	%Music.stream = track
	print("playing track: ", current_track_index)
	%Music.play()

func advance_queue() -> void:
	current_track_index += 1
	if current_track_index > len(tracks) - 1:
		current_track_index = 0

func _on_track_finished() -> void:
	print("track finished")
	advance_queue()
	play_current_track()
