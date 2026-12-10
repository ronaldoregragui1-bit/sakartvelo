extends Area3D
class_name BoogerPickup

signal collected(amount: int)

@export var booger_amount: int = 10
@export var respawn_time: float = 10.0
@export var bob_speed: float = 2.0
@export var bob_height: float = 0.3
@export var rotation_speed: float = 1.0

var _collected: bool = false
var _respawn_timer: float = 0.0
var _base_position: Vector3
var _mesh_instance: MeshInstance3D
var _particles: GPUParticles3D
var _collision: CollisionShape3D

func _ready() -> void:
	_base_position = global_position
	_body_entered.connect(_on_body_entered)
	create_visuals()
	start_bob_animation()

func create_visuals() -> void:
	# Booger mesh (sphere with noise)
	_mesh_instance = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.4
	sphere.height = 0.6
	_mesh_instance.mesh = sphere

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.35, 0.15)
	mat.roughness = 0.6
	mat.subsurface_scattering = true
	mat.subsurface_color = Color(0.8, 0.5, 0.2)
	_mesh_instance.material_override = mat
	add_child(_mesh_instance)

	# Glow particles
	_particles = GPUParticles3D.new()
	_particles.emitting = true
	_particles.one_shot = false
	_particles.amount = 10
	_particles.lifetime = 2.0
	_particles.explosiveness = 0.0
	_particles.spread = 180
	_particles.initial_velocity = 0.5
	_particles.gravity = Vector3(0, 0.2, 0)
	_particles.scale = Vector3(0.5, 0.5, 0.5)

	var part_mat = ShaderMaterial.new()
	part_mat.shader = get_particle_shader()
	_particles.material = part_mat
	add_child(_particles)

	# Collision
	_collision = CollisionShape3D.new()
	_collision.shape = SphereShape3D.new()
	_collision.shape.radius = 0.5
	add_child(_collision)

	# Set collision layer
	collision_layer = 0
	collision_mask = 1 << 0  # Player layer
	add_to_group("booger_pickup")

func get_particle_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type particles;
render_mode blend_add;

uniform vec4 color_start : source_color = vec4(0.6, 0.4, 0.2, 0.4);
uniform vec4 color_end : source_color = vec4(0.8, 0.5, 0.1, 0.0);

void fragment() {
	COLOR = mix(color_start, color_end, PROGRESS);
}
"""
	return shader

func start_bob_animation() -> void:
	# Bobbing animation will be handled in _process

func _process(delta: float) -> void:
	if _collected:
		_respawn_timer -= delta
		if _respawn_timer <= 0:
			respawn()
		return

	# Bob up and down
	var bob = sin(Time.get_ticks_msec() * 0.001 * bob_speed) * bob_height
	_mesh_instance.position.y = _base_position.y + bob - global_position.y

	# Rotate
	_mesh_instance.rotate_y(rotation_speed * delta)

func _on_body_entered(body: Node3D) -> void:
	if _collected:
		return

	if body.is_in_group("player"):
		collect(body)

func collect(player: Node3D) -> void:
	_collected = true
	_respawn_timer = respawn_time

	# Give boogers to player
	if player.has_method("add_boogers"):
		player.add_boogers(booger_amount)

	# Visual feedback
	create_collection_effect()

	# Hide mesh and particles
	_mesh_instance.visible = false
	_particles.emitting = false
	_collision.disabled = true

	collected.emit(booger_amount)

func create_collection_effect() -> void:
	# Burst particles
	var burst = GPUParticles3D.new()
	burst.emitting = true
	burst.one_shot = true
	burst.amount = 30
	burst.lifetime = 1.0
	burst.explosiveness = 1.0
	burst.spread = 180
	burst.initial_velocity = 8.0
	burst.gravity = Vector3(0, -3, 0)
	burst.global_position = global_position
	burst.scale = Vector3(0.8, 0.8, 0.8)

	var burst_mat = ShaderMaterial.new()
	burst_mat.shader = get_burst_shader()
	burst.material = burst_mat

	get_tree().root.add_child(burst)

	# Sound
	var sound = AudioStreamPlayer3D.new()
	sound.stream = create_pop_sound()
	sound.global_position = global_position
	get_tree().root.add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free.bind())

func get_burst_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type particles;
render_mode blend_add;

uniform vec4 color_start : source_color = vec4(0.8, 0.5, 0.2, 1.0);
uniform vec4 color_end : source_color = vec4(0.5, 0.3, 0.1, 0.0);

void fragment() {
	COLOR = mix(color_start, color_end, PROGRESS);
}
"""
	return shader

func create_pop_sound() -> AudioStreamGenerator:
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 44100
	var length = 0.1
	var samples = int(44100 * length)
	var data = PackedFloat32Array()
	data.resize(samples * 2)

	for i in range(samples):
		var t = i / 44100.0
		var freq = 300.0 * exp(-t * 20.0)
		var amplitude = exp(-t * 30.0) * 0.2
		var sample = sin(t * freq * 2.0 * PI) * amplitude
		data[i * 2] = sample
		data[i * 2 + 1] = sample

	generator.push_frame(data)
	return generator

func respawn() -> void:
	_collected = false
	_mesh_instance.visible = true
	_particles.emitting = true
	_collision.disabled = false