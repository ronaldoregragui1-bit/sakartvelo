extends Node

class_name InputManager

signal action_pressed(action: String)
signal action_released(action: String)
signal axis_changed(action: String, value: float)

@export var mouse_sensitivity: float = 1.0
@export var invert_y: bool = false
@export var gamepad_deadzone: float = 0.2
@export var gamepad_sensitivity: float = 1.5

var action_states: Dictionary = {}
var axis_states: Dictionary = {}
var last_mouse_position: Vector2
var is_using_gamepad: bool = false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	last_mouse_position = get_viewport().get_mouse_position()
	_load_settings()

func _process(delta: float) -> void:
	_check_gamepad_connection()
	_process_mouse_look(delta)
	_process_axis_inputs()

func _check_gamepad_connection() -> void:
	var connected = Input.get_connected_joypads().size() > 0
	if connected != is_using_gamepad:
		is_using_gamepad = connected

func _process_mouse_look(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	var current_pos = get_viewport().get_mouse_position()
	var delta_pos = current_pos - last_mouse_position
	last_mouse_position = current_pos

	if delta_pos.length() > 0.1:
		axis_changed.emit("mouse_x", delta_pos.x * mouse_sensitivity)
		axis_changed.emit("mouse_y", delta_pos.y * mouse_sensitivity * (1.0 if invert_y else -1.0))

	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		get_viewport().warp_mouse(get_viewport().get_window().size / 2)
		last_mouse_position = get_viewport().get_window().size / 2

func _process_axis_inputs() -> void:
	var actions = ["move_forward", "move_backward", "move_left", "move_right", "sprint", "crouch"]

	for action in actions:
		var strength = Input.get_action_strength(action)
		if abs(strength) > 0.01:
			if not axis_states.has(action) or abs(axis_states[action] - strength) > 0.01:
				axis_states[action] = strength
				axis_changed.emit(action, strength)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		action_pressed.emit(event.keycode.name)
	elif event is InputEventKey and not event.pressed:
		action_released.emit(event.keycode.name)

	if event is InputEventJoypadButton:
		if event.pressed:
			action_pressed.emit("joy_" + event.button.name)
			is_using_gamepad = true
		else:
			action_released.emit("joy_" + event.button.name)

	if event is InputEventMouseButton:
		if event.pressed:
			action_pressed.emit("mouse_" + event.button_index.name)
		else:
			action_released.emit("mouse_" + event.button_index.name)

func is_action_pressed(action: String) -> bool:
	return Input.is_action_pressed(action)

func get_action_strength(action: String) -> float:
	return Input.get_action_strength(action)

func get_movement_vector() -> Vector2:
	var x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var y = Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
	return Vector2(x, y).clamp(1.0)

func get_camera_rotation() -> Vector2:
	var x = axis_states.get("mouse_x", 0.0)
	var y = axis_states.get("mouse_y", 0.0)
	axis_states["mouse_x"] = 0.0
	axis_states["mouse_y"] = 0.0
	return Vector2(x, y)

func get_gamepad_movement() -> Vector2:
	if not is_using_gamepad:
		return Vector2.ZERO

	var left_stick = Input.get_joy_axis(0, 0)
	var right_stick = Input.get_joy_axis(0, 1)

	if left_stick.length() < gamepad_deadzone:
		left_stick = Vector2.ZERO
	if right_stick.length() < gamepad_deadzone:
		right_stick = Vector2.ZERO

	return left_stick * gamepad_sensitivity, right_stick * gamepad_sensitivity

func get_gamepad_look() -> Vector2:
	if not is_using_gamepad:
		return Vector2.ZERO

	var right_x = Input.get_joy_axis(0, 2)
	var right_y = Input.get_joy_axis(0, 3)

	if Vector2(right_x, right_y).length() < gamepad_deadzone:
		return Vector2.ZERO

	return Vector2(right_x, right_y * (1.0 if invert_y else -1.0)) * gamepad_sensitivity

func is_sprinting() -> bool:
	return Input.is_action_pressed("sprint")

func is_crouching() -> bool:
	return Input.is_action_pressed("crouch")

func is_interacting() -> bool:
	return Input.is_action_just_pressed("interact")

func is_jumping() -> bool:
	return Input.is_action_just_pressed("jump")

func is_pausing() -> bool:
	return Input.is_action_just_pressed("pause")

func is_journal() -> bool:
	return Input.is_action_just_pressed("journal")

func set_mouse_sensitivity(sens: float) -> void:
	mouse_sensitivity = clamp(sens, 0.1, 5.0)
	_save_settings()

func set_invert_y(invert: bool) -> void:
	invert_y = invert
	_save_settings()

func set_gamepad_deadzone(dz: float) -> void:
	gamepad_deadzone = clamp(dz, 0.0, 0.5)
	_save_settings()

func set_gamepad_sensitivity(sens: float) -> void:
	gamepad_sensitivity = clamp(sens, 0.1, 3.0)
	_save_settings()

func _load_settings() -> void:
	var config = ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		mouse_sensitivity = config.get_value("input", "mouse_sensitivity", 1.0)
		invert_y = config.get_value("input", "invert_y", false)
		gamepad_deadzone = config.get_value("input", "gamepad_deadzone", 0.2)
		gamepad_sensitivity = config.get_value("input", "gamepad_sensitivity", 1.5)

func _save_settings() -> void:
	var config = ConfigFile.new()
	if config.load("user://settings.cfg") != OK:
		config = ConfigFile.new()
	config.set_value("input", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("input", "invert_y", invert_y)
	config.set_value("input", "gamepad_deadzone", gamepad_deadzone)
	config.set_value("input", "gamepad_sensitivity", gamepad_sensitivity)
	config.save("user://settings.cfg")

func vibrate_gamepad(duration: float = 0.1, weak: float = 0.5, strong: float = 0.5) -> void:
	if is_using_gamepad:
		Input.start_joy_vibration(0, weak, strong, duration)