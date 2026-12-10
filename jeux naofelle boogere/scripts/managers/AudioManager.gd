extends Node

class_name AudioManager

@export var master_volume: float = 1.0
@export var music_volume: float = 0.7
@export var sfx_volume: float = 1.0
@export var voice_volume: float = 1.0
@export var ambient_volume: float = 0.6

var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var voice_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var current_music: String = ""
var music_fade_tween: Tween

const MAX_SFX_CHANNELS = 16

func _ready() -> void:
	_setup_audio_buses()
	_create_players()
	_load_settings()

func _setup_audio_buses() -> void:
	var audio_server = AudioServer
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(master_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(music_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(sfx_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Voice"), linear_to_db(voice_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), linear_to_db(ambient_volume))

func _create_players() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	music_player.autoplay = false
	add_child(music_player)

	voice_player = AudioStreamPlayer.new()
	voice_player.bus = "Voice"
	voice_player.autoplay = false
	add_child(voice_player)

	ambient_player = AudioStreamPlayer.new()
	ambient_player.bus = "Ambient"
	ambient_player.autoplay = false
	ambient_player.stream = load("res://assets/audio/ambient/city_ambience.ogg") if ResourceLoader.exists("res://assets/audio/ambient/city_ambience.ogg") else null
	ambient_player.loop = true
	add_child(ambient_player)

	for i in range(MAX_SFX_CHANNELS):
		var player = AudioStreamPlayer.new()
		player.bus = "SFX"
		player.autoplay = false
		sfx_players.append(player)
		add_child(player)

func _load_settings() -> void:
	var config = ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		master_volume = config.get_value("audio", "master_volume", 1.0)
		music_volume = config.get_value("audio", "music_volume", 0.7)
		sfx_volume = config.get_value("audio", "sfx_volume", 1.0)
		voice_volume = config.get_value("audio", "voice_volume", 1.0)
		ambient_volume = config.get_value("audio", "ambient_volume", 0.6)
		_apply_volumes()

func _save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "voice_volume", voice_volume)
	config.set_value("audio", "ambient_volume", ambient_volume)
	config.save("user://settings.cfg")

func _apply_volumes() -> void:
	var audio_server = AudioServer
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(master_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(music_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(sfx_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Voice"), linear_to_db(voice_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), linear_to_db(ambient_volume))

func play_music(track_path: String, fade_time: float = 2.0) -> void:
	if current_music == track_path:
		return

	var new_stream = load(track_path) if ResourceLoader.exists(track_path) else null
	if not new_stream:
		print("Music track not found: ", track_path)
		return

	if music_fade_tween:
		music_fade_tween.kill()

	if music_player.playing:
		music_fade_tween = create_tween()
		music_fade_tween.tween_property(AudioServer, "bus_volume_db:Music", linear_to_db(0.0), fade_time / 2)
		music_fade_tween.tween_callback(_switch_music.bind(new_stream, track_path))
		music_fade_tween.tween_property(AudioServer, "bus_volume_db:Music", linear_to_db(music_volume), fade_time / 2)
	else:
		_switch_music(new_stream, track_path)

func _switch_music(stream: AudioStream, track_path: String) -> void:
	music_player.stream = stream
	music_player.play()
	current_music = track_path

func stop_music(fade_time: float = 1.0) -> void:
	if music_fade_tween:
		music_fade_tween.kill()
	music_fade_tween = create_tween()
	music_fade_tween.tween_property(AudioServer, "bus_volume_db:Music", linear_to_db(0.0), fade_time)
	music_fade_tween.tween_callback(music_player.stop.bind())
	music_fade_tween.tween_callback(_restore_music_volume.bind())
	current_music = ""

func _restore_music_volume() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(music_volume))

func play_sfx(sfx_name: String, position: Vector3 = Vector3.ZERO, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream = _get_sfx_stream(sfx_name)
	if not stream:
		return

	var player = _get_free_sfx_player()
	if not player:
		player = sfx_players[0]

	player.stream = stream
	player.volume_scale = db_to_linear(volume_db)
	player.pitch_scale = pitch

	if position != Vector3.ZERO:
		player.global_position = position

	player.play()

func _get_sfx_stream(name: String) -> AudioStream:
	var path = "res://assets/audio/sfx/" + name + ".ogg"
	if ResourceLoader.exists(path):
		return load(path)

	var alt_path = "res://assets/audio/sfx/" + name + ".wav"
	if ResourceLoader.exists(alt_path):
		return load(alt_path)

	print("SFX not found: ", name)
	return null

func _get_free_sfx_player() -> AudioStreamPlayer:
	for player in sfx_players:
		if not player.playing:
			return player
	return null

func play_voice(line_path: String) -> void:
	var stream = load(line_path) if ResourceLoader.exists(line_path) else null
	if stream:
		voice_player.stream = stream
		voice_player.play()

func play_ambient(ambient_name: String, fade_time: float = 3.0) -> void:
	var stream = load("res://assets/audio/ambient/" + ambient_name + ".ogg") if ResourceLoader.exists("res://assets/audio/ambient/" + ambient_name + ".ogg") else null
	if not stream:
		return

	if ambient_player.playing:
		var tween = create_tween()
		tween.tween_property(ambient_player, "volume_db", -80, fade_time / 2)
		tween.tween_callback(_switch_ambient.bind(stream))
		tween.tween_property(ambient_player, "volume_db", linear_to_db(ambient_volume), fade_time / 2)
	else:
		_switch_ambient(stream)

func _switch_ambient(stream: AudioStream) -> void:
	ambient_player.stream = stream
	ambient_player.play()

func stop_ambient(fade_time: float = 2.0) -> void:
	if ambient_player.playing:
		var tween = create_tween()
		tween.tween_property(ambient_player, "volume_db", -80, fade_time)
		tween.tween_callback(ambient_player.stop.bind())

func set_master_volume(vol: float) -> void:
	master_volume = clamp(vol, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(master_volume))
	_save_settings()

func set_music_volume(vol: float) -> void:
	music_volume = clamp(vol, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(music_volume))
	_save_settings()

func set_sfx_volume(vol: float) -> void:
	sfx_volume = clamp(vol, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(sfx_volume))
	_save_settings()

func set_voice_volume(vol: float) -> void:
	voice_volume = clamp(vol, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), linear_to_db(voice_volume))
	_save_settings()

func set_ambient_volume(vol: float) -> void:
	ambient_volume = clamp(vol, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), linear_to_db(ambient_volume))
	_save_settings()

static func linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log10(linear)

static func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)

func play_footstep(surface_type: String = "concrete") -> void:
	var variation = randi_range(1, 4)
	play_sfx("footstep_" + surface_type + "_" + str(variation))

func play_heartbeat(intensity: float) -> void:
	var rate = lerp(0.5, 2.0, intensity)
	play_sfx("heartbeat", Vector3.ZERO, 0.0, rate)