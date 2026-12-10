extends WeaponBase

func _ready() -> void:
	weapon_name = "Mucus Launcher"
	weapon_type = "launcher"
	damage = 60.0
	fire_rate = 2.0
	range = 40.0
	projectile_speed = 25.0
	magazine_size = 3
	max_reserve_ammo = 9
	reload_time = 3.5
	spread = 0.03
	recoil = 1.5
	explosion_radius = 5.0

	current_ammo = magazine_size
	reserve_ammo = max_reserve_ammo

	create_visuals()

func create_visuals() -> void:
	# Launcher tube
	var tube = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.radius = 0.15
	cylinder.height = 0.7
	tube.mesh = cylinder
	tube.position = Vector3(0.1, -0.05, -0.35)
	tube.rotation.x = PI/2

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.3, 0.2)
	mat.roughness = 0.7
	tube.material_override = mat
	add_child(tube)

	# Grip
	var grip = MeshInstance3D.new()
	var grip_box = BoxMesh.new()
	grip_box.size = Vector3(0.12, 0.18, 0.15)
	grip.mesh = grip_box
	grip.position = Vector3(0.1, -0.2, -0.1)
	add_child(grip)

	# Muzzle flash
	var flash = GPUParticles3D.new()
	flash.name = "MuzzleFlash"
	flash.emitting = false
	flash.one_shot = true
	flash.amount = 25
	flash.lifetime = 0.2
	flash.explosiveness = 1.0
	flash.spread = 60
	flash.initial_velocity = 15.0
	flash.position = Vector3(0.1, -0.05, -0.7)
	flash.scale = Vector3(1.0, 1.0, 1.0)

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

uniform vec4 color : source_color = vec4(0.5, 0.7, 0.3, 1.0);

void fragment() {
	COLOR = color * (1.0 - PROGRESS);
}
"""
	return shader