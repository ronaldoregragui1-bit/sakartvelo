extends Node

signal save_completed(slot: int, success: bool)
signal load_completed(slot: int, success: bool)

const SAVE_SLOTS = 3
const AUTOSAVE_SLOT = 0
const SAVE_VERSION = 1

var current_slot: int = 1

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://saves")

func new_game() -> void:
	var save_data = _create_empty_save()
	save_data.playtime = 0
	save_data.chapter = 1
	save_data.objective = "Find a way out of the district"
	save_data.position = Vector3(0, 1, 0)
	save_data.rotation = 0
	save_data.timestamp = Time.get_unix_time_from_system()
	_save_to_slot(AUTOSAVE_SLOT, save_data)
	current_slot = AUTOSAVE_SLOT

func save_game(slot: int = -1) -> void:
	if slot == -1:
		slot = current_slot
	if slot == AUTOSAVE_SLOT:
		slot = current_slot if current_slot != 0 else 1

	var save_data = _collect_save_data()
	save_data.timestamp = Time.get_unix_time_from_system()
	_save_to_slot(slot, save_data)
	current_slot = slot
	save_completed.emit(slot, true)

func autosave() -> void:
	var save_data = _collect_save_data()
	save_data.timestamp = Time.get_unix_time_from_system()
	_save_to_slot(AUTOSAVE_SLOT, save_data)
	save_completed.emit(AUTOSAVE_SLOT, true)

func save_checkpoint(chapter: int, objective: String, position: Vector3, rotation: float = 0) -> void:
	var save_data = _collect_save_data()
	save_data.chapter = chapter
	save_data.objective = objective
	save_data.position = position
	save_data.rotation = rotation
	save_data.timestamp = Time.get_unix_time_from_system()
	_save_to_slot(AUTOSAVE_SLOT, save_data)

func load_game(slot: int = -1) -> bool:
	if slot == -1:
		slot = _get_latest_save_slot()
	if slot == -1:
		load_completed.emit(-1, false)
		return false

	var save_data = _load_from_slot(slot)
	if not save_data:
		load_completed.emit(slot, false)
		return false

	if save_data.version != SAVE_VERSION:
		print("Save version mismatch, attempting migration...")
		save_data = _migrate_save(save_data)

	_apply_save_data(save_data)
	current_slot = slot
	load_completed.emit(slot, true)
	return true

func _collect_save_data() -> Dictionary:
	var data = _create_empty_save()

	data.playtime = Time.get_ticks_msec() / 1000.0
	data.chapter = get_node("/root/GameManager").current_chapter
	data.objective = get_node("/root/GameManager").current_objective

	if get_node("/root/GameManager").player:
		data.position = get_node("/root/GameManager").player.global_position
		data.rotation = get_node("/root/GameManager").player.rotation.y

	data.inventory = _serialize_inventory()
	data.journal = _serialize_journal()
	data.discovered_lore = get_node("/root/NarrativeManager").discovered_lore
	data.game_flags = _serialize_game_flags()
	data.settings = _serialize_settings()

	return data

func _apply_save_data(data: Dictionary) -> void:
	get_node("/root/GameManager").current_chapter = data.chapter
	get_node("/root/GameManager").current_objective = data.objective

	if get_node("/root/GameManager").player:
		get_node("/root/GameManager").player.global_position = data.position
		get_node("/root/GameManager").player.rotation.y = data.rotation

	_deserialize_inventory(data.inventory)
	_deserialize_journal(data.journal)
	get_node("/root/NarrativeManager").discovered_lore = data.discovered_lore
	_deserialize_game_flags(data.game_flags)
	_deserialize_settings(data.settings)

	get_node("/root/GameManager").chapter_changed.emit(get_node("/root/GameManager").current_chapter)
	get_node("/root/GameManager").objective_updated.emit(get_node("/root/GameManager").current_objective)

func _create_empty_save() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"playtime": 0,
		"chapter": 1,
		"objective": "",
		"position": Vector3.ZERO,
		"rotation": 0,
		"inventory": {},
		"journal": {},
		"discovered_lore": [],
		"game_flags": {},
		"settings": {},
		"timestamp": 0
	}

func _serialize_inventory() -> Dictionary:
	# Implement when inventory system exists
	return {}

func _deserialize_inventory(data: Dictionary) -> void:
	# Implement when inventory system exists
	pass

func _serialize_journal() -> Dictionary:
	var journal_data = {}
	for key in get_node("/root/NarrativeManager").journal:
		var entry = get_node("/root/NarrativeManager").journal[key]
		if entry.unlocked:
			journal_data[key] = {
				"unlocked": entry.unlocked,
				"timestamp": entry.timestamp
			}
	return journal_data

