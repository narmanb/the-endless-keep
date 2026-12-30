extends CharacterBody3D

const Models = preload("res://game/art/combat_models.gd")
const Encounters = preload("res://game/combat/encounters.gd")
const LAYER := 4
const DEATH_TIME := 0.86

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
var flash := 0.0
var freeze := 0.0
var flinch := 0.0
var flinch_clock := 1.0
var flinch_away := Vector3.BACK
var shove := Vector3.ZERO
var move := "strike"
var special := 0.0
var struck := false
var summoned := false
var sprang := false
var skin: ShaderMaterial
var alert: MeshInstance3D
var tell_material: StandardMaterial3D

func _ready() -> void:
	var mark := Encounters.elite(id, arena.state)
	stats = Encounters.strength(type, int(arena.state.progress.get("depth", 0)), mark)
	health = stats.health
	anchor = global_position
	target_point = anchor
	collision_layer = LAYER
	collision_mask = 1 | LAYER
	floor_snap_length = 0.24
	radius = 0.26 * stats.size
	var shell := CapsuleShape3D.new()
	shell.radius = radius
	shell.height = (1.15 if type == "hound" else 1.84) * stats.size
	var body_shape := CollisionShape3D.new()
	body_shape.shape = shell
	body_shape.position.y = shell.height / 2
	add_child(body_shape)
	model = Models.creature(self, type, stats.size)
	# Each creature needs its own copy so only the one that was struck lights up.
	skin = Models.outfit.duplicate()
	if not mark.is_empty():
		var tint: Color = Encounters.ELITES[mark].tint
		skin.set_shader_parameter("tint", Vector4(tint.r, tint.g, tint.b, 0.55))
	for part: MeshInstance3D in model.body.find_children("*", "MeshInstance3D", true, false):
		if part.material_override == Models.outfit:
			part.material_override = skin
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
	return global_position + Vector3.UP * stats.size * (0.72 if type == "hound" else (1.0 if type == "scavenger" else 1.23))

# Steel rings while the armor is turning the blow. Openings sound and look different.
func armored() -> bool:
	return stats.armor < 0.9 and behavior not in ["recover", "stagger"] and not (
		type == "censor" and arena.state.items.has("index_seal"))

func poised() -> bool:
	return stats.get("poise", false) and behavior in ["windup", "leap"]

func power() -> float:
	return stats.damage * Encounters.POWER.get(type, {}).get(move, 1.0)

# `away` is the direction of the blow. Its length sets the shove in metres per second.
func damage(amount: float, interrupt: bool, away := Vector3.ZERO, pierce := false) -> void:
	if behavior == "dead":
		return
	var modifier: float = stats.armor if behavior != "recover" and behavior != "stagger" else 1.0
	if type == "censor" and arena.state.items.has("index_seal"):
		modifier = 1.0
	if pierce:
		modifier = 1.0
	health = maxf(0.0, health - amount * modifier)
	_react(amount, away)
	if health <= 0.0:
		behavior = "dead"
		timer = DEATH_TIME
		set_deferred("collision_layer", 0)
		set_deferred("collision_mask", 0)
		arena.defeated(self)
	elif interrupt or (behavior == "patrol" and not stats.get("boss", false)):
		stagger(0.6 if stats.get("poise", false) else 0.72)
	elif behavior == "patrol":
		behavior = "pursue"
	if type == "king" and _enraged() and not summoned and behavior != "dead":
		summoned = true
		arena.summon(self)
	if behavior not in ["windup", "leap"]:
		alert.hide()
	else:
		# It is braced to strike. The blow marks it but does not move it.
		shove = Vector3.ZERO

func _react(amount: float, away: Vector3) -> void:
	var big := amount >= 50.0
	flash = 1.0
	freeze = 0.11 if big else 0.065
	flinch = 0.46 if big else 0.27
	if stats.get("poise", false):
		flinch *= 0.55
	flinch_clock = 0.0
	away.y = 0.0
	if away.length_squared() > 0.01:
		flinch_away = away.normalized()
		shove = away * (0.35 if stats.get("poise", false) else 1.0)

