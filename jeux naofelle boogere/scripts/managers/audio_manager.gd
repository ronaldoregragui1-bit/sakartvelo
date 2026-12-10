extends Node

# Audio Manager - Optimized for low-end hardware
# Uses simple AudioStreamPlayers instead of complex audio buses

@onready var music_player: AudioStreamPlayer = %MusicPlayer
@onready var sfx_player: AudioStreamPlayer = %SFXPlayer
@onready var ui_player: AudioStreamPlayer = %UIPlayer

var music_volume: float = 0.5
var sfx_volume: float = 0.7
var ui_volume: float = 0.5

# Sound effect cache
var sfx_cache: Dictionary = {}

func _ready() -> void:
	music_player.volume_db = linear_to_db(music_volume)
	sfx_player.volume_db = linear_to_db(sfx_volume)
	ui_player.volume_db = linear_to_db(ui_volume)

func play_music(stream: AudioStream, fade_time: float = 1.0) -> void:
	if music_player.playing:
		music_player.stream = stream
		# Simple crossfade would go here
	else:
		music_player.stream = stream
		music_player.play()

func stop_music(fade_time: float = 1.0) -> void:
	music_player.stop()

func play_sfx(sound_name: String, position: Vector3 = Vector3.ZERO, volume_multiplier: float = 1.0) -> void:
	# For 3D positional audio, we'd use AudioStreamPlayer3D
	# For now, simple 2D playback
	if sfx_cache.has(sound_name):
		var stream = sfx_cache[sound_name]
		sfx_player.stream = stream
		sfx_player.volume_db = linear_to_db(sfx_volume * volume_multiplier)
		sfx_player.play()

func play_ui_sfx(sound_name: String) -> void:
	if sfx_cache.has(sound_name):
		var stream = sfx_cache[sound_name]
		ui_player.stream = stream
		ui_player.volume_db = linear_to_db(ui_volume)
		ui_player.play()

func preload_sfx(name: String, path: String) -> void:
	var stream = load(path)
	if stream:
		sfx_cache[name] = stream

func set_music_volume(vol: float) -> void:
	music_volume = clamp(vol, 0.0, 1.0)
	music_player.volume_db = linear_to_db(music_volume)

func set_sfx_volume(vol: float) -> void:
	sfx_volume = clamp(vol, 0.0, 1.0)
	sfx_player.volume_db = linear_to_db(sfx_volume)

func set_ui_volume(vol: float) -> void:
	ui_volume = clamp(vol, 0.0, 1.0)
	ui_player.volume_db = linear_to_db(ui_volume)

func linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log10(linear)

# Generate procedural sound effects for booger theme (no external assets needed)
func generate_booger_sounds() -> void:
	# We'll create simple synthesized sounds at runtime
	# This avoids needing external audio files
	pass