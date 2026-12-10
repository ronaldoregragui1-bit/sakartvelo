extends Control

@onready var new_game_btn: Button = %NewGameBtn
@onready var continue_btn: Button = %ContinueBtn
@onready var settings_btn: Button = %SettingsBtn
@onready var credits_btn: Button = %CreditsBtn
@onready var quit_btn: Button = %QuitBtn
@onready var settings_panel: Panel = %SettingsPanel
@onready var credits_panel: Panel = %CreditsPanel
@onready var close_settings_btn: Button = %CloseSettingsBtn
@onready var close_credits_btn: Button = %CloseCreditsBtn
@onready var master_volume: HSlider = %MasterVolume
@onready var music_volume: HSlider = %MusicVolume
@onready var sfx_volume: HSlider = %SFXVolume
@onready var mouse_sensitivity: HSlider = %MouseSensitivity
@onready var invert_y: CheckBox = %InvertY
@onready var subtitles: CheckBox = %Subtitles

func _ready() -> void:
	new_game_btn.pressed.connect(_on_new_game_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	credits_btn.pressed.connect(_on_credits_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	close_settings_btn.pressed.connect(_on_close_settings)
	close_credits_btn.pressed.connect(_on_close_credits)

	master_volume.value_changed.connect(_on_master_volume_changed)
	music_volume.value_changed.connect(_on_music_volume_changed)
	sfx_volume.value_changed.connect(_on_sfx_volume_changed)
	mouse_sensitivity.value_changed.connect(_on_mouse_sensitivity_changed)
	invert_y.toggled.connect(_on_invert_y_toggled)

	_load_settings()
	_check_save_exists()

	GameManager.change_state(GameManager.GameState.MAIN_MENU)
	AudioManager.play_music("res://assets/audio/music/main_theme.ogg")

func _check_save_exists() -> void:
	var save_exists = SaveManager.get_save_info(SaveManager.AUTOSAVE_SLOT)
	continue_btn.disabled = save_exists.empty or not save_exists.has("chapter")

func _load_settings() -> void:
	master_volume.value = AudioManager.master_volume
	music_volume.value = AudioManager.music_volume
	sfx_volume.value = AudioManager.sfx_volume
	mouse_sensitivity.value = InputManager.mouse_sensitivity
	invert_y.button_pressed = InputManager.invert_y

func _on_new_game_pressed() -> void:
	AudioManager.play_sfx("ui_select")
	GameManager.start_new_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_continue_pressed() -> void:
	AudioManager.play_sfx("ui_select")
	if SaveManager.load_game():
		get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_settings_pressed() -> void:
	AudioManager.play_sfx("ui_select")
	settings_panel.visible = true
	settings_panel.grab_focus()

func _on_credits_pressed() -> void:
	AudioManager.play_sfx("ui_select")
	credits_panel.visible = true

func _on_quit_pressed() -> void:
	AudioManager.play_sfx("ui_select")
	get_tree().quit()

func _on_close_settings() -> void:
	AudioManager.play_sfx("ui_back")
	settings_panel.visible = false

func _on_close_credits() -> void:
	AudioManager.play_sfx("ui_back")
	credits_panel.visible = false

func _on_master_volume_changed(value: float) -> void:
	AudioManager.set_master_volume(value)

func _on_music_volume_changed(value: float) -> void:
	AudioManager.set_music_volume(value)

func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_sfx_volume(value)

func _on_mouse_sensitivity_changed(value: float) -> void:
	InputManager.set_mouse_sensitivity(value)

func _on_invert_y_toggled(pressed: bool) -> void:
	InputManager.set_invert_y(pressed)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if settings_panel.visible:
			_on_close_settings()
		elif credits_panel.visible:
			_on_close_credits()