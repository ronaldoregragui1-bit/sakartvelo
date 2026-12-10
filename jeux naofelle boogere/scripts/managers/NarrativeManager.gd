extends Node

signal dialogue_started(dialogue_id: String)
signal dialogue_line(character: String, text: String, portrait: Texture2D, choices: Array[Dictionary])
signal dialogue_ended()
signal journal_entry_added(entry_id: String)
signal lore_discovered(lore_id: String)

class DialogueNode:
	var id: String
	var character: String
	var text: String
	var portrait: Texture2D
	var choices: Array[Dictionary] = []
	var conditions: Dictionary = {}
	var effects: Dictionary = {}
	var next_node: String = ""

class JournalEntry:
	var id: String
	var title: String
	var content: String
	var category: String = "main"
	var unlocked: bool = false
	var timestamp: int = 0

	func setup(entry_id: String, entry_title: String, entry_content: String, entry_category: String, is_unlocked: bool, entry_timestamp: int):
		id = entry_id
		title = entry_title
		content = entry_content
		category = entry_category
		unlocked = is_unlocked
		timestamp = entry_timestamp
		return self

var current_dialogue: Array[DialogueNode] = []
var current_node_index: int = 0
var dialogue_stack: Array[Dictionary] = []
var journal: Dictionary = {}
var discovered_lore: Array[String] = []

var CHAPTER_DATA = {
	1: {
		"title": "The Spark",
		"objective": "Reach the old metro station",
		"starting_position": Vector3(0, 1, 0),
		"key_locations": ["apartment", "market_square", "metro_entrance"],
		"narrative_beats": ["wake_up", "radio_broadcast", "neighbor_knock", "escape_building", "market_crossing", "metro_descent"]
	},
	2: {
		"title": "Underground",
		"objective": "Navigate the tunnels to the river",
		"starting_position": Vector3(-50, -10, 20),
		"key_locations": ["metro_tunnel", "maintenance_room", "collapsed_section", "river_access"],
		"narrative_beats": ["tunnel_walk", "stranger_encounter", "collapse_choice", "river_reached"]
	},
	3: {
		"title": "The Crossing",
		"objective": "Cross the bridge before dawn",
		"starting_position": Vector3(-120, 5, 80),
		"key_locations": ["bridge_approach", "checkpoint", "bridge_mid", "far_shore"],
		"narrative_beats": ["bridge_approach", "checkpoint_stealth", "bridge_crossing", "dawn_escape"]
	}
}

func _ready() -> void:
	_initialize_journal()

func _initialize_journal() -> void:
	journal = {
		"prologue": JournalEntry.new().setup("prologue", "Prologue", "The skies over Kavkasia darkened on August 7th. By morning, the district was cut off.", "main", true, 0),
		"character_notes": JournalEntry.new().setup("character_notes", "Character Notes", "", "character", false, 0),
		"lore_kavkasia": JournalEntry.new().setup("lore_kavkasia", "History of Kavkasia", "A disputed region with ancient roots, caught between empires. The 2008 conflict was merely the latest chapter.", "lore", false, 0),
		"lore_metro": JournalEntry.new().setup("lore_metro", "The Metro System", "Built in the 1960s as both transit and shelter. The deep tunnels may be the only way out.", "lore", false, 0),
		"lore_bridge": JournalEntry.new().setup("lore_bridge", "The Iron Bridge", "The sole crossing over the Mtkvari gorge. Heavily guarded. Cross at night or not at all.", "lore", false, 0),
		"contacts": JournalEntry.new().setup("contacts", "Contacts", "", "character", false, 0)
	}

func start_chapter(chapter: int) -> void:
	var data = CHAPTER_DATA.get(chapter, {})
	if data:
		get_node("/root/GameManager").current_objective = data.objective
		get_node("/root/GameManager").objective_updated.emit(data.objective)
		_play_chapter_intro(chapter)

func _play_chapter_intro(chapter: int) -> void:
	var intro_dialogue = _get_chapter_intro(chapter)
	if intro_dialogue:
		start_dialogue(intro_dialogue)

