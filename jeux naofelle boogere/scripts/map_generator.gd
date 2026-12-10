extends Node

# Procedural Dust 2-inspired map generator
# Optimized for low-end hardware (i3-6100) - uses simple geometry, no complex meshes

@export var map_scale: float = 1.0
@export var wall_height: float = 4.0
@export var wall_thickness: float = 0.5
@export var generate_pickups: bool = true
@export var pickup_count: int = 15

# Dust 2 key areas layout (simplified 2D grid)
# Coordinates are in grid units, multiplied by cell_size
var cell_size: float = 10.0

# Map layout: 0 = empty, 1 = wall, 2 = cover/box, 3 = spawn T, 4 = spawn CT, 5 = bombsite
var map_layout: Array[Array[int]] = [
	[1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],
	[1,3,3,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,3,1],
	[1,3,3,0,1,1,1,0,0,0,0,0,0,0,0,0,1,1,3,1],
	[1,0,0,0,1,0,1,0,0,0,0,0,0,0,0,0,1,0,0,1],
	[1,0,0,0,1,0,1,0,0,0,0,0,0,0,0,0,1,0,0,1],
	[1,0,0,0,1,0,1,0,0,2,2,0,0,0,0,0,1,0,0,1],
	[1,0,0,0,1,0,1,0,0,2,2,0,0,0,0,0,1,0,0,1],
	[1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1],
	[1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1],
	[1,0,0,0,0,0,0,0,5,0,0,0,0,0,5,0,0,0,0,1],
	[1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1],
	[1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1],
	[1,0,0,0,1,0,1,0,0,2,2,0,0,0,0,0,1,0,0,1],
	[1,0,0,0,1,0,1,0,0,2,2,0,0,0,0,0,1,0,0,1],
	[1,0,0,0,1,0,1,0,0,0,0,0,0,0,0,0,1,0,0,1],
	[1,0,0,0,1,0,1,0,0,0,0,0,0,0,0,0,1,0,0,1],
	[1,3,3,0,1,1,1,0,0,0,0,0,0,0,0,0,1,1,3,1],
	[1,4,4,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,4,1],
	[1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],
]

func _ready() -> void:
	generate_map()

func generate_map() -> void:
	var map_parent = get_parent().get_node_or_null("Map")
	if not map_parent:
		map_parent = Node3D.new()
		map_parent.name = "Map"
		get_parent().add_child(map_parent)

	clear_map(map_parent)

	var wall_material = create_wall_material()
	var floor_material = create_floor_material()
	var box_material = create_box_material()
	var bombsite_material = create_bombsite_material()

	# Generate floor
	create_floor(map_parent, floor_material)

	# Generate walls and structures from layout
	for z in range(map_layout.size()):
		for x in range(map_layout[z].size()):
			var cell_type = map_layout[z][x]
			var world_pos = Vector3(
				(x - map_layout[0].size() / 2) * cell_size,
				0,
				(z - map_layout.size() / 2) * cell_size
			)

			match cell_type:
				1: create_wall(map_parent, world_pos, wall_material)
				2: create_cover_box(map_parent, world_pos, box_material)
				3: create_spawn_area(map_parent, world_pos, Color(1, 0.3, 0.3))  # T Spawn - Red
				4: create_spawn_area(map_parent, world_pos, Color(0.3, 0.7, 1))  # CT Spawn - Blue
				5: create_bombsite(map_parent, world_pos, bombsite_material)

	# Add decorative elements
	add_decorations(map_parent)

	# Add booger pickups
	if generate_pickups:
		spawn_pickups(map_parent)

	# Add enemy spawn points
	add_enemy_spawn_points(map_parent)

func clear_map(parent: Node3D) -> void:
	for child in parent.get_children():
		child.queue_free()

func create_floor(parent: Node3D, material: Material) -> void:
	var floor = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(map_layout[0].size() * cell_size, map_layout.size() * cell_size)
	plane.subdivide_width = 10
	plane.subdivide_depth = 10
	floor.mesh = plane
	floor.material_override = material
	floor.rotation.x = -PI/2
	floor.position.y = -0.5
	parent.add_child(floor)

	# Floor collision
	var collision = StaticBody3D.new()
	var col_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(map_layout[0].size() * cell_size, 1, map_layout.size() * cell_size)
	col_shape.shape = box_shape
	collision.add_child(col_shape)
	collision.position.y = -0.5
	collision.collision_layer = 1 << 4  # Environment layer
	parent.add_child(collision)

func create_wall(parent: Node3D, position: Vector3, material: Material) -> void:
	var wall = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(cell_size, wall_height, cell_size)
	wall.mesh = box
	wall.material_override = material
	wall.position = position + Vector3(0, wall_height/2, 0)
	parent.add_child(wall)

	# Wall collision
	var collision = StaticBody3D.new()
	var col_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(cell_size, wall_height, cell_size)
	col_shape.shape = box_shape
	collision.add_child(col_shape)
	collision.position = position + Vector3(0, wall_height/2, 0)
	collision.collision_layer = 1 << 4
	parent.add_child(collision)

