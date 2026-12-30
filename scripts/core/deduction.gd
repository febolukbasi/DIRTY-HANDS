class_name Deduction
extends RefCounted
## Linking notes. The game offers every reading the chosen notes could support, true or not, in a stable shuffled
## order, and never says which one is right.


static func readings(case: Dictionary, picked: Array, st: StateData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if picked.size() < 2:
		return out
	for c: Dictionary in case.get("conclusions", []):
		if not Rules.check(c.get("when"), st):
			continue
		var hit: int = 0
		for n: String in picked:
			if c["from"].has(n):
				hit += 1
		if hit >= int(c.get("min", 2)) and hit == picked.size():
			out.append(c)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return hash(a["id"]) < hash(b["id"]))
	return out


static func accept(c: Dictionary, st: StateData) -> void:
	st.believe(c["question"], c["id"])
	Rules.apply(c.get("effects", []), st)


static func find(case: Dictionary, id: String) -> Dictionary:
	for c: Dictionary in case.get("conclusions", []):
		if c["id"] == id:
			return c
	return {}
