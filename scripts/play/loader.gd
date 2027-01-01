class_name Loader
extends RefCounted
## Fetches a place's models and textures a few at a time behind the black, so sound and the pause key keep working.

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
		if p.get("maybe", false) and not State.check(p.get("when")):
			continue
		_put(out, "res://assets/models/people/%s_%s.glb" % [p["who"], p["pose"]])
		var hat: String = (DB.people.get(p["who"], {}) as Dictionary).get("look", {}).get("hat", "")
		if hat != "":
			_put(out, "res://assets/models/%s.glb" % hat)
	for f: String in Dressing.files(scene):
		_put(out, f)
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
		if not _held.has(f) and not _asked.has(f):
			_asked.append(f)


## Fetches for about `ms`, then hands the frame back. True when nothing is left to fetch.
## Deliberately on the main thread: the engine's threaded loading can lock up for good while a picture is being drawn.
static func collect(ms: int = 25) -> bool:
	var until: int = Time.get_ticks_msec() + ms
	while not _asked.is_empty() and Time.get_ticks_msec() < until:
		var f: String = _asked.pop_front()
		_held[f] = load(f)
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
