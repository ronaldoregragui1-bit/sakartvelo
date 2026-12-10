extends CharacterBody3D

signal health_changed(current: float, max: float)
signal weapon_changed(weapon_name: String)
signal ammo_changed(current: int, max: int)
signal booger_collected(amount: int)

# Movement settings
@export var move_speed: float = 6.0
@export var sprint_multiplier: float = 1.5
@export var jump_velocity: float = 4.5
@export var gravity: float = 9.8
@export var mouse_sensitivity: float = 0.002
@export var max_health: float = 100.0

# Camera
@onready var camera: Camera3D = %Camera
@onready var camera_pivot: Node3D = %CameraPivot
@onready var weapon_holder: Node3D = %WeaponHolder

# State
var current_health: float = 100.0
var is_sprinting: bool = false
var is_grounded: bool = false
var current_weapon: Node = null
var equipped_weapons: Array[Node] = []
var current_weapon_index: int = 0

# Input
var input_direction: Vector2 = Vector2.ZERO
var mouse_delta: Vector2 = Vector2.ZERO

func _ready() -> void:
	current_health = max_health
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Create default weapon (fists/booger knife)
	equip_weapon(create_fists())

	health_changed.emit(current_health, max_health)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_delta += event.relative

	if event is InputEventKey:
		if event.pressed:
			match event.keycode:
				KEY_1: switch_weapon(0)
				KEY_2: switch_weapon(1)
				KEY_3: switch_weapon(2)
				KEY_4: switch_weapon(3)
				KEY_R: reload_weapon()
				KEY_C: toggle_craft_menu()
				KEY_E: interact()
				KEY_ESCAPE: toggle_pause()

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			shoot()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			aim(event.pressed)

func _physics_process(delta: float) -> void:
	handle_movement(delta)
	handle_camera_rotation(delta)
	apply_gravity(delta)
	move_and_slide()
	check_grounded()

	# Update weapon
	if current_weapon and current_weapon.has_method("_physics_process"):
		current_weapon._physics_process(delta)

func handle_movement(delta: float) -> void:
	var input_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	input_direction = input_dir

	if input_dir.length() > 0:
		var basis = global_transform.basis
		var forward = -basis.z
		var right = basis.x

		var move_dir = (forward * input_dir.y + right * input_dir.x).normalized()

		var speed = move_speed
		if is_sprinting and Input.is_action_pressed("move_up"):
			speed *= sprint_multiplier

		velocity.x = move_dir.x * speed
		velocity.z = move_dir.z * speed
	else:
		velocity.x = lerp(velocity.x, 0, 0.2)
		velocity.z = lerp(velocity.z, 0, 0.2)

	# Jump
	if Input.is_action_just_pressed("jump") and is_grounded:
		velocity.y = jump_velocity

func handle_camera_rotation(delta: float) -> void:
	if mouse_delta.length() > 0:
		# Horizontal rotation (yaw) - rotate the whole body
		rotate_y(-mouse_delta.x * mouse_sensitivity)

		# Vertical rotation (pitch) - rotate camera pivot only
		camera_pivot.rotate_x(-mouse_delta.y * mouse_sensitivity)
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, -PI/2.2, PI/2.2)

		mouse_delta = Vector2.ZERO

func apply_gravity(delta: float) -> void:
	velocity.y -= gravity * delta

func check_grounded() -> void:
	is_grounded = is_on_floor()

func shoot() -> void:
	if current_weapon and current_weapon.has_method("shoot"):
		current_weapon.shoot()

func aim(aiming: bool) -> void:
	if current_weapon and current_weapon.has_method("aim"):
		current_weapon.aim(aiming)

func reload_weapon() -> void:
	if current_weapon and current_weapon.has_method("reload"):
		current_weapon.reload()

func switch_weapon(index: int) -> void:
	if index < equipped_weapons.size():
		unequip_current_weapon()
		current_weapon_index = index
		equip_weapon(equipped_weapons[index])

func equip_weapon(weapon: Node) -> void:
	if weapon in equipped_weapons:
		return

	equipped_weapons.append(weapon)
	current_weapon_index = equipped_weapons.size() - 1
	unequip_current_weapon()
	current_weapon = weapon
	weapon_holder.add_child(weapon)
	weapon.global_position = weapon_holder.global_position
	weapon.global_rotation = weapon_holder.global_rotation

	if weapon.has_method("on_equip"):
		weapon.on_equip()

	weapon_changed.emit(weapon.weapon_name if weapon.has_method("get_weapon_name") else "Unknown")

func unequip_current_weapon() -> void:
	if current_weapon:
		if current_weapon.has_method("on_unequip"):
			current_weapon.on_unequip()
		current_weapon.queue_free()
		current_weapon = null

func create_fists() -> Node:
	var fists = Node3D.new()
	fists.name = "Booger Fists"
	fists.set_script(GDScript.new())
	fists.get_script().source_code = """
extends Node3D
@export var weapon_name: String = "Booger Fists"
@export var damage: float = 25
@export var range: float = 2.5
@export var attack_cooldown: float = 0.6
var attack_timer: float = 0.0

func _physics_process(delta):
	attack_timer -= delta

func shoot():
	if attack_timer <= 0:
		attack_timer = attack_cooldown
		perform_melee_attack()

func perform_melee_attack():
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(get_global_position() + Vector3(0, 1.5, 0), get_global_position() + Vector3(0, 1.5, 0) + -get_global_transform().basis.z * range)
	query.collision_mask = 1 << 1  # Enemy layer
	var result = space_state.intersect_ray(query)
	if result:
		var collider = result.collider
		if collider and collider.has_method("take_damage"):
			collider.take_damage(damage)
			# Visual feedback
			var hit_effect = GPUParticles3D.new()
			hit_effect.emitting = true
			hit_effect.one_shot = true
			hit_effect.amount = 10
			hit_effect.lifetime = 0.3
			get_tree().root.add_child(hit_effect)
			hit_effect.global_position = result.position
"""
	return fists

func take_damage(amount: float) -> void:
	current_health = max(0, current_health - amount)
	health_changed.emit(current_health, max_health)

	if current_health <= 0:
		die()

func die() -> void:
	GameManager.end_round("enemy")
	queue_free()

func respawn() -> void:
	current_health = max_health
	global_position = Vector3(0, 2, 20)  # CT spawn
	velocity = Vector3.ZERO
	health_changed.emit(current_health, max_health)

func add_boogers(amount: int) -> void:
	BoogerManager.add_boogers(amount)
	booger_collected.emit(amount)

func interact() -> void:
	# Check for nearby pickups
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		camera.global_position,
		camera.global_position + -camera.global_transform.basis.z * 3.0
	)
	query.collision_mask = 1 << 3  # Booger pickup layer
	var result = space_state.intersect_ray(query)

	if result and result.collider and result.collider.is_in_group("booger_pickup"):
		result.collider.collect(self)

func toggle_craft_menu() -> void:
	if UIManager.get_craft_menu_visible():
		UIManager.hide_craft_menu()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		UIManager.show_craft_menu()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toggle_pause() -> void:
	if GameManager.get_state() == GameManager.GameState.PLAYING:
		GameManager.pause_game()
	elif GameManager.get_state() == GameManager.GameState.PAUSED:
		GameManager.resume_game()

func get_current_weapon() -> Node:
	return current_weapon

func get_health() -> float:
	return current_health

func get_max_health() -> float:
	return max_health