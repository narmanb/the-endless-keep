extends CharacterBody3D

const Models = preload("res://game/art/combat_models.gd")
const Encounters = preload("res://game/combat/encounters.gd")
const LAYER := 4

var arena: Node3D
var id: String
var type: String
var room_id: String
var stats: Dictionary
var health: float
var model: Dictionary
var anchor: Vector3
var radius: float
var target_point: Vector3
var locked_heading := Vector3.FORWARD
var behavior := "patrol"
var timer := 0.0
var attack_duration := 0.0
var patrol_time := 0.0
var stride_time := 0.0
var pose_time := 0.0
var last_seen := 0.0
var hurt_flash := 0.0
var alert: MeshInstance3D
var tell_material: StandardMaterial3D

func _ready() -> void:
	stats = Encounters.TYPES[type]
	health = stats.health
	anchor = global_position
	target_point = anchor
	collision_layer = LAYER
	collision_mask = 1 | LAYER
	floor_snap_length = 0.24
	radius = 0.26 * stats.size
	var shell := CapsuleShape3D.new()
	shell.radius = radius
	shell.height = 1.84 * stats.size
	var body_shape := CollisionShape3D.new()
	body_shape.shape = shell
	body_shape.position.y = shell.height / 2
	add_child(body_shape)
	model = Models.creature(self, type, stats.size)
	var tell := TorusMesh.new()
	tell.inner_radius = stats.reach - 0.055
	tell.outer_radius = stats.reach
	tell.rings = 18
	tell.ring_segments = 5
	tell_material = StandardMaterial3D.new()
	tell_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tell_material.albedo_color = Models.FIRE
	alert = MeshInstance3D.new()
	alert.mesh = tell
	alert.material_override = tell_material
	alert.position.y = 0.033
	alert.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(alert)
	alert.hide()

func point() -> Vector3:
	return global_position + Vector3.UP * stats.size * (1.0 if type == "scavenger" else 1.23)

func damage(amount: float, interrupt: bool) -> void:
	if behavior == "dead":
		return
	var modifier: float = stats.armor if behavior != "recover" and behavior != "stagger" else 1.0
	if type == "censor" and arena.state.items.has("index_seal"):
		modifier = 1.0
	health = maxf(0.0, health - amount * modifier)
	hurt_flash = 0.14
	if health <= 0.0:
		behavior = "dead"
		timer = 0.42
		set_deferred("collision_layer", 0)
		set_deferred("collision_mask", 0)
		arena.defeated(self)
	elif interrupt or (behavior == "patrol" and type != "keeper"):
		stagger(0.6 if type == "keeper" else 0.72)
	elif behavior == "patrol":
		behavior = "pursue"
	if behavior != "windup":
		alert.hide()

func stagger(duration: float) -> void:
	if behavior == "dead":
		return
	behavior = "stagger"
	timer = duration
	alert.hide()

func hears(point_of_noise: Vector3, reach: float) -> void:
	if behavior in ["patrol", "retreat", "investigate"] and point().distance_to(point_of_noise) < minf(reach, stats.hearing):
		behavior = "investigate"
		if type == "chorister":
			arena.report("The Chorister heard you. Guard to wade quietly.")
		target_point = point_of_noise
		timer = 2.1

