extends Node

signal craft_requested(weapon_name: String)
signal menu_action(action: String)

# UI node references (set via scene tree)
@onready var main_menu_panel: Control = %MainMenuPanel
@onready var hud_panel: Control = %HUDPanel
@onready var craft_menu_panel: Control = %CraftMenuPanel
@onready var pause_menu_panel: Control = %PauseMenuPanel
@onready var round_end_panel: Control = %RoundEndPanel
@onready var game_over_panel: Control = %GameOverPanel

@onready var booger_count_label: Label = %BoogerCountLabel
@onready var timer_label: Label = %TimerLabel
@onready var player_score_label: Label = %PlayerScoreLabel
@onready var enemy_score_label: Label = %EnemyScoreLabel
@onready var current_weapon_label: Label = %CurrentWeaponLabel
@onready var ammo_label: Label = %AmmoLabel
@onready var health_bar: ProgressBar = %HealthBar
@onready var weapon_list_container: VBoxContainer = %WeaponListContainer

var current_craft_menu_items: Array[Button] = []

func _ready() -> void:
	hide_all_panels()
	main_menu_panel.visible = true

func hide_all_panels() -> void:
	main_menu_panel.visible = false
	hud_panel.visible = false
	craft_menu_panel.visible = false
	pause_menu_panel.visible = false
	round_end_panel.visible = false
	game_over_panel.visible = false

func show_main_menu() -> void:
	hide_all_panels()
	main_menu_panel.visible = true

func show_hud() -> void:
	hide_all_panels()
	hud_panel.visible = true

func show_craft_menu() -> void:
	craft_menu_panel.visible = true
	populate_craft_menu()

func hide_craft_menu() -> void:
	craft_menu_panel.visible = false
	clear_craft_menu()

func show_pause_menu() -> void:
	pause_menu_panel.visible = true

func hide_pause_menu() -> void:
	pause_menu_panel.visible = false

func show_round_start(round_num: int) -> void:
	var round_label: Label = %RoundStartLabel
	round_label.text = "ROUND %d" % round_num
	%RoundStartPanel.visible = true
	await get_tree().create_timer(2.0).timeout
	%RoundStartPanel.visible = false

func show_round_end(winner: String, round_num: int) -> void:
	hide_all_panels()
	round_end_panel.visible = true
	var result_label: Label = %RoundResultLabel
	if winner == "player":
		result_label.text = "ROUND WON!"
		result_label.add_theme_color_override("font_color", Color.GREEN)
	else:
		result_label.text = "ROUND LOST"
		result_label.add_theme_color_override("font_color", Color.RED)
	%RoundNumberLabel.text = "Round %d" % round_num

func show_game_over(player_won: bool, player_score: int, enemy_score: int) -> void:
	hide_all_panels()
	game_over_panel.visible = true
	var result_label: Label = %GameOverResultLabel
	if player_won:
		result_label.text = "VICTORY!"
		result_label.add_theme_color_override("font_color", Color.GREEN)
	else:
		result_label.text = "DEFEAT"
		result_label.add_theme_color_override("font_color", Color.RED)
	%FinalScoreLabel.text = "Final Score: %d - %d" % [player_score, enemy_score]

func update_booger_display(amount: int) -> void:
	booger_count_label.text = "💧 Boogers: %d" % amount

func update_timer(time_remaining: float) -> void:
	var minutes = int(time_remaining / 60)
	var seconds = int(time_remaining) % 60
	timer_label.text = "%02d:%02d" % [minutes, seconds]

	if time_remaining < 30:
		timer_label.add_theme_color_override("font_color", Color.RED)
	elif time_remaining < 60:
		timer_label.add_theme_color_override("font_color", Color.YELLOW)
	else:
		timer_label.add_theme_color_override("font_color", Color.WHITE)

func update_score_display(player: int, enemy: int) -> void:
	player_score_label.text = "CT: %d" % player
	enemy_score_label.text = "T: %d" % enemy

func update_weapon_display(weapon_name: String, ammo: int, max_ammo: int) -> void:
	current_weapon_label.text = weapon_name
	if max_ammo > 0:
		ammo_label.text = "%d / %d" % [ammo, max_ammo]
	else:
		ammo_label.text = "∞"

func update_health(health: float, max_health: float) -> void:
	health_bar.max_value = max_health
	health_bar.value = health

func populate_craft_menu() -> void:
	clear_craft_menu()
	var recipes = BoogerManager.get_all_recipes()

	for weapon_name in recipes:
		var recipe = BoogerManager.get_recipe(weapon_name)
		var item = create_craft_item(weapon_name, recipe)
		weapon_list_container.add_child(item)
		current_craft_menu_items.append(item)

func create_craft_item(weapon_name: String, recipe: Dictionary) -> Button:
	var button = Button.new()
	button.custom_minimum_size = Vector2(0, 80)
	button.tooltip_text = recipe.description

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)

	# Weapon icon/name
	var name_label = Label.new()
	name_label.text = "%s\n[%s] - DMG: %d" % [weapon_name, recipe.type.capitalize(), recipe.damage]
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hbox.add_child(name_label)

	# Cost
	var cost_label = Label.new()
	cost_label.text = "Cost: %d 💧" % recipe.cost
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_label.add_theme_color_override("font_color", Color.YELLOW)
	hbox.add_child(cost_label)

	button.add_child(hbox)

	# Connect click
	var can_afford = BoogerManager.can_afford(weapon_name)
	button.disabled = not can_afford
	if not can_afford:
		button.add_theme_color_override("font_disabled_color", Color.GRAY)

	button.pressed.connect(_on_craft_button_pressed.bind(weapon_name))
	return button

func clear_craft_menu() -> void:
	for item in current_craft_menu_items:
		item.queue_free()
	current_craft_menu_items.clear()

func _on_craft_button_pressed(weapon_name: String) -> void:
	craft_requested.emit(weapon_name)

func _on_start_button_pressed() -> void:
	menu_action.emit("start_game")

func _on_quit_button_pressed() -> void:
	menu_action.emit("quit")

func _on_resume_button_pressed() -> void:
	menu_action.emit("resume")

func _on_main_menu_button_pressed() -> void:
	menu_action.emit("main_menu")

func _on_play_again_button_pressed() -> void:
	menu_action.emit("play_again")