func create_cover_box(parent: Node3D, position: Vector3, material: Material) -> void:
	var box_node = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(cell_size * 0.8, 2.0, cell_size * 0.8)
	box_node.mesh = box_mesh
	box_node.material_override = material
	box_node.position = position + Vector3(0, 1.0, 0)
	parent.add_child(box_node)

	# Box collision
	var collision = StaticBody3D.new()
	var col_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(cell_size * 0.8, 2.0, cell_size * 0.8)
	col_shape.shape = box_shape
	collision.add_child(col_shape)
	collision.position = position + Vector3(0, 1.0, 0)
	collision.collision_layer = 1 << 4
	parent.add_child(collision)

func create_spawn_area(parent: Node3D, position: Vector3, color: Color) -> void:
	# Colored floor indicator
	var indicator = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(cell_size * 2, cell_size * 2)
	indicator.mesh = plane

	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.alpha = 0.3
	mat.unshaded = true
	indicator.material_override = mat
	indicator.rotation.x = -PI/2
	indicator.position = position + Vector3(0, -0.4, 0)
	parent.add_child(indicator)

func create_bombsite(parent: Node3D, position: Vector3, material: Material) -> void:
	var site = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.radius = cell_size * 0.6
	cylinder.height = 0.2
	site.mesh = cylinder
	site.material_override = material
	site.position = position + Vector3(0, -0.4, 0)
	parent.add_child(site)

	# Bombsite label
	var label = Label3D.new()
	label.text = "BOMB SITE"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = position + Vector3(0, 3, 0)
	label.rotation.y = PI
	parent.add_child(label)

func add_decorations(parent: Node3D) -> void:
	# Add some crates, barrels, etc. for cover
	var decoration_positions = [
		Vector3(-15, 0, -15), Vector3(15, 0, -15),
		Vector3(-15, 0, 15), Vector3(15, 0, 15),
		Vector3(0, 0, -25), Vector3(0, 0, 25),
		Vector3(-25, 0, 0), Vector3(25, 0, 0),
		Vector3(-10, 0, -5), Vector3(10, 0, 5),
	]

	for pos in decoration_positions:
		create_crate(parent, pos)

func create_crate(parent: Node3D, position: Vector3) -> void:
	var crate = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(2.0, 2.0, 2.0)
	crate.mesh = box

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.3, 0.2)
	mat.roughness = 0.9
	crate.material_override = mat
	crate.position = position + Vector3(0, 1.0, 0)
	parent.add_child(crate)

	# Collision
	var collision = StaticBody3D.new()
	var col_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(2.0, 2.0, 2.0)
	col_shape.shape = box_shape
	collision.add_child(col_shape)
	collision.position = position + Vector3(0, 1.0, 0)
	collision.collision_layer = 1 << 4
	parent.add_child(collision)

func spawn_pickups(parent: Node3D) -> void:
	var pickup_parent = get_parent().get_node_or_null("BoogerPickups")
	if not pickup_parent:
		pickup_parent = Node3D.new()
		pickup_parent.name = "BoogerPickups"
		get_parent().add_child(pickup_parent)

	# Strategic pickup locations
	var pickup_spots = [
		Vector3(-15, 1, -15), Vector3(15, 1, -15),  # T spawn area
		Vector3(-15, 1, 15), Vector3(15, 1, 15),    # CT spawn area
		Vector3(0, 1, 0),                              # Mid
		Vector3(-20, 1, -5), Vector3(20, 1, 5),     # Long A / Long B
		Vector3(-5, 1, -20), Vector3(5, 1, 20),     # Catwalk / Tunnels
		Vector3(0, 1, -10), Vector3(0, 1, 10),      # Mid doors
		Vector3(-10, 1, 0), Vector3(10, 1, 0),      # CT Mid / T Mid
		Vector3(-8, 1, -8), Vector3(8, 1, 8),       # Cross areas
	]

	for i in range(min(pickup_count, pickup_spots.size())):
		var pickup = BoogerPickup.new()
		pickup.booger_amount = randi_range(5, 20)
		pickup.global_position = pickup_spots[i]
		pickup_parent.add_child(pickup)

func add_enemy_spawn_points(parent: Node3D) -> void:
	var spawn_points = [
		Vector3(-20, 1, -20), Vector3(20, 1, -20),  # T spawn
		Vector3(-20, 1, 20), Vector3(20, 1, 20),    # CT spawn
		Vector3(0, 1, -30),                           # Mid
		Vector3(-30, 1, 0), Vector3(30, 1, 0),      # Long sites
		Vector3(0, 1, 30),                            # CT Mid
	]

	for i, pos in enumerate(spawn_points):
		var marker = Node3D.new()
		marker.name = "SpawnPoint_%d" % i
		marker.global_position = pos
		marker.add_to_group("enemy_spawn_points")
		parent.add_child(marker)

# Material creation functions
func create_wall_material() -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.25, 0.15)
	mat.roughness = 0.9
	mat.metallic = 0.0
	return mat

func create_floor_material() -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.2, 0.15)
	mat.roughness = 0.95
	mat.metallic = 0.0
	return mat

func create_box_material() -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.3, 0.2)
	mat.roughness = 0.8
	mat.metallic = 0.0
	return mat

func create_bombsite_material() -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.2, 0.2)
	mat.roughness = 0.5
	mat.metallic = 0.2
	mat.emission = Color(0.5, 0.1, 0.1)
	mat.emission_energy_multiplier = 0.5
	return mat