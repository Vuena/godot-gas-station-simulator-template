class_name Autopilot
extends Node
## Scripted demo used to record the README GIF (see tools/record.sh). Only added
## when the game is started with the user argument `--autopilot`.
## The attendant waits for a car, takes the nozzle, fills the car, takes the payment
## at the till, orders fuel for the tank, then a second pair of cars pulls in.

var main: Node

var _player: Player
var _steps: Array = []
var _look_target := Vector3.ZERO
var _look := Vector3.ZERO
var _timer := 0.0
var _car: Car


func _ready() -> void:
	seed(11)   # the same litres every time, so the recording is repeatable
	_player = main.player
	_player.ai_active = true
	var station: Station = main.station
	var pump: Pump = station.pump
	_look = Vector3(0.0, 1.4, 0.0)
	_look_target = _look
	_steps = [
		["call", func() -> void: _car = main.spawn_car("muscle", station.bays[0])],
		["wait", 1.6],
		["look", Vector3(0.5, 1.0, 2.6)],
		["wait_car"],
		["wait", 0.4],
		["move", Vector3(4.3, 0.0, -4.7), 2.6],
		["move", Vector3(4.3, 0.0, 1.2), 3.6],
		["look", pump.position + Vector3(0.0, 1.0, 0.2)],
		["move", Vector3(1.5, 0.0, 1.3), 3.4],
		["wait", 0.35],
		["use", 1, 0.0],                                   # take the nozzle
		["wait", 0.5],
		["look", func() -> Vector3: return _cap()],
		["move", func() -> Vector3: return Vector3(_cap().x, 0.0, 1.0), 2.4],
		["wait", 0.45],
		["fill"],                                          # hold E until the car is full
		["wait", 0.7],
		["look", Vector3(6.0, 1.3, -6.5)],
		["move", Vector3(4.3, 0.0, 1.0), 3.0],
		["move", Vector3(4.3, 0.0, -4.6), 3.6],
		["move", Vector3(6.0, 0.0, -4.9), 2.4],
		["wait", 0.5],
		["use", 1, 0.0],                                   # take the payment
		["wait", 0.9],
		["call", func() -> void: main.spawn_car("police", station.bays[0])],
		["call", func() -> void: main.spawn_car("icecream", station.bays[1])],
		["look", Vector3(-7.0, 0.0, -5.4)],
		["move", Vector3(-3.0, 0.0, -5.2), 4.0],
		["move", Vector3(-7.0, 0.0, -4.4), 3.0],
		["wait", 0.3],
		["use", 3, 0.28],                                  # order three deliveries of fuel
		["wait", 0.5],
		["look", Vector3(0.0, 1.4, 0.0)],
		["move", Vector3(7.5, 0.0, -5.0), 4.0],            # step back for a wide view
		["wait", 99.0],
	]


func _process(delta: float) -> void:
	_look = _look.lerp(_look_target, 1.0 - exp(-6.0 * delta))
	_player.look_at_point(_look)
	if _steps.is_empty():
		return
	var step: Array = _steps[0]
	match step[0]:
		"wait":
			_timer += delta
			if _timer >= step[1]:
				_next()
		"call":
			(step[1] as Callable).call()
			_next()
		"look":
			_look_target = _value(step[1])
			_next()
		"move":
			var target: Vector3 = _value(step[1])
			var to_target := target - _player.global_position
			to_target.y = 0.0
			var distance := to_target.length()
			if distance < 0.05:
				_next()
			else:
				_player.global_position += to_target / distance * minf(step[2] * delta, distance)
		"use":
			_timer -= delta
			if _timer <= 0.0:
				# Only counts when something happened.
				if _player.use_target():
					_timer = step[2]
					step[1] -= 1
					if step[1] <= 0:
						_next()
				else:
					_timer = 0.1
		"wait_car":
			if _car.state == Car.State.WAIT_FUEL:
				_next()
		"fill":
			# Hold the use button: one use() every Car.FILL_REPEAT seconds.
			_timer -= delta
			if _timer <= 0.0:
				_timer = Car.FILL_REPEAT
				_player.use_target()
			if _car.state != Car.State.WAIT_FUEL:
				_next()


func _value(value: Variant) -> Vector3:
	return (value as Callable).call() if value is Callable else value


## The fuel cap of the car we are filling, in world space.
func _cap() -> Vector3:
	return _car.to_global(Fuel.CARS[_car.id]["cap"])


func _next() -> void:
	_steps.pop_front()
	_timer = 0.0
