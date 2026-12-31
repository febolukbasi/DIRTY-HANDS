extends Node
## How long the game's own scripts and physics take per frame in each place, in milliseconds. Runs --headless.
## godot --headless --path . res://tests/cpu.tscn -- --shots part=0 of=4


func _ready() -> void:
	var a: Dictionary = {"part": "0", "of": "1"}
	for s: String in OS.get_cmdline_user_args():
		var p: PackedStringArray = s.split("=")
		a[p[0]] = p[1] if p.size() > 1 else ""
	var g: Game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	add_child(g)
	State.new_game()
	State.data.begin_case("home", DB.cases["home"])
	g._connect()
	g.pages.close()
	var names: Array = DB.scenes.keys()
	names.sort()
	for i: int in names.size():
		if i % int(a["of"]) != int(a["part"]):
			continue
		g.enter(names[i])
		var wait: int = Time.get_ticks_msec()
		while (g.busy or g.mode != Game.Mode.WALK) and Time.get_ticks_msec() - wait < 6000:
			await get_tree().process_frame
		for f: int in 20:
			await get_tree().process_frame
		var t: Array[float] = []
		var last: int = Time.get_ticks_usec()
		for f: int in 90:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			t.append((now - last) / 1000.0)
			last = now
		t.sort()
		print("CPU %-18s %5.2f ms  slow frames %5.2f  nodes %5d  people %d" % [names[i], t[45], t[85], int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), g.builder.people.size()])
	get_tree().quit()
