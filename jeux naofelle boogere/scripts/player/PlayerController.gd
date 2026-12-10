extends CharacterBody3D

class_name PlayerController

signal stamina_changed(current: float, max: float)
signal health_changed(current: float, max: float)
signal posture_changed(posture: Posture)
signal interaction_available(interactable: Node3D)
signal interaction_cleared()
signal entered_stealth()
signal exited_stealth()

enum Posture { STANDING, CROUCHING, PRONE }

@export_group("Movement")
@export var walk_speed: float = 3.5
@export var sprint_speed: float = 7.0
@export var crouch_speed: float = 1.8
@export var prone_speed: float = 0.8
@export var acceleration: float = 15.0
@export var deceleration: float = 12.0
@export var air_acceleration: float = 5.0
@export var jump_velocity: float = 5.5
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1

@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var stamina_drain_rate: float = 15.0
@export var stamina_regen_rate: float = 10.0
@export var stamina_regen_delay: float = 1.5

@export_group("Health")
@export var max_health: float = 100.0
@export var health_regen_rate: float = 2.0
@export var health_regen_delay: float = 5.0

@export_group("Camera")
@export var camera: Camera3D
@export var camera_pivot: Node3D
@export var min_pitch: float = -80.0
@export var max_pitch: float = 80.0
@export var camera_smoothing: float = 15.0
@export var fov_normal: float = 75.0
@export var fov_sprint: float = 85.0

@export_group("Stealth")
@export var stealth_speed_threshold: float = 2.0
@export var noise_radius_walk: float = 3.0
@export var noise_radius_sprint: float = 12.0
@export var noise_radius_crouch: float = 1.0

@export_group("Interaction")
@export var interaction_distance: float = 2.5
@export var interaction_angle: float = 60.0

@export_group("Components")
@export var animation_player: AnimationPlayer
@export var collision_shape: CollisionShape3D
@export var raycast_down: RayCast3D
@export var raycast_forward: RayCast3D

var current_posture: Posture = Posture.STANDING
var current_speed: float = 0.0
var target_velocity: Vector3 = Vector3.ZERO
var is_sprinting: bool = false
var is_grounded: bool = false
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var stamina: float = 100.0
var health: float = 100.0
var stamina_regen_timer: float = 0.0
var health_regen_timer: float = 0.0
var last_damage_time: float = 0.0
var current_interactable: Node3D = null
var footstep_timer: float = 0.0
var footstep_interval: float = 0.4
var surface_type: String = "concrete"

func _ready() -> void:
	stamina = max_stamina
	health = max_health
	GameManager.register_player(self)
	_setup_collision_shapes()
	_setup_raycasts()

	if camera:
		camera.fov = fov_normal
		get_viewport().camera_3d = camera

	InputManager.action_pressed.connect(_on_action_pressed)
	InputManager.action_released.connect(_on_action_released)

func _physics_process(delta: float) -> void:
	_process_ground_check()
	_process_movement(delta)
	_process_stamina(delta)
	_process_health(delta)
	_process_coyote_and_buffer(delta)
	_process_footsteps(delta)
	_process_camera(delta)
	_process_interaction_raycast()
	move_and_slide()

func _process_ground_check() -> void:
	var was_grounded = is_grounded
	is_grounded = is_on_floor() or (raycast_down and raycast_down.is_colliding())

	if is_grounded and not was_grounded:
		coyote_timer = coyote_time
		_play_landing_animation()

