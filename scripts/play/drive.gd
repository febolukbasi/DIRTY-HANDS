class_name Drive
extends Node3D
## Behind the wheel. A heavy old car on wet stone: slow to go, slow to stop, and it stops dead against a wall.

const TOP: float = 11.0
const HALF: Vector3 = Vector3(0.78, 0.5, 1.95)

var game: Game
var car: Prop
var speed: float = 0.0
var wheel: float = 0.0
var look: Vector2 = Vector2.ZERO
var was_layer: int = 4
var lights: Array[SpotLight3D] = []
var bumped: float = 0.0
var column: Node3D
var rim: Node3D
var ready_to_leave: bool = false
## Set when this is the drive to a case: Rook is in the other seat and has views on when to stop.
var road: Road


func start(g: Game, p: Prop) -> void:
	game = g
	car = p
	g.set_mode(Game.Mode.DRIVE)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if DisplayServer.get_name() != "headless" else Input.mouse_mode
	was_layer = g.player.collision_layer
	g.player.collision_layer = 0
	g.player.set_physics_process(false)
	g.player.dof(0.0)
	Sound.play("car_door", -6.0)
	for x: float in [-0.5, 0.5]:
		var l: SpotLight3D = SpotLight3D.new()
		l.light_color = Color("#ffe2b0")
		l.light_energy = 14.0
		l.spot_range = 24.0
		l.spot_angle = 30.0
		l.shadow_enabled = x > 0.0
		l.position = Vector3(x, 0.75, 2.0)
		l.rotation = Vector3(0.06, PI, 0)
		car.add_child(l)
		lights.append(l)
	_glass(false)
	_wheel()
	g.hud.hint.text = "[W / S] go, stop, reverse    [A / D] steer    [E] %s" % ("get out" if road == null else "let Rook drive")


## Something to hold.
func _wheel() -> void:
	column = Node3D.new()
	column.transform = Transform3D(Basis.looking_at(Vector3(0, -0.42, 1)), Vector3(-0.36, 1.0, 0.08))
	car.add_child(column)
	rim = Node3D.new()
	column.add_child(rim)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.172
	tm.outer_radius = 0.198
	tm.rings = 40
	tm.ring_segments = 10
	ring.mesh = tm
	ring.rotation.x = PI / 2
	ring.material_override = Mats.surface("bakelite")
	rim.add_child(ring)
	for i: int in 3:
		var sp: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.018, 0.17, 0.008)
		sp.mesh = bm
		sp.material_override = Mats.surface("steel")
		var b: Basis = Basis(Vector3.BACK, TAU / 3 * i)
		sp.transform = Transform3D(b, b * Vector3(0, 0.09, 0))
		rim.add_child(sp)
	var hub: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.032
	cm.bottom_radius = 0.036
	cm.height = 0.05
	hub.mesh = cm
	hub.rotation.x = PI / 2
	hub.material_override = Mats.surface("bakelite")
	rim.add_child(hub)
	game.hands.arms.wheel = rim


## From inside, the panes would only hide the road.
func _glass(on: bool) -> void:
	for n: Node in car.model.find_children("*", "Node3D", true, false):
		if n.name.begins_with("windscreen") or n.name.begins_with("glass_") or n.name.begins_with("window_rear"):
			(n as Node3D).visible = on


