class_name Tank
extends Node3D
## The underground fuel tank. Every litre you pump into a car leaves it. Its fill
## cover is in the forecourt floor: press E (hold to keep going) to have the tanker
## bring fuel, which you pay for at the cost price in the Fuel table.
## An empty tank sends cars away unhappy.

signal level_changed

const COVER := "res://assets/station/gs_tank_fill_cover.glb"

var capacity := float(Fuel.FUEL["tank_capacity"])
var level := float(Fuel.FUEL["tank_start"])
## Set by main.gd; it owns the money.
var main: Node


func _ready() -> void:
	add_child((load(COVER) as PackedScene).instantiate())
	# A yellow ring and a sign so the cover is easy to find.
	var ring := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0, 0.012, 1.0)
	ring.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("f2b705")
	material.roughness = 0.8
	ring.material_override = material
	ring.position = Vector3(0.0, 0.004, 0.0)
	add_child(ring)
	var label := Label3D.new()
	label.text = "FUEL TANK"
	label.font = Hud.FONT
	label.font_size = 80
	label.pixel_size = 0.004
	label.outline_size = 16
	label.outline_modulate = Color("1d2230")
	label.modulate = Color("ffd166")
	label.rotation_degrees.x = -90.0     # lies flat on the ground, readable from the south
	label.position = Vector3(0.0, 0.03, 0.9)
	add_child(label)
	Interact.add_body(self, Vector3(1.0, 0.5, 1.0), Vector3(0.0, 0.25, 0.0))


func take(litres: float) -> void:
	level = maxf(level - litres, 0.0)
	level_changed.emit()


func add(litres: float) -> void:
	level = minf(level + litres, capacity)
	level_changed.emit()


func prompt(_player: Player) -> String:
	var chunk: float = Fuel.FUEL["delivery"]
	if level + 0.5 >= capacity:
		return "The tank is full"
	return "Order %d L of fuel for %s   (tank %d / %d L)" % [
			chunk, Fuel.money(chunk * float(Fuel.FUEL["cost"])), roundi(level), roundi(capacity)]


func can_use(_player: Player) -> bool:
	return level + 0.5 < capacity and main != null and main.money >= _cost()


func use(_player: Player) -> bool:
	if not can_use(_player):
		return false
	var litres := minf(float(Fuel.FUEL["delivery"]), capacity - level)
	main.spend(litres * float(Fuel.FUEL["cost"]))
	add(litres)
	return true


func repeat_seconds() -> float:
	return 0.25


func _cost() -> float:
	return minf(float(Fuel.FUEL["delivery"]), capacity - level) * float(Fuel.FUEL["cost"])
