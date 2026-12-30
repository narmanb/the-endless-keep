extends CharacterBody3D

signal attack_requested
signal guard_changed(active: bool)

const EYE_HEIGHT := 1.58
const WALK_SPEED := 3.4
const SPRINT_SPEED := 5.2
const REACH := 3.0

var sensitivity := 1.0
var sway_enabled := true
var touch_motion := Vector2.ZERO
var stamina := 100.0
var guarding := false
var camera: Camera3D
var aim: RayCast3D
var head: Node3D
var stride := 0.0
var winded := false
var burst := Vector3.ZERO
var stamina_delay := 0.0
var regeneration := 1.0
var pace := 1.0
var kick := Vector3.ZERO
var kick_speed := Vector3.ZERO

func _ready() -> void:
	floor_snap_length = 0.2
	collision_mask = 1 | 4
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.75
	capsule.radius = 0.32
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)

	head = Node3D.new()
	head.position.y = EYE_HEIGHT
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 76.0
	camera.near = 0.06
	camera.far = 85.0
	head.add_child(camera)
	camera.make_current()
	aim = RayCast3D.new()
	aim.collision_mask = 1 | 4 | 8
	aim.target_position = Vector3.FORWARD * REACH
	aim.add_exception(self)
	head.add_child(aim)

func place(spawn: Transform3D) -> void:
	global_transform = spawn
	head.rotation = Vector3.ZERO
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	kick = Vector3.ZERO
	kick_speed = Vector3.ZERO
	velocity = Vector3.ZERO
	restore_stamina()
	clear_intent()
	reset_physics_interpolation()

func turn(relative: Vector2, scale: float) -> void:
	rotation.y = wrapf(rotation.y - relative.x * scale * sensitivity, -PI, PI)
	head.rotation.x = clampf(head.rotation.x - relative.y * scale * sensitivity, -1.43, 1.43)

func _physics_process(delta: float) -> void:
	turn(Input.get_vector("look_left", "look_right", "look_up", "look_down"), 2.45 * delta)
	var movement := movement_input()
	var moving := movement.length_squared() > 0.01
	var sprinting := burst == Vector3.ZERO and moving and not guarding and Input.is_action_pressed("sprint") and not winded
	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	speed *= pace
	if guarding:
		speed *= 0.6
	var direction := basis * Vector3(movement.x, 0, movement.y) * speed
	if burst != Vector3.ZERO:
		direction = burst
	var acceleration := 68.0 if burst != Vector3.ZERO else 25.0
	velocity.x = move_toward(velocity.x, direction.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z, acceleration * delta)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	move_and_slide()
	stamina_delay = maxf(0.0, stamina_delay - delta)
	var recovered := 18.0 * regeneration if stamina_delay == 0.0 and not guarding else 0.0
	stamina = clampf(stamina + (-27.0 if sprinting else recovered) * delta, 0.0, 100.0)
	winded = stamina == 0.0 or (winded and stamina < 22.0)

	var planar_speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	stride += planar_speed * delta * 2.2
	var sway := Vector3(sin(stride) * 0.025, cos(stride * 2.0) * 0.022, 0.0)
	sway *= minf(planar_speed / WALK_SPEED, 1.0) if sway_enabled and is_on_floor() else 0.0
	camera.position = camera.position.lerp(sway, 1.0 - exp(-14.0 * delta))
	# A damped spring returns the view to rest. Aim uses the head, which never moves.
	if kick != Vector3.ZERO or kick_speed != Vector3.ZERO:
		kick_speed += (-kick * 420.0 - kick_speed * 27.0) * delta
		kick += kick_speed * delta
		if kick.length_squared() + kick_speed.length_squared() * 0.001 < 0.0000002:
			kick = Vector3.ZERO
			kick_speed = Vector3.ZERO
		camera.rotation = kick

# Impulse in radians per second: x tips the view up, y turns it left, z rolls it.
func jolt(impulse: Vector3) -> void:
	if sway_enabled:
		kick_speed += impulse

func target() -> Node3D:
	aim.force_raycast_update()
	var hit := aim.get_collider() as Node3D
	if hit and hit.has_method("interaction_label") and not hit.interaction_label().is_empty():
		return hit
	return null

func movement_input() -> Vector2:
	return (Input.get_vector("move_left", "move_right", "move_forward", "move_back") + touch_motion).limit_length()

func spend_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina -= amount
	stamina_delay = 0.48
	return true

func restore_stamina() -> void:
	stamina = 100.0
	winded = false
	stamina_delay = 0.0

func attack() -> void:
	attack_requested.emit()

func set_guard(active: bool) -> void:
	if guarding == active:
		return
	guarding = active
	guard_changed.emit(active)

func clear_intent() -> void:
	touch_motion = Vector2.ZERO
	set_guard(false)
