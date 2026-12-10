extends Node

signal boogers_changed(amount: int)
signal weapon_crafted(weapon_type: String, weapon_name: String)
signal not_enough_boogers(required: int)

# Booger economy
var _booger_count: int = 0
var _total_collected: int = 0
var _total_spent: int = 0

# Weapon recipes: {weapon_name: {cost: int, type: String, damage: int, fire_rate: float, range: float, description: String}}
var weapon_recipes: Dictionary = {
	"Booger Pistol": {
		"cost": 10,
		"type": "pistol",
		"damage": 15,
		"fire_rate": 0.3,
		"range": 30.0,
		"projectile_speed": 50.0,
		"magazine_size": 12,
		"description": "A basic sidearm made from compressed boogers. Reliable and sticky."
	},
	"Snot Shotgun": {
		"cost": 25,
		"type": "shotgun",
		"damage": 8,
		"fire_rate": 1.0,
		"range": 15.0,
		"projectile_speed": 40.0,
		"pellet_count": 8,
		"magazine_size": 6,
		"description": "Sprays a cone of sticky snot pellets. Devastating up close."
	},
	"Phlegm Rifle": {
		"cost": 40,
		"type": "rifle",
		"damage": 22,
		"fire_rate": 0.15,
		"range": 60.0,
		"projectile_speed": 80.0,
		"magazine_size": 30,
		"description": "Full-auto mucus launcher. High fire rate, medium damage."
	},
	"Booger Sword": {
		"cost": 30,
		"type": "melee",
		"damage": 45,
		"fire_rate": 0.8,
		"range": 3.0,
		"projectile_speed": 0.0,
		"magazine_size": 0,
		"description": "A hardened booger blade. Slow but extremely deadly up close."
	},
	"Crusty Sniper": {
		"cost": 60,
		"type": "sniper",
		"damage": 120,
		"fire_rate": 1.5,
		"range": 150.0,
		"projectile_speed": 120.0,
		"magazine_size": 5,
		"description": "Hardened crust projectile. One shot, one kill... if you hit."
	},
	"Mucus Launcher": {
		"cost": 50,
		"type": "launcher",
		"damage": 60,
		"fire_rate": 2.0,
		"range": 40.0,
		"projectile_speed": 30.0,
		"explosion_radius": 5.0,
		"magazine_size": 3,
		"description": "Launches explosive mucus globs. Area damage with splash."
	},
	"Golden Booger Blade": {
		"cost": 100,
		"type": "melee",
		"damage": 80,
		"fire_rate": 0.6,
		"range": 4.0,
		"projectile_speed": 0.0,
		"magazine_size": 0,
		"description": "Legendary weapon crafted from the rarest golden booger. Unstoppable."
	}
}

func _ready() -> void:
	pass

func set_boogers(amount: int) -> void:
	_booger_count = max(0, amount)
	boogers_changed.emit(_booger_count)

func add_boogers(amount: int) -> void:
	_booger_count += amount
	_total_collected += amount
	boogers_changed.emit(_booger_count)

func spend_boogers(amount: int) -> bool:
	if _booger_count >= amount:
		_booger_count -= amount
		_total_spent += amount
		boogers_changed.emit(_booger_count)
		return true
	return false

func get_boogers() -> int:
	return _booger_count

func get_total_collected() -> int:
	return _total_collected

func get_total_spent() -> int:
	return _total_spent

func can_afford(weapon_name: String) -> bool:
	if weapon_name in weapon_recipes:
		return _booger_count >= weapon_recipes[weapon_name].cost
	return false

func get_recipe(weapon_name: String) -> Dictionary:
	return weapon_recipes.get(weapon_name, {})

func get_all_recipes() -> Array[String]:
	return weapon_recipes.keys()

func craft_weapon(weapon_name: String) -> Dictionary:
	if not weapon_name in weapon_recipes:
		return {"success": false, "error": "Unknown weapon"}

	var recipe = weapon_recipes[weapon_name]
	if _booger_count < recipe.cost:
		not_enough_boogers.emit(recipe.cost)
		return {"success": false, "error": "Not enough boogers"}

	spend_boogers(recipe.cost)
	weapon_crafted.emit(recipe.type, weapon_name)

	return {
		"success": true,
		"weapon_name": weapon_name,
		"recipe": recipe
	}

func get_weapon_stats(weapon_name: String) -> Dictionary:
	if weapon_name in weapon_recipes:
		return weapon_recipes[weapon_name].duplicate()
	return {}