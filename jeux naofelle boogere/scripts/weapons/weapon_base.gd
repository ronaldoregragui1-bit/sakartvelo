extends Node3D
class_name WeaponBase

@export var weapon_name: String = "Weapon"
@export var weapon_type: String = "pistol"
@export var damage: float = 10.0
@export var fire_rate: float = 0.2
@export var range: float = 50.0
@export var projectile_speed: float = 60.0
@export var magazine_size: int = 30
@export var max_reserve_ammo: int = 120
@export var reload_time: float = 2.0
@export var spread: float = 0.02
@export var recoil: float = 0.5
@export var pellet_count: int = 1
@export var explosion_radius: float = 0.0

var current_ammo: int = 30
var reserve_ammo: int = 120
var fire_timer: float = 0.0
var reload_timer: float = 0.0
var is_reloading: bool = false
var is_aiming: bool = false

@onready var muzzle_flash: GPUParticles3D = %MuzzleFlash
@onready var shoot_sound: AudioStreamPlayer3D = %ShootSound

func _ready() -> void:
	current_ammo = magazine_size
	reserve_ammo = max_reserve_ammo

func _physics_process(delta: float) -> void:
	if fire_timer > 0:
		fire_timer -= delta
	if reload_timer > 0:
		reload_timer -= delta
		if reload_timer <= 0:
			finish_reload()

func shoot() -> void:
	if is_reloading or fire_timer > 0 or current_ammo <= 0:
		return

	fire_timer = fire_rate
	current_ammo -= 1
	UIManager.update_weapon_display(weapon_name, current_ammo, magazine_size)

	# Visual effects
	if muzzle_flash:
		muzzle_flash.restart()
	if shoot_sound:
		shoot_sound.play()

	# Fire projectiles
	for i in range(pellet_count):
		fire_projectile()

	# Apply recoil to camera
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("apply_recoil"):
		player.apply_recoil(recoil)

func fire_projectile() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return

	var camera = player.get_node_or_null("CameraPivot/Camera")
	if not camera:
		return

	var origin = camera.global_position
	var direction = -camera.global_transform.basis.z

	# Add spread
	if not is_aiming:
		direction = direction.rotated(Vector3(0, 1, 0), randf_range(-spread, spread))
		direction = direction.rotated(Vector3(1, 0, 0), randf_range(-spread, spread))

	if weapon_type == "melee":
		perform_melee_attack(player)
	else:
		spawn_projectile(origin, direction)

func perform_melee_attack(player: Node) -> void:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		player.global_position + Vector3(0, 1.5, 0),
		player.global_position + Vector3(0, 1.5, 0) + -player.global_transform.basis.z * range
	)
	query.collision_mask = 1 << 1 | 1 << 2  # Enemy and environment layers
	var result = space_state.intersect_ray(query)

	if result:
		var collider = result.collider
		if collider and collider.has_method("take_damage"):
			collider.take_damage(damage)

		# Hit effect
		create_hit_effect(result.position, result.normal)

func spawn_projectile(origin: Vector3, direction: Vector3) -> void:
	var projectile = Projectile.new()
	projectile.initialize(damage, range, projectile_speed, explosion_radius, direction)
	projectile.global_position = origin
	get_tree().root.add_child(projectile)

func create_hit_effect(position: Vector3, normal: Vector3) -> void:
	var particles = GPUParticles3D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.amount = 15
	particles.lifetime = 0.5
	particles.explosiveness = 0.5
	particles.spread = 45
	particles.gravity = Vector3(0, -2, 0)
	particles.initial_velocity = 5.0

	# Booger-colored particles
	var material = ShaderMaterial.new()
	material.shader = get_hit_particle_shader()
	particles.material = material

	get_tree().root.add_child(particles)
	particles.global_position = position
	particles.global_rotation = normal.angle_to(Vector3.UP)

func get_hit_particle_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type particles;
render_mode blend_add, keep_data;

uniform vec4 color_start : source_color = vec4(0.6, 0.4, 0.2, 1.0);
uniform vec4 color_end : source_color = vec4(0.4, 0.3, 0.1, 0.0);

