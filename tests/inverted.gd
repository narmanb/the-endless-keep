extends "res://tests/smoke.gd"

# Walks the Inverted Keep with real movement, fights its king and turns the
# Keep. On a display, --capture writes pictures to user://inverted/.
const Encounters = preload("res://game/combat/encounters.gd")
const Journal = preload("res://game/progression/journal.gd")
var capture := false

func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute("user://inverted")
	# Skip undrawn frames. Valid only with --fixed-fps and no GPU particles.
	RenderingServer.render_loop_enabled = not capture
	var run := Store.new_run(test_seed)
	run.items = ["iron_key", "barracks_oath_token", "index_seal"]
	run.doors = ["barracks_gate", "iron_gate", "return_gate", "tide_gate"]
	run.progress.quests = ["barracks_oath", "read_ledger"]
	run.progress.unlocks = ["watch_gateway"]
	Store.write_json(save_path, run)
	_launch()
	keep.ui.command.emit("continue")
	_teleport("stacks", Vector3(1.6, 0, 1.0))
	await _physics(4)
	await _walk_to(_at("stacks", Vector3(1.6, 0, -4.6)))
	await _walk_to(_at("stacks", Vector3(0, 0, -5.2)))
	await _open(Expedition.MIRROR_GATE, "stacks", "descent", false)
	_check(keep.ui.notice.text.contains("blank page"), "blank door explains what it wants")
	keep.state.items.append("last_page")
	await _open(Expedition.MIRROR_GATE, "stacks", "descent", true)
	await _follow(["descent"])
	await _picture("descent", Vector3(0, 0, 4.2), Vector3(0, 2.6, -2))
	await _picture("descent-up", Vector3(0, 0, 3.6), Vector3(0, 8, -1.4))
	await _walk_to(keep.world.room_center("descent"))
	await _follow(["court"])
	await _picture("court", Vector3(0, 0, 6.2), Vector3(0, 3.8, -3))
	await _picture("court-up", Vector3(0, 0, 5.0), Vector3(-1, 9.5, -1))
	await _walk_to(keep.world.room_center("court"))
	await _follow(["other_hearth"])
	await _picture("other", Vector3(0, 0, 3.0), Vector3(0, 1.4, -2))
	await _walk_to(_at("other_hearth", Vector3(0.9, 0, 0.8)))
	await _aim_at(keep.world.fixtures.other_hearth)
	_check(keep.player.target() == keep.world.fixtures.other_hearth, "Other Hearth shrine is reachable")
	await _key(KEY_E)
	_check(keep.store.read().get("checkpoint") == "other_hearth", "Other Hearth saves")
	await _walk_to(keep.world.room_center("other_hearth"))
	await _follow(["court"])
	await _open(Expedition.CROWN_GATE, "court", "throne", false)
	keep.state.items.append("tide_pearl")
	await _open(Expedition.CROWN_GATE, "court", "throne", true)
	await _follow(["throne"])
	await _picture("throne", Vector3(0, 0, 6.3), Vector3(0, 3.4, -4))
	await _walk_to(_at("throne", Vector3(0, 0, -3.0)))
	await _aim_at(keep.world.fixtures.unlit_crown)
	_check(keep.player.target() == keep.world.fixtures.unlit_crown, "crown is in reach of the throne steps")

	# Fight from the saved shrine with combat on.
	remove_child(keep)
	keep.queue_free()
	await get_tree().process_frame
	keep = Game.instantiate()
	keep.store = Store.new(save_path)
	keep.preferences_path = preferences_path
	add_child(keep)
	keep.ui.command.emit("continue")
	_check(keep.current_room == "other_hearth", "Continue wakes at the Other Hearth")
	keep.state.items.append("tide_pearl")
	keep.state.doors.append(Expedition.CROWN_GATE)
	keep.world.fixtures.crown_gate.consume()
	var arena: Node3D = keep.combat
	var fighter: Node = arena.fighter
	_teleport("throne", Vector3(0, 0, 6.2))
	await _physics(30)
	var king: CharacterBody3D
	for foe in arena.creatures:
		if foe.type == "king":
			king = foe
	_check(king != null, "the King holds the throne room")
	if not king:
		_end()
		return
	keep.world.fixtures.unlit_crown.interact()
	_check(not keep.state.items.has("unlit_crown"), "the King guards his crown")
	var used := {}
	var wounds := 0.0
	for frame in 1500:
		if frame == 80:
			await _portrait("king", king)
		used[king.move] = true
		wounds += 100.0 - fighter.health
		fighter.health = 100.0
		if frame == 700:
			king.damage(king.health - king.stats.health * 0.45, false, Vector3.ZERO, true)
			fighter.flasks = 2
		# Keep changing the distance so he has reason to use everything.
		var offset: Vector3 = king.global_position - keep.player.global_position
		keep.player.rotation.y = atan2(-offset.x, -offset.z)
		var here: Vector3 = keep.world.room_groups.throne.to_local(keep.player.global_position)
		if frame % 500 == 0:
			_teleport("throne", Vector3(0, 0, 5.0))
		if frame % 300 < 150 and here.z < 5.4 and here.z > -3.4 and absf(here.x) < 3.6:
			Input.action_press("move_back")
			Input.action_release("move_forward")
		else:
			Input.action_release("move_back")
			if offset.length() > 1.9:
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
		await _physics(1)
		if capture and king.behavior == "windup" and king.move == "volley" and king.timer < 0.02 and not used.has("shot"):
			used.shot = true
			await _physics(14)
			await _portrait("volley", king)
	Input.action_release("move_back")
	Input.action_release("move_forward")
	print("King used ", used.keys(), " and dealt ", roundi(wounds), " in 25 seconds")
	for move in ["strike", "volley", "leap", "slam"]:
		_check(used.has(move), "the King uses " + move)
	_check(king.summoned and arena.placed.has("throne/hound"), "at half health he calls a hound")
	king.damage(9999.0, false)
	await _physics(70)
	_check(keep.state.defeated.has(Encounters.KING_ID), "the King can be put down")
	keep.world.fixtures.unlit_crown.interact()
	_check(keep.page == "crowned" and keep.state.progress.equipped == "kingsbrand", "his crown ends the descent and yields the Kingsbrand")
	if capture:
		await _portrait("crowned", null)
	keep.ui.command.emit("back")
	_teleport("other_hearth", Vector3.ZERO)
	await _physics(3)
	keep.ui.command.emit("other_gateway")
	keep._show_page("other_gateway")
	keep.ui.command.emit("travel")
	_check(keep.current_room == "hearth" and keep.store.read().items.has("unlit_crown"), "the lower gateway goes home")
	keep.state.progress.marks = 77
	keep.state.progress.abilities.append("riposte")
	keep.state.items.append("bellheart")
	var old: Dictionary = keep.state.layout
	await _physics(2)
	keep._show_page("hearth_gateway")
	keep.ui.command.emit("turn")
	var saved: Dictionary = keep.store.read()
	_check(saved.progress.depth == 1 and saved.layout != old and keep.current_room == "hearth", "the crown turns the Keep to a new route")
	_check(saved.progress.marks == 77 and saved.progress.gear.has("kingsbrand") and saved.progress.abilities.has("riposte"), "marks, steel and lessons come along")
	_check(saved.items == ["bellheart"] and saved.doors.is_empty() and saved.defeated.is_empty(), "keys, relics and victories stay behind")
	_check(Encounters.strength("guard", keep.combat.depth()).health > 78, "the turned Keep is harder")
	_check(Journal.max_rank(saved.progress) == 5, "Mara can temper further")
	keep._show_page("hearth_gateway")
	keep.ui.command.emit("turn")
	_check(keep.store.read().progress.depth == 1, "each turn needs a new crown")
	_end()