func _get_chapter_intro(chapter: int) -> Array[DialogueNode]:
	match chapter:
		1:
			return _build_dialogue_chain([
				{"id": "c1_intro_1", "character": "Niko", "text": "Another night of artillery. Another morning of smoke.", "portrait": null, "choices": []},
				{"id": "c1_intro_2", "character": "Radio", "text": "[STATIC] ...ceasefire negotiations collapsed... troops advancing from the north... all civilians advised to shelter... [STATIC]", "portrait": null, "choices": []},
				{"id": "c1_intro_3", "character": "Niko", "text": "Shelter. Right. My apartment's on the third floor with windows facing the square. Not exactly a bunker.", "portrait": null, "choices": []},
				{"id": "c1_intro_4", "character": "Niko", "text": "The metro station on Rustaveli. Deep tunnels. If I can reach it before the main roads are cut...", "portrait": null, "choices": []}
			])
		2:
			return _build_dialogue_chain([
				{"id": "c2_intro_1", "character": "Niko", "text": "Down here the air tastes of rust and old concrete. The trains haven't run in days.", "portrait": null, "choices": []},
				{"id": "c2_intro_2", "character": "Niko", "text": "But the tunnels go past the front lines. Follow the old service line to the river crossing.", "portrait": null, "choices": []}
			])
		3:
			return _build_dialogue_chain([
				{"id": "c3_intro_1", "character": "Niko", "text": "The Iron Bridge. One way across the gorge. One way out.", "portrait": null, "choices": []},
				{"id": "c3_intro_2", "character": "Niko", "text": "Dawn in two hours. If I'm on that bridge when the sun comes up, I'm a silhouette against the sky.", "portrait": null, "choices": []}
			])
	return []

func _build_dialogue_chain(data: Array[Dictionary]) -> Array[DialogueNode]:
	var chain: Array[DialogueNode] = []
	for i in data.size():
		var node = DialogueNode.new()
		node.id = data[i].id
		node.character = data[i].character
		node.text = data[i].text
		node.portrait = data[i].portrait
		node.choices = data[i].choices
		if i < data.size() - 1:
			node.next_node = data[i + 1].id
		chain.append(node)
	return chain

func start_dialogue(dialogue_nodes: Array[DialogueNode]) -> void:
	current_dialogue = dialogue_nodes
	current_node_index = 0
	get_node("/root/GameManager").change_state(get_node("/root/GameManager").GameState.DIALOGUE)
	_advance_dialogue()

func _advance_dialogue() -> void:
	if current_node_index >= current_dialogue.size():
		end_dialogue()
		return

	var node = current_dialogue[current_node_index]
	dialogue_line.emit(node.character, node.text, node.portrait, node.choices)

func choose_option(choice_index: int) -> void:
	var node = current_dialogue[current_node_index]
	if choice_index < node.choices.size():
		var choice = node.choices[choice_index]
		if choice.has("effect"):
			_apply_effect(choice.effect)
		if choice.has("next_node"):
			_jump_to_node(choice.next_node)
		else:
			current_node_index += 1
			_advance_dialogue()

func _jump_to_node(node_id: String) -> void:
	for i in current_dialogue.size():
		if current_dialogue[i].id == node_id:
			current_node_index = i
			_advance_dialogue()
			return
	end_dialogue()

func _apply_effect(effect: Dictionary) -> void:
	if effect.has("unlock_journal"):
		unlock_journal_entry(effect.unlock_journal)
	if effect.has("discover_lore"):
		discover_lore(effect.discover_lore)
	if effect.has("set_objective"):
		get_node("/root/GameManager").set_objective(effect.set_objective)
	if effect.has("advance_chapter"):
		get_node("/root/GameManager").advance_chapter()

func end_dialogue() -> void:
	current_dialogue = []
	current_node_index = 0
	if get_node("/root/GameManager").current_state == get_node("/root/GameManager").GameState.DIALOGUE:
		get_node("/root/GameManager").change_state(get_node("/root/GameManager").GameState.PLAYING)
	dialogue_ended.emit()

func unlock_journal_entry(entry_id: String) -> void:
	if journal.has(entry_id) and not journal[entry_id].unlocked:
		journal[entry_id].unlocked = true
		journal[entry_id].timestamp = Time.get_unix_time_from_system()
		journal_entry_added.emit(entry_id)
		get_node("/root/SaveManager").save_journal(journal)

func discover_lore(lore_id: String) -> void:
	if lore_id not in discovered_lore:
		discovered_lore.append(lore_id)
		lore_discovered.emit(lore_id)
		unlock_journal_entry("lore_" + lore_id.to_lower())
		get_node("/root/SaveManager").save_lore(discovered_lore)

func get_journal_entries(category: String = "") -> Array[JournalEntry]:
	var entries: Array[JournalEntry] = []
	for entry in journal.values():
		if entry.unlocked and (category == "" or entry.category == category):
			entries.append(entry)
	return entries

func add_character_note(name: String, note: String) -> void:
	if journal.has("character_notes"):
		var entry = journal["character_notes"]
		if entry.content != "":
			entry.content += "\n\n---\n\n"
		entry.content += "**" + name + "**: " + note
		get_node("/root/SaveManager").save_journal(journal)