extends Node

signal enemy_spawned(enemy: Node3D)
signal enemy_died(enemy: Node3D, position: Vector3)
signal all_enemies_cleared

# Enemy types configuration
var enemy_types: Dictionary = {
	"grunt": {
		"health": 50,
		"speed": 4.0,
		"damage": 10,
		"attack_range": 2.5,
		"attack_cooldown": 1.5,
		"booger_reward": 5,
		"model_color": Color(0.6, 0.4, 0.2),  # Brownish
		"scale": Vector3(0.9, 1.0, 0.9)
	},
	"shooter": {
		"health": 40,
		"speed": 3.0,
		"damage": 15,
		"attack_range": 25.0,
		"attack_cooldown": 2.0,
		"booger_reward": 8,
		"model_color": Color(0.4, 0.6, 0.3),  # Greenish
		"scale": Vector3(0.8, 1.1, 0.8)
	},
	"tank": {
		"health": 150,
		"speed": 2.0,
		"damage": 25,
		"attack_range": 3.0,
		"attack_cooldown": 2.5,
		"booger_reward": 20,
		"model_color": Color(0.5, 0.3, 0.5),  # Purplish
		"scale": Vector3(1.3, 1.4, 1.3)
	},
	"booger_lord": {
		"health": 300,
		"speed": 1.5,
		"damage": 40,
		"attack_range": 40.0,
		"attack_cooldown": 3.0,
		"booger_reward": 50,
		"model_color": Color(0.8, 0.6, 0.1),  # Goldish
		"scale": Vector3(1.5, 1.8, 1.5)
	}
}

var active_enemies: Array[Node3D] = []
var spawn_points: Array[Node3D] = []
var current_wave: int = 0

func _ready() -> void:
	# Find spawn points in the scene
	find_spawn_points()

func find_spawn_points() -> void:
	# Look for spawn markers in the scene
	var markers = get_tree().get_nodes_in_group("enemy_spawn_points")
	for marker in markers:
		if marker is Node3D:
			spawn_points.append(marker)

	# If no markers found, create default ones
	if spawn_points.is_empty():
		create_default_spawn_points()

func create_default_spawn_points() -> void:
	# Create spawn points around the map (Dust 2 style locations)
	var default_positions = [
		Vector3(-20, 0, -20),  # T Spawn
		Vector3(20, 0, -20),
		Vector3(-20, 0, 20),   # CT Spawn
		Vector3(20, 0, 20),
		Vector3(0, 0, -30),    # Mid
		Vector3(-30, 0, 0),    # Long A
		Vector3(30, 0, 0),     # Long B
		Vector3(0, 0, 30),     # CT Mid
	]

	for pos in default_positions:
		var marker = Node3D.new()
		marker.position = pos
		marker.name = "SpawnPoint_%s" % [spawn_points.size()]
		add_child(marker)
		spawn_points.append(marker)

func spawn_enemies(round_number: int) -> void:
	clear_enemies()
	current_wave = round_number

	var enemy_count = min(3 + round_number, 12)  # Cap at 12 enemies
	var types_to_spawn = get_enemy_types_for_round(round_number)

	for i in range(enemy_count):
		var enemy_type = types_to_spawn[i % types_to_spawn.size()]
		var spawn_point = spawn_points[i % spawn_points.size()]
		spawn_enemy(enemy_type, spawn_point.global_position)

func get_enemy_types_for_round(round_num: int) -> Array[String]:
	match round_num:
		1: return ["grunt", "grunt", "grunt"]
		2: return ["grunt", "grunt", "shooter"]
		3: return ["grunt", "shooter", "shooter"]
		4: return ["grunt", "grunt", "shooter", "tank"]
		5: return ["grunt", "shooter", "tank", "tank"]
		6..10: return ["grunt", "shooter", "tank", "tank", "shooter"]
		11..13: return ["grunt", "shooter", "tank", "booger_lord"]
		_: return ["grunt", "shooter", "tank", "booger_lord"]

