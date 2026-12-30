extends Node

const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")
const Journal = preload("res://game/progression/journal.gd")
const Expedition = preload("res://game/world/expedition_layout.gd")
const Preferences = preload("res://game/persistence/preferences.gd")
const Encounters = preload("res://game/combat/encounters.gd")

var keep: Node
var save_path := "user://combat-check-%d.json" % OS.get_process_id()
var prefs_path := "user://combat-pref-%d.json" % OS.get_process_id()
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_launch()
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
	_check(foe.health == start_health, "a light strike does no damage while drawing back")
	await _ticks(11)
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
	await _ticks(36)
	_check(keep.state.defeated.has("gatehouse/guard"), "heavy strike defeats the guard")
	await _use("loot/gatehouse/guard")
	var guard_marks: int = keep.state.progress.marks
	_check(guard_marks >= 9, "defeated guard drops ember marks")
	await _use("loot/gatehouse/guard", false)
	_check(keep.state.progress.marks == guard_marks, "loot cannot be claimed twice")
	await _use("rescue")
	_check(keep.state.progress.rescued.has("iven"), "freeing Iven records the rescue")

	foe = await _enter("cells", "scavenger")
	if not foe:
		_finish()
		return
	_stage(foe, Vector3(0, 0, 3.0))
	await _ticks(4)
	var outside_reach_health: float = foe.health
	await _key(KEY_F)
	await _ticks(36)
	_check(fighter.action == "" and fighter.recovery > 0.0 and foe.health == outside_reach_health, "a heavy slash misses an enemy three meters away")
	await _ticks(47)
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
	var duration: float = foe.attack_duration
	foe.damage(110.0, false)
	arena.report("Heavy strike")
	await _ticks(2)
	_check(keep.ui.attack_warning.text == "Strike incoming" and keep.ui.notice.text == "Heavy strike",
		"hit feedback and incoming attack warning remain visible together")
	_check(foe.alert.visible and foe.behavior == "windup" and foe.attack_duration == duration and
		foe._windup() < duration, "crossing half health preserves the Warden’s active warning and timing")
	foe.health = foe.stats.health
	_stage(foe, Vector3(0, 0, 2.05))
	for attack_index in 3:
		await _key(KEY_F)
		await _ticks(36)
		if attack_index < 2:
			await _ticks(47)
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

	await _use("loot/watch_post/keeper")
	_check(keep.state.progress.marks >= 39, "Warden reward can fund purchase and upgrade")
	await _use("watch_gateway")
	_check(keep.page == "watch_gateway", "Watch Post gateway opens its travel menu")
	keep.ui.command.emit("travel")
	_check(keep.current_room == "hearth", "oath gateway returns safely to Last Hearth")
	var layout: Dictionary = keep.state.layout.duplicate(true)

	await _use("scribe")
	keep.ui.command.emit("progress/learn")
	_check(keep.state.progress.abilities.has("kindled_bolt"), "rescued Iven teaches Kindled Bolt at Last Hearth")
	keep.ui.command.emit("back")
	await _use("forge")
	keep.ui.command.emit("progress/buy/longblade")
	keep.ui.command.emit("progress/temper/longblade")
	_check(keep.state.progress.gear.has("longblade") and keep.state.progress.ranks.get("longblade") == 1,
		"marks buy and temper the Ash Longblade")
	if "--capture-progression" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://forge-smoke.png")
	keep.ui.command.emit("back")
	await _key(KEY_I)
	keep.ui.command.emit("progress/equip/longblade")
	keep.ui.command.emit("progress/unequip")
	_check(keep.state.progress.equipped.is_empty(), "inventory supports unequip")
	keep.ui.command.emit("progress/equip/longblade")
	_check(keep.store.read().progress.equipped == "longblade", "equipment saves at sanctuary")
	keep.ui.command.emit("back")
	await _use("storage")
	keep.ui.command.emit("progress/store/hearthblade")
	keep.ui.command.emit("progress/take/hearthblade")
	keep.ui.command.emit("progress/store/hearthblade")
	keep.ui.command.emit("progress/bank")
	var bank: int = keep.state.progress.bank
	_check(bank > 0 and keep.state.progress.marks == 0 and keep.state.progress.chest.has("hearthblade"),
		"storage persists banked marks and deposited weapons")
	keep.ui.command.emit("back")

	await _use("hearth_gateway")
	keep.ui.command.emit("muster")
	_check(not keep.state.defeated.has("gatehouse/guard") and keep.state.defeated.has(Encounters.KEEPER_ID),
		"rally restores ordinary encounters and preserves the Warden victory")
	foe = await _enter("gatehouse", "guard")
	if not foe:
		_finish()
		return
	_stage(foe, Vector3(0, 0, 2.05))
	await _key(KEY_F)
	await _ticks(36)
	_check(keep.state.defeated.has("gatehouse/guard"), "tempered Longblade defeats the fresh guard in one heavy strike")
	await _use("loot/gatehouse/guard")

	fighter = keep.combat.fighter
	var loose: int = keep.state.progress.marks
	fighter.hurt_cooldown = 0.0
	fighter.receive(1000.0, keep.player.global_position)
	_check(keep.page == "fallen", "lethal damage opens sanctuary recovery")
	keep.ui.default_focus.pressed.emit()
	_check(keep.current_room == "hearth" and keep.combat.fighter.health == 100.0, "death returns to Last Hearth fully rested")
	_check(loose > 0 and keep.state.progress.marks == loose - loose / 2 and keep.state.progress.bank == bank,
		"death loses half of loose marks and preserves the bank")
	remove_child(keep)
	keep.queue_free()
	await get_tree().process_frame
	_launch()
	_check(keep.ui.default_focus.text == "Continue", "fresh game instance offers the saved checkpoint")
	keep.ui.default_focus.pressed.emit()
	_check(keep.state.items.has("barracks_oath_token") and keep.state.defeated.has(Encounters.KEEPER_ID),
		"reloaded objective and defeated Warden stay resolved")
	_check(keep.state.layout == layout and keep.state.progress.equipped == "longblade"
		and keep.state.progress.abilities.has("kindled_bolt") and keep.state.progress.chest.has("hearthblade"),
		"reload preserves graph, equipment, learned ability and storage")
	# The optional Ward encounter only wakes when its stolen pay is disturbed.
	_place(keep.world.room_center("ward"))
	await _ticks(22)
	_check(not keep.combat.placed.has("ward/guard"), "Sentry Ward is initially safe to cross")
	await _use("sentry_pay")
	await _ticks(22)
	_check(keep.combat.placed.has("ward/guard"), "disturbing the cache wakes a guard")
	_place(keep.world.room_center("belfry"))
	var bells = keep.world.bells
	for note: int in bells.order:
		bells.ropes[note - 1].interact()
	await _ticks(27)
	await _use("bellheart")
	fighter = keep.combat.fighter
	fighter.health = 20.0
	await _key(KEY_H)
	await _ticks(39)
	_check(fighter.health == 77.0 and fighter.flasks == 1, "Bellheart restores 57 health per draught")
	await _wings()
	var prior: Dictionary = keep.store.read()
	prior.version = 2
	prior.erase("progress")
	Store.write_json(save_path, prior)
	var migrated: Dictionary = keep.store.read()
	_check(migrated.version == Store.VERSION and migrated.layout == layout and migrated.progress.unlocks.has("watch_gateway"),
		"version two checkpoint migrates without losing the layout or earned gateway")
	migrated.progress.gear = ["invented_weapon"]
	Store.write_json(save_path, migrated)
	_check(keep.store.read().is_empty(), "corrupt equipment record fails closed")
	_finish()

