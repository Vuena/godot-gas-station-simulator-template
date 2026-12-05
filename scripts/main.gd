extends Node3D
## Wires the template together: money, cars arriving, and the HUD.
##
## Scene tree (scenes/main.tscn):
##   Main  (this script)
##   |- Station   builds the forecourt, pump, kiosk, tank, till   (station.gd)
##   |- Cars      customers' cars are spawned in here              (car.gd)
##   |- Player    first-person attendant                           (player.gd)
##   `- HUD       money, tank, fuel gauge, prompts, messages        (hud.gd)
##
## The loop: a car pulls up -> take the nozzle at the pump -> hold E on the car's
## fuel cap until it is full -> take the payment at the till -> order fuel for the
## underground tank when it runs low -> repeat.

## Seconds between cars (random in this range).
const ARRIVAL_SECONDS := Vector2(8.0, 14.0)

var money := 60.0
var served := 0
var lost := 0
var spawning := true

@onready var station: Station = $Station
@onready var cars: Node3D = $Cars
@onready var player: Player = $Player
@onready var hud: Hud = $HUD

var _next_car := 2.5


func _ready() -> void:
	InputSetup.register()
	player.add_to_group("player")
	player.global_position = Station.PLAYER_START
	player.rotation.y = PI    # look south, along the forecourt towards the pump
	station.tank.main = self
	station.register.main = self
	station.register.paid.connect(_on_paid)
	hud.setup(self)

	# `--autopilot` (used by tools/record.sh) drives the demo by script. See autopilot.gd.
	if "--autopilot" in OS.get_cmdline_user_args():
		spawning = false
		var autopilot := Autopilot.new()
		autopilot.main = self
		add_child(autopilot)


func _process(delta: float) -> void:
	if not spawning:
		return
	_next_car -= delta
	if _next_car <= 0.0:
		_next_car = randf_range(ARRIVAL_SECONDS.x, ARRIVAL_SECONDS.y)
		spawn_car()


## Sends a car into a free bay. Returns null when both bays are taken.
func spawn_car(car_id := "", bay := {}) -> Car:
	if bay.is_empty():
		bay = station.free_bay()
	if bay.is_empty():
		return null
	var car := Car.new()
	car.id = car_id if car_id != "" else Fuel.car_ids().pick_random()
	car.dir = bay["dir"]
	car.bay_name = bay["name"]
	car.tank = station.tank
	# Park with the fuel cap beside the pump: the cap is `cap.z` metres behind the car's middle.
	var cap_z: float = Fuel.CARS[car.id]["cap"].z
	car.stop_x = station.pump.position.x - cap_z * car.dir
	car.position = Vector3(-car.dir * 19.0, 0.0, bay["z"])
	bay["car"] = car
	car.cleared.connect(func() -> void: bay["car"] = null)
	car.gave_up.connect(_on_gave_up)
	car.changed.connect(hud.refresh)
	cars.add_child(car)
	return car


## The litres you sold are paid by the till; ordering fuel for the tank costs money.
func spend(amount: float) -> void:
	money -= amount
	hud.refresh()


func _on_paid(amount: float) -> void:
	money += amount
	served += 1
	hud.toast("+%s  thank you!" % Fuel.money(amount), Hud.MONEY)
	hud.refresh()


func _on_gave_up() -> void:
	lost += 1
	hud.toast("A driver left unhappy", Hud.WARN)
	hud.refresh()
