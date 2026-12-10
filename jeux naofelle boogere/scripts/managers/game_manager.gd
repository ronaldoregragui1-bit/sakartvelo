extends Node

signal game_started
signal game_over(won: bool)
signal round_started(round_number: int)
signal round_ended(winner: String)

enum GameState { MENU, PLAYING, PAUSED, ROUND_END, GAME_OVER }

@export var max_rounds: int = 13
@export var round_time: float = 120.0
@export var starting_boogers: int = 50

var current_state: GameState = GameState.MENU
var current_round: int = 0
var player_score: int = 0
var enemy_score: int = 0
var round_timer: float = 0.0
var is_timer_active: bool = false

@onready var map_generator: Node = %MapGenerator
@onready var enemy_manager: Node = %EnemyManager
@onready var player: Node = %Player

func _ready() -> void:
	enemy_manager.enemy_died.connect(_on_enemy_died)
	enemy_manager.all_enemies_cleared.connect(_on_all_enemies_cleared)
	BoogerManager.boogers_changed.connect(UIManager.update_booger_display)
	UIManager.menu_action.connect(_on_menu_action)
	UIManager.craft_requested.connect(_on_craft_requested)
	Player.health_changed.connect(UIManager.update_health)
	Player.weapon_changed.connect(_on_weapon_changed)
	Player.ammo_changed.connect(UIManager.update_weapon_display)
	Player.booger_collected.connect(_on_booger_collected)
	GameManager.game_over.connect(_on_game_over)
	GameManager.round_started.connect(_on_round_started)
	GameManager.round_ended.connect(_on_round_ended)

	initialize_game()

func initialize_game() -> void:
	current_round = 0
	player_score = 0
	enemy_score = 0
	BoogerManager.set_boogers(starting_boogers)
	UIManager.update_booger_display(BoogerManager.get_boogers())
	UIManager.update_score_display(player_score, enemy_score)
	UIManager.show_main_menu()

	# Generate map
	if map_generator and map_generator.has_method("generate_map"):
		map_generator.generate_map()

func start_game() -> void:
	current_state = GameState.PLAYING
	current_round = 1
	game_started.emit()
	UIManager.show_hud()
	start_round()

func start_round() -> void:
	round_timer = round_time
	is_timer_active = true
	round_started.emit(current_round)
	UIManager.show_round_start(current_round)
	call_deferred("_respawn_player")
	enemy_manager.spawn_enemies(current_round)

func _respawn_player() -> void:
	if player and player.has_method("respawn"):
		player.respawn()

func end_round(winner: String) -> void:
	is_timer_active = false
	round_ended.emit(winner)

	if winner == "player":
		player_score += 1
	else:
		enemy_score += 1

	UIManager.update_score_display(player_score, enemy_score)
	UIManager.show_round_end(winner, current_round)

	if player_score >= (max_rounds / 2) + 1 or enemy_score >= (max_rounds / 2) + 1:
		end_game(winner == "player")
	else:
		await get_tree().create_timer(3.0).timeout
		current_round += 1
		start_round()

func end_game(player_won: bool) -> void:
	current_state = GameState.GAME_OVER
	game_over.emit(player_won)
	UIManager.show_game_over(player_won, player_score, enemy_score)

func _process(delta: float) -> void:
	if current_state == GameState.PLAYING and is_timer_active:
		round_timer -= delta
		UIManager.update_timer(round_timer)

		if round_timer <= 0:
			end_round("enemy")

func pause_game() -> void:
	if current_state == GameState.PLAYING:
		current_state = GameState.PAUSED
		get_tree().paused = true
		UIManager.show_pause_menu()

func resume_game() -> void:
	if current_state == GameState.PAUSED:
		current_state = GameState.PLAYING
		get_tree().paused = false
		UIManager.hide_pause_menu()

func return_to_menu() -> void:
	get_tree().paused = false
	current_state = GameState.MENU
	initialize_game()

func get_state() -> GameState:
	return current_state

func get_round() -> int:
	return current_round

func get_time_remaining() -> float:
	return round_timer

func _on_enemy_died(enemy: Node3D, position: Vector3, booger_reward: int) -> void:
	BoogerManager.add_boogers(booger_reward)
	# Visual feedback for booger gain
	create_booger_popup(position, booger_reward)

func _on_all_enemies_cleared() -> void:
	# All enemies defeated - player wins round
	end_round("player")

func _on_menu_action(action: String) -> void:
	match action:
		"start_game": start_game()
		"quit": get_tree().quit()
		"resume": resume_game()
		"main_menu": return_to_menu()
		"play_again": start_game()

func _on_craft_requested(weapon_name: String) -> void:
	var result = BoogerManager.craft_weapon(weapon_name)
	if result.success:
		equip_crafted_weapon(result.weapon_name, result.recipe)
		UIManager.hide_craft_menu()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func equip_crafted_weapon(weapon_name: String, recipe: Dictionary) -> void:
	var weapon_class = get_weapon_class(recipe.type)
	if weapon_class:
		var weapon = weapon_class.new()
		weapon.weapon_name = weapon_name
		# Apply recipe stats
		weapon.damage = recipe.damage
		weapon.fire_rate = recipe.fire_rate
		weapon.range = recipe.range
		weapon.projectile_speed = recipe.projectile_speed
		weapon.magazine_size = recipe.magazine_size
		weapon.max_reserve_ammo = recipe.magazine_size * 4
		weapon.reload_time = recipe.get("reload_time", 2.0)
		weapon.spread = recipe.get("spread", 0.02)
		weapon.recoil = recipe.get("recoil", 0.5)
		weapon.pellet_count = recipe.get("pellet_count", 1)
		weapon.explosion_radius = recipe.get("explosion_radius", 0.0)

		if player and player.has_method("equip_weapon"):
			player.equip_weapon(weapon)

func get_weapon_class(weapon_type: String) -> Variant:
	match weapon_type:
		"pistol": return preload("res://scripts/weapons/booger_pistol.gd")
		"shotgun": return preload("res://scripts/weapons/snot_shotgun.gd")
		"rifle": return preload("res://scripts/weapons/phlegm_rifle.gd")
		"melee": return preload("res://scripts/weapons/booger_sword.gd")
		"sniper": return preload("res://scripts/weapons/crusty_sniper.gd")
		"launcher": return preload("res://scripts/weapons/mucus_launcher.gd")
		_: return preload("res://scripts/weapons/booger_pistol.gd")

func _on_weapon_changed(weapon_name: String) -> void:
	var weapon = Player.get_current_weapon()
	if weapon:
		var ammo_info = weapon.get_ammo_info()
		UIManager.update_weapon_display(weapon_name, ammo_info.current, ammo_info.magazine)

func _on_booger_collected(amount: int) -> void:
	# Visual feedback
	pass

func _on_game_over(player_won: bool) -> void:
	pass

func _on_round_started(round_num: int) -> void:
	pass

func _on_round_ended(winner: String) -> void:
	pass

func create_booger_popup(position: Vector3, amount: int) -> void:
	var label = Label3D.new()
	label.text = "+%d 💧" % amount
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.global_position = position + Vector3(0, 2, 0)
	label.rotation.y = PI

	var outline_size = 2
	label.outline_size = outline_size
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	label.add_theme_color_override("outline_color", Color(0.2, 0.1, 0.05))

	get_tree().root.add_child(label)

	# Animate
	var tween = create_tween()
	tween.tween_property(label, "global_position:y", position.y + 4, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(label.queue_free.bind())