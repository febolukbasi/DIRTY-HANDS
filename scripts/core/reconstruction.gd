class_name Reconstruction
extends RefCounted
## Checks a staged theory. Never says "wrong": it returns the things that physically refuse to fit.


static func misfits(recon: Dictionary, theory: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in recon["misfits"]:
		var hit: bool = true
		for slot: String in m["when"]:
			var want: Variant = m["when"][slot]
			var got: String = theory.get(slot, "")
			if want is Array:
				hit = hit and (want as Array).has(got)
			else:
				hit = hit and got == want
		if hit:
			out.append(m)
	return out


static func complete(recon: Dictionary, theory: Dictionary) -> bool:
	for s: Dictionary in recon["slots"]:
		if not theory.has(s["id"]):
			return false
	return true
