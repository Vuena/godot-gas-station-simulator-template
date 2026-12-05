class_name Register
extends Node3D
## The till in the kiosk window. Drivers who are full wait for you here: stand at
## the counter and press E to take the payment of the car that has waited longest.
## The money goes up and that car drives off.

signal paid(amount: float)

const COUNTER := "res://assets/station/gs_kiosk_counter_150.glb"
const TILL := "res://assets/station/gs_register.glb"
const COUNTER_TOP := 1.05

## Set by main.gd.
var main: Node


func _ready() -> void:
	add_child((load(COUNTER) as PackedScene).instantiate())
	var till: Node3D = (load(TILL) as PackedScene).instantiate()
	till.position = Vector3(0.35, COUNTER_TOP, 0.0)
	add_child(till)
	Interact.add_body(self, Vector3(1.5, 0.6, 0.8), Vector3(0.0, 1.2, 0.2))
	# Collision for the counter itself.
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, COUNTER_TOP, 0.7)
	shape.shape = box
	shape.position = Vector3(0.0, COUNTER_TOP * 0.5, 0.0)
	body.add_child(shape)
	add_child(body)


func prompt(_player: Player) -> String:
	var car := _next_car()
	if car == null:
		return "The till: nobody is waiting to pay"
	return "Take the payment   %s   (%s, bay %s)" % [Fuel.money(car.price()), Fuel.CARS[car.id]["name"], car.bay_name]


func can_use(_player: Player) -> bool:
	return _next_car() != null


func use(_player: Player) -> bool:
	var car := _next_car()
	if car == null:
		return false
	paid.emit(car.collect())
	return true


## The car that has been waiting to pay the longest (the first in the list).
func _next_car() -> Car:
	if main == null:
		return null
	for car: Car in main.cars.get_children():
		if car.state == Car.State.WAIT_PAY:
			return car
	return null