func _process_movement(delta: float) -> void:
	var input_dir = InputManager.get_movement_vector()
	var gamepad_move, gamepad_look = InputManager.get_gamepad_movement()
	if gamepad_move.length() > 0.1:
		input_dir = gamepad_move

	var basis = global_transform.basis
	var forward = -basis.z
	var right = basis.x

	var wish_dir = (forward * -input_dir.y + right * input_dir.x).normalized()

	_determine_posture()
	current_speed = _get_current_max_speed()

	var accel = is_grounded ? acceleration : air_acceleration
	var decel = is_grounded ? deceleration : air_acceleration * 0.5

	if wish_dir.length() > 0.1:
		target_velocity = wish_dir * current_speed
		velocity = velocity.lerp(target_velocity, accel * delta)
		velocity.y = velocity.y
	else:
		velocity.x = lerp(velocity.x, 0, decel * delta)
		velocity.z = lerp(velocity.z, 0, decel * delta)

	if is_sprinting and stamina > 5.0 and current_posture == Posture.STANDING:
		stamina -= stamina_drain_rate * delta
		stamina_regen_timer = 0.0
	else:
		stamina_regen_timer += delta

	stamina = clamp(stamina, 0, max_stamina)
	stamina_changed.emit(stamina, max_stamina)

	if InputManager.is_jumping() and (is_grounded or coyote_timer > 0.0):
		velocity.y = jump_velocity
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
		_play_jump_animation()
		AudioManager.play_sfx("jump")
	elif InputManager.is_jumping():
		jump_buffer_timer = jump_buffer_time

	if InputManager.is_crouching() and current_posture == Posture.STANDING:
		_set_posture(Posture.CROUCHING)
	elif not InputManager.is_crouching() and current_posture == Posture.CROUCHING:
		if _can_stand_up():
			_set_posture(Posture.STANDING)

	_process_stealth_state()

func _determine_posture() -> void:
	if InputManager.is_crouching() and current_posture == Posture.STANDING:
		_set_posture(Posture.CROUCHING)
	elif not InputManager.is_crouching() and current_posture == Posture.CROUCHING:
		if _can_stand_up():
			_set_posture(Posture.STANDING)

func _get_current_max_speed() -> float:
	match current_posture:
		Posture.STANDING:
			return is_sprinting ? sprint_speed : walk_speed
		Posture.CROUCHING:
			return crouch_speed
		Posture.PRONE:
			return prone_speed
	return walk_speed

func _can_stand_up() -> bool:
	if raycast_forward:
		raycast_forward.target_position = Vector3(0, 1.8, 0)
		raycast_forward.force_raycast_update()
		return not raycast_forward.is_colliding()
	return true

func _set_posture(new_posture: Posture) -> void:
	current_posture = new_posture
	posture_changed.emit(new_posture)

	var target_height = 1.8
	var target_camera_height = 1.6

	match new_posture:
		Posture.STANDING:
			target_height = 1.8
			target_camera_height = 1.6
		Posture.CROUCHING:
			target_height = 1.0
			target_camera_height = 0.85
		Posture.PRONE:
			target_height = 0.4
			target_camera_height = 0.3

	if collision_shape and collision_shape.shape is CapsuleShape3D:
		var capsule = collision_shape.shape
		var tween = create_tween()
		tween.tween_property(capsule, "height", target_height, 0.2)
		tween.parallel().tween_property(camera_pivot, "position:y", target_camera_height, 0.2)
		tween.set_trans(Tween.TRANS_QUAD)
		tween.set_ease(Tween.EASE_OUT)

	if animation_player:
		animation_player.play("posture_" + new_posture.name.to_lower())

func _process_stamina(delta: float) -> void:
	if stamina < max_stamina and stamina_regen_timer >= stamina_regen_delay and not is_sprinting:
		stamina += stamina_regen_rate * delta
		stamina = clamp(stamina, 0, max_stamina)
		stamina_changed.emit(stamina, max_stamina)

func _process_health(delta: float) -> void:
	if health < max_health and health_regen_timer >= health_regen_delay and Time.get_ticks_msec() / 1000.0 - last_damage_time > health_regen_delay:
		health += health_regen_rate * delta
		health = clamp(health, 0, max_health)
		health_changed.emit(health, max_health)

func _process_coyote_and_buffer(delta: float) -> void:
	if coyote_timer > 0.0:
		coyote_timer -= delta
	if jump_buffer_timer > 0.0:
		jump_buffer_timer -= delta

func _process_footsteps(delta: float) -> void:
	if is_grounded and velocity.length() > 0.5:
		footstep_timer += delta
		var interval = footstep_interval
		if current_posture == Posture.CROUCHING:
			interval *= 1.5
		elif is_sprinting:
			interval *= 0.6

		if footstep_timer >= interval:
			footstep_timer = 0.0
			AudioManager.play_footstep(surface_type)
			_emit_noise_event()

