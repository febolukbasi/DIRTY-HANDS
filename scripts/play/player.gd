class_name Player
extends CharacterBody3D
## Silas's body: walks, crouches, looks. What he looks *at* is decided by the game.

signal step

const WALK: float = 1.9
const EYE: float = 1.66

var cam: Camera3D
var ray: RayCast3D
var attrs: CameraAttributesPractical
var yaw: float = 0.0
var pitch: float = 0.0
var enabled: bool = true
var crouch: float = 0.0
var bob: float = 0.0
var step_acc: float = 0.0
var fov_goal: float = 68.0
var shake: float = 0.0
var speed_scale: float = 1.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 9
	var cs: CollisionShape3D = CollisionShape3D.new()
	var c: CapsuleShape3D = CapsuleShape3D.new()
	c.radius = 0.24
	c.height = 1.7
	cs.shape = c
	cs.position.y = 0.86
	add_child(cs)
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50)
	cam = Camera3D.new()
	cam.position.y = EYE
	cam.near = 0.03
	cam.far = 120.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	attrs = CameraAttributesPractical.new()
	attrs.dof_blur_amount = 0.06
	cam.attributes = attrs
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.3)
	ray.collision_mask = 3
	ray.enabled = true
	cam.add_child(ray)


func place(at: Vector3, yaw_deg: float) -> void:
	global_position = at
	yaw = deg_to_rad(yaw_deg)
	pitch = 0.0
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	_aim()


func _unhandled_input(e: InputEvent) -> void:
	if not enabled:
		return
	if e is InputEventMouseMotion:
		var m: Vector2 = (e as InputEventMouseMotion).relative * 0.0021 * float(Settings.g("sens")) * (cam.fov / 68.0)
		yaw -= m.x
		pitch -= m.y * (-1.0 if Settings.g("invert_y") else 1.0)
		_aim()


func _aim() -> void:
	pitch = clampf(pitch, -1.45, 1.45)
	rotation.y = yaw
	cam.rotation.x = pitch


func _process(dt: float) -> void:
	var real: float = dt / maxf(Engine.time_scale, 0.01)
	cam.fov = lerpf(cam.fov, fov_goal, 1.0 - exp(-real * 7.0))
	if not enabled:
		return
	var l: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if l != Vector2.ZERO:
		l = l * l.length()
		yaw -= l.x * real * 2.4 * float(Settings.g("sens"))
		pitch -= l.y * real * 1.8 * float(Settings.g("sens")) * (-1.0 if Settings.g("invert_y") else 1.0)
		_aim()
	crouch = lerpf(crouch, 1.0 if Input.is_action_pressed("crouch") else 0.0, 1.0 - exp(-real * 9.0))
	var sway: float = 1.0 if Settings.g("sway") else 0.0
	shake = move_toward(shake, 0.0, real * 2.2)
	var sh: Vector3 = Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.05 * sway
	cam.position = Vector3(sin(bob * 0.5) * 0.012 * sway, EYE - crouch * 0.72 + absf(sin(bob * 0.5)) * 0.02 * sway, 0) + sh
	cam.rotation.z = sin(bob * 0.5) * 0.0018 * sway


func _physics_process(dt: float) -> void:
	var v: Vector2 = Input.get_vector("left", "right", "forward", "back") if enabled else Vector2.ZERO
	var dir: Vector3 = Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y)
	var sp: float = WALK * (1.0 - 0.5 * crouch) * speed_scale
	velocity.x = move_toward(velocity.x, dir.x * sp, dt * 11.0)
	velocity.z = move_toward(velocity.z, dir.z * sp, dt * 11.0)
	velocity.y = velocity.y - 9.8 * dt if not is_on_floor() else -0.1
	_step_up(Vector3(velocity.x, 0, velocity.z) * dt)
	move_and_slide()
	var h: float = Vector2(velocity.x, velocity.z).length()
	bob += h * dt * 4.6
	step_acc += h * dt
	if step_acc > 0.78:
		step_acc = 0.0
		step.emit()


const RISE: float = 0.2


## Kerbs, thresholds and the seams between floors: up, along, and down again.
func _step_up(way: Vector3) -> void:
	if not is_on_floor() or way.length() < 0.001 or not test_move(global_transform, way):
		return
	var up: Transform3D = global_transform.translated(Vector3.UP * RISE)
	if test_move(global_transform, Vector3.UP * RISE) or test_move(up, way):
		return
	global_position = up.origin + way
	move_and_collide(Vector3.DOWN * RISE)


## Gentle depth of field while handling something close.
func dof(near_focus: float) -> void:
	var on: bool = near_focus > 0.0 and Settings.g("blur")
	attrs.dof_blur_far_enabled = on
	attrs.dof_blur_far_distance = near_focus * 1.7 + 0.12
	attrs.dof_blur_far_transition = near_focus * 2.0 + 0.3