func _physics_process(delta: float) -> void:
	timer = maxf(0.0, timer - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	if behavior == "dead":
		model.body.rotation.z = lerpf(model.body.rotation.z, 1.48, 0.17)
		if timer == 0.0:
			queue_free()
		return

	var explorer: CharacterBody3D = arena.explorer
	if not is_instance_valid(explorer):
		return
	var delta_to_player := explorer.global_position - global_position
	delta_to_player.y = 0.0
	var distance := delta_to_player.length()
	var heading := delta_to_player.normalized()
	var same_room: bool = arena.room_id == room_id
	var clear: bool = same_room and distance < stats.vision and arena.clear_line(point(),
		explorer.head.global_position, self, explorer)
	var near := distance < 2.5
	var sees := clear and (near or -global_basis.z.dot(heading) >= 0.24 or behavior == "pursue" or type == "keeper")
	if type == "chorister":
		# Sound draws it to the last splash. It only tracks by touch at close range.
		sees = clear and distance <= 1.84
		if behavior == "pursue" and not sees:
			behavior = "investigate"
			timer = 1.45
	if sees:
		last_seen = 1.35
		target_point = explorer.global_position
	else:
		last_seen = maxf(0.0, last_seen - delta)
	var intent := Vector3.ZERO
	match behavior:
		"windup":
			if timer == 0.0:
				if clear and distance <= stats.reach and heading.dot(locked_heading) >= _strike_arc():
					arena.enemy_hit(self)
				if behavior == "windup":
					behavior = "recover"
					timer = stats.recovery
				alert.hide()
		"recover", "stagger":
			if timer == 0.0:
				behavior = "pursue" if same_room and last_seen > 0.0 else "retreat"
		_:
			if not same_room:
				behavior = "retreat"
			elif sees:
				behavior = "pursue"
			match behavior:
				"pursue":
					if clear and distance <= stats.reach - 0.18:
						_begin_attack(heading)
					elif last_seen == 0.0:
						behavior = "investigate"
						timer = 1.45
					else:
						intent = _toward(target_point, stats.speed * (1.24 if _enraged() else 1.0))
				"investigate":
					intent = _toward(target_point, stats.speed * 0.8)
					if timer == 0.0 or intent == Vector3.ZERO:
						behavior = "retreat"
				"retreat":
					intent = _toward(anchor, stats.speed)
					if intent == Vector3.ZERO:
						behavior = "patrol"
				"patrol":
					patrol_time += delta
					var offset: Vector3 = arena.patrol_offset(room_id, patrol_time)
					intent = _toward(anchor + offset, stats.speed * 0.47)

	velocity.x = intent.x
	velocity.z = intent.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	move_and_slide()
	if intent.length_squared() > 0.05:
		var new_angle := atan2(-intent.x, -intent.z)
		rotation.y = lerp_angle(rotation.y, new_angle, minf(delta * 7.0, 1.0))
	_animate(delta)

func _toward(destination: Vector3, speed: float) -> Vector3:
	var route: Vector3 = arena.bounded_step(self, destination)
	var offset: Vector3 = route - global_position
	offset.y = 0.0
	return offset.normalized() * speed if offset.length() > 0.16 else Vector3.ZERO

func _begin_attack(heading: Vector3) -> void:
	locked_heading = heading
	rotation.y = atan2(-heading.x, -heading.z)
	behavior = "windup"
	attack_duration = _windup()
	timer = attack_duration
	alert.visible = type in ["watcher", "keeper"]
	tell_material.albedo_color = Models.MOON if type == "watcher" else Models.FIRE
	arena.warning(self)

func _windup() -> float:
	return stats.windup * (0.76 if _enraged() else 1.0)

func _enraged() -> bool:
	return type == "keeper" and health <= stats.health * 0.5

func _strike_arc() -> float:
	return 0.0 if type == "keeper" else 0.36

func _animate(delta: float) -> void:
	pose_time += delta
	var breath := sin(floorf(pose_time * 12.0) * 0.22)
	var movement := Vector2(velocity.x, velocity.z).length()
	stride_time += delta * float(movement > 0.5)
	var frame := floorf(stride_time * 12.0) / 12.0
	var swing := sin(frame * 13.0) * minf(movement * 0.3, 0.8)
	var pose := swing
	var lean := 0.0
	var reach := 0.0
	var twist := 0.0
	if behavior == "windup":
		var amount := floorf((1.0 - timer / maxf(attack_duration, 0.001)) * 8.0) / 8.0
		pose = 0.47 + amount * 1.69
		twist = 0.46 * amount
		reach = 0.29 * amount
		lean = -0.13 - 0.19 * amount
	elif behavior == "recover":
		var remaining := floorf(timer / float(stats.recovery) * 12.0) / 12.0
		pose = 1.07 * remaining
		twist = -0.42 * remaining
		reach = 0.93 * remaining
		lean = 0.27 * timer / float(stats.recovery)
	elif behavior == "stagger" or hurt_flash > 0.0:
		lean = -0.31
	model.legs[0].rotation.x = swing
	model.legs[1].rotation.x = -swing
	model.arms[0].rotation.x = swing * 0.68 if behavior != "windup" else pose * 0.24
	model.arms[1].rotation.z = 0.21 + absf(twist) * 0.8
	if model.weapon:
		model.weapon.rotation.x = -PI / 2 - reach
	model.head.rotation.y = -twist * 0.66
	model.head.rotation.x = -lean * 0.48 + breath * 0.036
	model.torso.rotation.y = twist
	model.arms[1].rotation.x = pose
	model.torso.rotation.x = lean
	model.torso.position.y = model.height + absf(swing) * 0.07 + breath * 0.017
