extends Node3D

@onready var player: PlayerController = %Player
@onready var hud: CanvasLayer = %HUD
@onready var dialogue_ui: CanvasLayer = %DialogueUI
@onready var journal_ui: CanvasLayer = %JournalUI
@onready var pause_menu: CanvasLayer = %PauseMenu
@onready var checkpoints: Node3D = %Checkpoints
@onready var interactables: Node3D = %Interactables
@onready var npcs: Node3D = %NPCs

var current_checkpoint: Node3D = null
var level_loaded: bool = false

func _ready() -> void:
	GameManager.game_state_changed.connect(_on_game_state_changed)
	GameManager.register_player(player)

	_setup_level()
	_connect_signals()

	if GameManager.is_new_game:
		_start_chapter_sequence()
	else:
		_restore_checkpoint()

func _setup_level() -> void:
	var chapter = GameManager.current_chapter
	match chapter:
		1:
			_load_chapter_1()
		2:
			_load_chapter_2()
		3:
			_load_chapter_3()

	level_loaded = true

func _load_chapter_1() -> void:
	# Apartment building interior - starting area
	_create_apartment_interior()
	_create_market_square()
	_create_metro_entrance()
	_place_checkpoints_ch1()
	_place_interactables_ch1()
	_place_npcs_ch1()

func _create_apartment_interior() -> var apartment = Node3D.new()
	apartment.name = "Apartment"
	Level.add_child(apartment)

	# Floor
	var floor = MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(15, 15)
	floor.mesh.subdivide_width = 5
	floor.mesh.subdivide_depth = 5
	floor.rotation.x = -PI/2
	floor.position = Vector3(0, 0.05, 0)
	floor.material_override = _create_material(Color(0.2, 0.18, 0.15))
	apartment.add_child(floor)

	# Walls
	var wall_mat = _create_material(Color(0.3, 0.25, 0.2))
	for i in range(4):
		var wall = MeshInstance3D.new()
		wall.mesh = BoxMesh.new()
		match i:
			0: # North
				wall.mesh.size = Vector3(15, 4, 0.2)
				wall.position = Vector3(0, 2, -7.5)
			1: # South
				wall.mesh.size = Vector3(15, 4, 0.2)
				wall.position = Vector3(0, 2, 7.5)
			2: # East
				wall.mesh.size = Vector3(0.2, 4, 15)
				wall.position = Vector3(7.5, 2, 0)
			3: # West
				wall.mesh.size = Vector3(0.2, 4, 15)
				wall.position = Vector3(-7.5, 2, 0)
		wall.material_override = wall_mat
		apartment.add_child(wall)

	# Window on north wall
	var window = MeshInstance3D.new()
	window.mesh = BoxMesh.new()
	window.mesh.size = Vector3(3, 2, 0.1)
	window.position = Vector3(0, 2, -7.55)
	window.material_override = _create_material(Color(0.1, 0.15, 0.3), true)
	apartment.add_child(window)

	# Door on south wall
	var door = MeshInstance3D.new()
	door.name = "ApartmentDoor"
	door.mesh = BoxMesh.new()
	door.mesh.size = Vector3(1.2, 2.2, 0.15)
	door.position = Vector3(0, 1.1, 7.45)
	door.material_override = _create_material(Color(0.25, 0.15, 0.1))
	apartment.add_child(door)

	# Collision for walls
	var collision = StaticBody3D.new()
	collision.name = "ApartmentCollision"
	for i in range(4):
		var col_shape = CollisionShape3D.new()
		var box = BoxShape3D.new()
		match i:
			0:
				box.size = Vector3(15, 4, 0.2)
				col_shape.position = Vector3(0, 2, -7.5)
			1:
				box.size = Vector3(15, 4, 0.2)
				col_shape.position = Vector3(0, 2, 7.5)
			2:
				box.size = Vector3(0.2, 4, 15)
				col_shape.position = Vector3(7.5, 2, 0)
			3:
				box.size = Vector3(0.2, 4, 15)
				col_shape.position = Vector3(-7.5, 2, 0)
		col_shape.shape = box
		collision.add_child(col_shape)
	apartment.add_child(collision)

	# Furniture
	_create_furniture(apartment)

