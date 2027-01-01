class_name PauseMenu
extends Pages
## Escape or Start, at any moment: walking, talking, picking a lock, in the middle of a cutscene. Everything underneath stops dead.
## On a page or in the notebook Escape closes it first, as it would anywhere.

var on: bool = false
var had_mouse: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
## Tests and pictures lose focus all the time.
var watch_focus: bool = DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--shots")


func _ready() -> void:
	super()
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false


func _process(dt: float) -> void:
	if Input.is_action_just_pressed("pause"):
		press()
	elif on:
		super(dt)


func press() -> void:
	if on:
		if back.is_valid():
			var b: Callable = back
			back = Callable()
			b.call()
	elif game.notebook.root.visible:
		game.notebook.close()
	elif game.pages.root.visible and game.pages.back.is_valid():
		var b: Callable = game.pages.back
		game.pages.back = Callable()
		b.call()
	elif game.mode != Game.Mode.MENU:
		stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and watch_focus and not on and game != null and game.mode != Game.Mode.MENU:
		stop()


func stop() -> void:
	on = true
	had_mouse = Input.mouse_mode
	get_tree().paused = true
	Sound.hush(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu()


func go(after: Callable = Callable()) -> void:
	on = false
	close()
	get_tree().paused = false
	Sound.hush(false)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = had_mouse
	if after.is_valid():
		after.call()


func _menu() -> void:
	_page(0.78)
	back = go
	var free: bool = game.mode == Game.Mode.WALK and not game.busy and not game.ending
	var v: VBoxContainer = _column(Vector2(150, 240), 500)
	v.add_child(Look.label("Rain check", 60, "type", Look.PAPER))
	v.add_child(Look.choice("Back", 42, go, "type", Look.PAPER))
	v.add_child(Look.choice("Options", 42, options.bind(_menu), "type", Look.PAPER))
	v.add_child(Look.choice("How this works", 42, manual.bind(_menu), "type", Look.PAPER))
	v.add_child(Look.choice("Photograph this", 42, photograph, "type", Look.PAPER))
	if free and State.replaying():
		v.add_child(Look.choice("Put this file back, unfinished", 42, go.bind(func() -> void:
			State.end_replay()
			game.resume()), "type", Look.PAPER))
	if free:
		v.add_child(Look.choice("Save", 42, func() -> void:
			if State.save_game("manual"):
				game.hud.hint.text = "Saved."
			go(), "type", Look.PAPER))
		for k: Array in [["Load your last save", _latest(["manual", "quick"])], ["Load the last automatic save", _latest(["auto"])]]:
			if k[1] != "":
				v.add_child(Look.choice(k[0], 42, func() -> void:
					if State.load_game(k[1]):
						go(game.pages.recap), "type", Look.PAPER))
		v.add_child(Look.choice("Measure this room (12 seconds)", 42, go.bind(_measure), "type", Look.PAPER))
		v.add_child(Look.choice("Leave to the title", 42, go.bind(game.pages.title), "type", Look.PAPER))
	else:
		v.add_child(Look.label("Saving and loading come back when this moment is over.", 24, "type", Color(Look.PAPER, 0.6), 1100))
	v.add_child(Look.choice("Leave the game", 42, func() -> void: get_tree().quit(), "type", Look.PAPER))
	Look.grab_first.call_deferred(v)


## What's on the screen, without the writing. Kept in user://photos.
func photograph() -> void:
	var was: Array = [root, game.hud, game.pages.root, game.talk_ui].filter(func(n: Node) -> bool: return n.visible)
	for n: Node in was:
		n.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://photos")
	var path: String = "user://photos/%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	var img: Image = get_viewport().get_texture().get_image()
	var ok: bool = img != null and img.save_png(path) == OK
	for n: Node in was:
		n.visible = true
	game.hud.hint.text = "Kept in " + ProjectSettings.globalize_path(path) if ok else "It didn't come out."
	go()


func _measure() -> void:
	game.set_mode(Game.Mode.CUT)
	var r: String = await game.perf.benchmark()
	game.set_mode(Game.Mode.WALK)
	game.hud.hint.text = r
