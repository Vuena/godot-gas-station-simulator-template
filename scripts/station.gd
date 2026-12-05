class_name Station
extends Node3D
## Builds the gas station from code: sky and sun, the forecourt (asphalt tiles), the
## pump island under the canopy, the kiosk with its till, the tank cover, and some
## signs and cones. Change the constants to rearrange it.
##
## The forecourt runs along X. The pump island is at the origin with a lane on each
## side: bay A at z = +2.8 (cars drive towards +X) and bay B at z = -2.8 (towards -X).
## The kiosk is at the back (-Z), the player starts in front of its window.

const PUMP_POSITION := Vector3(0.0, 0.16, 0.0)   # the island is 16 cm high
const LANE_Z := 2.8
const REGISTER_POSITION := Vector3(6.0, 0.0, -6.55)
const TANK_POSITION := Vector3(-7.0, 0.0, -5.4)
const PLAYER_START := Vector3(5.2, 0.0, -4.7)
const BOUNDS := Rect2(-19.0, -10.5, 38.0, 19.5)  # the player cannot leave this

const ASPHALT := "res://assets/station/gs_asphalt_4x4.glb"
const CANOPY := "res://assets/station/gs_canopy_mid_6x6.glb"
const PILLAR := "res://assets/station/gs_canopy_pillar.glb"
const PYLON := "res://assets/station/gs_price_pylon.glb"
const LIGHT_POLE := "res://assets/station/gs_light_pole.glb"
const CONE := "res://assets/station/gs_cone_traffic.glb"

## One entry per bay: its name, its lane and the way its cars drive.
## `car` is the car currently in it (null = free).
var bays: Array[Dictionary] = [
	{"name": "A", "z": LANE_Z, "dir": 1, "car": null},
	{"name": "B", "z": -LANE_Z, "dir": -1, "car": null},
]
var pump: Pump
var tank: Tank
var register: Register


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_island_and_canopy()
	_build_kiosk()
	tank = Tank.new()
	tank.position = TANK_POSITION
	add_child(tank)
	register = Register.new()
	register.position = REGISTER_POSITION
	add_child(register)
	_build_signs()
	_build_bounds()


func free_bay() -> Dictionary:
	for bay in bays:
		if bay["car"] == null:
			return bay
	return {}


# --- light and sky ---------------------------------------------------------------
func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("5c93d1")
	sky_material.sky_horizon_color = Color("d4e6f4")
	sky_material.ground_horizon_color = Color("d4e6f4")
	sky_material.ground_bottom_color = Color("8a9aa8")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.9
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 1.3
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color("fff1dc")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


# --- ground ----------------------------------------------------------------------
func _build_ground() -> void:
	_plane(Vector2(120.0, 90.0), Vector3(0.0, -0.05, 0.0), _flat(Color("8fae6b"), 1.0))   # grass
	var tile_scene: PackedScene = load(ASPHALT)
	for x in range(-20, 20, 4):
		for z in range(-8, 8, 4):
			var tile: Node3D = tile_scene.instantiate()
			tile.position = Vector3(x, 0.0, z + 4.0)   # the tile's corner is at x, z - 4
			add_child(tile)
	# The lane edges: a white dashed line along each lane's outer side.
	var white := _flat(Color("e9ebe6"), 0.8)
	for lane_z in [LANE_Z + 1.9, -LANE_Z - 1.9]:
		for i in 18:
			_box(Vector3(1.4, 0.012, 0.12), Vector3(-17.0 + i * 2.0, 0.025, lane_z), white)
	_static_box(Vector3(80.0, 1.0, 40.0), Vector3(0.0, -0.5, 0.0))
	# Pavement in front of the kiosk and the tank cover.
	_box(Vector3(30.0, 0.05, 4.2), Vector3(0.0, 0.025, -8.9), _flat(Color("b9b5ac"), 0.9))


func _build_island_and_canopy() -> void:
	# The island: a low concrete block with yellow edge stripes.
	var concrete := _flat(Color("c7c5be"), 0.9)
	_box(Vector3(3.6, 0.16, 1.3), Vector3(0.0, 0.08, 0.0), concrete)
	var yellow := _flat(Color("f2b705"), 0.7)
	_box(Vector3(3.62, 0.165, 0.08), Vector3(0.0, 0.08, 0.61), yellow)
	_box(Vector3(3.62, 0.165, 0.08), Vector3(0.0, 0.08, -0.61), yellow)
	_static_box(Vector3(3.6, 0.16, 1.3), Vector3(0.0, 0.08, 0.0))
	pump = Pump.new()
	pump.position = PUMP_POSITION
	add_child(pump)
	_static_box(Vector3(1.0, 2.3, 0.68), PUMP_POSITION + Vector3(0.0, 1.15, 0.0))
	# Canopy: two 6 x 6 m pieces side by side over both lanes, four pillars.
	var canopy_scene: PackedScene = load(CANOPY)
	for x in [-6.0, 0.0]:
		var piece: Node3D = canopy_scene.instantiate()
		piece.position = Vector3(x, 4.2, 3.0)    # the piece's corner is at x, z - 6
		add_child(piece)
	var pillar_scene: PackedScene = load(PILLAR)
	for x in [-5.5, 5.5]:
		for z in [-1.3, 1.3]:
			var pillar: Node3D = pillar_scene.instantiate()
			pillar.position = Vector3(x, 0.0, z)
			add_child(pillar)
			_static_box(Vector3(0.5, 4.8, 0.5), Vector3(x, 2.4, z))
	# Lights under the canopy.
	for x in [-3.0, 3.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 3.8, 0.0)
		lamp.omni_range = 8.0
		lamp.light_energy = 0.6
		lamp.light_color = Color("fff3dd")
		add_child(lamp)