func _create_furniture(parent: Node3D) -> void:
	var items = [
		{"pos": Vector3(-4, 0.5, -4), "size": Vector3(1.5, 1, 2), "color": Color(0.2, 0.15, 0.1), "name": "Bed"},
		{"pos": Vector3(3, 0.4, -3), "size": Vector3(1, 0.8, 1), "color": Color(0.25, 0.2, 0.15), "name": "Table"},
		{"pos": Vector3(4, 0.5, -5), "size": Vector3(0.5, 1, 0.5), "color": Color(0.2, 0.18, 0.15), "name": "Chair"},
		{"pos": Vector3(-5, 0.5, 3), "size": Vector3(1, 1.5, 0.6), "color": Color(0.18, 0.15, 0.12), "name": "Wardrobe"},
		{"pos": Vector3(2, 1.1, -6), "size": Vector3(0.3, 0.5, 0.3), "color": Color(0.3, 0.3, 0.3), "name": "Radio"},
	]

	for item in items:
		var mesh = MeshInstance3D.new()
		mesh.name = item.name
		mesh.mesh = BoxMesh.new()
		mesh.mesh.size = item.size
		mesh.position = item.pos
		mesh.material_override = _create_material(item.color)
		parent.add_child(mesh)

		var col = StaticBody3D.new()
		var col_shape = CollisionShape3D.new()
		col_shape.shape = BoxShape3D.new()
		col_shape.shape.size = item.size
		col_shape.position = item.pos
		col.add_child(col_shape)
		parent.add_child(col)

	# Radio interaction
	var radio_interact = _create_interactable("Radio", "Examine Radio", Vector3(2, 1.1, -6), "radio_broadcast")
	parent.add_child(radio_interact)

func _create_market_square() -> var square = Node3D.new()
	square.name = "MarketSquare"
	square.position = Vector3(30, 0, 0)
	Level.add_child(square)

	var ground = MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(40, 30)
	ground.mesh.subdivide_width = 10
	ground.mesh.subdivide_depth = 8
	ground.rotation.x = -PI/2
	ground.position = Vector3(0, 0.05, 0)
	ground.material_override = _create_material(Color(0.15, 0.13, 0.1))
	square.add_child(ground)

	# Stalls
	for i in range(6):
		var stall = MeshInstance3D.new()
		stall.name = "Stall_" + str(i)
		stall.mesh = BoxMesh.new()
		stall.mesh.size = Vector3(4, 3, 3)
		var x = -15 + i * 6
		var z = -10 + (i % 2) * 20
		stall.position = Vector3(x, 1.5, z)
		stall.material_override = _create_material(Color(0.25, 0.2, 0.15))
		square.add_child(stall)

		var col = StaticBody3D.new()
		var col_shape = CollisionShape3D.new()
		col_shape.shape = BoxShape3D.new()
		col_shape.shape.size = Vector3(4, 3, 3)
		col_shape.position = Vector3(x, 1.5, z)
		col.add_child(col_shape)
		square.add_child(col)

	# Debris and cover
	_create_debris(square)

func _create_debris(parent: Node3D) -> void:
	var debris_positions = [
		Vector3(-8, 0.5, -5), Vector3(5, 0.5, 8), Vector3(-12, 0.5, 12),
		Vector3(10, 0.5, -10), Vector3(0, 0.5, 0), Vector3(-5, 0.5, -12)
	]
	for pos in debris_positions:
		var debris = MeshInstance3D.new()
		debris.mesh = BoxMesh.new()
		debris.mesh.size = Vector3(randf_range(1, 3), randf_range(0.5, 2), randf_range(1, 3))
		debris.position = pos
		debris.rotation.y = randf_range(0, PI)
		debris.material_override = _create_material(Color(0.2, 0.18, 0.15))
		parent.add_child(debris)

		var col = StaticBody3D.new()
		var col_shape = CollisionShape3D.new()
		col_shape.shape = BoxShape3D.new()
		col_shape.shape.size = debris.mesh.size
		col_shape.position = pos
		col_shape.rotation.y = debris.rotation.y
		col.add_child(col_shape)
		parent.add_child(col)

