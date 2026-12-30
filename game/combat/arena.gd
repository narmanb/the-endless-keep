extends Node3D

signal reported(text: String)
signal player_hurt(dead: bool, bearing: float, strength: float, blocked: bool)

const Expedition = preload("res://game/world/expedition_layout.gd")
const SILENCE_DURATION := 12.0
const SILENCE_COOLDOWN := 8.0
const Fixture = preload("res://game/world/fixture.gd")
const Journal = preload("res://game/progression/journal.gd")
const Creature = preload("res://game/combat/creature.gd")
const Fighter = preload("res://game/combat/fighter.gd")
const Encounters = preload("res://game/combat/encounters.gd")
const Foley = preload("res://game/combat/foley.gd")
const Impact = preload("res://game/combat/impact.gd")
const Ember = preload("res://game/combat/ember.gd")
const Trap = preload("res://game/combat/floor_trap.gd")
const Models = preload("res://game/art/combat_models.gd")

var world: Node3D
var explorer: CharacterBody3D
var fighter: Fighter
var sound: Foley
var impact: Impact
var state: Dictionary
var room_id := ""
var creatures: Array[Creature] = []
var placed := {}
var check_timer := 0.0
var splash_timer := 0.0
var tracked: Creature
var silence_remaining := 0.0
var silence_cooldown := 0.0
var keep_action_sounds := false

func _ready() -> void:
	sound = Foley.new()
	add_child(sound)
	sound.start_air(int(state.seed))
	impact = Impact.new()
	add_child(impact)
	fighter = Fighter.new()
	fighter.arena = self
	fighter.explorer = explorer
	explorer.attack_requested.connect(fighter.request.bind("light"))
	explorer.guard_changed.connect(fighter.guard_started)
	explorer.add_child(fighter)
	fighter.health = state.combat.health
	fighter.flasks = int(state.combat.flasks)
	fighter.charges = int(state.combat.charges)
	if not world.legacy:
		var trap := Trap.new()
		trap.arena = self
		world.room_groups.hoist.add_child(trap)
		trap.position = Vector3(0, 0.02, 0.64)

	for id: String in state.defeated:
		if not state.progress.claims.has(id):
			_drop(id)

func _drop(id: String) -> void:
	var room: String = id.get_slice("/", 0)
	var amount := Journal.reward(int(state.seed), id, depth())
	amount = roundi(amount * Encounters.ELITES.get(Encounters.elite(id, state), {}).get("marks", 1.0))
	if state.progress.get("charm", "") == "gravediggers_coin":
		amount = roundi(amount * 1.34)
	if amount == 0 or not world.room_groups.has(room):
		return
	var group: Node3D = world.room_groups[room]
	var drop := Fixture.new()
	drop.caption = "Collect %d ember marks" % amount
	drop.id = id
	var spread: Vector2 = {"scavenger": Vector2(-1.03, 0.48), "hound": Vector2(-1.03, 1.1),
		"acolyte": Vector2(1.08, 1.1)}.get(id.get_slice("/", 1), Vector2(1.08, 0.48))
	drop.position = Vector3(spread.x, 0.58, world.rooms_by_id[room].center_z + spread.y)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.36, 0.44, 0.36)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	drop.add_child(collider)
	drop.collision_layer = 8
	Models.taper(drop, Vector3.ZERO, 0.15, 0.11, 0.19, Models.GOLD, 6)
	Models.box(drop, Vector3(0, 0.09, 0), Vector3(0.22, 0.03, 0.21), Models.FIRE)
	group.add_child(drop)
	world.fixtures["loot/" + id] = drop
	drop.used.connect(func(fixture):
		if state.progress.claims.has(id):
			return
		state.progress.claims.append(id)
		state.progress.marks += amount
		fixture.consume()
		report("Recovered %d ember marks." % amount))

