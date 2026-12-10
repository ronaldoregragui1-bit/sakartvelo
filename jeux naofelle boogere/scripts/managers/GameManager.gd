extends Node

signal game_state_changed(state: GameState)
signal chapter_changed(chapter: int)
signal objective_updated(objective: String)

enum GameState { MAIN_MENU, PLAYING, PAUSED, DIALOGUE, JOURNAL, CUTSCENE, GAME_OVER, VICTORY }

@export var current_state: GameState = GameState.MAIN_MENU
@export var current_chapter: int = 1
@export var current_objective: String = ""
@export var is_new_game: bool = true

var player: CharacterBody3D
var current_checkpoint: Node3D

func _ready() -> void:
	get_node("/root/SaveManager").load_game()

func change_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	game_state_changed.emit(new_state)

	match new_state:
		GameState.PLAYING:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			Engine.time_scale = 1.0
		GameState.PAUSED, GameState.JOURNAL:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			Engine.time_scale = 0.0
		GameState.DIALOGUE, GameState.CUTSCENE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			Engine.time_scale = 1.0
		GameState.GAME_OVER, GameState.VICTORY:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func start_new_game() -> void:
	is_new_game = true
	current_chapter = 1
	current_objective = "Find a way out of the district"
	change_state(GameState.PLAYING)
	chapter_changed.emit(current_chapter)
	objective_updated.emit(current_objective)
	get_node("/root/SaveManager").new_game()
	get_node("/root/NarrativeManager").start_chapter(current_chapter)

func continue_game() -> void:
	is_new_game = false
	change_state(GameState.PLAYING)
	chapter_changed.emit(current_chapter)
	objective_updated.emit(current_objective)

func set_objective(objective: String) -> void:
	current_objective = objective
	objective_updated.emit(objective)
	get_node("/root/SaveManager").save_checkpoint(current_chapter, current_objective, player.global_position if player else Vector3.ZERO)

func advance_chapter() -> void:
	current_chapter += 1
	chapter_changed.emit(current_chapter)
	get_node("/root/NarrativeManager").start_chapter(current_chapter)
	get_node("/root/SaveManager").save_checkpoint(current_chapter, current_objective, player.global_position if player else Vector3.ZERO)

func trigger_game_over(reason: String) -> void:
	change_state(GameState.GAME_OVER)
	# Show game over screen with reason

func trigger_victory() -> void:
	change_state(GameState.VICTORY)
	# Show victory screen

func register_player(player_node: CharacterBody3D) -> void:
	player = player_node

func register_checkpoint(checkpoint: Node3D) -> void:
	current_checkpoint = checkpoint

func respawn_at_checkpoint() -> void:
	if current_checkpoint and player:
		player.global_position = current_checkpoint.global_position
		player.velocity = Vector3.ZERO
		get_node("/root/AudioManager").play_sfx("respawn")

func toggle_pause() -> void:
	if current_state == GameState.PLAYING:
		change_state(GameState.PAUSED)
	elif current_state == GameState.PAUSED:
		change_state(GameState.PLAYING)

func toggle_journal() -> void:
	if current_state == GameState.PLAYING:
		change_state(GameState.JOURNAL)
	elif current_state == GameState.JOURNAL:
		change_state(GameState.PLAYING)

func quit_to_menu() -> void:
	change_state(GameState.MAIN_MENU)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")