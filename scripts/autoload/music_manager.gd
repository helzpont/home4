extends Node
## Background music manager
## Picks a random track from "old school" folder and plays on loop

var audio_player: AudioStreamPlayer

const MUSIC_FOLDER = "res://assets/audio/old school/"

# List of music tracks (without .import extension)
const TRACKS: Array[String] = [
	"DavidKBD - Code injection Pack - 01 - Underbeat.ogg",
	"DavidKBD - Code injection Pack - 02 - Behind the Darkness-loop.ogg",
	"DavidKBD - Code injection Pack - 03 - Synthetic Whisper-loop.ogg",
	"DavidKBD - Code injection Pack - 04 - Secret Dissonance-loop.ogg",
	"DavidKBD - Code injection Pack - 05 - Into the Code Abyss-loop.ogg",
	"DavidKBD - Code injection Pack - 06 - Electric Inferno-loop.ogg",
	"DavidKBD - Code injection Pack - 07 - Binary Chaos-loop.ogg",
	"DavidKBD - Code injection Pack - 08 - Sentinel Cloud-loop.ogg",
	"DavidKBD - Code injection Pack - 09 - Ghost Steps-loop.ogg",
	"DavidKBD - Code injection Pack - 10 - Space Echoes-loop.ogg",
	"DavidKBD - Code injection Pack - 11 - I.A.'s Growl-loop.ogg",
	"DavidKBD - Code injection Pack - 12 - Faceless Crowd-loop.ogg",
	"DavidKBD - Code injection Pack - 13 - Between Everyone and Anyone-loop.ogg",
	"DavidKBD - Code injection Pack - 14 - There's Someone Here-loop.ogg",
]

func _ready() -> void:
	# Create audio player
	audio_player = AudioStreamPlayer.new()
	audio_player.bus = "BGM" # Use BGM bus for music
	add_child(audio_player)
	
	# Pick random track and play
	_play_random_track()

func _play_random_track() -> void:
	if TRACKS.is_empty():
		push_warning("MusicManager: No tracks available")
		return
	
	randomize()
	var track_index = randi() % TRACKS.size()
	var track_path = MUSIC_FOLDER + TRACKS[track_index]
	
	var stream = load(track_path)
	if stream:
		audio_player.stream = stream
		audio_player.play()
		print("Now playing: ", TRACKS[track_index])
	else:
		push_error("MusicManager: Failed to load track: ", track_path)

func _process(_delta: float) -> void:
	# Loop the track when it finishes
	if audio_player and not audio_player.playing and audio_player.stream:
		audio_player.play()

## Stop the music
func stop() -> void:
	if audio_player:
		audio_player.stop()

## Pause/unpause the music
func set_paused(paused: bool) -> void:
	if audio_player:
		audio_player.stream_paused = paused

## Set volume (0.0 to 1.0)
func set_volume(volume: float) -> void:
	if audio_player:
		audio_player.volume_db = linear_to_db(clamp(volume, 0.0, 1.0))

## Play a specific track by index
func play_track(index: int) -> void:
	if index >= 0 and index < TRACKS.size():
		var track_path = MUSIC_FOLDER + TRACKS[index]
		var stream = load(track_path)
		if stream:
			audio_player.stream = stream
			audio_player.play()