func _physics_process(delta: float) -> void:
	if silence_remaining > 0.0:
		silence_remaining = maxf(0.0, silence_remaining - delta)
		if silence_remaining == 0.0:
			silence_cooldown = SILENCE_COOLDOWN
	else:
		silence_cooldown = maxf(0.0, silence_cooldown - delta)
	room_id = world.room_at(explorer.global_position)
	sound.atmosphere(delta, room_id, world.room_center(room_id) if not room_id.is_empty() else Vector3.ZERO)
	splash_timer -= delta
	check_timer -= delta
	if check_timer > 0.0 or room_id.is_empty():
		return
	check_timer = 0.26
	_spawn_room(room_id)
	# Populate open neighbors before the player walks through the arch.
	for link: Dictionary in world.links:
		if not link.gate.is_empty() and not state.doors.has(link.gate):
			continue
		if link.a == room_id:
			_spawn_room(link.b)
		elif link.b == room_id:
			_spawn_room(link.a)
	var speed := Vector2(explorer.velocity.x, explorer.velocity.z).length()
	if room_id in ["font", "nave", "apse"]:
		if speed > 0.6 and not explorer.guarding and splash_timer <= 0.0:
			splash_timer = 0.47
			player_effect("splash", explorer.global_position)
			noise(explorer.global_position, 16.0)
	elif speed > 0.6:
		noise(explorer.global_position, 8.9 if speed > 4.3 else 2.7)

func _spawn_room(room_key: String) -> void:
	var room: Dictionary = world.rooms_by_id[room_key]
	var progressed: bool = state.items.has("barracks_oath_token")
	if room_key == "ward" and not state.items.has("sentry_pay"):
		return
	var roster := Encounters.roster(room, progressed, int(state.progress.musters) + depth() * 2, int(state.seed))
	for index in roster.size():
		var type: String = roster[index]
		var id := "%s/%s" % [room_key, type]
		if not placed.has(id) and not state.defeated.has(id):
			_try_spawn(room, type, id, index)

func depth() -> int:
	return int(state.progress.get("depth", 0))

func _try_spawn(room: Dictionary, type: String, id: String, slot: int) -> void:
	var group: Node3D = world.room_groups[room.id]
	var distance_from_center: float = minf(room.size.x * 0.29, 2.45)
	var offsets: Array[Vector2] = [
		Vector2(-distance_from_center, -2.5), Vector2(distance_from_center, -2.5),
		Vector2(-distance_from_center, 2.5), Vector2(distance_from_center, 2.5),
		Vector2(0, -room.size.z / 2 + 1.15), Vector2(0, room.size.z / 2 - 1.15),
		Vector2(distance_from_center, 0), Vector2(-distance_from_center, 0),
	]
	if type in ["chorister", "censor"] and room.id in ["nave", "stacks"]:
		offsets.push_front(Vector2(-1.65, -1.45))
	var capsule := CapsuleShape3D.new()
	var stats: Dictionary = Encounters.TYPES[type]
	capsule.radius = 0.26 * stats.size + 0.09
	capsule.height = 1.84 * stats.size
	for index in offsets.size():
		var offset := offsets[(index + slot * 3) % offsets.size()]
		var point := group.to_global(Vector3(offset.x, 0.08, room.center_z + offset.y))
		var spacing := 3.6 if stats.get("boss", false) else 3.0
		if explorer.global_position.distance_to(point) < spacing:
			continue
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.transform.origin = point + Vector3.UP * (capsule.height * 0.5)
		query.collision_mask = 1 | Creature.LAYER
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			continue
		if creatures.any(func(other): return is_instance_valid(other) and other.global_position.distance_to(point) < 1.4):
			continue
		var foe := Creature.new()
		foe.arena = self
		foe.room_id = room.id
		foe.id = id
		foe.type = type
		foe.position = to_local(point)
		foe.rotation.y = group.global_rotation.y + (PI if offset.y < 0 else 0.0)
		add_child(foe)
		creatures.append(foe)
		placed[id] = true
		return

func warning(foe: Creature) -> void:
	tracked = foe
	# Pitch tells you what is about to strike before you turn round.
	sound.play_effect("tell", foe.global_position, -10.0, {"hound": 1.75, "acolyte": 1.35, "brute": 0.58, "king": 0.5}.get(foe.type, 1.0))

func enemy_hit(foe: Creature) -> void:
	tracked = foe
	fighter.receive(foe.power(), foe.global_position, foe)

# Bolts leave the raised hand and fly at the chest. They do not lead a runner.
func cast(foe: Creature, count: int) -> void:
	sound.play_effect("cast", foe.global_position, -6.0, 0.8)
	var from: Vector3 = foe.global_position + Vector3.UP * 1.45 * foe.stats.size + foe.locked_heading * (foe.radius + 0.25)
	var chest: Vector3 = explorer.global_position + Vector3.UP * 1.15
	var aim: Vector3 = from.direction_to(chest)
	for i in count:
		throw_ember(from, aim.rotated(Vector3.UP, (i - (count - 1) * 0.5) * 0.21) * 7.4, foe.power(), foe)

