extends "res://tests/combat.gd"

# Later enemies, weapons and lessons. On a display, --capture writes
# portraits to user://garrison/.
const Armory = preload("res://game/art/armory.gd")
var capture := false

func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute("user://garrison")
	# Skip undrawn frames. Valid only with --fixed-fps and no GPU particles.
	RenderingServer.render_loop_enabled = not capture
	_launch()
	keep.ui.default_focus.pressed.emit()
	await _ticks(4)
	keep.state.doors.append("barracks_gate")
	var arena: Node3D = keep.combat
	var fighter: Node = arena.fighter
	var marks: int = keep.state.progress.marks

	var acolyte := await _summon("acolyte", "crossing")
	_stage(acolyte, Vector3(0, 0, 3.4))
	await _portrait(acolyte, "acolyte")
	_stage(acolyte, Vector3(0, 0, 3.4))
	_provoke(acolyte, "bolt")
	await _ticks(58)
	_check(_embers().size() == 1, "acolyte throws a visible bolt")
	await _portrait(null, "bolt")
	await _ticks(45)
	_check(fighter.health == 82.0, "an unguarded bolt wounds the player")
	fighter.rest()
	var before: float = acolyte.health
	_stage(acolyte, Vector3(0, 0, 3.4))
	_provoke(acolyte, "bolt")
	keep.player.guarding = true
	for frame in 110:
		await _ticks(1)
		keep.player.guarding = true
		fighter.parry = 0.1
		if acolyte.health < before:
			break
	_check(fighter.health == 100.0 and acolyte.health < before, "a perfect guard turns the bolt back on its caster")
	keep.player.guarding = false
	await _ticks(20)
	_stage(acolyte, Vector3(0, 0, 3.4))
	arena.throw_ember(keep.player.global_position + keep.player.global_basis * Vector3(0, 1.2, -2.0),
		keep.player.global_basis.z * 7.4, 18.0, acolyte)
	for frame in 30:
		fighter.dodge_time = 0.2
		await _ticks(1)
	_check(fighter.health == 100.0, "a dodge lets the bolt pass")
	_dismiss(acolyte)
	fighter.dodge_time = 0.0

	var hound := await _summon("hound", "crossing")
	_stage(hound, Vector3(0, 0, 3.2))
	await _portrait(hound, "hound")
	_stage(hound, Vector3(0, 0, 3.6))
	_provoke(hound, "leap")
	await _ticks(34)
	_check(fighter.health == 100.0, "hound coils before it springs")
	await _ticks(30)
	_check(fighter.health < 100.0, "hound leap closes the gap")
	fighter.rest()
	fighter.hurt_cooldown = 0.0
	_stage(hound, Vector3(0, 0, 3.6))
	_provoke(hound, "leap")
	await _ticks(28)
	keep.player.global_position += keep.player.global_basis.x * 1.6
	await _ticks(34)
	_check(fighter.health == 100.0, "stepping aside late beats the leap")
	_dismiss(hound)

	var brute := await _summon("brute", "crossing")
	_stage(brute, Vector3(0, 0, 3.6))
	await _portrait(brute, "brute")
	_stage(brute, Vector3(0, 0, 2.0))
	_provoke(brute, "slam")
	await _ticks(20)
	_check(brute.alert.visible, "slam draws its reach on the floor")
	brute.damage(10.0, not brute.poised(), Vector3.ZERO)
	_check(brute.behavior == "windup", "a heavy blow does not stop a slam")
	await _portrait(null, "slam")
	keep.player.guarding = true
	for frame in 60:
		keep.player.guarding = true
		await _ticks(1)
	keep.player.guarding = false
	_check(fighter.health == 60.0, "no shield stops a slam")
	fighter.rest()
	fighter.hurt_cooldown = 0.0
	_stage(brute, Vector3(0, 0, 3.2))
	_provoke(brute, "slam")
	await _ticks(82)
	_check(fighter.health == 100.0, "outside the ring is safe")

	# Weapons.
	_stage(brute, Vector3(0, 0, 1.9))
	for item: String in Journal.GEAR:
		if not keep.state.progress.gear.has(item):
			keep.state.progress.gear.append(item)
		keep.state.progress.equipped = item
		await _ticks(40)
		_check(fighter.held == item and fighter.blade.get_child_count() > 4, item + " is in hand")
		await _portrait(null, "held-" + item)
		brute.health = brute.stats.health
		brute.behavior = "pursue"
		brute.timer = 0.0
		_stage(brute, Vector3(0, 0, 1.9))
		brute.behavior = "windup"
		brute.attack_duration = 9.0
		brute.timer = 9.0
		fighter.recovery = 0.0
		keep.player.restore_stamina()
		fighter.request("light")
		await _ticks(12)
		await _portrait(null, "swing-" + item)
		await _ticks(24)
		var expected: float = (35.0 + Journal.GEAR[item].get("hit", 0)) * (1.0 if item == "gallows_maul" else 0.85)
		_check(is_equal_approx(brute.stats.health - brute.health, expected), "%s deals %.1f" % [item, expected])
		await _ticks(50)
	keep.player.restore_stamina()
	brute.health = brute.stats.health
	fighter.request("heavy")
	await _ticks(34)
	_check(_embers().size() > 0, "a heavy Kingsbrand strike throws fire")
	await _ticks(60)

	# Lessons.
	keep.state.progress.rescued.append("iven")
	for perk: String in Journal.PERKS:
		keep.state.progress.marks = 100
		var failure: String = Journal.change(keep.state.progress, "learn", perk, true)
		_check(failure.is_empty() and keep.state.progress.marks == 100 - Journal.PERKS[perk].price, "Iven teaches " + perk)
	_check(not Journal.change(keep.state.progress, "learn", "riposte", true).is_empty(), "a lesson is sold once")
	fighter.rest()
	_check(fighter.flasks == 3 and keep.store.write(keep._checkpoint("hearth")) == OK and
		keep.store.read().combat.flasks == 3, "a third draught survives a checkpoint")
	_stage(brute, Vector3(0, 0, 1.9))
	fighter.hurt_cooldown = 0.0
	fighter.recovery = 0.0
	fighter.request("light")
	await _ticks(6)
	fighter.receive(40.0, brute.global_position, brute)
	_check(fighter.health == 80.0 and fighter.windup == 0.0, "Sword Ward halves a blow taken mid-swing")
	await _ticks(40)
	fighter.hurt_cooldown = 0.0
	fighter.receive(40.0, brute.global_position, brute)
	_check(fighter.health == 40.0, "Sword Ward needs a swing in progress")
	fighter.riposte = 1.0
	_check(is_equal_approx(fighter.edge(false, "light"), 2.0) and is_equal_approx(fighter.edge(true, "light"), 1.35),
		"Riposte doubles one strike and Opportunist rewards an opening")
	fighter.health = 40.0
	brute.damage(9999.0, false)
	_check(fighter.health == 48.0, "Ember Thirst heals on a kill")

	# Garrison rules.
	var room: Dictionary = keep.world.rooms_by_id.crossing
	_check(Encounters.roster(room, false) == Encounters.roster(room, true).slice(0, 1), "first visit keeps the authored foe")
	var seen := {}
	for salt in 40:
		var team := Encounters.roster(room, false, 2, salt)
		_check(team.size() in [1, 2], "a rallied room holds one or two foes") if team.size() not in [1, 2] else null
		seen[str(team)] = true
	_check(seen.size() >= 4, "rallies change who holds a room")
	_check(Encounters.strength("guard", 2).health > 78 and Encounters.TYPES.guard.health == 78, "depth hardens a copy of the stats")
	_check(Journal.reward(1, "a/guard", 2) > Journal.reward(1, "a/guard"), "deeper foes pay more")
	_check(marks >= 0, "journal intact")
	_finish()

