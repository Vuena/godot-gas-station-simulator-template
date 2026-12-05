class_name Car
extends Node3D
## One customer's car. It drives into its bay, stops with the fuel cap beside the
## pump and waits. The state machine:
##   DRIVING_IN  rolls to the stop point
##   WAIT_FUEL   waits for you to fill it (patience runs out -> leaves unhappy)
##   WAIT_PAY    full: the driver waits for you to take the payment at the till
##   LEAVING     drives off; once it is clear of the bay the bay is free again
## The crosshair box sits on the fuel cap. With the nozzle in your hand, hold E on
## it: 10 litres a second come out of the underground tank.

signal changed                  # state or litres changed (the HUD listens)
signal cleared                  # the car is clear of its bay
signal gave_up                  # it left unhappy

enum State { DRIVING_IN, WAIT_FUEL, WAIT_PAY, LEAVING }

const FILL_STEP := 1.0          # litres per use() call
const FILL_REPEAT := 0.1        # seconds between calls while E is held: 10 L/s
const FUEL_PATIENCE := 70.0     # seconds the driver waits for fuel
const PAY_PATIENCE := 45.0      # seconds the driver waits for you at the till
const EMPTY_TANK_GRACE := 4.0   # an empty tank sends the driver away after this
const MAX_SPEED := 7.0

var id := "muscle"
var dir := 1                    # +1 drives towards +X, -1 towards -X
var bay_name := "A"
var stop_x := 0.0
var tank: Tank
var state := State.DRIVING_IN
var wanted := 20.0              # litres the driver wants
var given := 0.0
var unhappy := false

var _speed := 0.0
var _patience := 0.0
var _grace := EMPTY_TANK_GRACE
var _cleared_sent := false
var _body: StaticBody3D
var _label: Label3D


func _ready() -> void:
	var data: Dictionary = Fuel.CARS[id]
	rotation.y = PI * 0.5 * dir     # the model's nose is +Z; turn it to drive along X
	add_child(Fuel.instance_car(id))
	# The fuel cap: a small dark disc on the pump side, plus the crosshair box.
	var cap: Vector3 = data["cap"]
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.1
	mesh.bottom_radius = 0.1
	mesh.height = 0.04
	disc.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("23262c")
	material.roughness = 0.4
	material.metallic = 0.5
	disc.material_override = material
	disc.rotation_degrees.z = 90.0
	disc.position = cap - Vector3(0.01, 0.0, 0.0)   # sunk a little into the body
	add_child(disc)
	Interact.add_body(self, Vector3(0.9, 0.7, 1.1), cap)
	# Solid only while parked, so the player cannot walk through it but a driving
	# car never shoves anyone.
	var size: Vector3 = data["size"]
	_body = StaticBody3D.new()
	_body.collision_layer = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.0, size.y * 0.5, 0.0)
	_body.add_child(shape)
	add_child(_body)
	# A floating sign: litres while filling, the price once it is full.
	_label = Label3D.new()
	_label.font = Hud.FONT
	_label.font_size = 96
	_label.pixel_size = 0.0026
	_label.outline_size = 22
	_label.outline_modulate = Color("1d2230")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position = Vector3(0.0, size.y + 0.6, 0.0)
	_label.visible = false
	add_child(_label)
	wanted = snappedf(randf_range(data["litres"].x, data["litres"].y), 1.0)


func _process(delta: float) -> void:
	match state:
		State.DRIVING_IN:
			var remaining := (stop_x - position.x) * dir
			if remaining <= 0.02:
				position.x = stop_x
				_arrive()
			else:
				_speed = clampf(remaining * 1.3, 0.9, MAX_SPEED)
				position.x += dir * minf(_speed * delta, remaining)
		State.WAIT_FUEL:
			_patience -= delta
			if tank.level <= 0.01 and given <= 0.01:
				_grace -= delta
				if _grace <= 0.0:
					_leave(true)
			if _patience <= 0.0:
				_leave(true)
		State.WAIT_PAY:
			_patience -= delta
			if _patience <= 0.0:
				_leave(true)
		State.LEAVING:
			_speed = minf(_speed + 4.0 * delta, MAX_SPEED + 1.0)
			position.x += dir * _speed * delta
			if not _cleared_sent and absf(position.x - stop_x) > 6.0:
				_cleared_sent = true
				cleared.emit()
			if absf(position.x) > 21.0:
				queue_free()


# --- the use contract (see interact.gd) ---------------------------------------------
func prompt(player: Player) -> String:
	match state:
		State.WAIT_FUEL:
			if not player.has_nozzle:
				return "Take the nozzle at the pump first"
			if tank.level <= 0.01:
				return "The tank is empty! Order fuel"
			return "Hold to fill   %d / %d L" % [roundi(given), roundi(wanted)]
		State.WAIT_PAY:
			return "Fuelled: take the payment at the till"
	return ""


func can_use(player: Player) -> bool:
	return state == State.WAIT_FUEL and player.has_nozzle and tank.level > 0.01


func use(player: Player) -> bool:
	var litres := minf(FILL_STEP, minf(wanted - given, tank.level))
	if litres <= 0.0:
		return false
	tank.take(litres)
	given += litres
	player.last_car = self
	if given >= wanted - 0.001 or tank.level <= 0.01:
		_finish(player)
	_update_label()
	changed.emit()
	return true


func repeat_seconds() -> float:
	return FILL_REPEAT


# --- state changes ---------------------------------------------------------------------
## What the driver owes for the litres in the car.
func price() -> float:
	return given * float(Fuel.FUEL["price"])


## Called by the register: the driver pays and drives off. Returns the amount.
func collect() -> float:
	var amount := price()
	_leave(false)
	return amount


func _arrive() -> void:
	state = State.WAIT_FUEL
	_patience = FUEL_PATIENCE
	_body.collision_layer = Interact.LAYER_WORLD
	_update_label()
	changed.emit()


func _finish(player: Player) -> void:
	state = State.WAIT_PAY
	_patience = PAY_PATIENCE
	player.return_nozzle()
	_update_label()


func _leave(angry: bool) -> void:
	unhappy = angry
	state = State.LEAVING
	_speed = 0.0
	_body.collision_layer = 0
	_label.visible = false
	if angry:
		gave_up.emit()
	changed.emit()


func _update_label() -> void:
	_label.visible = state == State.WAIT_FUEL or state == State.WAIT_PAY
	if state == State.WAIT_PAY:
		_label.text = "PAY  %s" % Fuel.money(price())
		_label.modulate = Color("7be0a5")
	else:
		_label.text = "%d / %d L" % [roundi(given), roundi(wanted)]
		_label.modulate = Color("ffd166")
