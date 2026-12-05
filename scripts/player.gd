class_name Player
extends CharacterBody3D
## First-person attendant.
##   WASD move, Shift run, mouse look (click the game to capture the mouse, Esc
##   frees it), E or left click uses what is under the crosshair; hold it on a car
##   to keep filling. Q puts the nozzle back on the pump from anywhere.
## The crosshair ray only hits the Interact layer; see interact.gd.

signal nozzle_changed
signal target_changed

const NOZZLE := "res://assets/station/gs_nozzle.glb"

@export var walk_speed := 3.2
@export var run_speed := 5.2
@export var mouse_sensitivity := 0.0025
@export var reach := 2.6

var has_nozzle := false
var nozzle_pump: Node3D       # the pump the nozzle came from (its hose follows your hand)
var last_car: Node3D          # the car you filled last (for the fuel gauge)
var target: Node3D            # what the crosshair is on (or null)

## Scripted control, used by the autopilot that records the README GIF.
var ai_active := false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var hand: Node3D = $Head/Camera3D/Hand

var _repeat_time := 0.0
var _ignore_click := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _unhandled_input(event: InputEvent) -> void:
	if ai_active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_ignore_click = true  # this click only grabs the mouse
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * mouse_sensitivity)
	elif event.is_action_pressed("interact"):
		if not _ignore_click:
			use_target()
			_repeat_time = 0.35  # a short pause before holding starts repeating
	elif event.is_action_released("interact"):
		_ignore_click = false
	elif event.is_action_pressed("drop_nozzle"):
		return_nozzle()


func _physics_process(delta: float) -> void:
	if not ai_active:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var direction := global_basis * Vector3(input.x, 0.0, input.y)
		var speed := run_speed if Input.is_action_pressed("run") else walk_speed
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()
	_update_target()

	# Holding the use button keeps repeating on things that ask for it (a car being
	# filled, the tank cover): they have a repeat_seconds() method.
	if not ai_active and target != null and target.has_method("repeat_seconds") \
			and Input.is_action_pressed("interact") and not _ignore_click:
		_repeat_time -= delta
		if _repeat_time <= 0.0:
			_repeat_time = target.repeat_seconds()
			use_target()


## Turns the body (yaw) and the head (pitch). `amount` is in radians.
func look(amount: Vector2) -> void:
	rotate_y(-amount.x)
	head.rotation.x = clampf(head.rotation.x - amount.y, deg_to_rad(-80.0), deg_to_rad(80.0))


## Points the view at a world position (used by tests and the autopilot).
func look_at_point(point: Vector3) -> void:
	var flat := point - global_position
	flat.y = 0.0
	if flat.length() > 0.01:
		rotation.y = atan2(-flat.x, -flat.z)
	var from := camera.global_position
	var horizontal := Vector2(point.x - from.x, point.z - from.z).length()
	head.rotation.x = atan2(point.y - from.y, horizontal)


## Uses whatever is under the crosshair. Returns true if something happened.
func use_target() -> bool:
	if target == null or not target.can_use(self):
		return false
	return target.use(self)


## Puts the nozzle in your hand (the pump calls this).
func take_nozzle(pump: Node3D) -> void:
	has_nozzle = true
	nozzle_pump = pump
	for child in hand.get_children():
		child.queue_free()
	var nozzle: Node3D = (load(NOZZLE) as PackedScene).instantiate()
	nozzle.scale = Vector3.ONE * 1.2
	nozzle.rotation.y = PI * 1.5   # the model's spout points to +Z; turn it to point ahead
	hand.add_child(nozzle)
	nozzle_changed.emit()


## Hangs the nozzle back on its pump.
func return_nozzle() -> void:
	if not has_nozzle:
		return
	has_nozzle = false
	for child in hand.get_children():
		child.queue_free()
	if nozzle_pump != null and nozzle_pump.has_method("nozzle_returned"):
		nozzle_pump.nozzle_returned()
	nozzle_pump = null
	nozzle_changed.emit()


func _update_target() -> void:
	var from := camera.global_position
	var to := from - camera.global_basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to, Interact.LAYER_INTERACT)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var new_target := Interact.target_of(hit.get("collider"))
	if new_target != target:
		target = new_target
		target_changed.emit()
