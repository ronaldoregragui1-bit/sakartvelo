extends WeaponBase

func _ready() -> void:
	weapon_name = "Booger Sword"
	weapon_type = "melee"
	damage = 45.0
	fire_rate = 0.8
	range = 3.0
	projectile_speed = 0.0
	magazine_size = 0
	max_reserve_ammo = 0
	reload_time = 0.0
	spread = 0.0
	recoil = 0.0

	current_ammo = 0
	reserve_ammo = 0

	create_visuals()

func create_visuals() -> void:
	# Sword model - blade
	var blade = MeshInstance3D.new()
	var blade_box = BoxMesh.new()
	blade_box.size = Vector3(0.05, 1.0, 0.03)
	blade.mesh = blade_box
	blade.position = Vector3(0.1, 0.4, -0.2)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.35, 0.15)
	mat.roughness = 0.3
	mat.metallic = 0.4
	blade.material_override = mat
	add_child(blade)

	# Hilt
	var hilt = MeshInstance3D.new()
	var hilt_box = BoxMesh.new()
	hilt_box.size = Vector3(0.12, 0.15, 0.12)
	hilt.mesh = hilt_box
	hilt.position = Vector3(0.1, -0.1, -0.2)

	var hilt_mat = StandardMaterial3D.new()
	hilt_mat.albedo_color = Color(0.2, 0.15, 0.1)
	hilt_mat.roughness = 0.8
	hilt.material_override = hilt_mat
	add_child(hilt)

	# Guard
	var guard = MeshInstance3D.new()
	var guard_box = BoxMesh.new()
	guard_box.size = Vector3(0.3, 0.03, 0.15)
	guard.mesh = guard_box
	guard.position = Vector3(0.1, 0.02, -0.2)
	add_child(guard)

	# Glow effect on blade
	var glow = GPUParticles3D.new()
	glow.name = "BladeGlow"
	glow.emitting = true
	glow.one_shot = false
	glow.amount = 5
	glow.lifetime = 1.0
	glow.explosiveness = 0.0
	glow.spread = 10
	glow.initial_velocity = 0.5
	glow.gravity = Vector3(0, 0.5, 0)
	glow.position = Vector3(0.1, 0.5, -0.2)
	glow.scale = Vector3(0.3, 0.3, 0.3)

	var glow_mat = ShaderMaterial.new()
	glow_mat.shader = get_glow_shader()
	glow.material = glow_mat
	add_child(glow)

func get_glow_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type particles;
render_mode blend_add;

uniform vec4 color_start : source_color = vec4(0.8, 0.5, 0.2, 0.3);
uniform vec4 color_end : source_color = vec4(0.6, 0.3, 0.1, 0.0);

void fragment() {
	COLOR = mix(color_start, color_end, PROGRESS);
}
"""
	return shader