func throw_ember(from: Vector3, velocity: Vector3, amount: float, caster: Node3D) -> void:
	var ember := Ember.new()
	ember.arena = self
	ember.caster = caster
	ember.hostile = caster != null
	ember.damage = amount
	ember.velocity = velocity
	add_child(ember)
	ember.global_position = from
	ember._face()

# A slam shakes the floor all round. No shield stops it.
func slam(foe: Creature, caught: bool) -> void:
	tracked = foe
	impact.shockwave(foe.global_position, foe.stats.reach)
	sound.play_effect("trap", foe.global_position, -3.0, 0.8)
	sound.play_effect("thud", foe.global_position, 0.0, 0.7)
	var away := foe.global_position.distance_to(explorer.global_position)
	if away < 8.0:
		explorer.jolt(Vector3(1.1, 0, 0.5) * (1.0 - away / 8.0))
	if caught:
		fighter.receive(foe.power(), foe.global_position)

func summon(foe: Creature) -> void:
	report("The King calls his hounds.")
	sound.play_effect("tell", foe.global_position, -2.0, 0.6)
	var id := foe.room_id + "/hound"
	if not placed.has(id):
		_try_spawn(world.rooms_by_id[foe.room_id], "hound", id, 0)

func defeated(foe: Creature) -> void:
	creatures.erase(foe)
	if tracked == foe:
		tracked = null
	if not state.defeated.has(foe.id):
		state.defeated.append(foe.id)
		_drop(foe.id)
	sound.play_effect("fall", foe.global_position, -5.0, 0.72 if foe.stats.get("boss", false) else randf_range(0.94, 1.08))
	if foe.type == "keeper":
		report("The Warden has fallen. Claim the Oath Token.")
	elif foe.type == "king":
		report("The King’s fire goes out. Take his crown.")
	fighter.felled()

func invoke_silence() -> void:
	if not state.items.has(Expedition.SILENCE):
		return
	if silence_remaining > 0.0 or silence_cooldown > 0.0:
		return
	# A bolt spends its charge on release. Keep that charge reserved while casting.
	if fighter.charges <= int(fighter.action == "spell"):
		report("Silence needs one bolt charge. Rest at Last Hearth to refill.")
		return
	fighter.charges -= 1
	silence_remaining = SILENCE_DURATION
	report("")

func player_effect(id: String, point: Variant = null) -> void:
	if silence_remaining == 0.0 or keep_action_sounds:
		sound.play_effect(id, point)

func noise(at: Vector3, reach: float) -> void:
	if silence_remaining > 0.0:
		return
	for foe in creatures:
		if is_instance_valid(foe) and foe.room_id == room_id and clear_line(at + Vector3.UP, foe.point(), explorer, foe):
			foe.hears(at, reach)

func player_hit(move: String, attack: Dictionary) -> void:
	var eye: Vector3 = explorer.camera.global_position
	# The head holds the true aim while the camera shakes.
	var aim: Vector3 = -explorer.head.global_basis.z
	var target: Creature
	var best: float = attack.reach
	for foe in creatures:
		if not is_instance_valid(foe) or foe.behavior == "dead":
			continue
		var offset := foe.point() - eye
		var range_to := offset.length()
		var arc := 0.982 if move == "spell" else (0.72 if move == "heavy" else 0.80)
		if attack.get("thrust", false):
			arc = 0.965
		if range_to <= best and aim.dot(offset.normalized()) >= arc and clear_line(eye, foe.point(), explorer, foe):
			best = range_to
			target = foe
	if move == "spell":
		var end := target.point() if target else _ray_end(eye, eye + aim * attack.reach)
		_spell_trace(eye - Vector3.UP * 0.12, end)
	if target:
		tracked = target
		_land(target, move, attack, eye, aim)

