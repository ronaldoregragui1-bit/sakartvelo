extends WeaponBase

func _ready() -> void:
	weapon_name = "Crusty Sniper"
	weapon_type = "sniper"
	damage = 120.0
	fire_rate = 1.5
	range = 150.0
	projectile_speed = 120.0
	magazine_size = 5
	max_reserve_ammo = 15
	reload_time = 3.0
	spread = 0.001
	recoil = 2.0

	current_ammo = magazine_size
	reserve_ammo = max_reserve_ammo

	create_visuals()

func create_visuals() -> void:
	# Sniper rifle body
	var body = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.12, 0.1, 0.8)
	body.mesh = box
	body.position = Vector3(0.1, -0.05, -0.4)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.25, 0.15)
	mat.roughness = 0.5
	body.material_override = mat
	add_child(body)

	# Long barrel
	var barrel = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.radius = 0.02
	cylinder.height = 0.5
	barrel.mesh = cylinder
	barrel.position = Vector3(0.1, -0.05, -0.85)
	barrel.rotation.x = PI/2
	add_child(barrel)

	# Scope
	var scope = MeshInstance3D.new()
	var scope_box = BoxMesh.new()
	scope_box.size = Vector3(0.15, 0.12, 0.2)
	scope.mesh = scope_box
	scope.position = Vector3(0.1, 0.1, -0.3)

	var scope_mat = StandardMaterial3D.new()
	scope_mat.albedo_color = Color(0.1, 0.1, 0.1)
	scope_mat.roughness = 0.2
	scope.material_override = scope_mat
	add_child(scope)

	# Magazine
	var mag = MeshInstance3D.new()
	var mag_box = BoxMesh.new()
	mag_box.size = Vector3(0.1, 0.15, 0.08)
	mag.mesh = mag_box
	mag.position = Vector3(0.1, -0.18, -0.1)
	add_child(mag)

	# Muzzle flash
	var flash = GPUParticles3D.new()
	flash.name = "MuzzleFlash"
	flash.emitting = false
	flash.one_shot = true
	flash.amount = 15
	flash.lifetime = 0.1
	flash.explosiveness = 1.0
	flash.spread = 15
	flash.initial_velocity = 30.0
	flash.position = Vector3(0.1, -0.05, -1.0)
	flash.scale = Vector3(0.6, 0.6, 0.6)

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

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.3, 1.0);

void fragment() {
	COLOR = color * (1.0 - PROGRESS);
}
"""
	return shader