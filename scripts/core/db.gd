extends Node
## Autoload "DB": loads every content file under res://data once.

var cases: Dictionary = {}
var scenes: Dictionary = {}
var people: Dictionary = {}


func _ready() -> void:
	cases = _load_dir("res://data/cases")
	scenes = _load_dir("res://data/scenes")
	people = _load_dir("res://data/people")
	var talk: Dictionary = _load_dir("res://data/talk")
	for id: String in talk:
		if cases.has(id):
			cases[id]["talk"] = talk[id]


func _load_dir(path: String) -> Dictionary:
	var out: Dictionary = {}
	for file: String in DirAccess.get_files_at(path):
		if not file.ends_with(".json"):
			continue
		var json: JSON = JSON.new()
		var err: int = json.parse(FileAccess.get_file_as_string(path + "/" + file))
		if err != OK:
			push_error("%s/%s line %d: %s" % [path, file, json.get_error_line(), json.get_error_message()])
			continue
		out[file.get_basename()] = json.data
	return out


func case_data() -> Dictionary:
	return cases.get(State.data.case_id, {})


func note_text(id: String) -> String:
	if State.data.jottings.has(id):
		return State.data.jottings[id]
	var n: Variant = case_data().get("notes", {}).get(id, "")
	return n if n is String else n.get("text", id)


func person_name(id: String) -> String:
	return people.get(id, {}).get("name", id.capitalize())
