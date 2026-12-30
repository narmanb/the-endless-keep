extends Node

const Models = preload("res://game/art/combat_models.gd")
const Sword = preload("res://game/art/hearthblade.gd")
const Armory = preload("res://game/art/armory.gd")
const Motion = preload("res://game/combat/sword_motion.gd")
const Journal = preload("res://game/progression/journal.gd")
const ATTACKS := {
	"light": {"windup": 0.32, "recovery": 0.57, "cost": 12.0, "hit": 35.0, "reach": 2.04},
	"heavy": {"windup": 0.54, "recovery": 0.77, "cost": 28.0, "hit": 65.0, "reach": 2.23},
	"spell": {"windup": 0.26, "recovery": 0.46, "cost": 20.0, "hit": 44.0, "reach": 11.0},
}
const MAX_HEALTH := 100.0
const MAX_FLASKS := 2
const PARRY_WINDOW := 0.19
const REEL_TIME := 0.46
const SWING_LEAD := 0.115
# A press this close to the end of a move is kept and used when it ends.
const BUFFER := 0.30
const CHAIN_TIME := 0.55
const FINISHER := 1.3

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
var sleeve: Node3D
var blade_mount: Node3D
var bite_time := 0.0
var bite_lag := 0.0
var reel_clock := 1.0
var reel_from := Transform3D.IDENTITY
var reel_power := 0.0
var shield_shock := 0.0
var held := ""
var swing_windup := 0.32
var riposte := 0.0
var buffered := ""
var buffer_time := 0.0
var chain := 0
var chain_time := 0.0

func _ready() -> void:
	blade_mount = Models.pivot(explorer.camera, Vector3.ZERO)
	blade = Models.pivot(blade_mount, Vector3.ZERO)
	shield = Models.pivot(explorer.camera, Vector3(-0.48, -0.61, -0.62))
	_take_up(arena.state.progress.equipped)
	sleeve = Sword.sleeve(blade_mount)
	Models.buckler(shield)
	shield.hide()

func _take_up(item: String) -> void:
	held = item
	for part in blade.get_children():
		blade.remove_child(part)
		part.queue_free()
	Armory.build(blade, item)

func knows(perk: String) -> bool:
	return arena.state.progress.abilities.has(perk)

func wears(charm: String) -> bool:
	return arena.state.progress.get("charm", "") == charm

func flask_limit() -> int:
	return MAX_FLASKS + int(knows("third_draught"))

# Damage multiplier from lessons, spent as the blow lands.
func edge(opened: bool, move: String) -> float:
	if move == "spell":
		return 1.0
	var factor := 1.35 if opened and knows("opportunist") else 1.0
	if health < 40.0 and wears("mourning_ring"):
		factor *= 1.35
	if riposte > 0.0:
		riposte = 0.0
		factor *= 2.0
	return factor

func felled() -> void:
	if knows("ember_thirst") and health > 0.0:
		health = minf(MAX_HEALTH, health + 8.0)

func request(move: String) -> void:
	if health <= 0.0 or explorer.guarding:
		return
	if windup > 0.0 or recovery > 0.0 or dodge_time > 0.0:
		if move in ["light", "heavy", "dodge"]:
			buffered = move
			buffer_time = BUFFER
		return
	buffer_time = 0.0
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
		thrusting = strike.get("thrust", false)
		if not thrusting and arena.state.progress.equipped not in ["", "gallows_maul"]:
			thrusting = explorer.movement_input().y < -0.65 and forward_speed > 2.75
			if thrusting:
				strike.reach += 0.12
				strike["thrust"] = true
		swing_windup = strike.windup
		# Light cuts alternate. The third in a row lands harder.
		if move == "light":
			chain = chain % 3 + 1 if chain_time > 0.0 else 1
			if chain == 3:
				strike.hit *= FINISHER
				strike["finisher"] = true
		else:
			chain = 0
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
		parry = PARRY_WINDOW * (1.5 if wears("glass_bell") else 1.0)
		parry_delay = 0.57