func _create_metro_entrance() -> var metro = Node3D.new()
	metro.name = "MetroEntrance"
	metro.position = Vector3(70, 0, 10)
	Level.add_child(metro)

	# Stairs down
	var stairs = MeshInstance3D.new()
	stairs.mesh = BoxMesh.new()
	stairs.mesh.size = Vector3(6, 8, 10)
	stairs.position = Vector3(0, -4, 0)
	stairs.material_override = _create_material(Color(0.15, 0.15, 0.15))
	metro.add_child(stairs)

	var col = StaticBody3D.new()
	var col_shape = CollisionShape3D.new()
	col_shape.shape = BoxShape3D.new()
	col_shape.shape.size = Vector3(6, 8, 10)
	col_shape.position = Vector3(0, -4, 0)
	col.add_child(col_shape)
	metro.add_child(col)

	# Metro sign
	var sign = MeshInstance3D.new()
	sign.name = "MetroSign"
	sign.mesh = BoxMesh.new()
	sign.mesh.size = Vector3(4, 2, 0.2)
	sign.position = Vector3(0, 5, -5.1)
	sign.material_override = _create_material(Color(0.8, 0.1, 0.1), true)
	metro.add_child(sign)

	# Transition trigger
	var trigger = _create_interactable("MetroEntrance", "Enter Metro", Vector3(0, 1, 0), "enter_metro")
	metro.add_child(trigger)

func _place_checkpoints_ch1() -> void:
	var cp1 = _create_checkpoint("CP_Apartment", Vector3(0, 1, 0))
	var cp2 = _create_checkpoint("CP_Market", Vector3(30, 1, 0))
	var cp3 = _create_checkpoint("CP_Metro", Vector3(70, 1, 10))

	GameManager.register_checkpoint(cp1)
	current_checkpoint = cp1

func _create_checkpoint(name: String, pos: Vector3) -> Node3D:
	var cp = Node3D.new()
	cp.name = name
	cp.position = pos
	checkpoints.add_child(cp)

	var visual = MeshInstance3D.new()
	visual.mesh = CylinderMesh.new()
	visual.mesh.height = 0.2
	visual.mesh.top_radius = 1.5
	visual.mesh.bottom_radius = 1.5
	visual.material_override = _create_material(Color(0.2, 0.6, 1), true)
	visual.position = Vector3(0, 0.1, 0)
	cp.add_child(visual)

	var area = Area3D.new()
	area.name = "Trigger"
	var col = CollisionShape3D.new()
	col.shape = CylinderShape3D.new()
	col.shape.height = 2
	col.shape.radius = 1.5
	area.add_child(col)
	area.body_entered.connect(_on_checkpoint_entered.bind(cp))
	cp.add_child(area)

	return cp

func _on_checkpoint_entered(body: Node3D, checkpoint: Node3D) -> void:
	if body == player:
		GameManager.register_checkpoint(checkpoint)
		SaveManager.save_checkpoint(GameManager.current_chapter, GameManager.current_objective, checkpoint.global_position, player.rotation.y)
		AudioManager.play_sfx("checkpoint")

func _place_interactables_ch1() -> void:
	# Note in apartment
	var note = _create_interactable("Note_Neighbor", "Read Note", Vector3(-3, 1.2, -4), "read_note_neighbor")
	interactables.add_child(note)

	# Door interaction
	var door_interact = _create_interactable("ApartmentDoor", "Open Door", Vector3(0, 1.1, 7.5), "exit_apartment")
	interactables.add_child(door_interact)

	# Market notes
	var note2 = _create_interactable("Note_Market", "Read Scrap", Vector3(35, 1, 5), "read_note_market")
	interactables.add_child(note2)

func _create_interactable(name: String, prompt: String, pos: Vector3, action: String) -> Node3D:
	var interact = Node3D.new()
	interact.name = name
	interact.position = pos
	interact.set_script(_create_interactable_script(prompt, action))
	return interact

func _create_interactable_script(prompt: String, action: String) -> GDScript:
	var script = GDScript.new()
	var source = '''
extends Node3D

@export var interaction_text: String = "%s"
@export var action_id: String = "%s"

func can_interact() -> bool:
	return true

func get_interaction_text() -> String:
	return interaction_text

func interact(player: Node3D) -> void:
	NarrativeManager.discover_lore(action_id)
	GameManager.set_objective("Objective updated: " + action_id)
''' % [prompt, action]
	script.source_code = source
	return script

func _place_npcs_ch1() -> void:
	# Neighbor NPC
	var neighbor = _create_npc("Neighbor", Vector3(-2, 0, 5), "neighbor_dialogue")
	npcs.add_child(neighbor)

