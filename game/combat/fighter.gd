extends Node

const Models = preload("res://game/art/combat_models.gd")
const Journal = preload("res://game/progression/journal.gd")
const ATTACKS := {
	"light": {"windup": 0.13, "recovery": 0.32, "cost": 12.0, "hit": 35.0, "reach": 2.04},
	"heavy": {"windup": 0.39, "recovery": 0.51, "cost": 28.0, "hit": 65.0, "reach": 2.23},
	"spell": {"windup": 0.26, "recovery": 0.46, "cost": 20.0, "hit": 44.0, "reach": 11.0},
}
const MAX_HEALTH := 100.0
const MAX_FLASKS := 2
const PARRY_WINDOW := 0.19

var arena: Node3D
var explorer: CharacterBody3D
var health := MAX_HEALTH
var flasks := MAX_FLASKS
var charges := 3
var action := ""
var queued_attack := {}
var windup := 0.0
var recovery := 0.0
var parry := 0.0
var parry_delay := 0.0
var hurt_cooldown := 0.0
var dodge_time := 0.0
var blade: Node3D
var shield: Node3D
var swing_kind := ""
var thrusting := false
var swing_duration := 0.0
var swing_clock := 0.0
var blade_mount: Node3D

func _ready() -> void:
	blade_mount = Models.pivot(explorer.camera, Vector3.ZERO)
	blade = Models.pivot(blade_mount, Vector3.ZERO)
	shield = Models.pivot(explorer.camera, Vector3(-0.48, -0.61, -0.62))
	Models.hearthblade(blade)
	Models.box(blade, Vector3(0, -0.15, 0.015), Vector3(0.119, 0.145, 0.113), Models.LINEN)
	Models.box(blade, Vector3(0.05, -0.34, 0.085), Vector3(0.15, 0.30, 0.135), Models.LINEN, -0.25)
	Models.buckler(shield)
	shield.hide()

func request(move: String) -> void:
	if health <= 0.0 or windup > 0.0 or recovery > 0.0 or dodge_time > 0.0 or explorer.guarding:
		return
	if move == "dodge":
		if explorer.spend_stamina(22.0):
			var input: Vector2 = explorer.movement_input()
			var dodge: Vector3 = explorer.global_basis * Vector3(input.x, 0, input.y)
			explorer.burst = dodge.normalized() * 7.1 if dodge.length() > 0.1 else explorer.global_basis.z * 7.1
			dodge_time = 0.27
			recovery = 0.40
			parry = 0.0
			arena.player_effect("swing")
		return
	if move == "heal":
		if flasks > 0 and health < MAX_HEALTH:
			action = "heal"
			windup = 0.57
		return
	if not ATTACKS.has(move) or (move == "spell" and charges == 0):
		return
	var strike := Journal.attack(arena.state.progress, move, ATTACKS[move])
	if not explorer.spend_stamina(strike.cost):
		arena.report("Too winded to attack.")
		return
	action = move
	if move in ["light", "heavy"]:
		var forward_speed: float = -explorer.get_real_velocity().dot(explorer.global_basis.z)
		thrusting = not arena.state.progress.equipped.is_empty() and explorer.movement_input().y < -0.65 and forward_speed > 2.75
		if thrusting:
			strike.reach += 0.12
			strike["thrust"] = true
		swing_kind = move
		swing_duration = strike.windup + strike.recovery
		swing_clock = swing_duration
	queued_attack = strike
	windup = strike.windup
	arena.noise(explorer.global_position, 7.0)

func guard_started(active: bool) -> void:
	if not active:
		parry = 0.0
	elif parry_delay == 0.0 and windup == 0.0 and recovery == 0.0 and dodge_time == 0.0:
		parry = PARRY_WINDOW
		parry_delay = 0.57

func receive(amount: float, source_position: Vector3, creature: Node3D = null) -> void:
	if health <= 0.0 or hurt_cooldown > 0.0:
		return
	if dodge_time > 0.08:
		arena.report("Evaded")
		return
	var offset: Vector3 = explorer.global_position.direction_to(source_position)
	var facing: Vector3 = -explorer.global_basis.z
	if explorer.guarding and creature and facing.dot(offset) >= 0.30 and windup == 0.0 and dodge_time == 0.0:
		if parry > 0.0 and explorer.spend_stamina(7.0):
			creature.stagger(0.96)
			hurt_cooldown = 0.16
			parry = 0.0
			arena.sound.play_effect("parry")
			arena.report("Perfect guard")
			return
		if explorer.spend_stamina(amount * 0.78):
			amount *= 0.23
			arena.sound.play_effect("guard")
			arena.report("Blocked")
		else:
			explorer.set_guard(false)
			arena.report("Guard broken")
	health = maxf(0.0, health - amount)
	hurt_cooldown = 0.36
	if action == "heal" or amount > 13.0:
		action = ""
		windup = 0.0
		swing_clock = 0.0
		recovery = maxf(recovery, 0.24)
	arena.sound.play_effect("hurt")
	arena.hurt(health == 0.0)