# The blade catches for a moment on contact, then makes up the lost time.
# Only the drawn pose lags. Recovery and the next attack are unaffected.
func bite(heavy: bool) -> void:
	bite_time = 0.10 if heavy else 0.06
	explorer.jolt(Vector3(-0.75, 0.55, 0.9) if heavy else Vector3(-0.32, 0.30, 0.45))

func receive(amount: float, source_position: Vector3, creature: Node3D = null) -> void:
	if health <= 0.0 or hurt_cooldown > 0.0:
		return
	if dodge_time > 0.08:
		return
	var offset: Vector3 = explorer.global_position.direction_to(source_position)
	var facing: Vector3 = -explorer.global_basis.z
	var bearing := atan2(offset.dot(explorer.global_basis.x), offset.dot(facing))
	var push := Vector3(-offset.x, 0, -offset.z).normalized()
	var blocked := false
	if explorer.guarding and creature and facing.dot(offset) >= 0.30 and windup == 0.0 and dodge_time == 0.0:
		if parry > 0.0 and explorer.spend_stamina(7.0):
			creature.stagger(0.96)
			hurt_cooldown = 0.16
			parry = 0.0
			if knows("riposte"):
				riposte = 2.0
			shield_shock = -1.0
			creature.rebound(-push * 2.6)
			explorer.jolt(Vector3(0.45, 0, 0))
			arena.sound.play_effect("parry", null, -5.0)
			arena.impact.strike(_shield_face(), -push, "steel", true)
			return
		if explorer.spend_stamina(amount * 0.78):
			amount *= 0.23
			blocked = true
			shield_shock = 1.0
			arena.sound.play_effect("guard", null, -6.0, randf_range(0.94, 1.06))
			arena.impact.strike(_shield_face(), -push, "steel", false)
		else:
			explorer.set_guard(false)
			arena.report("Guard broken")
	# The blade is already between you and the blow.
	var warded: bool = not blocked and creature != null and swing_clock > 0.0 and blade.visible and knows("sword_ward")
	if warded:
		amount *= 0.5
		arena.sound.play_effect("clang", null, -5.0, 1.12)
		arena.impact.strike(explorer.camera.to_global(Vector3(0.05, -0.12, -0.8)), -push, "steel", true)
	if wears("coal_heart"):
		amount *= 0.85
	health = maxf(0.0, health - amount)
	hurt_cooldown = 0.36
	var strength := clampf(amount / 30.0, 0.3, 1.0)
	if action == "heal" or amount > 13.0 or warded:
		action = ""
		chain = 0
		chain_time = 0.0
		buffer_time = 0.0
		windup = 0.0
		swing_clock = 0.0
		bite_lag = 0.0
		recovery = maxf(recovery, 0.24)
		# Knock the sword aside from wherever the swing had reached.
		reel_from = blade.transform
		reel_clock = 0.0
		reel_power = strength
	var side := sin(bearing)
	if blocked:
		explorer.jolt(Vector3(0.7, 0, -0.5 * side))
	else:
		explorer.jolt(Vector3(1.9 * cos(bearing), 1.5 * side, 2.6 * (side if absf(side) > 0.3 else 0.55)) * strength)
		arena.sound.play_effect("hurt", null, -4.0, randf_range(0.94, 1.05))
	explorer.velocity += push * (1.4 if blocked else 3.6 * strength)
	arena.hurt(health == 0.0, bearing, strength, blocked or warded)

func _shield_face() -> Vector3:
	return explorer.camera.to_global(Vector3(-0.26, -0.20, -0.85))

func rest() -> void:
	health = MAX_HEALTH
	flasks = flask_limit()
	charges = 3
	explorer.restore_stamina()

