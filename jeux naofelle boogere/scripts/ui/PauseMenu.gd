extends CanvasLayer

@onready var resume_btn: Button = %ResumeBtn
@onready var settings_btn: Button = %SettingsBtn
@onready var save_btn: Button = %SaveBtn
@onready var load_btn: Button = %LoadBtn
@onready var main_menu_btn: Button = %MainMenuBtn
@onready var quit_btn: Button = %QuitBtn

func _ready() -> void:
	GameManager.game_state_changed.connect(_on_game_state_changed)
	InputManager.action_pressed.connect(_on_action_pressed)

	resume_btn.pressed.connect(_on_resume)
	settings_btn.pressed.connect(_on_settings)
	save_btn.pressed.connect(_on_save)
	load_btn.pressed.connect(_on_load)
	main_menu_btn.pressed.connect(_on_main_menu)
	quit_btn.pressed.connect(_on_quit)

	visible = false

func _on_game_state_changed(state: GameManager.GameState) -> void:
	if state == GameManager.GameState.PAUSED:
		visible = true
		resume_btn.grab_focus()
	elif state == GameManager.GameState.PLAYING:
		visible = false

func _on_action_pressed(action: String) -> void:
	if not visible:
		return

	if action in ["ESCAPE", "joy_9"]:
		GameManager.toggle_pause()

func _on_resume() -> void:
	AudioManager.play_sfx("ui_select")
	GameManager.toggle_pause()

func _on_settings() -> void:
	AudioManager.play_sfx("ui_select")
	# Open settings overlay

func _on_save() -> void:
	AudioManager.play_sfx("ui_select")
	SaveManager.save_game()
	# Show save confirmation

func _on_load() -> void:
	AudioManager.play_sfx("ui_select")
	if SaveManager.load_game():
		get_tree().reload_current_scene()

func _on_main_menu() -> void:
	AudioManager.play_sfx("ui_select")
	GameManager.quit_to_menu()

func _on_quit() -> void:
	AudioManager.play_sfx("ui_select")
	get_tree().quit()