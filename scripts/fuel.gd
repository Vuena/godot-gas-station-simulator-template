class_name Fuel
extends RefCounted
## The data tables: the fuel and the cars that visit. Change the numbers here to
## rebalance the game; nothing else in the code has prices in it.
##
##   FUEL       one grade of fuel: what a customer pays per litre, what a litre
##              costs you when the tanker delivers, the size of the underground
##              tank, how full it starts and how much one delivery press brings
##   CARS       one entry per car model. `cap` is where the fuel cap sits in the
##              model's own space (x = the side that faces the pump, y = height,
##              z = along the car; the car's nose points to +Z), `litres` is the
##              range of fuel the driver wants

const FUEL := {
	"name": "Unleaded", "price": 1.80, "cost": 1.00,
	"tank_capacity": 400.0, "tank_start": 220.0, "delivery": 25.0,
}

const CARS := {
	"muscle": {
		"name": "Muscle car", "model": "res://assets/cars/muscle_blue.glb",
		"size": Vector3(1.91, 1.35, 3.64), "cap": Vector3(0.96, 0.85, -0.3), "litres": Vector2(18.0, 34.0),
	},
	"police": {
		"name": "Police car", "model": "res://assets/cars/police_classic.glb",
		"size": Vector3(1.95, 1.57, 3.88), "cap": Vector3(0.97, 1.0, -1.3), "litres": Vector2(15.0, 28.0),
	},
	"icecream": {
		"name": "Ice cream van", "model": "res://assets/cars/icecream_pink.glb",
		"size": Vector3(2.0, 2.88, 3.72), "cap": Vector3(1.0, 1.15, -1.2), "litres": Vector2(24.0, 42.0),
	},
	"fire": {
		"name": "Fire truck", "model": "res://assets/cars/fire_red.glb",
		"size": Vector3(2.0, 2.01, 4.35), "cap": Vector3(1.0, 1.15, -1.5), "litres": Vector2(30.0, 50.0),
	},
}

static var _scenes := {}


static func car_ids() -> Array:
	return CARS.keys()


static func instance_car(id: String) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(CARS[id]["model"])
	return (_scenes[id] as PackedScene).instantiate()


static func money(value: float) -> String:
	return "$%.2f" % value
