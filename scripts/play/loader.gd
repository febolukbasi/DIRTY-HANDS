class_name Loader
extends RefCounted
## Fetches a place's models and textures on other threads, so the picture never freezes while a scene changes.

static var _asked: Array[String] = []
static var _held: Dictionary = {}
static var _last: Array[String] = []


static func files(scene: String) -> Array[String]:
	var out: Array[String] = []
	var d: Dictionary = DB.scenes.get(scene, {})
	for p: Dictionary in d.get("props", []):
		if p.has("m"):
			_put(out, "res://assets/models/%s.glb" % p["m"])
	for p: Dictionary in d.get("people", []):
		_put(out, "res://assets/models/people/%s_%s.glb" % [p["who"], p["pose"]])
		var hat: String = (DB.people.get(p["who"], {}) as Dictionary).get("look", {}).get("hat", "")
		if hat != "":
			_put(out, "res://assets/models/%s.glb" % hat)
	return out


static func _put(out: Array[String], f: String) -> void:
	if not out.has(f) and ResourceLoader.exists(f):
		out.append(f)


## Starts fetching. Safe to call early, twice, or for a place that is never visited.
static func ask(scene: String) -> void:
	_request(files(scene))


## The surfaces are shared by every place, so they are fetched once, behind the title.
static func ask_surfaces() -> void:
	var out: Array[String] = []
	if DisplayServer.get_name() == "headless":
		return
	for k: String in Mats.table():
		if not Mats.table()[k] is Dictionary:
			continue
		var t: String = (Mats.table()[k] as Dictionary).get("tex", k)
		for kind: String in ["albedo", "normal", "rough"]:
			_put(out, "res://assets/textures/%s/%s.webp" % [t, kind])
	_request(out)


static func _request(list: Array[String]) -> void:
	for f: String in list:
		if not _held.has(f) and not _asked.has(f) and ResourceLoader.load_threaded_request(f) == OK:
			_asked.append(f)


## Collects whatever has finished. True when nothing is still on its way.
static func collect() -> bool:
	# The tests run faster than the clock on the wall, so there they simply wait.
	var now: bool = DisplayServer.get_name() == "headless"
	for f: String in _asked.duplicate():
		if now or ResourceLoader.load_threaded_get_status(f) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_held[f] = ResourceLoader.load_threaded_get(f)
			_asked.erase(f)
	return _asked.is_empty()


## Keeps this place and the one before it in memory (going back is instant), and lets older ones go.
static func settle(scene: String) -> void:
	_last.erase(scene)
	_last.append(scene)
	if _last.size() > 2:
		_last.pop_front()
	var keep: Array[String] = []
	for s: String in _last:
		keep.append_array(files(s))
	for f: String in _held.keys():
		if f.begins_with("res://assets/models/") and not keep.has(f):
			_held.erase(f)
