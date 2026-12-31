extends Node
## Every place gets its small things, and none of them stands in front of, or on, anything real.


func _ready() -> void:
	var bad: int = 0
	State.new_game()
	for id: String in DB.scenes:
		State.data.begin_case("opening", DB.cases["opening"])
		var b: Builder = Builder.new()
		var d: Dictionary = DB.scenes[id]
		var w: Node3D = b.build(d, State.data)
		var t: int = Time.get_ticks_usec()
		b.dress(d, id)
		var ms: float = (Time.get_ticks_usec() - t) / 1000.0
		var dr: Dressing = b.dressing
		var hits: int = 0
		for c: Node in w.get_children():
			if not c is Prop or (c as Prop).data.get("m", "") in Dressing.FLAT or not (c as Prop).data.has("x"):
				continue
			var box: AABB = Dressing._bounds(c as Node3D)
			for m: AABB in dr.mine:
				if m.intersects(box):
					hits += 1
					print("  over %s: %s" % [(c as Prop).data["m"], m])
		var ln: String = "%-18s %3d things  %5.0f ms" % [id, dr.placed, ms]
		if hits > 0 or dr.placed < 8 and Dressing.table()["scenes"].get(id, "") not in ["none", "shell", ""]:
			ln += "  FAIL"
			bad += 1
		print(ln)
		w.free()
	print("DRESSING ", "PASSED" if bad == 0 else "FAILED (%d)" % bad)
	get_tree().quit(1 if bad > 0 else 0)