## Would the car fit here?
func free_at(t: Transform3D) -> bool:
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var b: BoxShape3D = BoxShape3D.new()
	b.size = HALF * 2.0
	q.shape = b
	q.transform = t.translated_local(Vector3(0, 0.75, 0))
	q.collision_mask = 9
	var own: Array[RID] = []
	for n: Node in car.find_children("*", "StaticBody3D", true, false):
		own.append((n as StaticBody3D).get_rid())
	q.exclude = own
	return car.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _physics_process(dt: float) -> void:
	if game.mode != Game.Mode.DRIVE:
		return
	var gas: float = Input.get_axis("back", "forward")
	var turn: float = Input.get_axis("left", "right")
	if absf(gas) > 0.05:
		var braking: bool = signf(gas) != signf(speed) and absf(speed) > 0.3
		speed = move_toward(speed, gas * (TOP if gas > 0.0 else 3.0), dt * (9.0 if braking else 3.2))
	else:
		speed = move_toward(speed, 0.0, dt * 1.6)
	wheel = move_toward(wheel, turn, dt * 2.6)
	var t: Transform3D = car.global_transform
	t.basis = t.basis.rotated(Vector3.UP, -wheel * dt * speed * 0.34 / (1.0 + absf(speed) * 0.1)).orthonormalized()
	t.origin += t.basis.z * speed * dt
	if free_at(t):
		car.global_transform = t
	elif absf(speed) > 0.2:
		if absf(speed) > 2.5 and bumped <= 0.0:
			Sound.play("metal_big" if absf(speed) > 6.0 else "metal_hit", -8.0)
			game.player.shake = clampf(absf(speed) * 0.12, 0.0, 1.0)
			game.hud.say("silas", ["It's not my car. I'd like that noted.", "The wall was there first.", "That'll polish out. With a new door."][randi() % 3])
			State.apply(["act bad_driving public"])
			bumped = 2.0
		speed = -signf(speed) * minf(absf(speed) * 0.25, 1.2)
	bumped = maxf(0.0, bumped - dt)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and game.mode == Game.Mode.DRIVE:
		look -= (e as InputEventMouseMotion).relative * 0.0018 * float(Settings.g("sens"))
		look = look.clamp(Vector2(-1.9, -0.6), Vector2(1.9, 0.4))


func _process(dt: float) -> void:
	if game.mode != Game.Mode.DRIVE:
		return
	look.x = lerpf(look.x, 0.0, 1.0 - exp(-dt * absf(speed) * 0.12))
	var pad: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	look = (look - pad * dt * 2.0).clamp(Vector2(-1.9, -0.6), Vector2(1.9, 0.4))
	var sway: float = 1.0 if Settings.g("sway") else 0.0
	rim.rotation.z = -wheel * 0.75
	var hum: float = sin(game.time * 31.0) * 0.0012 * minf(1.0, absf(speed)) * sway
	# He goes where the car goes: the rain, the traffic and the lamps all look for him.
	game.player.global_position = car.global_position
	var cam: Camera3D = game.player.cam
	cam.global_transform = car.global_transform * Transform3D(Basis(Vector3.UP, PI + look.x) * Basis(Vector3.RIGHT, look.y - 0.06), Vector3(-0.36, 1.3 + hum, -0.42))
	if Input.is_action_just_pressed("touch") or Input.is_action_just_pressed("cancel"):
		if ready_to_leave and road != null:
			road.leave()
		elif ready_to_leave:
			stop()
	ready_to_leave = true


## Out of the car and out of the street at once: the next place is already on its way.
func quit() -> void:
	game.hands.arms.wheel = null
	game.player.collision_layer = was_layer
	game.player.cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, Player.EYE, 0))
	game.set_mode(Game.Mode.CUT)


func stop() -> void:
	if absf(speed) > 1.5:
		game.hud.say("silas", "I'd rather stop first.")
		return
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = car.global_transform * Vector3(side * 1.35, 0, 0)
		var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		var c: CapsuleShape3D = CapsuleShape3D.new()
		c.radius = 0.26
		c.height = 1.5
		q.shape = c
		q.transform.origin = at + Vector3.UP * 1.0
		q.collision_mask = 9
		if car.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			_leave(at + Vector3.UP * 0.08)
			return
	game.hud.say("silas", "I can't open either door. I'll move it up a bit.")


func _leave(at: Vector3) -> void:
	for l: SpotLight3D in lights:
		l.queue_free()
	column.queue_free()
	game.hands.arms.wheel = null
	_glass(true)
	car.home = car.transform
	State.data.vars["k_car_x"] = car.position.x
	State.data.vars["k_car_z"] = car.position.z
	State.data.vars["k_car_yaw"] = car.rotation.y
	State.data.flags["k_car_moved"] = true
	Sound.play("car_door", -6.0)
	game.player.collision_layer = was_layer
	game.player.cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, Player.EYE, 0))
	game.player.place(at, rad_to_deg(car.global_rotation.y) + 180.0)
	game.player.set_physics_process(true)
	game.hud.hint.text = ""
	game.set_mode(Game.Mode.WALK)
	queue_free()
