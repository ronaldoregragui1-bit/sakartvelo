extends WeaponBase

func _ready() -> void:
	weapon_name = "Snot Shotgun"
	weapon_type = "shotgun"
	damage = 8.0
	fire_rate = 1.0
	range = 15.0
	projectile_speed = 40.0
	magazine_size = 6
	max_reserve_ammo = 24
	reload_time = 2.5
	spread = 0.08
	recoil = 1.2
	pellet_count = 8

	current_ammo = magazine_size
	reserve_ammo = max_reserve_ammo

	create_visuals()

func create_visuals() -> void:
	# Shotgun model
	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.18, 0.12, 0.5)
	mesh.mesh = box
	mesh.position = Vector3(0.1, -0.05, -0.25)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.3, 0.15)
	mat.roughness = 0.8
	mesh.material_override = mat
	add_child(mesh)

	# Double barrel
	for i in range(2):
		var barrel = MeshInstance3D.new()
		var cylinder = CylinderMesh.new()
		cylinder.radius = 0.04
		cylinder.height = 0.3
		barrel.mesh = cylinder
		barrel.position = Vector3(0.1 + (i * 0.08 - 0.04), -0.05, -0.5)
		barrel.rotation.x = PI/2
		add_child(barrel)

	# Muzzle flash
	var flash = GPUParticles3D.new()
	flash.name = "MuzzleFlash"
	flash.emitting = false
	flash.one_shot = true
	flash.amount = 20
	flash.lifetime = 0.15
	flash.explosiveness = 1.0
	flash.spread = 45
	flash.initial_velocity = 20.0
	flash.position = Vector3(0.1, -0.05, -0.6)
	flash.scale = Vector3(0.8, 0.8, 0.8)

	var flash_mat = ShaderMaterial.new()
	flash_mat.shader = get_muzzle_flash_shader()
	flash.material = flash_mat
	add_child(flash)
	muzzle_flash = flash

func get_muzzle_flash_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type particles;
render_mode blend_add;

uniform vec4 color : source_color = vec4(0.6, 0.8, 0.3, 1.0);

void fragment() {
	COLOR = color * (1.0 - PROGRESS);
}
"""
	return shader