func _wings() -> void:
	var arena: Node = keep.combat
	var charges: int = arena.fighter.charges
	await _key(KEY_G)
	_check(arena.fighter.charges == charges and arena.silence_remaining == 0.0, "Silence requires the collectible")
	await _use(Expedition.SILENCE)
	var singer := await _enter("nave", "chorister")
	if not singer:
		return
	_aim(singer.point())
	await _key(KEY_Q, true)
	Input.action_press("move_forward")
	await _ticks(22)
	_check(singer.behavior == "patrol", "holding guard keeps a moving player quiet in the flood")
	await _key(KEY_Q, false)
	await _ticks(20)
	Input.action_release("move_forward")
	_check(singer.behavior == "investigate", "splashing draws a blind Chorister from beyond melee range")
	await _capture_foe(singer, "chorister")
	await _silence_and_passage(singer)
	var censor := await _enter("stacks", "censor")
	if not censor:
		return
	await _capture_foe(censor, "censor")
	censor.behavior = "pursue"
	var health: float = censor.health
	censor.damage(10, false)
	_check(is_equal_approx(health - censor.health, 4.1), "unbroken Index protects the Censor")
	keep.world.fixtures.last_page.interact()
	_check(not keep.state.items.has("last_page"), "the last page remains bound before the Index turns")
	keep.world.fixtures.ledger.interact()
	var answer: String = ["Ash", "Glass", "Salt"][posmod(int(keep.state.seed), 3)]
	keep.world.fixtures[answer].interact()
	health = censor.health
	censor.damage(10, false)
	_check(is_equal_approx(health - censor.health, 10.0), "the true heading strips the Censor’s armour")