# Contact is shown on the enemy and felt in the sword and view. No text.
func _land(target: Creature, move: String, attack: Dictionary, eye: Vector3, aim: Vector3) -> void:
	var heavy: bool = move == "heavy" or attack.get("finisher", false)
	var thrust: bool = attack.get("thrust", false)
	var steel: bool = target.armored() and not attack.get("pierce", false)
	var away := aim
	away.y = 0.0
	away = away.normalized()
	# Put the mark where the aim crosses the body, kept within its silhouette.
	var center := target.point()
	var at := eye + aim * maxf(0.4, eye.distance_to(center) - target.radius)
	var drift := at - (center - away * target.radius)
	at = center - away * (target.radius + 0.05) + Vector3(drift.x, 0, drift.z).limit_length(target.radius * 0.7)
	at.y = center.y + clampf(drift.y, -0.45, 0.30) * target.stats.size
	var push := 4.2 if heavy else (3.0 if thrust else (2.2 if move == "spell" else 1.7))
	var opened := target.behavior in ["recover", "stagger"]
	target.damage(attack.hit * fighter.edge(opened, move), move == "heavy" and not target.poised(), away * push, attack.get("pierce", false))
	var kind := "bolt" if move == "spell" else ("steel" if steel else "flesh")
	var cut: Variant = null
	if move != "spell" and not thrust:
		cut = 0.83 if move == "heavy" else 0.64
	impact.strike(at, away, kind, heavy, cut)
	var level := -2.0 if heavy else -5.0
	sound.play_effect("clang" if steel else "cut", at, level, randf_range(0.93, 1.07) * (0.82 if heavy else 1.0))
	if heavy:
		sound.play_effect("thud", at, -3.0, randf_range(0.95, 1.05))
	if move != "spell":
		fighter.bite(heavy)

func clear_line(from: Vector3, to: Vector3, source: CollisionObject3D, target: CollisionObject3D = null) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | Creature.LAYER, [source.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == target

func _ray_end(from: Vector3, to: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | Creature.LAYER, [explorer.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("position", to)

func inside_room(foe: Creature, point: Vector3) -> bool:
	var room: Dictionary = world.rooms_by_id[foe.room_id]
	var local: Vector3 = world.room_groups[foe.room_id].to_local(point)
	return absf(local.x) <= room.size.x * 0.5 - 0.56 and absf(local.z - room.center_z) <= room.size.z * 0.5 - 0.62

func bounded_step(foe: Creature, destination: Vector3) -> Vector3:
	var room: Dictionary = world.rooms_by_id[foe.room_id]
	var group: Node3D = world.room_groups[foe.room_id]
	var local := group.to_local(destination)
	var width: float = room.size.x * 0.5 - 0.56
	var depth: float = room.size.z * 0.5 - 0.62
	local.x = clampf(local.x, -width, width)
	local.z = clampf(local.z, room.center_z - depth, room.center_z + depth)
	local.y = 0.0
	var end := group.to_global(local)
	var from := foe.global_position + Vector3.UP * 0.83
	if clear_line(from, end + Vector3.UP * 0.83, foe, explorer):
		return end
	# Local detours stay in the room. Test the center aisle and both flanks
	# before following the nearest clear leg toward the destination.
	var best := INF
	var step := foe.global_position
	for offset: Vector2 in [Vector2.ZERO, Vector2(-width * 0.76, -depth * 0.69),
			Vector2(width * 0.76, -depth * 0.69), Vector2(-width * 0.76, depth * 0.69),
			Vector2(width * 0.76, depth * 0.69)]:
		var point := group.to_global(Vector3(offset.x, 0, room.center_z + offset.y))
		var leg := point.distance_to(foe.global_position)
		if leg < 0.72:
			continue
		var score := leg + end.distance_to(point)
		if score < best and clear_line(from, point + Vector3.UP * 0.83, foe):
			best = score
			step = point
	return step

func patrol_offset(room: String, time: float) -> Vector3:
	return world.room_groups[room].global_basis * Vector3(sin(time * 0.94) * 1.1, 0, cos(time * 0.68) * 0.52)

func _spell_trace(from: Vector3, to: Vector3) -> void:
	var effect := Models.box(self, to_local((from + to) * 0.5), Vector3(0.061, 0.061, from.distance_to(to)), Models.MOON)
	if from.distance_squared_to(to) > 0.0001:
		effect.look_at(to)
	var fade := create_tween()
	fade.tween_property(effect, "scale:x", 0.0, 0.13)
	fade.parallel().tween_property(effect, "scale:y", 0.0, 0.13)
	fade.tween_callback(effect.queue_free)

func report(message: String) -> void:
	reported.emit(message)

func hurt(dead: bool, bearing := 0.0, strength := 1.0, blocked := false) -> void:
	player_hurt.emit(dead, bearing, strength, blocked)
