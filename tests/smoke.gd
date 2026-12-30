extends Node

const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")
const Expedition = preload("res://game/world/expedition_layout.gd")
const Layout = preload("res://game/world/barracks_layout.gd")
var test_seed := 314159

var keep: Node
var failures := 0
var save_path := "user://smoke-%d.json" % OS.get_process_id()
var preferences_path := "user://smoke-settings-%d.json" % OS.get_process_id()

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var value := argument.trim_prefix("--seed=")
		if argument.begins_with("--seed=") and value.is_valid_int():
			test_seed = value.to_int()
	_launch()
	await get_tree().process_frame
	_check(keep.page == "title" and get_tree().paused, "opens on paused title screen")
	_check(keep.view.world.size.y == 180, "world viewport starts at 180p")
	_check(keep.ui.get_viewport() != keep.view.world, "HUD stays outside world viewport")
	_check(keep.ui.default_focus.text == "New Game", "new game receives initial focus")
	keep.ui.default_focus.pressed.emit()
	_check(keep.page == "" and not get_tree().paused, "new game starts expedition")
	_check(keep.player.is_processing_input() or keep.player.is_physics_processing(), "player runs when expedition starts")
	_check(keep.store.read().seed == test_seed, "seed flag reaches persisted run")
	var saved_layout: Dictionary = keep.store.read().layout
	_check(Expedition.generate(test_seed) == saved_layout, "layout is deterministic and saved on creation")
	_check(keep.world.rooms.size() == 24, "new expedition includes the choir vault and the Inverted Keep")
	await _key(KEY_M)
	_check(keep.page == "map" and keep.ui.automap.positions.has("gatehouse"), "keyboard opens map with adjacent room")
	_check(not keep.ui.automap.positions.has("cache"), "automap conceals secret room")
	await _key(KEY_M)

	await _walk(230)
	_check(keep.player.position.z > -9.0 and keep.player.position.z < -8.2, "closed gate physically stops player")
	_check(keep.player.target() == keep.world.fixtures.barracks_gate, "reticle detects gate through physics ray")
	await _key(KEY_E)
	_check(keep.state.doors.has("barracks_gate"), "interact input opens gate")
	await _walk_to(keep.world.room_center("gatehouse"))

	var junction: String = "armory" if saved_layout.key_room == "cells" else "cells"
	var key_room: String = saved_layout.key_room
	await _follow(["gallery", "stores"])
	if saved_layout.links.any(func(link): return link.a == "stores" and link.b == key_room):
		await _follow([key_room, "crossing", junction, "stores"])
	await _follow([junction, "crossing"])
	await _follow(["belfry"])
	await _play_bells()
	await _follow(["crossing"])
	await _try_gate("iron_gate", "crossing", "cistern", false)
	await _key(KEY_M)
	_check(keep.ui.automap.shown_links.any(func(link): return link.locked and link.b == "cistern"),
		"map marks an iron gate as locked before collecting the key")
	await _key(KEY_M)
	await _follow([key_room])
	await _aim_at(keep.world.fixtures.iron_key)
	_check(keep.player.target() == keep.world.fixtures.iron_key, "reticle detects Iron Key")
	await _key(KEY_E)
	_check(keep.state.items.has("iron_key"), "side chamber supplies required key")

	await _key(KEY_M)
	_check(keep.ui.automap.positions.has(key_room) and not keep.ui.automap.positions.has("cache"),
		"visited approach preserves secret concealment")
	_check(keep.ui.automap.shown_links.any(func(link): return not link.opened and not link.locked and link.b == "cistern"),
		"map shows a closed gate as openable after collecting the key")
	await _key(KEY_M)
	await _try_gate("hidden_cache", key_room, "cache", true)
	await _follow(["cache"])
	await _aim_at(keep.world.fixtures.reliquary_seal)
	await _key(KEY_E)
	_check(keep.state.items.has("reliquary_seal"), "hidden dead end contains the seal")
	await _follow([key_room, "crossing"])
	await _try_gate("iron_gate", "crossing", "cistern", true)
	await _follow(["cistern", "hoist"])
	await _try_gate("tide_gate", "hoist", "font", false)
	await _follow(["watch_post"])
	_check(keep.world.room_at(keep.player.position) == "watch_post", "player reaches objective through rotated rooms")
	await _aim_at(keep.world.fixtures.barracks_oath_token)
	_check(keep.player.target() == keep.world.fixtures.barracks_oath_token, "reticle detects pickup")
	await _key(KEY_E)
	_check(keep.state.items.has("barracks_oath_token"), "pickup is collected")
	_check(not keep.world.fixtures.barracks_oath_token.visible, "pickup disappears after collection")
	_check(not keep.store.read().items.has("barracks_oath_token"), "pickup awaits a checkpoint")

	await _aim_at(keep.world.fixtures.watch_post)
	_check(keep.player.target() == keep.world.fixtures.watch_post, "Watch Post checkpoint is targetable")
	await _key(KEY_E)
	_check(keep.store.read().checkpoint == "watch_post", "Watch Post checkpoint saves")
	_check(keep.store.read().visited.has("cache"), "checkpoint preserves discovered map")

	await _follow(["hoist"])
	await _try_gate("tide_gate", "hoist", "font", true)
	await _follow(["font"])
	await _aim_at(keep.world.fixtures.law_silence)
	await _key(KEY_E)
	_check(keep.state.items.has(Expedition.SILENCE), "Silence is collectible from the font")
	await _follow(["nave"])
	await _key(KEY_M)
	_check(not keep.ui.automap.positions.has(Expedition.VAULT), "sealed choir vault stays off the map")
	await _key(KEY_M)
	await _try_gate(Expedition.PASSAGE_GATE, "nave", Expedition.VAULT, false)
	await _follow(["apse"])
	await _aim_at(keep.world.fixtures.law_passage)
	await _key(KEY_E)
	_check(keep.state.items.has(Expedition.PASSAGE), "Passage is collectible beneath the rose window")
	await _follow(["nave"])
	await _try_gate(Expedition.PASSAGE_GATE, "nave", Expedition.VAULT, false)
	_check(keep.ui.notice.text.contains("10 loose marks"), "Passage needs an affordable offering")
	await _follow(["apse"])
	await _aim_at(keep.world.fixtures.tide_pearl)
	await _key(KEY_E)
	_check(keep.state.items.has("tide_pearl"), "Tide Pearl is accessible above the water")
	await _follow(["nave"])
	await _try_gate(Expedition.PASSAGE_GATE, "nave", Expedition.VAULT, true)
	_check(keep.state.progress.marks == 14, "opening the seal spends ten marks once")
	await _follow([Expedition.VAULT])
	await _aim_at(keep.world.fixtures.choir_votive)
	await _key(KEY_E)
	_check(keep.state.items.has("choir_votive"), "Passage opens the physical route to the votive")
	await _key(KEY_M)
	_check(keep.ui.automap.positions.has(Expedition.VAULT), "map records the revealed vault")
	await _key(KEY_M)
	await _follow(["nave", "font", "bindery"])
	await _aim_at(keep.world.fixtures.ledger)
	await _key(KEY_E)
	_check(keep.state.progress.quests.has("read_ledger"), "ledger can be read beside the carpet")
	await _follow(["index"])
	var answer := posmod(test_seed, 3)
	var labels := ["Ash", "Glass", "Salt"]
	await _aim_at(keep.world.fixtures[labels[(answer + 1) % 3]])
	await _key(KEY_E)
	_check(not keep.state.items.has("index_seal"), "unrelated heading leaves the page bound")
	await _aim_at(keep.world.fixtures[labels[answer]])
	await _key(KEY_E)
	_check(keep.state.items.has("index_seal"), "correct ledger heading releases the seal")
	await _walk_to(keep.world.room_groups.index.to_global(Vector3(1.04, 0, -2.93)))
	await _follow(["stacks"])
	await _key(KEY_M)
	_check(keep.ui.map_heading.text == "Infinite Archive" and keep.ui.automap.positions.has("apse"),
		"map labels the current region and preserves the other branch")
	await _key(KEY_M)
	await _aim_at(keep.world.fixtures.last_page)
	await _key(KEY_E)
	_check(keep.state.items.has("last_page") and keep.state.progress.marks == 62, "both regional relics and the choir votive yield marks")
	await _follow(["index"])
	await _follow(["bindery", "font", "hoist", "watch_post"])
	await _try_gate("return_gate", "watch_post", "ward", true)
	await _follow(["ward"])
	await _walk_to(keep.world.room_center("ward") + Vector3(1.42, 0, -1.23))
	await _aim_at(keep.world.fixtures.sentry_pay)
	_check(keep.player.target() == keep.world.fixtures.sentry_pay, "scarred shield is reachable beside the bench")
	await _key(KEY_E)
	_check(keep.state.progress.marks == 74, "deserter cache yields twelve marks")
	await _walk_to(keep.world.room_center("ward"))
	await _follow([junction, "gatehouse", "hearth"])
	_check(keep.world.room_at(keep.player.position) == "hearth", "physical shortcut returns to Last Hearth")
	await _aim_at(keep.world.fixtures.hearth)
	_check(keep.player.target() == keep.world.fixtures.hearth, "hearth is reachable and targetable")
	await _key(KEY_E)
	_check(keep.store.read().checkpoint == "hearth", "hearth checkpoint saved")
	_check(keep.store.read().items.has("barracks_oath_token"), "checkpoint wrote pickup")
	_check(keep.store.read().doors.has("return_gate"), "checkpoint wrote return gate state")

	await _key(KEY_ESCAPE)
	var paused_position: Vector3 = keep.player.position
	await _walk(30)
	_check(keep.page == "pause" and keep.player.position == paused_position, "pause freezes movement")
	keep.ui.command.emit("settings")
	keep.ui.command.emit("setting_height")
	for key in ["style", "art", "render"]:
		keep.ui.command.emit("setting_" + key)
	keep.ui.command.emit("setting_frame_limit")
	_check(Engine.max_fps == 60, "frame limit changes live to 60 FPS")
	keep.ui.command.emit("setting_frame_limit")
	_check(Engine.max_fps == 30, "frame limit changes live to 30 FPS")
	_check(keep.view.output.y == 240 and keep.view.world.size.y == 480, "settings changes internal resolution immediately")
	_check(keep.ui.get_viewport() != keep.view.world, "resolution leaves HUD independent")
	keep.ui.command.emit("back")
	await _key(KEY_ESCAPE)
	_check(keep.page == "", "escape resumes after using settings")

	# Recreate the full game scene and resume through its title UI.
	remove_child(keep)
	keep.free()
	_launch()
	_check(keep.view.output.y == 240, "resolution preference survives restart")
	_check(keep.preferences.style == "painted" and keep.preferences.art == "off" and keep.preferences.render == "average2",
		"graphics choices survive restart")
	keep._adjust_setting("look_reset")
	_check(keep.view.world.size.y == 180 and not keep.view.finishing and keep.preferences.style == "keep"
		and keep.preferences.frame_limit == 30, "restoring the Keep look leaves other settings alone")
	_check(keep.preferences.frame_limit == 30 and Engine.max_fps == 30, "frame limit survives restart")
	keep._adjust_setting("frame_limit")
	_check(Engine.max_fps == 0, "display default restores the original frame limit")
	_check(keep.ui.default_focus.text == "Continue", "continue receives initial focus when save is present")
	keep.ui.default_focus.pressed.emit()
	_check(keep.page == "" and keep.state.seed == test_seed, "continue restores the chosen run")
	_check(keep.player.position.is_equal_approx(keep.world.spawns.hearth.origin), "continue respawns at saved hearth")
	_check(not keep.world.fixtures.barracks_oath_token.visible, "resumed world retains collected token")
	_check(not keep.world.fixtures.barracks_gate.visible, "resumed world retains gate traversal")

	_check(keep.state.layout == saved_layout and keep.state.visited.has("cache"), "reload preserves layout and discovery")
	_check(not keep.world.fixtures.return_gate.visible, "reload preserves open shortcut")

	_check(keep.world.bells.solved and not keep.world.fixtures.roll.visible and
		not keep.world.fixtures.bellheart.visible and keep.state.items.has("bellheart"),
		"saved roll stays solved and collected reward stays claimed")
	_check(not keep.world.fixtures.sentry_pay.visible and keep.state.progress.marks == 74,
		"saved deserter pay cannot be claimed twice")

	_check(keep.state.doors.has("tide_gate") and keep.state.visited.has("stacks") and
		not keep.world.fixtures.last_page.visible and not keep.world.fixtures.tide_pearl.visible,
		"gateway, map and regional rewards survive Continue")
	_check(keep.state.items.has(Expedition.SILENCE) and keep.state.items.has(Expedition.PASSAGE) and
		not keep.world.fixtures.passage_seal.available and keep.state.visited.has(Expedition.VAULT) and
		not keep.world.fixtures.choir_votive.available, "both laws, open seal and reward survive Continue")
	# Drive normalized gamepad and raw touch events through the normal input handler.
	var yaw: float = keep.player.rotation.y
	_pad_axis(JOY_AXIS_RIGHT_X, 0.8)
	await _physics(18)
	_pad_axis(JOY_AXIS_RIGHT_X, 0.0)
	_check(absf(keep.player.rotation.y - yaw) > 0.2, "right stick controls view")
	var position: Vector3 = keep.player.position
	_pad_axis(JOY_AXIS_LEFT_Y, -0.75)
	await _physics(18)
	_pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	_check(keep.player.position.distance_to(position) > 0.2, "left stick controls movement")
	keep.ui.configure(1.0, true)
	await get_tree().process_frame
	var canvas: Vector2 = get_viewport().get_visible_rect().size
	var left := canvas * Vector2(0.24, 0.54)
	var right := canvas * Vector2(0.65, 0.43)
	yaw = keep.player.rotation.y
	await _touch(0, left, true)
	await _touch(1, right, true)
	await _drag(0, left + Vector2(0, -75), Vector2(0, -75))
	await _drag(1, right + Vector2(55, 0), Vector2(55, 0))
	_check(keep.player.touch_motion.y < -0.5 and absf(keep.player.rotation.y - yaw) > 0.1,
		"touch move and look use independent fingers")
	await _touch(0, left, false)
	await _touch(1, right, false)
	_check(keep.player.touch_motion == Vector2.ZERO, "touch release clears movement")

	var guard: Vector2 = keep.ui.touch_buttons.guard.get_global_rect().get_center()
	await _touch(4, guard, true)
	await get_tree().process_frame
	_check(keep.player.guarding, "touch guard holds guard state")
	await _touch(4, guard, false)
	await get_tree().process_frame
	_check(not keep.player.guarding, "touch guard release resets guard state")
	var strike: Vector2 = keep.ui.touch_buttons.attack.get_global_rect().get_center()
	await _touch(5, strike, true)
	await _touch(5, strike, false)
	_check(keep.ui.notice.text == "Strike input ready", "touch strike dispatches combat intent")

	var map_point: Vector2 = keep.ui.touch_buttons.map.get_global_rect().get_center()
	await _touch(7, map_point, true)
	await _touch(7, map_point, false)
	_check(keep.page == "map" and keep.ui.automap.positions.has("cache"), "touch map reveals discovered secret")
	if "--capture-map" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://automap-smoke.png")
	keep.ui.command.emit("back")
	var pause_point: Vector2 = keep.ui.touch_buttons.pause.get_global_rect().get_center()
	await _touch(6, pause_point, true)
	await _touch(6, pause_point, false)
	_check(keep.page == "pause", "touch pause opens the pause menu")
	keep.ui.command.emit("title")
	keep.ui.command.emit("new")
	_check(keep.page == "confirm_new", "new game asks before replacing an existing checkpoint")
	keep.ui.command.emit("back")
	_check(keep.page == "title" and keep.store.read().items.has("barracks_oath_token"),
		"canceling new game preserves checkpoint")
	var original := Store.new_run(test_seed)
	original.layout.version = 5
	original.layout.nodes = original.layout.nodes.filter(func(n): return n.id not in Layout.INVERTED)
	original.layout.links = original.layout.links.filter(func(link): return link.b not in Layout.INVERTED)
	Store.write_json(save_path, original)
	keep.ui.command.emit("continue")
	_check(keep.world.rooms.size() == 20 and keep.world.fixtures.has(Expedition.PASSAGE_GATE) and
		not keep.world.fixtures.has(Expedition.MIRROR_GATE), "version five keeps its vault and closed Stacks wall")
	keep.ui.command.emit("title")
	original.layout.version = 4
	original.layout.nodes = original.layout.nodes.filter(func(n): return n.id != Expedition.VAULT)
	original.layout.links = original.layout.links.filter(func(link): return link.b != Expedition.VAULT)
	Store.write_json(save_path, original)
	keep.ui.command.emit("continue")
	_check(keep.world.rooms.size() == 19 and not keep.world.fixtures.has(Expedition.PASSAGE_GATE) and
		not keep.world.fixtures.has(Expedition.SILENCE), "version four geography keeps its original vault-free nave")
	keep.ui.command.emit("title")
	original.layout.version = 3
	original.layout.nodes = original.layout.nodes.filter(func(n): return n.id not in Layout.CHOIR + Layout.ARCHIVE)
	original.layout.links = original.layout.links.filter(func(link): return link.b not in Layout.CHOIR + Layout.ARCHIVE)
	Store.write_json(save_path, original)
	keep.ui.command.emit("continue")
	_check(keep.world.rooms.size() == 13 and keep.world.bells != null and not keep.world.fixtures.has("tide_gate"),
		"version three Barracks stays unchanged")
	keep.ui.command.emit("title")
	original.layout.version = 2
	original.layout.nodes = original.layout.nodes.filter(func(n): return n.id != "belfry")
	original.layout.links = original.layout.links.filter(func(link): return link.b != "belfry")
	Store.write_json(save_path, original)
	keep.ui.command.emit("continue")
	_check(keep.world.rooms.size() == 12 and keep.world.rooms_by_id.watch_post.size == Vector3(7, 4, 9)
		and keep.world.bells == null, "version two graph keeps original rooms and arena bounds")
	keep.ui.command.emit("title")
	Store.write_json(save_path, {"version": 1, "seed": test_seed, "checkpoint": "watch_post",
		"items": ["barracks_oath_token"], "doors": ["barracks_gate"]})
	keep.ui.command.emit("continue")
	_check(keep.world.legacy and keep.world.rooms.size() == Layout.LEGACY_ROOM_COUNT,
		"version one checkpoint restores its original expedition")
	_check(keep.player.position.is_equal_approx(Vector3(0, 0.1, -54.5)), "legacy Watch Post spawn is preserved")
	await _aim_at(keep.world.fixtures.watch_post)
	await _key(KEY_E)
	_check(keep.store.read().version == Store.VERSION and keep.store.read().layout.version == 1, "legacy route survives checkpoint upgrade")
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string("{partial")
	file.close()
	_check(keep.store.read().is_empty(), "truncated checkpoint is rejected safely")
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(preferences_path)
	print("Endless Keep smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)

func _launch() -> void:
	keep = Game.instantiate()
	keep.combat_enabled = false
	keep.store = Store.new(save_path)
	keep.preferences_path = preferences_path
	add_child(keep)

func _walk(frames: int) -> void:
	Input.action_press("move_forward")
	await _physics(frames)
	Input.action_release("move_forward")
	await _physics(12)

func _play_bells() -> void:
	var roll = keep.world.bells
	var center: Vector3 = keep.world.room_center("belfry")
	_check(not roll.prize.available and roll.shutter.visible, "sun grille seals the Bellheart")
	await _walk_to(center + Vector3(1.22, 0, -2.28))
	await _aim_at(roll.shutter)
	await _key(KEY_E)
	_check(keep.ui.notice.text.contains("Call the fallen"), "inscription gives an alternative to reading the tablet graphics")
	await _walk_to(center + Vector3(1.22, 0, 0))
	await _walk_to(center)
	var first: int = roll.order[0]
	await _pull(first)
	await _pull(roll.order[1] % 3 + 1)
	_check(roll.step == 0 and not roll.prize.available, "a wrong toll clears the lamps and permits retry")
	for i in roll.order.size():
		await _pull(roll.order[i])
		_check(roll.step == i + 1 and roll.lamps[i].visible, "correct toll lights tablet %d" % (i + 1))
		if i == 1:
			var partial: Dictionary = keep._checkpoint("hearth")
			_check(keep.store.write(partial) == OK and keep.store.read().progress.tolls == 2,
				"checkpoint persists a partial roll")
	await _physics(26)
	_check(not roll.shutter.visible and roll.prize.available and not roll.ropes[0].available,
		"completed roll opens the shrine and retires the pulls")
	await _walk_to(center + Vector3(1.22, 0, -2.59))
	await _walk_to(center + Vector3(0, 0, -3.37))
	await _aim_at(roll.prize)
	await _key(KEY_E)
	_check(keep.state.items.has("bellheart") and keep.state.progress.quests.has("last_roll"),
		"physical approach to the unveiled Bellheart permits collection")
	await _walk_to(center + Vector3(1.22, 0, -2.59))
	await _walk_to(center + Vector3(1.22, 0, 0))
	await _walk_to(center)

func _pull(note: int) -> void:
	var rope: Node3D = keep.world.fixtures["bell_%d" % note]
	await _aim_at(rope)
	_check(keep.player.target() == rope, "ray reaches bell %d" % note)
	await _key(KEY_E)

func _try_gate(id: String, from: String, to: String, should_open: bool) -> void:
	var fixture: Node3D = keep.world.fixtures[id]
	await _follow([to], true)
	await _aim_at(fixture)
	_check(keep.player.target() == fixture, "player can target " + id)
	await _key(KEY_E)
	_check(keep.state.doors.has(id) == should_open, "gate state matches key requirement for " + id)
	if not should_open:
		await _walk_to(keep.world.room_center(from))

func _follow(route: Array, stop_at_gate := false) -> void:
	for destination: String in route:
		var start: String = keep.current_room
		for link: Dictionary in keep.world.links:
			var directly: bool = link.a == start and link.b == destination
			if not directly and not (link.a == destination and link.b == start):
				continue
			await _walk_to(link.start if directly else link.end)
			if stop_at_gate:
				var gate_position: Vector3 = keep.world.fixtures[link.gate].global_position
				var direction: Vector3 = gate_position - keep.player.position
				direction.y = 0.0
				await _walk_to(gate_position - direction.normalized() * 1.15)
				return
			await _walk_to(link.end if directly else link.start)
			if destination == "index" and start == "stacks":
				await _walk_to(keep.world.room_groups.index.to_global(Vector3(1.04, 0, -2.93)))
			await _walk_to(keep.world.room_center(destination))
			break
		_check(keep.current_room == destination, "walked from %s to %s" % [start, destination])

func _walk_to(destination: Vector3) -> void:
	var target := Vector2(destination.x, destination.z)
	var from: Vector3 = keep.player.position
	var initial := target.distance_to(Vector2(from.x, from.z))
	if initial < 0.28:
		return
	Input.action_press("move_forward")
	for frame in ceili(initial * 25.0) + 60:
		var at: Vector3 = keep.player.position
		var remaining := target - Vector2(at.x, at.z)
		if remaining.length() < 0.21:
			break
		keep.player.rotation.y = atan2(-remaining.x, -remaining.y)
		keep.player.head.rotation.x = 0.0
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _physics(8)
	var arrived: Vector3 = keep.player.position
	if target.distance_to(Vector2(arrived.x, arrived.z)) >= 0.29:
		_check(false, "walk blocked near %s aiming for %s" % [arrived, destination])

func _aim_at(fixture: Node3D) -> void:
	var point: Vector3 = fixture.global_position - keep.player.head.global_position
	keep.player.rotation.y = atan2(-point.x, -point.z)
	keep.player.head.rotation.x = atan2(point.y, Vector2(point.x, point.z).length())
	await _physics(3)

func _physics(count: int) -> void:
	for index in count:
		await get_tree().physics_frame

func _key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	var release := InputEventKey.new()
	release.physical_keycode = code
	Input.parse_input_event(release)
	await get_tree().process_frame

func _pad_axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)

func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	get_viewport().push_input(event, true)
	await get_tree().process_frame

func _drag(index: int, point: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	event.relative = relative
	get_viewport().push_input(event, true)
	await get_tree().process_frame

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS  " + label)
	else:
		failures += 1
		printerr("FAIL  " + label)