func _silence_and_passage(singer: CharacterBody3D) -> void:
	var arena: Node = keep.combat
	arena.fighter.charges = 0
	await _key(KEY_G)
	_check(arena.silence_remaining == 0.0, "Silence needs a charge to start")
	arena.fighter.charges = 1
	keep.player.head.rotation.x = 1.3
	await _key(KEY_R)
	await _key(KEY_G)
	_check(arena.fighter.action == "spell" and arena.silence_remaining == 0.0,
		"Silence cannot spend the last charge during a bolt windup")
	await _ticks(50)
	_check(arena.fighter.charges == 0, "bolt release leaves a valid zero balance")
	arena.fighter.charges = 3
	await _enter("nave", "chorister")
	singer.global_position = keep.world.room_center("nave") + Vector3(-1.64, 0.03, 0.7)
	singer.behavior = "patrol"
	singer.velocity = Vector3.ZERO
	arena.sound.bank.erase("splash")
	await _key(KEY_G)
	_aim(singer.point())
	Input.action_press("move_forward")
	await _ticks(39)
	Input.action_release("move_forward")
	_check(singer.behavior == "patrol" and arena.fighter.charges == 2,
		"Silence stops unguarded movement from attracting the Chorister")
	_check(not arena.sound.bank.has("splash") and keep.ui.notice.text.is_empty() and
		keep.ui.silence_status.text.begins_with("Silence · "),
		"Silence mutes splash playback and shows the active countdown")
	if "--capture-laws" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://silence-smoke.png")
	await _key(KEY_G)
	_check(arena.fighter.charges == 2, "invoking active Silence spends no extra charge")
	await _key(KEY_ESCAPE)
	var paused: float = arena.silence_remaining
	await _ticks(12)
	_check(is_equal_approx(arena.silence_remaining, paused), "pause freezes Silence")
	keep.ui.command.emit("settings")
	keep.ui.command.emit("setting_silence_audio")
	keep.ui.command.emit("back")
	keep.ui.command.emit("resume")
	arena.player_effect("splash")
	_check(arena.sound.bank.has("splash") and Preferences.load_preferences(prefs_path).silence_audio,
		"accessible sound feedback plays and saves its preference")
	arena.noise(keep.player.global_position, 16.0)
	_check(singer.behavior == "patrol", "audible feedback leaves creature detection suppressed")

	await _use(Expedition.PASSAGE)
	keep.state.progress.marks += 10
	var gate: Node3D = keep.world.fixtures[Expedition.PASSAGE_GATE]
	_place(gate.global_position + gate.global_basis.z * 1.18)
	_aim(gate.global_position)
	await _ticks(3)
	_check(keep.player.target() == gate, "interact ray reaches the Passage seal")
	if "--capture-laws" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://passage-smoke.png")
	var marks_before: int = keep.state.progress.marks
	await _key(KEY_E)
	_check(arena.silence_remaining > 0.0 and keep.state.doors.has(Expedition.PASSAGE_GATE),
		"Passage opens while Silence is active")
	await _key(KEY_E)
	var marks_after: int = keep.state.progress.marks
	_check(not gate.available and keep.state.doors.count(Expedition.PASSAGE_GATE) == 1 and
		marks_after == marks_before - Expedition.PASSAGE_COST, "an open seal cannot be charged twice")
	_place(keep.world.room_center("hearth"))
	arena.silence_remaining = 0.02
	await _ticks(5)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(arena.silence_cooldown > 0.0 and arena.fighter.charges == 2, "cooldown blocks reactivation")
	arena.silence_cooldown = 0.02
	await _ticks(5)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(arena.silence_remaining > 0.0 and arena.fighter.charges == 1, "controller invokes Silence after cooldown")
	arena.silence_remaining = 0.0
	arena.silence_cooldown = 0.0
	keep.ui.configure(1.0, true)
	await get_tree().process_frame
	var hush: Vector2 = keep.ui.touch_buttons.silence.get_global_rect().get_center()
	await _touch_attack(hush, true)
	await _touch_attack(hush, false)
	_check(arena.silence_remaining > 0.0 and arena.fighter.charges == 0, "HUSH touch button invokes Silence")
	# Death saves permanent discoveries and rebuilds the world without the timed effect.
	keep.state.doors.append("tide_gate")
	arena.fighter.hurt_cooldown = 0.0
	arena.fighter.receive(1000.0, keep.player.global_position)
	keep.ui.default_focus.pressed.emit()
	_check(keep.state.items.has(Expedition.SILENCE) and keep.state.items.has(Expedition.PASSAGE) and
		not keep.world.fixtures.passage_seal.available and keep.combat.silence_remaining == 0.0 and
		keep.combat.fighter.charges == 3 and keep.state.progress.marks == marks_after - marks_after / 2,
		"recovery retains both laws and open passage, clears the effect and refills charges")

