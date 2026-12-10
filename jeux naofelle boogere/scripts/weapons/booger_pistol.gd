extends WeaponBase

func _ready() -> void:
	weapon_name = "Booger Pistol"
	weapon_type = "pistol"
	damage = 15.0
	fire_rate = 0.3
	range = 40.0
	projectile_speed = 60.0
	magazine_size = 12
	max_reserve_ammo = 60
	reload_time = 1.5
	spread = 0.015
	recoil = 0.3

	current_ammo = magazine_size
	reserve_ammo = max_reserve_ammo

	create_visuals()

func create_visuals() -> void:
	# Pistol model (procedural)
	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.15, 0.1, 0.4)
	mesh.mesh = box
	mesh.position = Vector3(0.1, -0.05, -0.2)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.2, 0.1)
	mat.roughness = 0.7
	mesh.material_override = mat
	add_child(mesh)

	# Barrel
	var barrel = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.radius = 0.03
	cylinder.height = 0.25
	barrel.mesh = cylinder
	barrel.position = Vector3(0.1, -0.05, -0.45)
	barrel.rotation.x = PI/2
	add_child(barrel)

	# Muzzle flash particles
	var flash = GPUParticles3D.new()
	flash.name = "MuzzleFlash"
	flash.emitting = false
	flash.one_shot = true
	flash.amount = 8
	flash.lifetime = 0.1
	flash.explosiveness = 1.0
	flash.spread = 30
	flash.initial_velocity = 15.0
	flash.position = Vector3(0.1, -0.05, -0.55)
	flash.scale = Vector3(0.5, 0.5, 0.5)

	var flash_mat = ShaderMaterial.new()
	flash_mat.shader = get_muzzle_flash_shader()
	flash.material = flash_mat
	add_child(flash)
	muzzle_flash = flash

	# Shoot sound placeholder
	var sound = AudioStreamPlayer3D.new()
	sound.name = "ShootSound"
	sound.stream = create_procedural_sound("pistol")
	add_child(sound)
	shoot_sound = sound

func get_muzzle_flash_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type particles;
render_mode blend_add;

uniform vec4 color : source_color = vec4(1.0, 0.6, 0.2, 1.0);

void fragment() {
	COLOR = color * (1.0 - PROGRESS);
}
"""
	return shader

func create_procedural_sound(type: String) -> AudioStreamGenerator:
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 44100
	var length = 0.15
	var samples = int(44100 * length)
	var data = PackedFloat32Array()
	data.resize(samples * 2)

	for i in range(samples):
		var t = i / 44100.0
		var freq = 200.0 * exp(-t * 30.0)
		var amplitude = exp(-t * 20.0) * 0.3
		var sample = sin(t * freq * 2.0 * PI) * amplitude
		data[i * 2] = sample
		data[i * 2 + 1] = sample

	generator.push_frame(data)
	return generator