func _summon(type: String, room_id: String) -> CharacterBody3D:
	var arena: Node3D = keep.combat
	var group: Node3D = keep.world.room_groups[room_id]
	_place(group.to_global(Vector3(0, 0, 3.2)))
	arena.placed[room_id + "/guard"] = true
	await _ticks(2)
	arena._try_spawn(keep.world.rooms_by_id[room_id], type, room_id + "/" + type, 0)
	for foe in arena.creatures:
		if foe.type == type and foe.room_id == room_id:
			return foe
	_check(false, type + " found no room to spawn")
	return null

func _provoke(foe: CharacterBody3D, move: String) -> void:
	keep.combat.fighter.hurt_cooldown = 0.0
	var heading := foe.global_position.direction_to(keep.player.global_position)
	heading.y = 0.0
	foe._begin_attack(heading.normalized(), move)

func _embers() -> Array:
	return keep.combat.get_children().filter(func(n): return n.get_script() == keep.combat.Ember and not n.is_queued_for_deletion())

func _dismiss(foe: CharacterBody3D) -> void:
	keep.combat.creatures.erase(foe)
	foe.queue_free()

func _portrait(foe: CharacterBody3D, label: String) -> void:
	if not capture:
		return
	if foe:
		foe.look_at(Vector3(keep.player.global_position.x, foe.global_position.y, keep.player.global_position.z))
		await _ticks(3)
	RenderingServer.render_loop_enabled = true
	for frame in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://garrison/%s.png" % label)
	RenderingServer.render_loop_enabled = false
