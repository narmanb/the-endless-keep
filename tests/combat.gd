extends Node

const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")
const Encounters = preload("res://game/combat/encounters.gd")

var keep: Node
var save_path := "user://combat-check-%d.json" % OS.get_process_id()
var prefs_path := "user://combat-pref-%d.json" % OS.get_process_id()
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	keep = Game.instantiate()
	keep.store = Store.new(save_path)
	keep.preferences_path = prefs_path
	add_child(keep)
	keep.ui.default_focus.pressed.emit()
	await _ticks(4)
	_check(is_instance_valid(keep.combat), "new expedition enables combat")
	_check(keep.combat.creatures.is_empty(), "sanctuary has no hostile spawns")
	var tender: Node3D = keep.world.fixtures.hearth_tender
	_place(tender.global_position + Vector3(-1.2, 0.0, 1.0))
	_aim(tender.global_position)
	await _ticks(3)
	await _key(KEY_E)
	_check(keep.ui.notice.text.contains("Iron Key"), "non-hostile hearth tender offers a route hint")

	var gate: Node3D = keep.world.fixtures.barracks_gate
	_place(gate.global_position + Vector3.BACK * 1.3)
	_aim(gate.global_position)
	await _ticks(3)
	await _key(KEY_E)
	_check(keep.state.doors.has("barracks_gate"), "gate opens before encounters load")

	var arena: Node3D = keep.combat
	var fighter: Node = arena.fighter
	var foe: CharacterBody3D = await _enter("gatehouse", "guard")
	if not foe:
		_finish()
		return
	_check(foe.position.distance_to(keep.player.position) >= 2.5, "guard spawns outside immediate melee distance")
	_stage(foe, Vector3(0, 0, 1.72))
	await _ticks(3)
	foe.behavior = "patrol"
	await _ticks(3)
	_check(foe.behavior == "windup", "guard detects a nearby player and starts a readable attack")
	foe.behavior = "recover"
	foe.timer = 3.0
	var start_health: float = foe.health
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	Input.parse_input_event(mouse)
	await _ticks(12)
	_check(foe.health < start_health and keep.player.stamina < 100.0, "mouse light strike damages guard and costs stamina")
	await _ticks(32)

	_stage(foe, Vector3(0, 0, 1.65))
	foe._begin_attack(foe.global_position.direction_to(keep.player.global_position))
	await _ticks(42)
	await _key(KEY_Q, true)
	await _ticks(7)
	_check(fighter.health == 100.0, "windup deals zero damage before its strike")
	await _ticks(5)
	_check(foe.behavior == "stagger" and fighter.health == 100.0, "late guard parries and interrupts guard")
	await _key(KEY_Q, false)
	await _ticks(65)

	_stage(foe, Vector3(0, 0, 1.67))
	await _key(KEY_Q, true)
	foe._begin_attack(foe.global_position.direction_to(keep.player.global_position))
	await _ticks(53)
	_check(fighter.health < 100.0 and fighter.health > 88.0, "early guard reduces damage at a stamina cost")
	await _key(KEY_Q, false)
	await _ticks(30)

	_stage(foe, Vector3(0, 0, 1.72))
	foe._begin_attack(foe.global_position.direction_to(keep.player.global_position))
	await _ticks(43)
	await _pad(JOY_BUTTON_B)
	var pre_dodge_health: float = fighter.health
	await _ticks(16)
	_check(fighter.health == pre_dodge_health, "controller dodge avoids incoming damage")
	await _ticks(18)

	var spent: int = fighter.flasks
	var wounded: float = fighter.health
	await _key(KEY_H)
	await _ticks(39)
	_check(fighter.health > wounded and fighter.flasks == spent - 1, "draught heals and consumes a limited use")
	await _ticks(25)

	_stage(foe, Vector3(0, 0, 1.75))
	keep.ui.configure(1.0, true)
	await get_tree().process_frame
	var touch_point: Vector2 = keep.ui.touch_buttons.attack.get_global_rect().get_center()
	await _touch_attack(touch_point, true)
	await _ticks(24)
	await _touch_attack(touch_point, false)
	_check(fighter.action == "heavy", "holding touch strike queues the heavy attack")
	await _ticks(28)
	_check(keep.state.defeated.has("gatehouse/guard"), "heavy strike defeats the guard")

	foe = await _enter("cells", "scavenger")
	if not foe:
		_finish()
		return
	_stage(foe, Vector3(0, 0, 3.0))
	await _ticks(4)
	var charges: int = fighter.charges
	await _key(KEY_R)
	await _ticks(21)
	_check(fighter.charges == charges - 1 and keep.state.defeated.has("cells/scavenger"),
		"ember bolt hits beyond melee reach and consumes a charge")
	await _ticks(35)

	var key: Node3D = keep.world.fixtures.iron_key
	var key_group: Node3D = keep.world.room_groups[keep.state.layout.key_room]
	_place(key.global_position + key_group.global_basis.z * 1.25)
	_aim(key.global_position)
	await _ticks(3)
	await _key(KEY_E)
	var iron_gate: Node3D = keep.world.fixtures.iron_gate
	_place(iron_gate.global_position + iron_gate.global_basis.z * 1.25)
	_aim(iron_gate.global_position)
	await _ticks(3)
	await _key(KEY_E)
	_check(keep.state.doors.has("iron_gate"), "equipped test expedition opens the objective route")
	foe = await _enter("cistern", "watcher")
	if not foe:
		_finish()
		return
	_check(foe.stats.windup > 0.8 and foe.stats.reach > 3.0, "watcher uses a slower long-reach tell")
	var room := keep.world.room_center("cistern") as Vector3
	var group: Node3D = keep.world.room_groups.cistern
	var side: Vector3 = group.global_basis.x
	_place(room + side * 6.65)
	foe.global_position = room + side * 4.8
	foe.behavior = "recover"
	foe.timer = 2.0
	_aim(foe.point())
	await _ticks(3)
	var before_wall: float = foe.health
	arena.player_hit("spell", {"reach": 11.0, "hit": 1000.0})
	_check(foe.health == before_wall, "masonry blocks projectile damage")
	_check(not arena.clear_line(foe.point(), keep.player.head.global_position, foe, keep.player),
		"masonry blocks enemy line of sight")

	var trap: Node3D
	for child: Node in keep.world.room_groups.hoist.get_children():
		if child.has_method("_contains"):
			trap = child
			break
	if trap:
		_place(trap.global_position)
		foe.global_position = trap.global_position + Vector3(0, 0, 0.63)
		foe.behavior = "recover"
		foe.timer = 2.0
		var trap_before: float = fighter.health
		await _ticks(21)
		_check(trap.cycle == "warning" and fighter.health == trap_before, "floor trap telegraphs first")
		await _ticks(26)
		_check(fighter.health < trap_before and foe.health < before_wall, "floor trap affects player and creature")
	else:
		_check(false, "hoist floor trap is present")
	await _ticks(24)
	fighter.rest()
	foe = await _enter("watch_post", "keeper")
	if not foe:
		_finish()
		return
	var token: Node3D = keep.world.fixtures.barracks_oath_token
	token.interact()
	_check(not keep.state.items.has("barracks_oath_token"), "live warden guards the objective")
	_stage(foe, Vector3(0, 0, 2.46))
	foe._begin_attack(foe.global_position.direction_to(keep.player.global_position))
	await _ticks(25)
	if "--capture-combat" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://combat-smoke.png")
	_stage(foe, Vector3(0, 0, 2.05))
	for attack_index in 3:
		await _key(KEY_F)
		await _ticks(25)
		if attack_index < 2:
			await _ticks(34)
			_stage(foe, Vector3(0, 0, 2.05))
			fighter.explorer.restore_stamina()
	_check(keep.state.defeated.has(Encounters.KEEPER_ID), "heavy strikes during recovery defeat mini-boss")
	token.interact()
	_check(keep.state.items.has("barracks_oath_token"), "defeated warden releases objective")

	var watch: Node3D = keep.world.fixtures.watch_post
	_place(keep.world.room_center("watch_post"))
	_aim(watch.global_position)
	await _ticks(3)
	await _key(KEY_E)
	var committed: Dictionary = keep.store.read()
	_check(committed.checkpoint == "watch_post" and committed.defeated.has(Encounters.KEEPER_ID),
		"checkpoint records the defeated Warden")

	fighter.hurt_cooldown = 0.0
	fighter.receive(1000.0, keep.player.global_position)
	_check(keep.page == "fallen", "lethal damage opens checkpoint recovery")
	keep.ui.default_focus.pressed.emit()
	_check(keep.page == "" and keep.combat.fighter.health == 100.0, "death resumes last checkpoint")
	await _ticks(24)
	_check(keep.state.items.has("barracks_oath_token") and not keep.combat.placed.has(Encounters.KEEPER_ID),
		"reloaded objective and defeated Warden stay resolved")
	_finish()