func _capture_foe(foe: CharacterBody3D, label: String) -> void:
	if "--capture-combat" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		return
	_stage(foe, Vector3(0, 0, 3.52))
	foe._begin_attack(foe.global_position.direction_to(keep.player.global_position))
	await _ticks(19)
	await RenderingServer.frame_post_draw
	keep.view.world.get_texture().get_image().save_png("user://" + label + ".png")

func _launch() -> void:
	keep = Game.instantiate()
	keep.store = Store.new(save_path)
	keep.preferences_path = prefs_path
	add_child(keep)

func _use(id: String, must_target := true) -> void:
	var fixture: Node3D = keep.world.fixtures[id]
	var point := fixture.global_position
	if id in ["rescue", "scribe", "forge"]:
		point += Vector3.UP * 0.98
	var offset := fixture.global_basis.z
	_place(point + offset * 1.19)
	_aim(point)
	await _ticks(3)
	if must_target:
		_check(keep.player.target() == fixture, "interact ray reaches " + id)
	await _key(KEY_E)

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
	Input.flush_buffered_events()
	await get_tree().process_frame
	var up := InputEventJoypadButton.new()
	up.button_index = code
	Input.parse_input_event(up)
	Input.flush_buffered_events()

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
	# Let the audio server release stopped voices before shutting down Godot.
	keep.queue_free()
	for frame in 5:
		await get_tree().process_frame
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(prefs_path)
	print("Combat smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
