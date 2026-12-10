extends WeaponBase

func _ready() -> void:
	weapon_name = "Phlegm Rifle"
	weapon_type = "rifle"
	damage = 22.0
	fire_rate = 0.08
	range = 60.0
	projectile_speed = 80.0
	magazine_size = 30
	max_reserve_ammo = 120
	reload_time = 2.0
	spread = 0.02
	recoil = 0.4

	current_ammo = magazine_size
	reserve_ammo = max_reserve_ammo

	create_visuals()

func create_visuals() -> void:
	# Rifle model
	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.15, 0.1, 0.6)
	mesh.mesh = box
	mesh.position = Vector3(0.1, -0.05, -0.3)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.25, 0.2)
	mat.roughness = 0.6
	mesh.material_override = mat
	add_child(mesh)

	# Barrel
	var barrel = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.radius = 0.025
	cylinder.height = 0.35
	barrel.mesh = cylinder
	barrel.position = Vector3(0.1, -0.05, -0.6)
	barrel.rotation.x = PI/2
	add_child(barrel)

	# Magazine
	var mag = MeshInstance3D.new()
	var mag_box = BoxMesh.new()
	mag_box.size = Vector3(0.12, 0.2, 0.08)
	mag.mesh = mag_box
	mag.position = Vector3(0.1, -0.2, -0.15)
	add_child(mag)

	# Muzzle flash
	var flash = GPUParticles3D.new()
	flash.name = "MuzzleFlash"
	flash.emitting = false
	flash.one_shot = true
	flash.amount = 10
	flash.lifetime = 0.08
	flash.explosiveness = 1.0
	flash.spread = 20
	flash.initial_velocity = 25.0
	flash.position = Vector3(0.1, -0.05, -0.7)
	flash.scale = Vector3(0.5, 0.5, 0.5)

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

uniform vec4 color : source_color = vec4(0.4, 0.6, 0.8, 1.0);

void fragment() {
	COLOR = color * (1.0 - PROGRESS);
}
"""
	return shader