func _enter(room_id: String, type: String) -> CharacterBody3D:
	var group: Node3D = keep.world.room_groups[room_id]
	var room: Dictionary = keep.world.rooms_by_id[room_id]
	_place(group.to_global(Vector3(0, 0, room.center_z + room.size.z * 0.5 - 0.7)))
	await _ticks(28)
	for foe in keep.combat.creatures:
		if foe.room_id == room_id and foe.type == type:
			_check(true, "%s spawns in %s" % [type, room_id])
			return foe
	_check(false, "%s failed to spawn in %s" % [type, room_id])
	return null

func _stage(foe: CharacterBody3D, offset: Vector3) -> void:
	var center: Vector3 = keep.world.room_center(foe.room_id)
	var group: Node3D = keep.world.room_groups[foe.room_id]
	foe.global_position = center + group.global_basis * Vector3(0, 0.02, -0.6)
	foe.velocity = Vector3.ZERO
	foe.behavior = "recover"
	foe.timer = 3.0
	_place(foe.global_position + group.global_basis * offset)
	_aim(foe.point())

func _place(point: Vector3) -> void:
	var spawn := point
	spawn.y = 0.03
	keep.player.place(Transform3D(Basis.IDENTITY, spawn))

func _aim(point: Vector3) -> void:
	var offset: Vector3 = point - keep.player.head.global_position
	keep.player.rotation.y = atan2(-offset.x, -offset.z)
	keep.player.head.rotation.x = atan2(offset.y, Vector2(offset.x, offset.z).length())

func _key(code: Key, held: Variant = null) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = held != false
	Input.parse_input_event(key)
	await get_tree().process_frame
	if held == null:
		var up := InputEventKey.new()
		up.physical_keycode = code
		Input.parse_input_event(up)
		await get_tree().process_frame

func _pad(code: JoyButton) -> void:
	var button := InputEventJoypadButton.new()
	button.button_index = code
	button.pressed = true
	Input.parse_input_event(button)
	await get_tree().process_frame
	var up := InputEventJoypadButton.new()
	up.button_index = code
	Input.parse_input_event(up)

func _touch_attack(point: Vector2, pressed: bool) -> void:
	var contact := InputEventScreenTouch.new()
	contact.index = 0
	contact.pressed = pressed
	contact.position = point
	get_viewport().push_input(contact, true)
	await get_tree().process_frame

func _ticks(frames: int) -> void:
	for frame in frames:
		await get_tree().physics_frame

func _check(ok: bool, name_of_check: String) -> void:
	if ok:
		print("PASS  ", name_of_check)
	else:
		printerr("FAIL  ", name_of_check)
		failures += 1

func _finish() -> void:
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(prefs_path)
	print("Combat smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
