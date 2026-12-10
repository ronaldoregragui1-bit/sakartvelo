extends CanvasLayer

@onready var health_bar: ProgressBar = %HealthBar
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var posture_label: Label = %PostureIndicator
@onready var objective_text: Label = %ObjectiveText
@onready var interaction_prompt: Label = %InteractionPrompt
@onready var chapter_title: Label = %ChapterTitle
@onready var context_hint: Label = %ContextHint

var chapter_title_tween: Tween

func _ready() -> void:
	GameManager.game_state_changed.connect(_on_game_state_changed)
	GameManager.objective_updated.connect(_on_objective_updated)
	GameManager.chapter_changed.connect(_on_chapter_changed)
	PlayerController.health_changed.connect(_on_health_changed)
	PlayerController.stamina_changed.connect(_on_stamina_changed)
	PlayerController.posture_changed.connect(_on_posture_changed)
	PlayerController.interaction_available.connect(_on_interaction_available)
	PlayerController.interaction_cleared.connect(_on_interaction_cleared)

	interaction_prompt.visible = false
	chapter_title.visible = false

func _on_game_state_changed(state: GameManager.GameState) -> void:
	visible = state == GameManager.GameState.PLAYING or state == GameManager.GameState.DIALOGUE

func _on_objective_updated(objective: String) -> void:
	objective_text.text = objective
	var tween = create_tween()
	tween.tween_property(objective_text, "modulate:a", 1.0, 0.2)
	tween.tween_property(objective_text, "modulate:a", 0.7, 1.0)

func _on_chapter_changed(chapter: int) -> void:
	var titles = {
		1: "CHAPTER 1: THE SPARK",
		2: "CHAPTER 2: UNDERGROUND",
		3: "CHAPTER 3: THE CROSSING"
	}
	chapter_title.text = titles.get(chapter, "CHAPTER " + str(chapter))
	_show_chapter_title()

func _show_chapter_title() -> void:
	chapter_title.visible = true
	chapter_title.modulate = Color(0.95, 0.85, 0.65, 0)

	if chapter_title_tween:
		chapter_title_tween.kill()

	chapter_title_tween = create_tween()
	chapter_title_tween.tween_property(chapter_title, "modulate:a", 1.0, 0.5)
	chapter_title_tween.tween_callback(_hold_title.bind())
	chapter_title_tween.tween_property(chapter_title, "modulate:a", 0.0, 1.0)
	chapter_title_tween.tween_callback(_hide_title.bind())

func _hold_title() -> void:
	pass

func _hide_title() -> void:
	chapter_title.visible = false

func _on_health_changed(current: float, max: float) -> void:
	health_bar.max_value = max
	health_bar.value = current

	var ratio = current / max
	if ratio <= 0.25:
		health_bar.modulate = Color(1, 0.3, 0.3, 1)
	elif ratio <= 0.5:
		health_bar.modulate = Color(1, 0.8, 0.3, 1)
	else:
		health_bar.modulate = Color(0.3, 1, 0.3, 1)

func _on_stamina_changed(current: float, max: float) -> void:
	stamina_bar.max_value = max
	stamina_bar.value = current

	var ratio = current / max
	if ratio <= 0.2:
		stamina_bar.modulate = Color(1, 0.5, 0.3, 1)
	elif ratio <= 0.5:
		stamina_bar.modulate = Color(0.5, 0.8, 1, 1)
	else:
		stamina_bar.modulate = Color(0.3, 0.7, 1, 1)

func _on_posture_changed(posture: PlayerController.Posture) -> void:
	var labels = {
		PlayerController.Posture.STANDING: "STANDING",
		PlayerController.Posture.CROUCHING: "CROUCHING",
		PlayerController.Posture.PRONE: "PRONE"
	}
	posture_label.text = labels.get(posture, "STANDING")

	match posture:
		PlayerController.Posture.STANDING:
			posture_label.modulate = Color(0.7, 1, 0.7, 1)
		PlayerController.Posture.CROUCHING:
			posture_label.modulate = Color(1, 0.8, 0.4, 1)
		PlayerController.Posture.PRONE:
			posture_label.modulate = Color(0.8, 0.8, 1, 1)

func _on_interaction_available(interactable: Node3D) -> void:
	interaction_prompt.text = "[E] " + (interactable.get_interaction_text() if interactable.has_method("get_interaction_text") else "Interact")
	interaction_prompt.visible = true

	var tween = create_tween()
	tween.tween_property(interaction_prompt, "modulate:a", 1.0, 0.2)
	tween.tween_property(interaction_prompt, "position:y", interaction_prompt.position.y - 10, 1.0).set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_interaction_cleared() -> void:
	if interaction_prompt.visible:
		var tween = create_tween()
		tween.tween_property(interaction_prompt, "modulate:a", 0.0, 0.2)
		tween.tween_callback(_hide_interaction.bind())

func _hide_interaction() -> void:
	interaction_prompt.visible = false
	interaction_prompt.position = Vector2(interaction_prompt.position.x, 100)