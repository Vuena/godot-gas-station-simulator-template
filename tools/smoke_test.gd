extends SceneTree
## Headless smoke test:
##   godot --headless --fixed-fps 60 --path . --script res://tools/smoke_test.gd
## Plays the whole loop through the same crosshair ray and input actions a player
## uses: a car pulls up, you take the nozzle, fill the car (hold E), take the payment
## at the till, order fuel for the tank. Also checks the wrong-order cases (no nozzle,
## nothing to pay), a tank that runs dry mid-fill and a car that gives up on an empty
## tank. Prints one line per check, exits with code 1 if any fails.

var _failures := 0
var _main: Node3D
var _player: Player
var _station: Station


func _init() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _frames(20)
	_main.spawning = false  # the test sends the cars in itself
	_player = _main.player
	_station = _main.station
	var tank: Tank = _station.tank
	var pump: Pump = _station.pump
	var register: Register = _station.register

	_check(_station.bays.size() == 2, "2 bays built")
	_check(is_equal_approx(tank.level, Fuel.FUEL["tank_start"]), "the tank starts at %d L" % tank.level)
	_check(_main.money == 60.0, "you start with $60")

	# --- walking -------------------------------------------------------------
	var start := _player.global_position
	_player.rotation.y = PI  # face the forecourt
	Input.action_press("move_forward")
	await _frames(40)
	Input.action_release("move_forward")
	_check(_player.global_position.distance_to(start) > 0.5, "the player walks forward")

	# --- a car pulls up in bay A ----------------------------------------------------
	var car: Car = _main.spawn_car("muscle", _station.bays[0])
	_check(car != null and _station.free_bay() == _station.bays[1], "a car takes bay A, bay B stays free")
	var arrived := await _until(func() -> bool: return car.state == Car.State.WAIT_FUEL, 20.0)
	_check(arrived, "the car drives in and stops")
	var cap := car.to_global(Fuel.CARS["muscle"]["cap"])
	_check(absf(cap.x - pump.global_position.x) < 0.05, "its fuel cap stops beside the pump (x %.2f)" % cap.x)

	# --- no nozzle yet: the car cannot be filled --------------------------------------
	await _aim(Vector3(cap.x, 0.0, 1.0), cap)
	_check(_player.target == car, "crosshair finds the fuel cap")
	_check(not car.can_use(_player) and car.prompt(_player).contains("nozzle"), "without the nozzle the car says so")
	_press("interact")
	await _frames(3)
	_check(car.given == 0.0, "E does nothing without the nozzle")

	# --- take the nozzle at the pump ---------------------------------------------------
	await _aim(Vector3(0.7, 0.0, 1.25), pump.global_position + Vector3(0.0, 0.9, 0.0))
	_check(_player.target == pump, "crosshair finds the pump")
	_press("interact")
	await _frames(3)
	_check(_player.has_nozzle, "E takes the nozzle")
	_press("drop_nozzle")
	await _frames(3)
	_check(not _player.has_nozzle, "Q hangs it back")
	_press("interact")
	await _frames(3)
	_check(_player.has_nozzle, "and E takes it again")

	# --- hold E on the fuel cap until the car is full ------------------------------------
	var level_before := tank.level
	await _aim(Vector3(cap.x, 0.0, 1.0), cap)
	_press("interact")
	await _frames(3)
	_check(car.given == 1.0 and tank.level == level_before - 1.0, "one press puts 1 L in the car and takes it from the tank")
	Input.action_press("interact")
	await _until(func() -> bool: return car.state != Car.State.WAIT_FUEL, 10.0)
	Input.action_release("interact")
	await _frames(3)
	_check(car.state == Car.State.WAIT_PAY, "holding E fills the car; the driver now wants to pay")
	_check(is_equal_approx(car.given, car.wanted), "it got the %d L it wanted (%.1f)" % [car.wanted, car.given])
	_check(is_equal_approx(tank.level, level_before - car.wanted), "the tank lost the same litres (%.1f -> %.1f)" % [level_before, tank.level])
	_check(not _player.has_nozzle, "the nozzle went back to the pump when the car was full")

	# --- take the payment at the till ---------------------------------------------------------
	var money_before: float = _main.money
	var owed := car.price()
	await _aim(Vector3(6.0, 0.0, -4.9), register.global_position + Vector3(0.0, 1.2, 0.0))
	_check(_player.target == register, "crosshair finds the till")
	_check(register.can_use(_player), "the till has a driver to charge")
	_press("interact")
	await _frames(3)
	_check(is_equal_approx(_main.money, money_before + owed), "the driver pays %s (money %s -> %s)" % [Fuel.money(owed), Fuel.money(money_before), Fuel.money(_main.money)])
	_check(_main.served == 1 and car.state == Car.State.LEAVING, "served count is 1 and the car drives off")
	_check(not register.can_use(_player), "the till has nobody left to charge")
	var freed := await _until(func() -> bool: return _station.bays[0]["car"] == null, 10.0)
	_check(freed, "bay A is free again")
	var car_ref: WeakRef = weakref(car)
	var gone := await _until(func() -> bool: return car_ref.get_ref() == null, 10.0)
	_check(gone, "the car drives out of the picture and is removed")

	# --- order fuel for the tank -----------------------------------------------------------------
	level_before = tank.level
	money_before = _main.money
	var cover: Tank = tank
	await _aim(Vector3(-7.0, 0.0, -4.2), cover.global_position)
	_check(_player.target == tank, "crosshair finds the tank cover")
	_press("interact")
	await _frames(3)
	var delivery: float = Fuel.FUEL["delivery"]
	_check(is_equal_approx(tank.level, level_before + delivery), "E orders %d L (tank %.0f -> %.0f)" % [delivery, level_before, tank.level])
	_check(is_equal_approx(_main.money, money_before - delivery * float(Fuel.FUEL["cost"])), "and pays for it at cost (%s -> %s)" % [Fuel.money(money_before), Fuel.money(_main.money)])

	# --- the tank runs dry in the middle of a fill ----------------------------------------------------
	tank.take(tank.level - 5.0)   # 5 L left
	var second: Car = _main.spawn_car("police", _station.bays[1])
	await _until(func() -> bool: return second.state == Car.State.WAIT_FUEL, 20.0)
	_check(second.stop_x < 0.0 and second.dir == -1, "bay B cars drive the other way")
	await _aim(Vector3(0.7, 0.0, -1.25), pump.global_position + Vector3(0.0, 0.9, 0.0))
	_press("interact")
	await _frames(3)
	_check(_player.has_nozzle and pump._side == -1, "the nozzle on the bay B side was taken")
	var cap_b := second.to_global(Fuel.CARS["police"]["cap"])
	await _aim(Vector3(cap_b.x, 0.0, -1.0), cap_b)
	Input.action_press("interact")
	await _until(func() -> bool: return second.state != Car.State.WAIT_FUEL, 10.0)
	Input.action_release("interact")
	await _frames(3)
	_check(second.state == Car.State.WAIT_PAY and is_equal_approx(second.given, 5.0), "an empty tank ends the fill early (%.1f L given)" % second.given)
	_check(tank.level <= 0.01 and not _player.has_nozzle, "the tank is dry and the nozzle went back")
	money_before = _main.money
	await _aim(Vector3(6.0, 0.0, -4.9), register.global_position + Vector3(0.0, 1.2, 0.0))
	_press("interact")
	await _frames(3)
	_check(is_equal_approx(_main.money, money_before + 5.0 * float(Fuel.FUEL["price"])), "it still pays for the 5 L it got")
	await _until(func() -> bool: return _station.bays[1]["car"] == null, 10.0)

	# --- an empty tank sends the next car away unhappy -----------------------------------------------------
	var unlucky: Car = _main.spawn_car("fire", _station.bays[0])
	await _until(func() -> bool: return unlucky.state == Car.State.WAIT_FUEL, 20.0)
	var lost_ok := await _until(func() -> bool: return _main.lost == 1, 10.0)
	_check(lost_ok and unlucky.unhappy and unlucky.given == 0.0, "a car facing an empty tank gives up and buys nothing")

	print("SMOKE TEST: %s" % ("PASSED" if _failures == 0 else "FAILED (%d)" % _failures))
	_main.queue_free()
	await _frames(2)
	quit(1 if _failures > 0 else 0)


## Puts the player at `stand` and points the crosshair at `point`, then waits for
## the physics ray to update.
func _aim(stand: Vector3, point: Vector3) -> void:
	_player.global_position = stand
	_player.velocity = Vector3.ZERO
	await physics_frame
	_player.look_at_point(point)
	await physics_frame
	await physics_frame


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


## Waits until `condition` is true or `seconds` (game time at 60 fps) have passed.
func _until(condition: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if condition.call():
			return true
		await process_frame
	return condition.call()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok    ", message)
	else:
		print("  FAIL  ", message)
		_failures += 1
