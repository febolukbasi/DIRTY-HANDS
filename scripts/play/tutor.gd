class_name Tutor
extends RefCounted
## One line at the top of the screen, the first time a thing is possible, and gone once you've done it.
## It explains the hands, never the case. Off in Options ("Reminders").

const LONGEST: float = 13.0
const QUIET: float = 260.0

var game: Game
var now: String = ""
var t: float = 0.0
var start: Vector3 = Vector3.INF
var quiet: float = 0.0
var count: int = 0


static func text(id: String) -> String:
	var k: Callable = Controls.key
	match id:
		"walk": return "%s walk    %s look about    %s stops everything, whenever you like" % [k.call("forward"), k.call("look_left"), k.call("pause")]
		"touch": return "%s touch    The dot opens over anything you can pick up, use or talk to." % k.call("touch")
		"hold": return "Point at a detail and press %s to write it down    hold %s turn it over    %s put it back" % [k.call("jot"), k.call("turn"), k.call("cancel")]
		"said": return "%s go on    %s write down what they've just said" % [k.call("touch"), k.call("jot")]
		"book": return "%s your notebook. Tick two things that belong together." % k.call("notebook")
		"focus": return "Hold %s and look at somebody. It doesn't last, so choose where." % k.call("focus")
		"crouch": return "%s crouch. Some things are low down. Some are in other people's pockets." % k.call("crouch")
		"stuck": return "Rook's about. She might have a thought, if she's asked."
	return ""


func tick(dt: float) -> void:
	if not Settings.g("tips") or game.busy or game.builder == null:
		return
	var st: StateData = State.data
	if now != "":
		t += dt
		if _done(now, st) or (t > LONGEST and now not in ["walk", "touch"]):
			if game.hud.hint.text == text(now):
				game.hud.hint.text = ""
			st.flags["k_taught_" + now if now != "stuck" else "nudged"] = true
			now = ""
			t = -1.5
		elif game.hud.hint.text == "":
			game.hud.hint.text = text(now)
		return
	t = minf(0.0, t + dt)
	if st.notes.size() != count:
		count = st.notes.size()
		quiet = 0.0
	elif game.mode == Game.Mode.WALK:
		quiet += dt
	if t < 0.0 or game.hud.hint.text != "":
		return
	for id: String in ["walk", "touch", "hold", "said", "book", "focus", "crouch", "stuck"]:
		if not st.flags.has("k_taught_" + id) and _time_for(id, st):
			now = id
			t = 0.0
			start = game.player.global_position
			game.hud.hint.text = text(id)
			return


func _time_for(id: String, st: StateData) -> bool:
	var walk: bool = game.mode == Game.Mode.WALK
	match id:
		"walk": return walk
		"touch": return walk and game.hud.touchable
		"hold": return game.mode == Game.Mode.HOLD
		"said": return game.mode == Game.Mode.TALK and game.talk_ui.playing
		"book": return walk and st.notes.size() >= 2
		"focus": return walk and st.flags.has("k_taught_book") and _near() < 3.5
		"crouch": return walk and st.case_id != "opening" and st.notes.size() >= 1
		"stuck":
			if not walk or quiet < QUIET or st.flags.has("nudged") or int(Settings.g("difficulty")) > 1:
				return false
			var r: Person = game.builder.people.get("inez")
			return r != null and r.visible and not (game.case().get("hints", {}) as Dictionary).is_empty()
	return false


func _done(id: String, _st: StateData) -> bool:
	match id:
		"walk": return game.player.global_position.distance_to(start) > 1.2
		"touch": return game.mode in [Game.Mode.HOLD, Game.Mode.TALK]
		"hold": return game.mode != Game.Mode.HOLD
		"said": return game.mode != Game.Mode.TALK
		"book": return game.notebook.root.visible
		"focus": return game.focus_on
		"crouch": return game.player.crouch > 0.5
		"stuck": return game.talk_ui.npc == "inez"
	return true


func _near() -> float:
	var d: float = INF
	for p: Person in game.builder.people.values():
		if p.visible and not p.dead:
			d = minf(d, p.global_position.distance_to(game.player.global_position))
	return d
