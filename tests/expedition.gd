extends "res://tests/smoke.gd"

# Use the navigation driver's movement, rays and input with the regular roster,
# damage, stamina, drops and checkpoints. No staging or fast travel.
var capture := "--capture-route" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"

func _run() -> void:
	keep = Game.instantiate()
	keep.store = Store.new(save_path)
	keep.preferences_path = preferences_path
	add_child(keep)
	if capture:
		keep.preferences.touch = true
		keep.preferences.interface_scale = 1.25
		keep._apply_settings()
		keep._show_page("title")
		await _capture("title")
	keep.ui.default_focus.pressed.emit()
	if capture:
		await _capture("hearth")
	var start := Engine.get_physics_frames()
	var key_room: String = keep.state.layout.key_room
	var junction := "armory" if key_room == "cells" else "cells"
	print("Route ", keep.state.seed, " key in ", key_room, " at ", keep.world.room_center(key_room))
	await _walk(190)
	await _use_fixture("barracks_gate")
	await _follow(["gatehouse"])
	# Retreat alive with loot, rest, and come back through the same gate.
	await _use_fixture("loot/gatehouse/guard")
	await _follow(["hearth"])
	await _use_fixture("hearth")
	_check(keep.store.read().progress.marks > 0, "first retreat saves progress at the shrine")
	await _follow(["gatehouse", junction, "crossing", key_room])
	await _use_fixture("iron_key")
	await _follow(["crossing"])
	await _try_gate("iron_gate", "crossing", "cistern", true)
	await _follow(["cistern", "hoist", "watch_post"])
	_check(keep.state.defeated.has("watch_post/keeper"), "Warden defeated in a live expedition")
	await _use_fixture("loot/watch_post/keeper")
	await _use_fixture("barracks_oath_token")
	await _use_fixture("watch_post")
	_check(keep.store.read().items.has("barracks_oath_token"), "Watch Post saves the recovered oath")
	await _try_gate("return_gate", "watch_post", "ward", true)
	await _follow(["ward", junction, "gatehouse", "hearth"])
	await _use_fixture("hearth")
	await _walk_to(keep.world.room_center("hearth") + Vector3(-1.85, 0, -1.85))
	await _use_fixture("forge")
	keep.ui.command.emit("progress/temper/hearthblade")
	keep.ui.command.emit("back")
	keep.ui.command.emit("title")
	keep.ui.command.emit("continue")
	_check(keep.current_room == "hearth" and keep.state.progress.ranks.get("hearthblade") == 1 and
		keep.state.doors.has("return_gate"), "shortcut, return and forge upgrade survive Continue")
	print("Route frames ", Engine.get_physics_frames() - start, ", marks ", keep.state.progress.marks,
		", defeated ", keep.state.defeated)
	var old_layout: Dictionary = keep.state.layout
	keep.ui.command.emit("title")
	keep.ui.command.emit("new")
	_check(keep.page == "confirm_new" and keep.store.read().layout == old_layout,
		"opening route selection protects the checkpoint")
	keep.ui.command.emit("reroll")
	_check(keep.state.layout != old_layout and keep.store.read().layout == keep.state.layout,
		"choosing a different route starts and saves a distinct expedition")
	DirAccess.remove_absolute(save_path)
	print("Expedition failures: ", failures)
	get_tree().quit(1 if failures else 0)

func _use_fixture(id: String) -> void:
	if not keep.world.fixtures.has(id):
		_check(false, "missing " + id)
		return
	var fixture: Node3D = keep.world.fixtures[id]
	await _aim_at(fixture)
	_check(keep.player.target() == fixture, "target " + id)
	await _key(KEY_E)

func _walk_to(destination: Vector3) -> void:
	# At the threshold, engage enemies along the intended route before moving on.
	await _physics(2)
	for foe in keep.combat.creatures.duplicate():
		if is_instance_valid(foe) and foe.room_id == keep.world.room_at(destination):
			await _fight(foe)
	await super._walk_to(destination)

func _fight(foe: CharacterBody3D) -> void:
	var fighter: Node = keep.combat.fighter
	var id: String = foe.id
	var captured := false
	for frame in 900:
		if not is_instance_valid(foe) or foe.behavior == "dead" or not keep.page.is_empty():
			break
		var offset: Vector3 = foe.point() - keep.player.head.global_position
		keep.player.rotation.y = atan2(-offset.x, -offset.z)
		keep.player.head.rotation.x = atan2(offset.y, Vector2(offset.x, offset.z).length())
		if offset.length() > 1.95:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if capture and not captured and foe.behavior == "windup" and foe.timer < 0.5:
			captured = true
			await _capture(foe.type)
		if foe.behavior == "windup" and foe.timer < 0.14:
			Input.action_press("guard")
		else:
			Input.action_release("guard")
			if offset.length() <= 2.4 and fighter.recovery == 0 and fighter.windup == 0:
				await _key(KEY_F)
		await get_tree().physics_frame
	Input.action_release("guard")
	Input.action_release("move_forward")
	_check(keep.state.defeated.has(id), "fought " + id + " · HP " + str(fighter.health))
	await _physics(12)
	if fighter.health < 57 and fighter.flasks > 0:
		await _physics(30)
		await _key(KEY_H)
		await _physics(42)

func _capture(label: String) -> void:
	for frame in 3:
		await get_tree().process_frame
		RenderingServer.force_draw(false)
	var output := "user://expedition-" + label + ".png"
	_check(get_viewport().get_texture().get_image().save_png(output) == OK, "captured " + label)