func spawn_enemy(enemy_type: String, position: Vector3) -> void:
	if not enemy_types.has(enemy_type):
		enemy_type = "grunt"

	var config = enemy_types[enemy_type]

	# Create enemy procedurally (no external model needed)
	var enemy = create_procedural_enemy(enemy_type, config)
	enemy.global_position = position + Vector3(0, 1, 0)
	enemy.name = "Enemy_%s_%d" % [enemy_type, active_enemies.size()]

	add_child(enemy)
	active_enemies.append(enemy)
	enemy_spawned.emit(enemy)

func create_procedural_enemy(enemy_type: String, config: Dictionary) -> CharacterBody3D:
	var enemy = CharacterBody3D.new()
	enemy.add_to_group("enemies")

	# Create visual representation (simple capsules/cylinders)
	var mesh_instance = MeshInstance3D.new()
	var capsule_mesh = CapsuleMesh.new()
	capsule_mesh.height = 2.0
	capsule_mesh.radius = 0.5
	capsule_mesh.mid_height = 1.0
	mesh_instance.mesh = capsule_mesh

	# Create material with enemy type color
	var material = StandardMaterial3D.new()
	material.albedo_color = config.model_color
	material.roughness = 0.8
	mesh_instance.material_override = material

	# Scale
	mesh_instance.scale = config.scale
	enemy.add_child(mesh_instance)

	# Collision
	var collision = CollisionShape3D.new()
	var collision_shape = CapsuleShape3D.new()
	collision_shape.height = 2.0 * config.scale.y
	collision_shape.radius = 0.5 * config.scale.x
	collision.shape = collision_shape
	enemy.add_child(collision)

	# Enemy script
	var script = GDScript.new()
	script.source_code = get_enemy_script(enemy_type, config)
	enemy.set_script(script)

	return enemy

func get_enemy_script(enemy_type: String, config: Dictionary) -> String:
	return """
extends CharacterBody3D

@export var health: float = %f
@export var speed: float = %f
@export var damage: float = %f
@export var attack_range: float = %f
@export var attack_cooldown: float = %f
@export var booger_reward: int = %d

var target: Node3D = null
var attack_timer: float = 0.0
var velocity: Vector3 = Vector3.ZERO
var gravity: float = 9.8

func _ready() -> void:
	# Find player
	var player = get_tree().get_first_node_in_group("player")
	if player:
		target = player

func _physics_process(delta: float) -> void:
	if not target or not is_instance_valid(target):
		return

	attack_timer -= delta

	var direction = (target.global_position - global_position).normalized()
	direction.y = 0

	var distance = global_position.distance_to(target.global_position)

	if distance > attack_range:
		# Move towards player
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = 0
		velocity.z = 0
		if attack_timer <= 0:
			attack()

	velocity.y -= gravity * delta
	move_and_slide()

func attack() -> void:
	attack_timer = attack_cooldown
	# Damage player if in range
	if target and target.has_method("take_damage"):
		target.take_damage(damage)

func take_damage(amount: float) -> void:
	health -= amount
	if health <= 0:
		die()

func die() -> void:
	# Emit signal for booger reward
	var game_manager = get_node("/root/GameManager")
	if game_manager:
		game_manager.call_deferred("_on_enemy_died", booger_reward, global_position)
	queue_free()
""" % [config.health, config.speed, config.damage, config.attack_range, config.attack_cooldown, config.booger_reward]

func clear_enemies() -> void:
	for enemy in active_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	active_enemies.clear()

func _on_enemy_died(enemy: Node3D, position: Vector3) -> void:
	active_enemies.erase(enemy)
	enemy_died.emit(enemy, position)

	if active_enemies.is_empty():
		all_enemies_cleared.emit()

func get_active_enemy_count() -> int:
	return active_enemies.size()