func _physics_process(delta: float) -> void:
	parry = maxf(0.0, parry - delta)
	riposte = maxf(0.0, riposte - delta)
	explorer.pace = 1.1 if wears("pilgrims_nail") else 1.0
	explorer.regeneration = 1.4 if knows("long_breath") else 1.0
	if held != arena.state.progress.equipped:
		_take_up(arena.state.progress.equipped)
	parry_delay = maxf(0.0, parry_delay - delta)
	recovery = maxf(0.0, recovery - delta)
	buffer_time = maxf(0.0, buffer_time - delta)
	chain_time = maxf(0.0, chain_time - delta)
	if windup > 0.0 or recovery > 0.0:
		chain_time = CHAIN_TIME
	elif buffer_time > 0.0 and dodge_time <= delta:
		dodge_time = 0.0
		request(buffered)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	dodge_time = maxf(0.0, dodge_time - delta)
	if dodge_time == 0.0:
		explorer.burst = Vector3.ZERO
	if windup > 0.0:
		var before := windup
		windup = maxf(0.0, windup - delta)
		# The air moves ahead of the edge, so the rush peaks as the blow lands.
		if action in ["light", "heavy"] and before > SWING_LEAD and windup <= SWING_LEAD:
			arena.player_effect("swing")
		if windup == 0.0:
			_release()
	var guarding: bool = explorer.guarding and windup == 0.0 and dodge_time == 0.0
	blade.visible = not arena.state.progress.equipped.is_empty()
	shield.visible = guarding
	shield_shock = move_toward(shield_shock, 0.0, delta * 4.5)
	# A block drives the shield back. A perfect guard punches it forward.
	shield.position = Vector3(-0.48, -0.39 if guarding else -0.68, -0.62) + Vector3(
		0.05 * absf(shield_shock), 0.10 * maxf(0.0, -shield_shock) - 0.07 * maxf(0.0, shield_shock), 0.17 * shield_shock)
	shield.rotation = Vector3(0.30, 0, 0.24) * shield_shock
	_pose_blade(delta, guarding)

func _pose_blade(delta: float, guarding: bool) -> void:
	var rest := Motion.carry(explorer.head.rotation.x, explorer.camera.position)
	var pose := rest
	if swing_clock > 0.0:
		swing_clock = maxf(0.0, swing_clock - delta)
		if bite_time > 0.0:
			bite_time -= delta
			bite_lag += delta * 0.92
		else:
			bite_lag = move_toward(bite_lag, 0.0, delta * 0.55)
		var elapsed := maxf(0.0, swing_duration - swing_clock - bite_lag)
		var impact := swing_windup
		if thrusting:
			pose = Motion.thrust(rest, elapsed, impact, swing_duration)
		elif swing_kind == "light" and chain == 2:
			pose = Motion.backhand(rest, elapsed, impact, swing_duration)
		else:
			pose = Motion.slash(rest, elapsed, impact, swing_duration, swing_kind == "heavy")
	else:
		bite_lag = 0.0
	if reel_clock < REEL_TIME:
		reel_clock += delta
		if swing_clock == 0.0:
			pose = Motion.reel(rest, reel_from, reel_clock / REEL_TIME, reel_power)
	if guarding or dodge_time > 0.0:
		pose.origin.y -= 0.24
	blade.transform = pose
	sleeve.transform = Motion.sleeve(pose)
	_clear_weapon_from_wall()
	sleeve.visible = blade.visible

func _clear_weapon_from_wall() -> void:
	# Scale the pose about the eye so the whole silhouette stays on our side of stone.
	blade_mount.scale = Vector3.ONE
	if not blade.visible:
		return
	var eye: Vector3 = explorer.camera.global_position
	var space: PhysicsDirectSpaceState3D = explorer.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(eye, eye, 1, [explorer.get_rid()])
	var clearance := 1.0
	for sample: Vector3 in [Vector3(0, Armory.length(held), 0), Vector3(-0.08, 0.48, 0),
			Vector3(0.08, 0.48, 0), Vector3(-0.18, 0, 0), Vector3(0.18, 0, 0),
			Vector3(0, -0.31, 0), Vector3(0, -0.14, 0.08)]:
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
	arena.player_hit(move, attack)
	if move == "heavy" and attack.get("wave", false):
		var aim: Vector3 = -explorer.head.global_basis.z
		for side in [-0.16, 0.0, 0.16]:
			arena.throw_ember(explorer.head.global_position + aim * 0.7 - Vector3.UP * 0.2,
				aim.rotated(Vector3.UP, side) * 12.0, 12.0, null)
