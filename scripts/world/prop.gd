class_name Prop
extends Node3D
## Anything placed in a scene. If it has an "x" block it can be handled.

var data: Dictionary = {}
var info: Dictionary = {}
var home: Transform3D
var model: Node3D
var size: Vector3 = Vector3.ONE


func setup(d: Dictionary) -> void:
	data = d
	info = d.get("x", {})
	name = d.get("id", d["m"]) if d.get("id", "") != "" else d["m"]


func id() -> String:
	return data.get("id", "")


func usable() -> bool:
	return not info.is_empty() and visible


func part(n: String) -> Node3D:
	return model.find_child(n, true, false) as Node3D if model != null else null


func refresh(st: StateData) -> void:
	var show_it: bool = Rules.check(data.get("when"), st)
	if data.has("hide_when"):
		show_it = show_it and not Rules.check(data["hide_when"], st)
	visible = show_it
	for b: Node in find_children("*", "CollisionShape3D", true, false):
		(b as CollisionShape3D).disabled = not show_it
	if data.has("ajar_when"):
		_ajar(Rules.check(data["ajar_when"], st))
	if info.has("parts"):
		Dismantle.refresh(self, st)


var ajar: bool = false


## Swings a door back on its hinge, and lets people through.
func _ajar(open: bool) -> void:
	for s: Node in get_node("Walk").get_children():
		(s as CollisionShape3D).disabled = open or not visible
	if open == ajar:
		return
	ajar = open
	var hinge: Vector3 = Vector3(-size.x * 0.5, 0, 0)
	create_tween().tween_method(func(a: float) -> void:
		transform = home * Transform3D(Basis.IDENTITY, hinge) * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -hinge),
		0.0 if open else -1.75, -1.75 if open else 0.0, 0.7)


## Details near a point given in this prop's own space.
func detail_at(local: Vector3, st: StateData) -> Dictionary:
	var best: Dictionary = {}
	var bd: float = INF
	for d: Dictionary in info.get("details", []):
		if not Rules.check(d.get("when"), st):
			continue
		var at: Vector3 = Vector3(d["at"][0], d["at"][1], d["at"][2])
		var dist: float = local.distance_to(at) / float(d["r"])
		if dist <= 1.0 and dist < bd:
			bd = dist
			best = d
	return best
