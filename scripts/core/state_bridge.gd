class_name StateBridge
extends Node
## Autoload "State": owns the live StateData plus saving and loading.

signal loaded

const SAVE_DIR: String = "user://saves"

var data: StateData = StateData.new()


func new_game() -> void:
	data = StateData.new()


func check(c: Variant) -> bool:
	return Rules.check(c, data)


func apply(e: Variant) -> void:
	Rules.apply(e, data)


func save_game(slot: String) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var tmp: String = "%s/%s.tmp" % [SAVE_DIR, slot]
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(data.to_dict(), "\t"))
	f.close()
	# Write then swap, so a crash never leaves half a save.
	return DirAccess.rename_absolute(tmp, "%s/%s.json" % [SAVE_DIR, slot]) == OK


func has_save(slot: String) -> bool:
	return FileAccess.file_exists("%s/%s.json" % [SAVE_DIR, slot])


func peek(slot: String) -> Dictionary:
	if not has_save(slot):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [SAVE_DIR, slot]))
	return d if d is Dictionary else {}


func load_game(slot: String) -> bool:
	var d: Dictionary = peek(slot)
	if d.is_empty():
		return false
	data = StateData.new()
	data.from_dict(d)
	loaded.emit()
	return true