# Turned aside by a perfect guard.
func rebound(away: Vector3) -> void:
	_react(0.0, away)
	flash = 0.45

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
	special = maxf(0.0, special - delta)
	flash = maxf(0.0, flash - delta * 7.5)
	skin.set_shader_parameter("flash", ceilf(flash * 4.0) / 4.0 * 0.7)
	freeze = maxf(0.0, freeze - delta)
	flinch_clock += delta
	if behavior == "dead":
		_collapse()
		if timer == 0.0:
			arena.impact.collapse(global_position + Vector3.UP * 0.25, stats.get("boss", false))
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
	var sees: bool = clear and (near or -global_basis.z.dot(heading) >= 0.24 or behavior == "pursue" or stats.get("boss", false))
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
			if move in ["leap", "bolt", "volley"] and timer > 0.20 and clear:
				# It follows you while drawing back, then commits.
				locked_heading = heading
				rotation.y = atan2(-heading.x, -heading.z)
			if timer == 0.0:
				match move:
					"bolt", "volley":
						arena.cast(self, 1 if move == "bolt" else (5 if _enraged() else 3))
					"slam":
						arena.slam(self, clear and distance <= stats.reach)
					"leap":
						behavior = "leap"
						timer = 0.46 if stats.get("boss", false) else 0.38
						struck = false
						arena.sound.play_effect("swing", global_position, -8.0, 0.8)
					_:
						if clear and distance <= stats.reach and heading.dot(locked_heading) >= _strike_arc():
							arena.enemy_hit(self)
				if behavior == "windup":
					behavior = "recover"
					timer = stats.recovery
				alert.hide()
		"leap":
			intent = locked_heading * (11.0 if stats.get("boss", false) else 9.2)
			if not struck and clear and distance < radius + 0.78:
				struck = true
				arena.enemy_hit(self)
			if behavior == "leap" and (struck or timer == 0.0 or not arena.inside_room(self, global_position + intent * delta)):
				behavior = "recover"
				timer = stats.recovery
				intent = Vector3.ZERO
				alert.hide()
		"recover", "stagger":
			if timer == 0.0:
				if type == "acolyte":
					special = 0.75
				behavior = "pursue" if same_room and last_seen > 0.0 else "retreat"
		_:
			if not same_room:
				behavior = "retreat"
			elif sees:
				behavior = "pursue"
			match behavior:
				"pursue":
					var next := _choose(distance) if clear else ""
					if not next.is_empty():
						_begin_attack(heading, next)
					elif type == "acolyte" and clear and distance < 6.2:
						# Give ground, or circle when there is room to stand.
						var side := heading.cross(Vector3.UP) * (1.0 if int(pose_time / 2.6) % 2 else -1.0)
						var drift := side if distance > 3.7 else side * 0.6 - heading
						intent = _toward(global_position + drift.normalized() * 1.6, stats.speed)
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

	if shove != Vector3.ZERO:
		shove *= exp(-9.0 * delta)
		if shove.length() < 0.12 or not arena.inside_room(self, global_position + shove * delta):
			shove = Vector3.ZERO
	velocity.x = intent.x + shove.x
	velocity.z = intent.z + shove.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	move_and_slide()
	if intent.length_squared() > 0.05 and not (type == "acolyte" and behavior == "pursue"):
		var new_angle := atan2(-intent.x, -intent.z)
		rotation.y = lerp_angle(rotation.y, new_angle, minf(delta * 7.0, 1.0))
	elif type == "acolyte" and clear and behavior == "pursue":
		rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z), minf(delta * 7.0, 1.0))
	_animate(delta)

func _toward(destination: Vector3, speed: float) -> Vector3:
	var route: Vector3 = arena.bounded_step(self, destination)
	var offset: Vector3 = route - global_position
	offset.y = 0.0
	return offset.normalized() * speed if offset.length() > 0.16 else Vector3.ZERO

func _choose(distance: float) -> String:
	var close: bool = distance <= stats.reach - 0.18
	match type:
		"acolyte":
			return "bolt" if special == 0.0 else ""
		"hound":
			return "leap" if distance <= 4.4 else ""
		"brute":
			return "slam" if distance <= stats.reach - 0.4 else ""
		"keeper":
			if _enraged() and special == 0.0 and distance > 3.3 and distance < 6.0:
				special = 5.5
				return "leap"
		"king":
			if special == 0.0 and distance > 3.2:
				special = 1.9 if _enraged() else 2.5
				# Volleys from afar. In the middle ground he leaps, never twice running.
				sprang = distance < 6.2 and not sprang
				return "leap" if sprang else "volley"
			if close and special == 0.0:
				special = 4.2
				return "slam"
	return "strike" if close else ""