func _end() -> void:
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(preferences_path)
	print("Inverted Keep: %d failures" % failures)
	get_tree().quit(1 if failures else 0)

func _at(room: String, offset: Vector3) -> Vector3:
	return keep.world.room_groups[room].to_global(offset)

func _teleport(room: String, offset: Vector3) -> void:
	var group: Node3D = keep.world.room_groups[room]
	keep.player.place(Transform3D(group.global_basis, group.to_global(offset + Vector3.UP * 0.05)))
	keep.current_room = room

func _open(id: String, from: String, to: String, should: bool) -> void:
	await _follow([to], true)
	await _aim_at(keep.world.fixtures[id])
	_check(keep.player.target() == keep.world.fixtures[id], "ray reaches " + id)
	await _key(KEY_E)
	_check(keep.state.doors.has(id) == should, "%s %s" % [id, "opens" if should else "stays shut"])
	if not should:
		await _walk_to(_at(from, Vector3(0, 0, -3.8)))
	else:
		await _physics(26)

func _picture(label: String, from: Vector3, toward: Vector3) -> void:
	if not capture:
		return
	var room: String = keep.current_room
	var was: Transform3D = keep.player.global_transform
	_teleport(room, from)
	var gap: Vector3 = _at(room, toward) - keep.player.head.global_position
	keep.player.rotation.y = atan2(-gap.x, -gap.z)
	keep.player.head.rotation.x = atan2(gap.y, Vector2(gap.x, gap.z).length())
	keep._notice("", 0.01)
	await _physics(20)
	await _portrait(label, null)
	keep.player.place(was)
	await _physics(3)

func _portrait(label: String, _foe: Node3D) -> void:
	if not capture:
		return
	RenderingServer.render_loop_enabled = true
	for frame in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://inverted/%s.png" % label)
	RenderingServer.render_loop_enabled = false
