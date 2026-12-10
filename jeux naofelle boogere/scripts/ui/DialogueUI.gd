extends CanvasLayer

@onready var character_name: Label = %CharacterName
@onready var dialogue_text: Label = %DialogueText
@onready var choices_container: VBoxContainer = %ChoicesContainer
@onready var continue_hint: Label = %ContinueHint

var current_choices: Array[Button] = []
var typewriter_tween: Tween
var full_text: String = ""
var typing_speed: float = 0.02

func _ready() -> void:
	NarrativeManager.dialogue_started.connect(_on_dialogue_started)
	NarrativeManager.dialogue_line.connect(_on_dialogue_line)
	NarrativeManager.dialogue_ended.connect(_on_dialogue_ended)
	InputManager.action_pressed.connect(_on_action_pressed)

	visible = false

func _on_dialogue_started(dialogue_id: String) -> void:
	visible = true
	_clear_choices()
	continue_hint.visible = false

func _on_dialogue_line(character: String, text: String, portrait: Texture2D, choices: Array[Dictionary]) -> void:
	character_name.text = character
	full_text = text
	_start_typewriter(text)

	if choices.size() > 0:
		_show_choices(choices)
	else:
		_clear_choices()
		continue_hint.visible = true
		_pulse_continue_hint()

func _start_typewriter(text: String) -> void:
	dialogue_text.text = ""
	if typewriter_tween:
		typewriter_tween.kill()

	typewriter_tween = create_tween()
	for i in range(text.length() + 1):
		var idx = i
		typewriter_tween.tween_callback(_update_typewriter.bind(idx))
		typewriter_tween.tween_callback(_wait_frame.bind())
	typewriter_tween.tween_callback(_on_typing_complete.bind())

func _update_typewriter(idx: int) -> void:
	dialogue_text.text = full_text.substr(0, idx)

func _wait_frame() -> void:
	pass

func _on_typing_complete() -> void:
	pass

func _show_choices(choices: Array[Dictionary]) -> void:
	_clear_choices()
	choices_container.visible = true

	for i in range(choices.size()):
		var choice_data = choices[i]
		var btn = Button.new()
		btn.text = choice_data.get("text", "Choice " + str(i + 1))
		btn.custom_minimum_size = Vector2(0, 40)
		btn.theme_override_font_sizes/font_size = 16
		btn.pressed.connect(_on_choice_selected.bind(i))
		choices_container.add_child(btn)
		current_choices.append(btn)

func _clear_choices() -> void:
	for btn in current_choices:
		btn.queue_free()
	current_choices.clear()
	choices_container.visible = false

func _on_choice_selected(index: int) -> var node = current_choices[index]
	if node:
		NarrativeManager.choose_option(index)

func _on_dialogue_ended() -> void:
	visible = false
	_clear_choices()
	continue_hint.visible = false

func _on_action_pressed(action: String) -> void:
	if not visible:
		return

	if action in ["E", "joy_0", "SPACE", "joy_1"]:
		if typewriter_tween:
			typewriter_tween.kill()
			dialogue_text.text = full_text
			_on_typing_complete()
		elif continue_hint.visible:
			NarrativeManager.choose_option(0)

func _pulse_continue_hint() -> void:
	var tween = create_tween()
	tween.tween_property(continue_hint, "modulate:a", 0.3, 0.8)
	tween.tween_property(continue_hint, "modulate:a", 1.0, 0.8).set_loops()