func _emit_noise_event() -> void:
	var noise_radius = noise_radius_walk
	if is_sprinting:
		noise_radius = noise_radius_sprint
	elif current_posture == Posture.CROUCHING:
		noise_radius = noise_radius_crouch

	# Emit noise for AI to hear
	# This would connect to an AI manager in a full implementation

func _process_camera(delta: float) -> void:
	if not camera or not camera_pivot:
		return

	var mouse_look = InputManager.get_camera_rotation()
	var gamepad_move, gamepad_look = InputManager.get_gamepad_movement()
	if gamepad_look.length() > 0.1:
		mouse_look += gamepad_look

	rotation.y -= mouse_look.x * 0.001
	camera_pivot.rotation.x -= mouse_look.y * 0.001
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(min_pitch), deg_to_rad(max_pitch))

	var target_fov = is_sprinting && current_posture == Posture.STANDING ? fov_sprint : fov_normal
	camera.fov = lerp(camera.fov, target_fov, camera_smoothing * delta)

func _process_interaction_raycast() -> void:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.5, 0), global_position + Vector3(0, 1.5, 0) + -global_transform.basis.z * interaction_distance)
	query.collision_mask = 1 << 2 | 1 << 3
	query.exclude = [self.get_rid()]

	var result = space_state.intersect_ray(query)
	if result:
		var obj = result.collider
		if obj and obj.has_method("can_interact") and obj.can_interact():
			if obj != current_interactable:
				current_interactable = obj
				interaction_available.emit(obj)
			return

	if current_interactable:
		current_interactable = null
		interaction_cleared.emit()

func _on_action_pressed(action: String) -> void:
	match action:
		"SHIFT", "joy_13":
			if current_posture == Posture.STANDING and stamina > 5.0:
				is_sprinting = true
		"E", "joy_0":
			if current_interactable:
				current_interactable.interact(self)

func _on_action_released(action: String) -> void:
	match action:
		"SHIFT", "joy_13":
			is_sprinting = false

func _play_jump_animation() -> void:
	if animation_player and animation_player.has_animation("jump"):
		animation_player.play("jump")

func _play_landing_animation() -> void:
	if animation_player and animation_player.has_animation("land"):
		animation_player.play("land")

func take_damage(amount: float, source: Node = null) -> void:
	health -= amount
	health = clamp(health, 0, max_health)
	last_damage_time = Time.get_ticks_msec() / 1000.0
	health_regen_timer = 0.0
	health_changed.emit(health, max_health)

	if health <= 0:
		die()

	AudioManager.play_sfx("hit", global_position)

func heal(amount: float) -> void:
	health += amount
	health = clamp(health, 0, max_health)
	health_changed.emit(health, max_health)

func die() -> void:
	GameManager.trigger_game_over("You were caught in the crossfire")

func add_stamina(amount: float) -> void:
	stamina += amount
	stamina = clamp(stamina, 0, max_stamina)
	stamina_changed.emit(stamina, max_stamina)

func _setup_collision_shapes() -> void:
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		var capsule = collision_shape.shape
		capsule.radius = 0.4
		capsule.height = 1.8

func _setup_raycasts() -> void:
	if raycast_down:
		raycast_down.target_position = Vector3(0, -1.1, 0)
		raycast_down.collision_mask = 1

	if raycast_forward:
		raycast_forward.target_position = Vector3(0, 1.0, 0.5)
		raycast_forward.collision_mask = 1

func get_noise_radius() -> float:
	if is_sprinting:
		return noise_radius_sprint
	elif current_posture == Posture.CROUCHING:
		return noise_radius_crouch
	return noise_radius_walk

func is_in_stealth() -> bool:
	return current_posture == Posture.CROUCHING and velocity.length() < stealth_speed_threshold

func _process_stealth_state() -> void:
	var in_stealth = is_in_stealth()
	# Track state changes for signals