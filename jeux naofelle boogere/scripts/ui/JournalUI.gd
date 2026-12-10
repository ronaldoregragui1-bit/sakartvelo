extends CanvasLayer

@onready var entries_list: ItemList = %EntriesList
@onready var content_label: RichTextLabel = %ContentLabel
@onready var category_tabs: TabContainer = %CategoryTabs
@onready var main_tab: TabBar = %MainTab

var current_category: String = "main"
var current_entry_id: String = ""

func _ready() -> void:
	GameManager.game_state_changed.connect(_on_game_state_changed)
	NarrativeManager.journal_entry_added.connect(_on_journal_updated)
	InputManager.action_pressed.connect(_on_action_pressed)

	entries_list.item_selected.connect(_on_entry_selected)
	main_tab.tab_changed.connect(_on_tab_changed)

	visible = false
	_refresh_entries()

func _on_game_state_changed(state: GameManager.GameState) -> void:
	if state == GameManager.GameState.JOURNAL:
		visible = true
		_refresh_entries()
	elif state == GameManager.GameState.PLAYING:
		visible = false

func _on_journal_updated(entry_id: String) -> void:
	if visible:
		_refresh_entries()

func _on_tab_changed(tab_idx: int) -> void:
	var categories = ["main", "character", "lore"]
	current_category = categories[tab_idx]
	_refresh_entries()

func _refresh_entries() -> void:
	entries_list.clear()
	var entries = NarrativeManager.get_journal_entries(current_category)
	for entry in entries:
		entries_list.add_item(entry.title)
		entries_list.set_item_metadata(entries_list.get_item_count() - 1, entry.id)

	if entries.size() > 0:
		entries_list.select(0)
		_on_entry_selected(0)
	else:
		content_label.text = "[No entries in this category]"

func _on_entry_selected(index: int) -> void:
	var entry_id = entries_list.get_item_metadata(index)
	if entry_id:
		current_entry_id = entry_id
		var entry = NarrativeManager.journal.get(entry_id)
		if entry:
			content_label.text = entry.content

func _on_action_pressed(action: String) -> void:
	if not visible:
		return

	if action in ["J", "ESCAPE", "joy_9"]:
		GameManager.toggle_journal()