## The kiosk building behind the forecourt: four walls, a service window with the
## counter in front of it, a flat roof and a sign.
func _build_kiosk() -> void:
	var wall := _flat(Color("e8e6df"), 0.85)
	var band := _flat(Color("d6382e"), 0.6)
	var dark := _flat(Color("2c3340"), 0.4)
	var cx := 6.0
	var z_front := -7.0
	var z_back := -11.0
	var width := 9.0
	var height := 3.3
	# Front wall: a low part, a window gap (y 1.0 to 2.3, x 3.9 to 8.1) and a high part.
	_wall(Vector3(width, 1.0, 0.25), Vector3(cx, 0.5, z_front), wall)
	_wall(Vector3(width, height - 2.3, 0.25), Vector3(cx, (height + 2.3) * 0.5, z_front), wall)
	_wall(Vector3(0.9, 1.3, 0.25), Vector3(cx - 3.45 - 0.05, 1.65, z_front), wall)
	_wall(Vector3(0.9, 1.3, 0.25), Vector3(cx + 3.45 + 0.05, 1.65, z_front), wall)
	_box(Vector3(width + 0.1, 0.35, 0.3), Vector3(cx, height - 0.17, z_front + 0.03), band)   # red band
	_wall(Vector3(width, height, 0.25), Vector3(cx, height * 0.5, z_back), wall)
	_wall(Vector3(0.25, height, z_front - z_back), Vector3(cx - width * 0.5, height * 0.5, (z_front + z_back) * 0.5), wall)
	_wall(Vector3(0.25, height, z_front - z_back), Vector3(cx + width * 0.5, height * 0.5, (z_front + z_back) * 0.5), wall)
	_box(Vector3(width + 0.5, 0.2, z_front - z_back + 0.5), Vector3(cx, height + 0.1, (z_front + z_back) * 0.5), dark)
	# The dark inside seen through the window, and a door on the right.
	_box(Vector3(4.0, 1.3, 0.05), Vector3(cx, 1.65, z_front - 0.6), dark)
	_box(Vector3(1.1, 2.1, 0.06), Vector3(cx + 3.0, 1.05, z_front + 0.13), dark)
	var sign := Label3D.new()
	sign.text = "GAS  24h"
	sign.font = Hud.FONT
	sign.font_size = 120
	sign.pixel_size = 0.0045
	sign.outline_size = 18
	sign.outline_modulate = Color("5a1410")
	sign.modulate = Color("fff3d6")
	sign.position = Vector3(cx, height - 0.16, z_front + 0.2)
	add_child(sign)


func _build_signs() -> void:
	var pylon: Node3D = (load(PYLON) as PackedScene).instantiate()
	pylon.position = Vector3(-11.0, 0.0, -7.2)
	add_child(pylon)
	_static_box(Vector3(1.6, 6.0, 0.5), Vector3(-11.0, 3.0, -7.2))
	var pole: Node3D = (load(LIGHT_POLE) as PackedScene).instantiate()
	pole.position = Vector3(13.5, 0.0, -4.5)
	pole.rotation.y = PI
	add_child(pole)
	_static_box(Vector3(0.4, 7.0, 0.4), Vector3(13.5, 3.5, -4.5))
	# Cones at both ends of the island and by the tank cover.
	var cone_scene: PackedScene = load(CONE)
	for p in [Vector3(-2.2, 0.0, 0.0), Vector3(2.2, 0.0, 0.0), Vector3(-8.4, 0.0, -6.4), Vector3(-5.6, 0.0, -6.4)]:
		var cone: Node3D = cone_scene.instantiate()
		cone.position = p
		add_child(cone)


## Invisible walls so the player cannot wander off the forecourt.
func _build_bounds() -> void:
	var left := BOUNDS.position.x
	var right := BOUNDS.end.x
	var top := BOUNDS.position.y
	var bottom := BOUNDS.end.y
	_static_box(Vector3(0.5, 6.0, BOUNDS.size.y), Vector3(left, 3.0, (top + bottom) * 0.5))
	_static_box(Vector3(0.5, 6.0, BOUNDS.size.y), Vector3(right, 3.0, (top + bottom) * 0.5))
	_static_box(Vector3(BOUNDS.size.x, 6.0, 0.5), Vector3((left + right) * 0.5, 3.0, top))
	_static_box(Vector3(BOUNDS.size.x, 6.0, 0.5), Vector3((left + right) * 0.5, 3.0, bottom))


# --- small builders -------------------------------------------------------------------
func _flat(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


## A visible box (no collision).
func _box(size: Vector3, position: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	add_child(mesh_instance)


## A visible box with collision.
func _wall(size: Vector3, position: Vector3, material: Material) -> void:
	_box(size, position, material)
	_static_box(size, position)


func _plane(size: Vector2, position: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	add_child(mesh_instance)


func _static_box(size: Vector3, position: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = position
	body.add_child(shape)
	add_child(body)