func rest() -> void:
	health = MAX_HEALTH
	flasks = MAX_FLASKS
	charges = 3
	explorer.restore_stamina()

func _physics_process(delta: float) -> void:
	parry = maxf(0.0, parry - delta)
	parry_delay = maxf(0.0, parry_delay - delta)
	recovery = maxf(0.0, recovery - delta)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	dodge_time = maxf(0.0, dodge_time - delta)
	if dodge_time == 0.0:
		explorer.burst = Vector3.ZERO
	if windup > 0.0:
		windup = maxf(0.0, windup - delta)
		if windup == 0.0:
			_release()
	var guarding: bool = explorer.guarding and windup == 0.0 and dodge_time == 0.0
	blade.visible = not arena.state.progress.equipped.is_empty()
	shield.visible = guarding
	shield.position.y = -0.39 if guarding else -0.68
	_pose_blade(delta, guarding)

func _pose_blade(delta: float, guarding: bool) -> void:
	var carry := Vector3(0.43, -0.62, -0.77)
	var carry_angle := Vector3(-0.63, 1.02, -0.26)
	var grip := carry
	var pose := carry_angle
	if swing_clock > 0.0:
		swing_clock = maxf(0.0, swing_clock - delta)
		var elapsed := swing_duration - swing_clock
		var impact: float = ATTACKS[swing_kind].windup
		var heavy := swing_kind == "heavy"
		var chamber := Vector3(0.59, -0.19 if heavy else -0.38, -0.57)
		var chamber_angle := Vector3(-0.22, 0.53, -0.9)
		var contact := Vector3(-0.27, -0.48 if heavy else -0.38, -0.91)
		var contact_angle := Vector3(-0.59, 0.35, 1.06 if heavy else 1.35)
		if thrusting:
			chamber = Vector3(0.44, -0.55, -0.51)
			chamber_angle = Vector3(-1.20, 0.85, 0.12)
			contact = Vector3(0.12, -0.26, -1.02)
			contact_angle = Vector3(-1.46, 0.68, 0.18)
		if elapsed < impact:
			var draw := smoothstep(0.0, 0.44, elapsed / impact)
			var strike := smoothstep(0.44, 1.0, elapsed / impact)
			grip = carry.lerp(chamber, draw).lerp(contact, strike)
			pose = carry_angle.lerp(chamber_angle, draw).lerp(contact_angle, strike)
		else:
			var retract := smoothstep(0.0, swing_duration - impact, elapsed - impact)
			grip = contact.lerp(carry, retract)
			pose = contact_angle.lerp(carry_angle, retract)
	if guarding or dodge_time > 0.0:
		grip.y -= 0.24
	blade.position = grip
	blade.rotation = pose
	_clear_weapon_from_wall()

func _clear_weapon_from_wall() -> void:
	# Scale the pose about the eye so the whole silhouette stays on our side of stone.
	blade_mount.scale = Vector3.ONE
	if not blade.visible:
		return
	var eye: Vector3 = explorer.camera.global_position
	var space: PhysicsDirectSpaceState3D = explorer.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(eye, eye, 1, [explorer.get_rid()])
	var clearance := 1.0
	for sample: Vector3 in [Vector3(0, 1.04, 0), Vector3(-0.08, 0.48, 0),
			Vector3(0.08, 0.48, 0), Vector3(-0.18, 0, 0), Vector3(0.18, 0, 0),
			Vector3(0.12, -0.49, 0.14)]:
		query.to = blade.to_global(sample)
		var obstruction := space.intersect_ray(query)
		if not obstruction.is_empty():
			var hit_distance: float = eye.distance_to(obstruction.position)
			clearance = minf(clearance, (hit_distance - 0.065) / eye.distance_to(query.to))
	blade_mount.scale = Vector3.ONE * maxf(clearance, 0.12)
	blade.visible = clearance >= 0.12

func _release() -> void:
	var move := action
	action = ""
	if move == "heal":
		flasks -= 1
		health = minf(health + (57.0 if arena.state.items.has("bellheart") else 42.0), MAX_HEALTH)
		recovery = 0.22
		arena.sound.play_effect("heal")
		arena.report("Ember draught restored health.")
		return
	var attack := queued_attack
	recovery = attack.recovery
	if move == "spell":
		charges -= 1
		arena.player_effect("cast")
	else:
		arena.player_effect("swing")
	arena.player_hit(move, attack)
