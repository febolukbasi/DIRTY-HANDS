class_name Controls
extends RefCounted
## Keyboard, mouse and pad bindings. One table, used for the input map and the on-screen help.

const MAP: Array = [
	["forward", "Walk", [KEY_W, KEY_UP], [], [JOY_AXIS_LEFT_Y, -1.0]], ["back", "", [KEY_S, KEY_DOWN], [], [JOY_AXIS_LEFT_Y, 1.0]],
	["left", "", [KEY_A, KEY_LEFT], [], [JOY_AXIS_LEFT_X, -1.0]], ["right", "", [KEY_D, KEY_RIGHT], [], [JOY_AXIS_LEFT_X, 1.0]],
	["look_up", "", [], [], [JOY_AXIS_RIGHT_Y, -1.0]], ["look_down", "", [], [], [JOY_AXIS_RIGHT_Y, 1.0]],
	["look_left", "", [], [], [JOY_AXIS_RIGHT_X, -1.0]], ["look_right", "", [], [], [JOY_AXIS_RIGHT_X, 1.0]],
	["touch", "Pick up, use, talk", [KEY_E], [JOY_BUTTON_A], []], ["jot", "Write it down", [KEY_Q], [JOY_BUTTON_X], []],
	["focus", "Focus (hold)", [KEY_SHIFT], [], [JOY_AXIS_TRIGGER_LEFT, 1.0]], ["notebook", "Notebook", [KEY_TAB, KEY_N], [JOY_BUTTON_Y], []],
	["crouch", "Crouch", [KEY_CTRL, KEY_C], [JOY_BUTTON_B], []], ["turn", "Turn it over (hold)", [KEY_SPACE], [], [JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	["cancel", "Step back", [KEY_X, KEY_BACKSPACE], [], []], ["pause", "", [KEY_ESCAPE], [JOY_BUTTON_START], []], ["quicksave", "Quick save", [KEY_F5], [], []], ["quickload", "Quick load", [KEY_F9], [], []]]


static func install() -> void:
	for a: Array in MAP:
		if InputMap.has_action(a[0]):
			continue
		InputMap.add_action(a[0], 0.25)
		for k: int in a[2]:
			var e: InputEventKey = InputEventKey.new()
			e.physical_keycode = k as Key
			InputMap.action_add_event(a[0], e)
		for b: int in a[3]:
			var j: InputEventJoypadButton = InputEventJoypadButton.new()
			j.button_index = b as JoyButton
			InputMap.action_add_event(a[0], j)
		if not a[4].is_empty():
			var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
			m.axis = a[4][0] as JoyAxis
			m.axis_value = a[4][1]
			InputMap.action_add_event(a[0], m)
	var r: InputEventMouseButton = InputEventMouseButton.new()
	r.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("focus", r)
	var l: InputEventMouseButton = InputEventMouseButton.new()
	l.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("touch", l)
	# Menus: let the pad's B button step back as well.
	var b2: InputEventJoypadButton = InputEventJoypadButton.new()
	b2.button_index = JOY_BUTTON_B
	InputMap.action_add_event("cancel", b2)
	# E chooses on paper as well as in the room.
	var ek: InputEventKey = InputEventKey.new()
	ek.physical_keycode = KEY_E
	InputMap.action_add_event("ui_accept", ek)


static func help() -> String:
	return "[E / click] touch    [Q] write it down    [Shift / right mouse] focus    [Tab] notebook    [Ctrl] crouch    [X] step back    [Esc] pause, any time"
