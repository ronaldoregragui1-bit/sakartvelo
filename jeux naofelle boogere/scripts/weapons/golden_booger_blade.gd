extends WeaponBase

func _ready() -> void:
	weapon_name = "Golden Booger Blade"
	weapon_type = "melee"
	damage = 80.0
	fire_rate = 0.5
	range = 4.0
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
	# Golden blade
	var blade = MeshInstance3D.new()
	var blade_box = BoxMesh.new()
	blade_box.size = Vector3(0.04, 1.2, 0.04)
	blade.mesh = blade_box
	blade.position = Vector3(0.1, 0.5, -0.2)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.1)
	mat.roughness = 0.1
	mat.metallic = 0.9
	mat.emission = Color(1.0, 0.9, 0.2)
	mat.emission_energy_multiplier = 1.5
	blade.material_override = mat
	add_child(blade)

	# Ornate hilt
	var hilt = MeshInstance3D.new()
	var hilt_box = BoxMesh.new()
	hilt_box.size = Vector3(0.15, 0.18, 0.15)
	hilt.mesh = hilt_box
	hilt.position = Vector3(0.1, -0.12, -0.2)

	var hilt_mat = StandardMaterial3D.new()
	hilt_mat.albedo_color = Color(0.8, 0.6, 0.1)
	hilt_mat.roughness = 0.2
	hilt_mat.metallic = 0.8
	hilt.material_override = hilt_mat
	add_child(hilt)

	# Gem on hilt
	var gem = MeshInstance3D.new()
	var gem_sphere = SphereMesh.new()
	gem_sphere.radius = 0.05
	gem.mesh = gem_sphere
	gem.position = Vector3(0.1, -0.02, -0.15)

	var gem_mat = StandardMaterial3D.new()
	gem_mat.albedo_color = Color(1.0, 0.0, 0.5)
	gem_mat.roughness = 0.0
	gem_mat.metallic = 1.0
	gem_mat.emission = Color(1.0, 0.2, 0.6)
	gem_mat.emission_energy_multiplier = 3.0
	gem.material_override = gem_mat
	add_child(gem)

	# Guard
	var guard = MeshInstance3D.new()
	var guard_box = BoxMesh.new()
	guard_box.size = Vector3(0.35, 0.04, 0.2)
	guard.mesh = guard_box
	guard.position = Vector3(0.1, 0.03, -0.2)
	add_child(guard)

	# Intense glow effect
	var glow = GPUParticles3D.new()
	glow.name = "LegendaryGlow"
	glow.emitting = true
	glow.one_shot = false
	glow.amount = 20
	glow.lifetime = 2.0
	glow.explosiveness = 0.0
	glow.spread = 20
	glow.initial_velocity = 0.2
	glow.gravity = Vector3(0, 0.3, 0)
	glow.position = Vector3(0.1, 0.5, -0.2)
	glow.scale = Vector3(0.5, 0.5, 0.5)

	var glow_mat = ShaderMaterial.new()
	glow_mat.shader = get_legendary_shader()
	glow.material = glow_mat
	add_child(glow)

	# Trail effect when swinging
	var trail = GPUParticles3D.new()
	trail.name = "SwingTrail"
	trail.emitting = false
	trail.one_shot = true
	trail.amount = 30
	trail.lifetime = 0.4
	trail.explosiveness = 0.5
	trail.spread = 60
	trail.initial_velocity = 5.0
	trail.gravity = Vector3(0, -1, 0)
	trail.position = Vector3(0.1, 0.8, -0.2)

	var trail_mat = ShaderMaterial.new()
	trail_mat.shader = get_trail_shader()
	trail.material = trail_mat
	add_child(trail)

func get_legendary_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type particles;
render_mode blend_add;

uniform vec4 color_start : source_color = vec4(1.0, 0.95, 0.2, 0.5);
uniform vec4 color_mid : source_color = vec4(1.0, 0.7, 0.1, 0.3);
uniform vec4 color_end : source_color = vec4(1.0, 0.4, 0.0, 0.0);

void fragment() {
	if (PROGRESS < 0.5) {
		COLOR = mix(color_start, color_mid, PROGRESS * 2.0);
	} else {
		COLOR = mix(color_mid, color_end, (PROGRESS - 0.5) * 2.0);
	}
}
"""
	return shader

func get_trail_shader() -> Shader:
	var shader = Shader.new()
	shader.code = """
shader_type particles;
render_mode blend_add;

uniform vec4 color_start : source_color = vec4(1.0, 0.9, 0.2, 0.8);
uniform vec4 color_end : source_color = vec4(1.0, 0.5, 0.0, 0.0);

void fragment() {
	COLOR = mix(color_start, color_end, PROGRESS);
}
"""
	return shader