func _deserialize_journal(data: Dictionary) -> void:
	for key in data:
		if get_node("/root/NarrativeManager").journal.has(key):
			get_node("/root/NarrativeManager").journal[key].unlocked = data[key].unlocked
			get_node("/root/NarrativeManager").journal[key].timestamp = data[key].timestamp

func _serialize_game_flags() -> Dictionary:
	# Global game state flags
	return {
		"metro_key_found": false,
		"met_stranger": false,
		"bridge_code_known": false,
		"helped_civilians": 0
	}

func _deserialize_game_flags(data: Dictionary) -> void:
	# Apply flags to game systems
	pass

func _serialize_settings() -> Dictionary:
	return {
		"master_volume": get_node("/root/AudioManager").master_volume,
		"music_volume": get_node("/root/AudioManager").music_volume,
		"sfx_volume": get_node("/root/AudioManager").sfx_volume,
		"voice_volume": get_node("/root/AudioManager").voice_volume,
		"ambient_volume": get_node("/root/AudioManager").ambient_volume,
		"mouse_sensitivity": get_node("/root/InputManager").mouse_sensitivity,
		"invert_y": get_node("/root/InputManager").invert_y,
		"subtitles": true,
		"language": "en"
	}

func _deserialize_settings(data: Dictionary) -> void:
	get_node("/root/AudioManager").set_master_volume(data.get("master_volume", 1.0))
	get_node("/root/AudioManager").set_music_volume(data.get("music_volume", 0.7))
	get_node("/root/AudioManager").set_sfx_volume(data.get("sfx_volume", 1.0))
	get_node("/root/AudioManager").set_voice_volume(data.get("voice_volume", 1.0))
	get_node("/root/AudioManager").set_ambient_volume(data.get("ambient_volume", 0.6))
	get_node("/root/InputManager").set_mouse_sensitivity(data.get("mouse_sensitivity", 1.0))
	get_node("/root/InputManager").set_invert_y(data.get("invert_y", false))

func _save_to_slot(slot: int, data: Dictionary) -> void:
	var file = FileAccess.open("user://saves/save_slot_" + str(slot) + ".save", FileAccess.WRITE)
	if file:
		var json = JSON.stringify(data, "\t")
		file.store_string(json)
		file.close()
		print("Saved to slot ", slot)
	else:
		print("Failed to save to slot ", slot)
		save_completed.emit(slot, false)

func _load_from_slot(slot: int) -> Dictionary:
	var path = "user://saves/save_slot_" + str(slot) + ".save"
	if not FileAccess.file_exists(path):
		return {}

	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		var json = file.get_as_text()
		file.close()
		var result = JSON.parse_string(json)
		if result is Dictionary:
			return result
	return {}

func _get_latest_save_slot() -> int:
	var latest_slot = -1
	var latest_time = 0

	for i in range(SAVE_SLOTS + 1):
		var path = "user://saves/save_slot_" + str(i) + ".save"
		if FileAccess.file_exists(path):
			var file = FileAccess.open(path, FileAccess.READ)
			if file:
				var json = file.get_as_text()
				file.close()
				var data = JSON.parse_string(json)
				if data is Dictionary and data.has("timestamp"):
					if data.timestamp > latest_time:
						latest_time = data.timestamp
						latest_slot = i

	return latest_slot

func _migrate_save(data: Dictionary) -> Dictionary:
	# Handle version migrations
	data.version = SAVE_VERSION
	return data

func get_save_info(slot: int) -> Dictionary:
	var path = "user://saves/save_slot_" + str(slot) + ".save"
	if not FileAccess.file_exists(path):
		return {"empty": true}

	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return {"empty": true}

	var json = file.get_as_text()
	file.close()
	var data = JSON.parse_string(json)

	if data is Dictionary:
		return {
			"empty": false,
			"chapter": data.get("chapter", 1),
			"objective": data.get("objective", ""),
			"playtime": data.get("playtime", 0),
			"timestamp": data.get("timestamp", 0),
			"version": data.get("version", 0)
		}
	return {"empty": true}

func delete_save(slot: int) -> void:
	var path = "user://saves/save_slot_" + str(slot) + ".save"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func save_journal(_journal: Dictionary) -> void:
	# Journal data is included in the next normal save/autosave.
	pass

func save_lore(_lore: Array[String]) -> void:
	# Lore discoveries are included in the next normal save/autosave.
	pass