func _begin_attack(heading: Vector3, next := "strike") -> void:
	move = next
	locked_heading = heading
	rotation.y = atan2(-heading.x, -heading.z)
	behavior = "windup"
	attack_duration = _windup()
	timer = attack_duration
	alert.visible = move == "slam" or (move == "strike" and stats.get("ring", false))
	tell_material.albedo_color = Color("#ff5a48") if move == "slam" else (Models.MOON if type == "watcher" else Models.FIRE)
	arena.warning(self)

func _windup() -> float:
	var base: float = 1.3 if move == "slam" and type == "king" else stats.windup
	return base * (0.76 if _enraged() else 1.0)

func _enraged() -> bool:
	return stats.get("boss", false) and health <= stats.health * 0.5

func _strike_arc() -> float:
	return 0.0 if stats.get("boss", false) else 0.36

# Snap away from the blow, then settle. The tilt pivots at the feet.
func _tilt(angle: float) -> void:
	var local := flinch_away * global_basis.orthonormalized()
	model.body.quaternion = Quaternion(Vector3.UP.cross(local).normalized(), angle)

func _collapse() -> void:
	var t := 1.0 - timer / DEATH_TIME
	# Reel on the last blow, then drop with gathering speed and land flat.
	var fall := clampf((t - 0.10) / 0.52, 0.0, 1.0)
	_tilt(flinch * smoothstep(0.0, 0.10, t) + (1.50 - flinch) * fall * fall)
	model.body.position.y = 0.09 * fall
	model.head.rotation.x = 0.5 * fall
	model.arms[0].rotation.x = -1.1 * fall
	model.arms[1].rotation.x = -0.8 * fall

func _animate(delta: float) -> void:
	if freeze > 0.0:
		# Hold the frame of contact and shudder in place.
		model.body.position.x = 0.024 * (1.0 if int(freeze * 60.0) % 4 < 2 else -1.0)
		_tilt(flinch * minf(1.0, flinch_clock / 0.034))
		return
	model.body.position.x = 0.0
	var recoil := flinch * (1.0 - smoothstep(0.07, 0.46, flinch_clock))
	_tilt(recoil)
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
	elif behavior == "leap":
		pose = 1.9
		lean = -0.55
		reach = 1.1
	elif behavior == "recover":
		var remaining := floorf(timer / float(stats.recovery) * 12.0) / 12.0
		pose = 1.07 * remaining
		twist = -0.42 * remaining
		reach = 0.93 * remaining
		lean = 0.27 * timer / float(stats.recovery)
	elif behavior == "stagger":
		# Knees go, weapon drops. This is the opening.
		lean = -0.34 * minf(1.0, timer / 0.22)
		pose = -0.45 * minf(1.0, timer / 0.22)
	if type == "hound":
		_run_low(swing)
		return
	model.legs[0].rotation.x = swing
	model.legs[1].rotation.x = -swing
	model.arms[0].rotation.x = swing * 0.68 if behavior != "windup" else pose * (1.0 if type in ["brute", "acolyte"] else 0.24)
	model.arms[1].rotation.z = 0.21 + absf(twist) * 0.8
	if model.weapon:
		model.weapon.rotation.x = -PI / 2 - reach
	model.head.rotation.y = -twist * 0.66
	model.head.rotation.x = -lean * 0.48 + breath * 0.036 + recoil * 1.3
	model.torso.rotation.y = twist + recoil * 0.9
	model.arms[1].rotation.x = pose
	model.torso.rotation.x = lean
	model.torso.position.y = model.height + absf(swing) * 0.07 + breath * 0.017

# Four legs: the front pair stand in for arms. It coils, then springs flat.
func _run_low(swing: float) -> void:
	var coil := 0.0
	if behavior == "windup":
		coil = floorf((1.0 - timer / maxf(attack_duration, 0.001)) * 8.0) / 8.0
	var spring := 1.0 if behavior == "leap" else 0.0
	var slump := minf(1.0, timer / 0.22) if behavior == "stagger" else 0.0
	model.arms[0].rotation.x = swing + coil * 0.75 + spring * 1.35
	model.arms[1].rotation.x = -swing + coil * 0.75 + spring * 1.35
	model.legs[0].rotation.x = -swing - coil * 0.45 - spring * 1.2
	model.legs[1].rotation.x = swing - coil * 0.45 - spring * 1.2
	model.torso.position.y = model.height - coil * 0.15 + spring * 0.24 - slump * 0.2 + absf(swing) * 0.05
	model.torso.rotation.x = coil * -0.12 + spring * 0.16
	model.head.rotation.x = -coil * 0.2 + spring * 0.35 - slump * 0.5
	model.head.rotation.y = sin(floorf(pose_time * 12.0) * 0.19) * 0.12
