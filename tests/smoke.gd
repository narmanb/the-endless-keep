extends Node

const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")
const Layout = preload("res://game/world/barracks_layout.gd")
const TEST_SEED := 314159

var keep: Node
var failures := 0
var save_path := "user://smoke-%d.json" % OS.get_process_id()
var preferences_path := "user://smoke-settings-%d.json" % OS.get_process_id()

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_launch()
	await get_tree().process_frame
	_check(keep.page == "title" and get_tree().paused, "opens on paused title screen")
	_check(keep.view.world.size.y == 180, "world viewport starts at 180p")
	_check(keep.ui.get_viewport() != keep.view.world, "HUD stays outside world viewport")
	_check(keep.ui.default_focus.text == "New Game", "new game receives initial focus")
	keep.ui.default_focus.pressed.emit()
	_check(keep.page == "" and not get_tree().paused, "new game starts expedition")
	_check(keep.player.is_processing_input() or keep.player.is_physics_processing(), "player runs when expedition starts")
	_check(keep.store.read().seed == TEST_SEED, "seed flag reaches persisted run")
	_check(Layout.resolve(TEST_SEED) == keep.world.rooms, "room layout is deterministic")
	_check(Layout.resolve(TEST_SEED + 1) != keep.world.rooms, "debug seed changes authored decoration choices")
	_check(keep.world.rooms.size() == 6, "sanctuary and five templates are connected")

	await _walk(230)
	_check(keep.player.position.z > -9.0 and keep.player.position.z < -8.2, "closed gate physically stops player")
	_check(keep.player.target() == keep.world.fixtures.barracks_gate, "reticle detects gate through physics ray")
	await _key(KEY_E)
	_check(keep.state.doors.has("barracks_gate"), "interact input opens gate")
	await _walk(810)
	_check(keep.world.room_name(keep.player.position.z) == "Watch Post", "player reaches end through all rooms")
	_check(keep.player.target() == keep.world.fixtures.barracks_oath_token, "reticle detects pickup")
	await _key(KEY_E)
	_check(keep.state.items.has("barracks_oath_token"), "pickup is collected")
	_check(not keep.world.fixtures.barracks_oath_token.visible, "pickup disappears after collection")
	_check(keep.store.read().items.is_empty(), "pickup awaits a checkpoint")

	await _aim_at(keep.world.fixtures.watch_post)
	_check(keep.player.target() == keep.world.fixtures.watch_post, "Watch Post checkpoint is targetable")
	await _key(KEY_E)
	_check(keep.store.read().checkpoint == "watch_post", "Watch Post checkpoint saves")

	# Turn around and traverse the doorway chain back to the sanctuary.
	keep.player.rotation.y = PI
	keep.player.head.rotation.x = 0.0
	await _walk(920)
	_check(keep.world.room_name(keep.player.position.z) == "Last Hearth", "physical return route reaches Last Hearth")
	await _aim_at(keep.world.fixtures.hearth)
	_check(keep.player.target() == keep.world.fixtures.hearth, "hearth is reachable and targetable")
	await _key(KEY_E)
	_check(keep.store.read().checkpoint == "hearth", "hearth checkpoint saved")
	_check(keep.store.read().items.has("barracks_oath_token"), "checkpoint wrote pickup")
	_check(keep.store.read().doors.has("barracks_gate"), "checkpoint wrote gate state")

	await _key(KEY_ESCAPE)
	var paused_position: Vector3 = keep.player.position
	await _walk(30)
	_check(keep.page == "pause" and keep.player.position == paused_position, "pause freezes movement")
	keep.ui.command.emit("settings")
	keep.ui.command.emit("setting_height")
	_check(keep.view.world.size.y == 360, "settings changes internal resolution immediately")
	_check(keep.ui.get_viewport() != keep.view.world, "resolution leaves HUD independent")
	keep.ui.command.emit("back")
	await _key(KEY_ESCAPE)
	_check(keep.page == "", "escape resumes after using settings")

	# Recreate the full game scene and resume through its title UI.
	remove_child(keep)
	keep.free()
	_launch()
	_check(keep.view.world.size.y == 360, "resolution preference survives restart")
	_check(keep.ui.default_focus.text == "Continue", "continue receives initial focus when save is present")
	keep.ui.default_focus.pressed.emit()
	_check(keep.page == "" and keep.state.seed == TEST_SEED, "continue restores the chosen run")
	_check(keep.player.position.is_equal_approx(keep.world.spawns.hearth.origin), "continue respawns at saved hearth")
	_check(not keep.world.fixtures.barracks_oath_token.visible, "resumed world retains collected token")
	_check(not keep.world.fixtures.barracks_gate.visible, "resumed world retains gate traversal")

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
	keep.store = Store.new(save_path)
	keep.preferences_path = preferences_path
	add_child(keep)

func _walk(frames: int) -> void:
	Input.action_press("move_forward")
	await _physics(frames)
	Input.action_release("move_forward")
	await _physics(12)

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