func _create_npc(name: String, pos: Vector3, dialogue_id: String) -> Node3D:
	var npc = Node3D.new()
	npc.name = name
	npc.position = pos

	var mesh = MeshInstance3D.new()
	mesh.mesh = CapsuleMesh.new()
	mesh.mesh.height = 1.8
	mesh.mesh.radius = 0.4
	mesh.position = Vector3(0, 1.2, 0)
	mesh.material_override = _create_material(Color(0.4, 0.3, 0.25))
	npc.add_child(mesh)

	var interact = _create_interactable(name, "Talk to " + name, pos + Vector3(0, 0, 1.5), dialogue_id)
	npc.add_child(interact)

	var col = StaticBody3D.new()
	var col_shape = CollisionShape3D.new()
	col_shape.shape = CapsuleShape3D.new()
	col_shape.shape.height = 1.8
	col_shape.shape.radius = 0.5
	col_shape.position = Vector3(0, 1.2, 0)
	col.add_child(col_shape)
	npc.add_child(col)

	return npc

func _load_chapter_2() -> void:
	# Metro tunnels - simplified for prototype
	var tunnel = Node3D.new()
	tunnel.name = "MetroTunnels"
	Level.add_child(tunnel)

	# Long corridor
	for i in range(10):
		var segment = MeshInstance3D.new()
		segment.mesh = BoxMesh.new()
		segment.mesh.size = Vector3(8, 5, 20)
		segment.position = Vector3(0, 2.5, -100 + i * 20)
		segment.material_override = _create_material(Color(0.12, 0.12, 0.14))
		tunnel.add_child(segment)

		var col = StaticBody3D.new()
		var col_shape = CollisionShape3D.new()
		col_shape.shape = BoxShape3D.new()
		col_shape.shape.size = Vector3(8, 5, 20)
		col_shape.position = Vector3(0, 2.5, -100 + i * 20)
		col.add_child(col_shape)
		tunnel.add_child(col)

	# Stranger NPC at tunnel mid
	var stranger = _create_npc("Stranger", Vector3(0, 0, -50), "stranger_dialogue")
	npcs.add_child(stranger)

	# Exit trigger
	var exit_trigger = _create_interactable("TunnelExit", "Exit to River", Vector3(0, 1, -200), "exit_tunnels")
	interactables.add_child(exit_trigger)

func _load_chapter_3() -> void:
	# Bridge approach
	var bridge_area = Node3D.new()
	bridge_area.name = "BridgeArea"
	bridge_area.position = Vector3(-120, 5, 80)
	Level.add_child(bridge_area)

	# Ground
	var ground = MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(50, 30)
	ground.rotation.x = -PI/2
	ground.position = Vector3(0, 0.05, 0)
	ground.material_override = _create_material(Color(0.1, 0.12, 0.1))
	bridge_area.add_child(ground)

	# Bridge
	var bridge = MeshInstance3D.new()
	bridge.name = "IronBridge"
	bridge.mesh = BoxMesh.new()
	bridge.mesh.size = Vector3(8, 2, 100)
	bridge.position = Vector3(0, 3, 50)
	bridge.material_override = _create_material(Color(0.25, 0.2, 0.18))
	bridge_area.add_child(bridge)

	var col = StaticBody3D.new()
	var col_shape = CollisionShape3D.new()
	col_shape.shape = BoxShape3D.new()
	col_shape.shape.size = Vector3(8, 2, 100)
	col_shape.position = Vector3(0, 3, 50)
	col.add_child(col_shape)
	bridge_area.add_child(col)

	# Checkpoint
	var cp = _create_checkpoint("CP_Bridge", Vector3(-120, 6, 80))
	GameManager.register_checkpoint(cp)

	# Guard checkpoint
	var guard = _create_npc("Guard", Vector3(-120, 0, 130), "guard_dialogue")
	npcs.add_child(guard)

	# Exit
	var exit_trigger = _create_interactable("BridgeExit", "Cross Bridge", Vector3(-120, 1, 180), "cross_bridge")
	interactables.add_child(exit_trigger)

func _create_material(color: Color, emission: bool = false) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	if emission:
		mat.emission_enabled = true
		mat.emission_color = color * 2.0
		mat.emission_energy = 1.0
	return mat

func _start_chapter_sequence() -> void:
	player.global_position = _get_chapter_start_pos()
	NarrativeManager.start_chapter(GameManager.current_chapter)

func _get_chapter_start_pos() -> Vector3:
	match GameManager.current_chapter:
		1: return Vector3(0, 1, -2)
		2: return Vector3(0, 1, -100)
		3: return Vector3(-120, 6, 80)
	return Vector3.ZERO

func _restore_checkpoint() -> void:
	if current_checkpoint:
		player.global_position = current_checkpoint.global_position
	else:
		player.global_position = _get_chapter_start_pos()

func _connect_signals() -> void:
	pass

func _on_game_state_changed(state: GameManager.GameState) -> void:
	if state == GameManager.GameState.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED