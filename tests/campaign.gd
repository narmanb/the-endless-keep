extends "res://tests/expedition.gd"

# Plays from the title to the crown with real damage. A near death refills
# health and is counted. Reports the toll so balance changes can be compared.
const Journal = preload("res://game/progression/journal.gd")
var deaths := 0
var toll := {}
var clock := 0

func _run() -> void:
	RenderingServer.render_loop_enabled = false
	keep = Game.instantiate()
	keep.store = Store.new(save_path)
	keep.preferences_path = preferences_path
	add_child(keep)
	keep.ui.default_focus.pressed.emit()
	clock = Engine.get_physics_frames()
	var key_room: String = keep.state.layout.key_room
	var junction := "armory" if key_room == "cells" else "cells"
	await _walk(190)
	await _use_fixture("barracks_gate")
	await _follow(["gatehouse", "gallery", "stores"])
	var iven: Node3D = keep.world.fixtures.rescue
	await _walk_to(iven.global_position + (keep.player.global_position - iven.global_position).normalized() * 1.3)
	var chest: Vector3 = iven.global_position + Vector3.UP * 0.98 - keep.player.head.global_position
	keep.player.rotation.y = atan2(-chest.x, -chest.z)
	keep.player.head.rotation.x = atan2(chest.y, Vector2(chest.x, chest.z).length())
	await _physics(3)
	await _key(KEY_E)
	_check(keep.state.progress.rescued.has("iven"), "Iven is freed")
	await _walk_to(keep.world.room_center("stores"))
	await _loot()
	await _follow([junction, "crossing", key_room])
	await _use_fixture("iron_key")
	await _loot()
	await _follow(["crossing", junction, "gatehouse", "hearth"])
	await _town()
	await _follow(["gatehouse", junction, "crossing"])
	await _try_gate("iron_gate", "crossing", "cistern", true)
	await _follow(["cistern", "hoist", "watch_post"])
	await _use_fixture("barracks_oath_token")
	await _loot()
	_stamp("Warden down")
	await _try_gate("return_gate", "watch_post", "ward", true)
	await _follow(["ward", junction, "gatehouse", "hearth"])
	await _town()
	await _follow(["gatehouse", junction, "ward", "watch_post", "hoist"])
	await _try_gate("tide_gate", "hoist", "font", true)
	await _follow(["font", "nave", "apse"])
	await _use_fixture("tide_pearl")
	await _follow(["nave", "font", "bindery"])
	await _use_fixture("ledger")
	await _follow(["index"])
	await _use_fixture(["Ash", "Glass", "Salt"][posmod(int(keep.state.seed), 3)])
	await _walk_to(keep.world.room_groups.index.to_global(Vector3(1.04, 0, -2.93)))
	await _follow(["stacks"])
	await _use_fixture("last_page")
	await _loot()
	_stamp("both relics")
	await _walk_to(_at("stacks", Vector3(1.6, 0, -1.6)))
	await _walk_to(_at("stacks", Vector3(1.6, 0, -4.6)))
	await _walk_to(_at("stacks", Vector3(0, 0, -5.2)))
	await _try_gate("mirror_gate", "stacks", "descent", true)
	await _follow(["descent", "court", "other_hearth"])
	await _walk_to(_at("other_hearth", Vector3(0.9, 0, 0.8)))
	await _use_fixture("other_hearth")
	_check(keep.store.read().get("checkpoint") == "other_hearth", "rested below")
	await _walk_to(keep.world.room_center("other_hearth"))
	await _follow(["court"])
	await _try_gate("crown_gate", "court", "throne", true)
	await _follow(["throne"])
	_check(keep.state.defeated.has("throne/king"), "the King falls in a live run")
	await _walk_to(_at("throne", Vector3(0, 0, -3.0)))
	await _use_fixture("unlit_crown")
	_check(keep.page == "crowned", "the campaign ends with the crown")
	_stamp("crown taken")
	print("Marks ", keep.state.progress.marks, " banked ", keep.state.progress.bank, " lessons ", keep.state.progress.abilities,
		" charms ", keep.state.progress.get("charms", []), " ranks ", keep.state.progress.ranks)
	print("Damage taken ", toll, ", times below zero ", deaths)
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(preferences_path)
	print("Campaign failures: ", failures)
	get_tree().quit(1 if failures else 0)

func _stamp(label: String) -> void:
	print("%s at %.1f minutes, %d marks" % [label, (Engine.get_physics_frames() - clock) / 3600.0, keep.state.progress.marks])

func _at(room: String, offset: Vector3) -> Vector3:
	return keep.world.room_groups[room].to_global(offset)

func _loot() -> void:
	for id: String in keep.world.fixtures.keys():
		if id.begins_with("loot/" + keep.current_room + "/"):
			var fixture: Node3D = keep.world.fixtures[id]
			if fixture.available:
				fixture.interact()

# Rest, then spend like a player who wants a better sword.
func _town() -> void:
	await _use_fixture("hearth")
	for perk in ["sword_ward", "opportunist", "third_draught"]:
		keep._show_page("scribe")
		keep.ui.command.emit("progress/learn")
		keep.ui.command.emit("progress/learn/" + perk)
	keep._show_page("forge")
	keep.ui.command.emit("progress/temper/hearthblade")
	keep.ui.command.emit("back")
	await _use_fixture("hearth")

func _fight(foe: CharacterBody3D) -> void:
	var fighter: Node = keep.combat.fighter
	var id: String = foe.id
	var before: float = fighter.health
	for frame in 2400:
		if not is_instance_valid(foe) or foe.behavior == "dead" or not keep.page.is_empty():
			break
		if fighter.health < 25.0:
			# Count the death and play on, so one bad fight cannot hide the rest.
			deaths += 1
			toll[id] = int(toll.get(id, 0)) + roundi(before - fighter.health)
			fighter.health = 100.0
			before = 100.0
		var offset: Vector3 = foe.point() - keep.player.head.global_position
		var flat := Vector2(offset.x, offset.z).length()
		keep.player.rotation.y = atan2(-offset.x, -offset.z)
		keep.player.head.rotation.x = atan2(offset.y, flat)
		var slam: bool = foe.behavior == "windup" and foe.move == "slam"
		_hold("move_back", slam and flat < foe.stats.reach + 0.5)
		_hold("move_forward", not slam and flat > 1.8)
		var bolt := false
		for node in keep.combat.get_children():
			if node.get_script() == keep.combat.Ember and node.hostile and node.global_position.distance_to(keep.player.head.global_position) < 1.7:
				bolt = true
		if bolt or foe.behavior == "leap" or (foe.behavior == "windup" and foe.timer < 0.12 and not slam):
			_hold("guard", true)
		else:
			_hold("guard", false)
			if flat <= 1.95 and fighter.recovery == 0 and fighter.windup == 0 and not slam:
				await _key(KEY_F if keep.player.stamina > 45.0 else KEY_J)
				if keep.player.stamina <= 45.0:
					fighter.request("light")
		await get_tree().physics_frame
	for action in ["guard", "move_forward", "move_back"]:
		Input.action_release(action)
	_check(keep.state.defeated.has(id), "fought %s · lost %d" % [id, roundi(before - fighter.health)])
	toll[id] = int(toll.get(id, 0)) + roundi(before - fighter.health)
	await _physics(12)
	await _loot()
	if fighter.health < 50 and fighter.flasks > 0:
		await _physics(40)
		await _key(KEY_H)
		await _physics(42)

func _hold(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)