void fragment() {
	COLOR = mix(color_start, color_end, PROGRESS);
}
"""
	return shader

func reload() -> void:
	if is_reloading or current_ammo >= magazine_size or reserve_ammo <= 0:
		return

	is_reloading = true
	reload_timer = reload_time

	# Play reload sound/animation
	var reload_sound = get_node_or_null("ReloadSound")
	if reload_sound:
		reload_sound.play()

func finish_reload() -> void:
	var needed = magazine_size - current_ammo
	var available = min(needed, reserve_ammo)
	current_ammo += available
	reserve_ammo -= available
	is_reloading = false
	UIManager.update_weapon_display(weapon_name, current_ammo, magazine_size)

func aim(aiming: bool) -> void:
	is_aiming = aiming

func on_equip() -> void:
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT

func on_unequip() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED

func get_ammo_info() -> Dictionary:
	return {
		"current": current_ammo,
		"magazine": magazine_size,
		"reserve": reserve_ammo,
		"max_reserve": max_reserve_ammo
	}

func add_ammo(amount: int) -> void:
	reserve_ammo = min(reserve_ammo + amount, max_reserve_ammo)

class Projectile extends CharacterBody3D:
	var _damage: float
	var _range: float
	var _speed: float
	var _explosion_radius: float
	var _direction: Vector3
	var _distance_traveled: float = 0.0
	var _hit: bool = false

	func initialize(damage: float, range: float, speed: float, explosion_radius: float, direction: Vector3) -> void:
		_damage = damage
		_range = range
		_speed = speed
		_explosion_radius = explosion_radius
		_direction = direction.normalized()

		# Visual
		var mesh = MeshInstance3D.new()
		var sphere = SphereMesh.new()
		sphere.radius = 0.1
		mesh.mesh = sphere

		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.35, 0.15)
		mat.emission = Color(0.8, 0.5, 0.2)
		mat.emission_energy_multiplier = 2.0
		mesh.material_override = mat

		add_child(mesh)

		# Trail
		var trail = GPUParticles3D.new()
		trail.emitting = true
		trail.one_shot = false
		trail.amount = 20
		trail.lifetime = 0.3
		trail.speed_scale = 0.5
		trail.local_coords = false
		add_child(trail)

		# Collision
		var collision = CollisionShape3D.new()
		collision.shape = SphereShape3D.new()
		collision.shape.radius = 0.15
		add_child(collision)

		add_to_group("projectiles")

	func _physics_process(delta: float) -> void:
		if _hit:
			return

		var movement = _direction * _speed * delta
		_distance_traveled += movement.length()

		if _distance_traveled >= _range:
			explode(global_position)
			return

		velocity = movement
		move_and_slide()

	func _on_body_entered(body: Node3D) -> void:
		if _hit:
			return

		if body.has_method("take_damage"):
			body.take_damage(_damage)

		if _explosion_radius > 0:
			explode(global_position)
		else:
			queue_free()

		_hit = true

	func explode(position: Vector3) -> void:
		if _explosion_radius > 0:
			var space_state = get_world_3d().direct_space_state
			var query = PhysicsShapeQueryParameters3D.create(SphereShape3D.new(), position)
			query.shape.radius = _explosion_radius
			query.collision_mask = 1 << 1 | 1 << 2
			var results = space_state.intersect_shape(query)

			for result in results:
				var collider = result.collider
				if collider and collider.has_method("take_damage"):
					var dist = position.distance_to(collider.global_position)
					var falloff = 1.0 - (dist / _explosion_radius)
					collider.take_damage(_damage * falloff)

		# Explosion effect
		var explosion = GPUParticles3D.new()
		explosion.emitting = true
		explosion.one_shot = true
		explosion.amount = 50
		explosion.lifetime = 1.0
		explosion.explosiveness = 1.0
		explosion.spread = 180
		explosion.initial_velocity = 10.0
		explosion.gravity = Vector3(0, -5, 0)
		get_tree().root.add_child(explosion)
		explosion.global_position = position

		queue_free()