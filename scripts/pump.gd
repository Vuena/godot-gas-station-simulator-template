class_name Pump
extends Node3D
## The fuel pump on its island. It has a nozzle and hose on each side, so one pump
## serves two bays: bay A (+Z side) and bay B (-Z side).
## Look at it and press E to take the nozzle, press E again (or Q) to hang it back.
## While you hold the nozzle a hose runs from the pump to your hand.

const MODEL := "res://assets/station/gs_pump_modern.glb"
## Where the hoses leave the pump, and the nozzle and hose nodes inside the model, per side.
const SIDES := {
	1: {"hose": Vector3(-0.4, 1.7, 0.126), "parts": ["nozzle_F", "hose_F"]},
	-1: {"hose": Vector3(0.4, 1.7, -0.126), "parts": ["nozzle_B", "hose_B"]},
}

var _model: Node3D
const HOSE_SEGMENTS := 10

var _hose := Node3D.new()      # holds the hose pieces
var _pieces: Array[MeshInstance3D] = []
var _side := 0                 # +1 or -1 while the nozzle is out


func _ready() -> void:
	_model = (load(MODEL) as PackedScene).instantiate()
	add_child(_model)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("1b1d22")
	material.roughness = 0.6
	for i in HOSE_SEGMENTS:
		var piece := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.02
		mesh.bottom_radius = 0.02
		mesh.radial_segments = 8
		piece.mesh = mesh
		piece.material_override = material
		_hose.add_child(piece)
		_pieces.append(piece)
	_hose.visible = false
	_hose.top_level = true   # placed in world space every frame
	add_child(_hose)
	Interact.add_body(self, Vector3(1.1, 1.5, 0.8), Vector3(0.0, 0.75, 0.0))


func prompt(player: Player) -> String:
	return "Hang the nozzle back" if player.has_nozzle else "Take the nozzle"


func can_use(_player: Player) -> bool:
	return true


func use(player: Player) -> bool:
	if player.has_nozzle:
		player.return_nozzle()
		return true
	# The side you stand on decides which nozzle you take.
	_side = 1 if player.global_position.z > global_position.z else -1
	_set_parts_visible(false)
	_hose.visible = true
	player.take_nozzle(self)
	return true


## Called by the player when the nozzle goes back.
func nozzle_returned() -> void:
	_set_parts_visible(true)
	_hose.visible = false
	_side = 0


## Shows or hides the pump's own nozzle and hose on the side in use.
func _set_parts_visible(shown: bool) -> void:
	if _side == 0:
		return
	for part_name: String in SIDES[_side]["parts"]:
		var part := _model.find_child(part_name, true, false) as Node3D
		if part != null:
			part.visible = shown


func _process(_delta: float) -> void:
	if not _hose.visible:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	# A hose from the pump to the nozzle in your hand that sags in the middle.
	var from := to_global(SIDES[_side]["hose"])
	var to := player.hand.global_position + player.hand.global_basis * Vector3(0.0, -0.03, 0.2)
	var sag := minf(0.35, from.distance_to(to) * 0.12)
	var previous := from
	for i in HOSE_SEGMENTS:
		var t := float(i + 1) / HOSE_SEGMENTS
		var point := from.lerp(to, t) - Vector3(0.0, sag * 4.0 * t * (1.0 - t), 0.0)
		_place(_pieces[i], previous, point)
		previous = point


## Stretches one cylinder piece between two world points.
func _place(piece: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var along := to - from
	var length := along.length()
	if length < 0.001:
		return
	var up := along / length
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	piece.global_transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)
	(piece.mesh as CylinderMesh).height = length + 0.005
