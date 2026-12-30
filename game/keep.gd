extends Node

const Bindings = preload("res://game/player/bindings.gd")
const Explorer = preload("res://game/player/explorer.gd")
const Barracks = preload("res://game/world/barracks.gd")
const WorldView = preload("res://game/presentation/world_view.gd")
const Looks = preload("res://game/presentation/looks.gd")
const Interface = preload("res://game/ui/interface.gd")
const Store = preload("res://game/persistence/checkpoints.gd")
const Preferences = preload("res://game/persistence/preferences.gd")
const Expedition = preload("res://game/world/expedition_layout.gd")
const Journal = preload("res://game/progression/journal.gd")
const SERVICES := ["storage", "forge", "scribe", "hearth_gateway", "watch_gateway", "other_gateway"]
const Arena = preload("res://game/combat/arena.gd")

var store := Store.new()
var preferences_path := Preferences.PATH
var preferences: Dictionary
var state: Dictionary
var seed_override: Variant = null
var view: WorldView
var ui: Interface
var world: Barracks
var player: Explorer
var combat: Arena
var combat_enabled := true
var attack_finger := -1
var attack_hold := 0.0
var page := "title"
var settings_origin := "title"
var controls_origin := "pause"
var move_finger := -1
var look_finger := -1
var guard_finger := -1
var touch_origin := Vector2.ZERO
var notice_seconds := 0.0
var pointer_guard_ready := true
var inventory_origin := ""
var pending_recovery := {}
var recovery_saved := false
var current_room := ""
var map_origin := ""
var fresh_title_world := true

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Bindings.install()
	_read_arguments()
	preferences = Preferences.load_preferences(preferences_path)
	view = WorldView.new()
	add_child(view)
	ui = Interface.new()
	add_child(ui)
	ui.command.connect(_command)
	_build_run(Store.new_run(_starting_seed()))
	_apply_settings()
	_show_page("title")

func _build_run(data: Dictionary) -> void:
	if is_instance_valid(world):
		view.world.remove_child(world)
		world.queue_free()
	state = data.duplicate(true)
	world = Barracks.new()
	world.guard_objective = combat_enabled
	view.world.add_child(world)
	world.build(state)
	world.interacted.connect(_world_interaction)
	player = Explorer.new()
	world.add_child(player)
	player.place(world.spawns[state.checkpoint])
	current_room = state.checkpoint
	if not state.visited.has(current_room):
		state.visited.append(current_room)
	combat = null
	if combat_enabled:
		combat = Arena.new()
		combat.world = world
		combat.explorer = player
		combat.state = state
		combat.reported.connect(_notice)
		combat.player_hurt.connect(_on_hurt)
		combat.keep_action_sounds = preferences.silence_audio
		world.add_child(combat)
	else:
		player.attack_requested.connect(func() -> void: _notice("Strike input ready", 1.2))
	player.sway_enabled = preferences.sway
	player.sensitivity = preferences.sensitivity

func _show_page(next: String) -> void:
	page = next
	_clear_touch()
	if is_instance_valid(player):
		player.clear_intent()
	if page == "title":
		# Frame the gate beside the title and keep the first-person weapon out of view.
		player.camera.hide()
		player.camera.global_transform = Transform3D(Basis.from_euler(Vector3(0.235, 0.63, 0)), Vector3(0, 1.58, 1.0))
	elif page.is_empty() and fresh_title_world:
		player.camera.transform = Transform3D.IDENTITY
		player.camera.show()
		fresh_title_world = false
	get_tree().paused = not page.is_empty()
	view.suspend_rendering(get_tree().paused)
	var capture := page.is_empty() and not OS.has_feature("mobile")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	if not Input.is_action_pressed("guard"):
		pointer_guard_ready = true
	var can_continue := page in ["title", "fallen"] and not store.read().is_empty()
	var menu_seed := _starting_seed() if page in ["title", "confirm_new"] else int(state.seed)
	ui.show_menu(page, can_continue, menu_seed, preferences, state)
	if page == "map":
		ui.map_heading.text = world.rooms_by_id[current_room].region
		ui.map_location.text = "Last visited · " + world.rooms_by_id[current_room].name
		ui.automap.configure(world, state, player.global_position, -player.global_basis.z, current_room)

func _command(action: String) -> void:
	match action:
		"continue":
			var checkpoint := store.read()
			if checkpoint.is_empty():
				ui.show_error("No readable checkpoint is available.")
				return
			_build_run(checkpoint)
			_show_page("")
			_notice("Checkpoint restored.")
		"inventory":
			inventory_origin = page
			_show_page("inventory")
		"recover":
			_recover()
		"travel", "muster", "turn":
			_gateway_action(action)
		"new":
			if not FileAccess.file_exists(store.path):
				_start_new()
			else:
				_show_page("confirm_new")
		"reroll":
			if page == "confirm_new":
				var candidate := randi_range(1, Store.MAX_SEED)
				var previous: Dictionary = store.read().get("layout", state.layout)
				for attempt in 32:
					if Expedition.generate(candidate) != previous:
						_start_new(candidate)
						return
					candidate = wrapi(candidate + 1, 1, Store.MAX_SEED)
				ui.show_error("Could not find another route. Try again.")
		"start":
			_start_new()
		"resume":
			_show_page("")
		"map":
			map_origin = page
			_show_page("map")
		"controls":
			controls_origin = page
			_show_page("controls")
		"credits":
			_show_page("credits")
		"graphics":
			_show_page("graphics")
		"settings":
			settings_origin = page
			_show_page("settings")
		"back":
			_back()
		"title":
			_show_page("title")
		"quit":
			get_tree().quit()
		_:
			if action.begins_with("progress/"):
				_progress_action(action)
			elif action.begins_with("setting_"):
				_adjust_setting(action.trim_prefix("setting_"))

func _start_new(seed_value: int = _starting_seed()) -> void:
	var initial := Store.new_run(seed_value)
	if store.write(initial) != OK:
		ui.show_error("Could not create the starting checkpoint. Check available storage.")
		return
	# The first title has a pristine, paused run already built at the selected seed.
	if not fresh_title_world or state != initial:
		_build_run(initial)
	_show_page("")
	if ui.touch_visible:
		_notice("Left side moves. Right side looks.\nAim at the gate and tap ACT.", 9.0)
	else:
		_notice("Aim at the gate and press %s to enter the Barracks." % ("A" if ui.using_pad else "E"), 9.0)

func _back() -> void:
	match page:
		"":
			_show_page("pause")
		"pause":
			_show_page("")
		"credits", "graphics":
			_show_page("settings")
		"settings":
			_show_page(settings_origin)
		"controls":
			_show_page(controls_origin)
		"inventory":
			_show_page(inventory_origin)
		"crowned":
			_show_page("")
		"map":
			_show_page(map_origin)
		"confirm_new":
			_show_page("title")
		_:
			if page in SERVICES:
				_show_page("")

func _world_interaction(kind: String, id: String) -> void:
	match kind:
		"bell":
			_notice(world.bells.ring(id, state), 5.0)
		"catalogue":
			_notice(Barracks.Wings.read_index(world, state, id), 7.0)
		"note":
			_notice("By order: no fire is to be lit in the Court Above. He can smell it. Bring the pearl if you mean to end him.", 9.0)
		"inscription":
			_notice(world.bells.inscription(), 9.0)
		"passage":
			if state.progress.marks < Expedition.PASSAGE_COST:
				_notice("The sealed door asks for %d loose marks." % Expedition.PASSAGE_COST)
				return
			state.progress.marks -= Expedition.PASSAGE_COST
			state.doors.append(id)
			world.fixtures[id].raise_gate()
			_notice("The choir door opens. This route will stay open.")
		"door":
			state.doors.append(id)
			_notice({
				"barracks_gate": "The Barracks gate is open.",
				"iron_gate": "The iron gate is open.",
				"tide_gate": "Drowned Cathedral ahead. Guard to wade quietly. The side aisle leads to the Archive.",
				"return_gate": "Shortcut open. Follow the passage back to the Gatehouse.",
				"hidden_cache": "A hidden reliquary lies beyond.",
				Expedition.MIRROR_GATE: "The shelves turn over. The floor beyond was a ceiling once.",
				Expedition.CROWN_GATE: "The pearl dims. Something on the throne lifts its head.",
			}.get(id, "Passage opened."))
		"locked":
			_notice({
				Expedition.PASSAGE: "The choir door is sealed. Find Passage beneath the rose window.",
				"index_seal": "The page is bound. Read the ledger in the Bindery, then turn the Index.",
				"iron_key": "Find the Iron Key in a side chamber.",
				"last_page": "The door is a blank page. Bring the name it lost.",
				"tide_pearl": "An empty socket the size of a pearl. The choir kept one beneath the rose window.",
				"king": "Defeat the Unlit King to take his crown.",
				"warden": "Defeat the Cinder Warden to claim the Oath Token.",
			}.get(id, "Recover the Oath Token at the Watch Post to open this gate."))
		"talk":
			var hint := "Raise the gate and take the side path by the Four Arches to find the Iron Key."
			if world.legacy:
				hint = "The Watch Post is beyond the Dry Cistern. You can save there."
			elif state.items.has("barracks_oath_token"):
				hint = "You brought back the oath. Rest at the brazier before you leave again."
			_notice(hint, 6.5)
		"service":
			_show_page(id)
		"rescue":
			state.progress.rescued.append("iven")
			state.progress.quests.append("rescue_iven")
			var scribe: Node3D = world.fixtures.scribe
			scribe.show()
			scribe.available = true
			scribe.collision_layer = 1
			_notice(Journal.DIALOGUE.rescue, 7.0)
		"item":
			state.items.append(id)
			if id in ["tide_pearl", "last_page", "choir_votive"]:
				state.progress.marks += 24
			if id == "unlit_crown":
				_crown()
				return
			if id == "sentry_pay":
				state.progress.marks += 12
			if id == Expedition.PASSAGE:
				world.fixtures[Expedition.PASSAGE_GATE].caption = "Invoke Passage · %d marks" % Expedition.PASSAGE_COST
			if id == "barracks_oath_token":
				state.progress.quests.append("barracks_oath")
				state.progress.unlocks.append("watch_gateway")
			_notice({
				"barracks_oath_token": "Oath Token recovered. Return by shortcut or open the Cathedral in Counterweight Hall." if world.fixtures.has("tide_gate") else "Oath Token recovered. The gateway is awake.",
				Expedition.SILENCE: "Silence learned. Use %s to cross the nave quietly for one bolt charge." % ui.silence_control(),
				Expedition.PASSAGE: "Passage learned. Look for a blue seal off the nave. Opening it costs %d marks." % Expedition.PASSAGE_COST,
				"choir_votive": "The choir left an offering for the living. You found 24 marks.",
				"last_page": "The missing name returns to the page. You found 24 marks.",
				"tide_pearl": "A pearl from the drowned choir. You found 24 marks.",
				"iron_key": "Iron Key recovered. It opens the gate to the Dry Cistern.",
				"sentry_pay": "Twelve marks wrapped in a desertion order. The Ward stirs.",
				"bellheart": "Bellheart recovered. Each draught now heals 15 more health.",
				"reliquary_seal": "You recovered the seal from the hidden reliquary.",
			}.get(id, "Item recovered."), 8.0 if id in [Expedition.SILENCE, Expedition.PASSAGE] else 5.0)
		"checkpoint":
			var updated := _checkpoint(id)
			if store.write(updated) != OK:
				_notice("Checkpoint could not be saved.", 4.0)
				return
			state.checkpoint = id
			state.combat = updated.combat
			if id in ["hearth", "other_hearth"] and is_instance_valid(combat):
				combat.fighter.rest()
			else:
				player.restore_stamina()
			_notice("Checkpoint saved.")

func _interact() -> void:
	var fixture := player.target()
	if fixture:
		fixture.interact()

func _process(delta: float) -> void:
	if not page.is_empty():
		return
	if not Input.is_action_pressed("guard"):
		pointer_guard_ready = true
	var guarded := guard_finger >= 0 or (pointer_guard_ready and Input.is_action_pressed("guard"))
	if guarded and not player.guarding and not is_instance_valid(combat):
		_notice("Guard held", 1.1)
	player.set_guard(guarded)
	if attack_finger >= 0:
		attack_hold += delta
	if is_instance_valid(combat):
		var enemy := combat.tracked
		var focus := is_instance_valid(enemy) and enemy.room_id == combat.room_id
		var warning := ""
		if focus and enemy.behavior == "windup":
			warning = {"bolt": "Bolt incoming", "volley": "Volley incoming", "leap": "Leap incoming",
				"slam": "Slam! Get clear"}.get(enemy.move, "Bell toll incoming" if enemy.type == "watcher" else "Strike incoming")
		ui.update_combat(combat.fighter.health, combat.fighter.flasks, combat.fighter.charges,
			enemy.stats.name if focus else "", enemy.health / float(enemy.stats.health) if focus else 0.0, warning)
		ui.update_silence(state.items.has(Expedition.SILENCE), combat.silence_remaining, combat.silence_cooldown, combat.fighter.charges)
	else:
		ui.update_silence(false, 0.0, 0.0, 0)
		ui.update_combat(-1.0, 0, 0, "", 0.0)
	ui.update_touch_state(move_finger >= 0, guarded)
	view.set_view_angle(player.head.rotation.x, deg_to_rad(player.camera.fov))
	if notice_seconds > 0:
		notice_seconds -= delta
		if notice_seconds <= 0:
			ui.message("")
	var fixture := player.target()
	var caption: String = fixture.interaction_label() if fixture else ""
	var room_id := world.room_at(player.global_position)
	var room_name := "Passage"
	if not room_id.is_empty():
		current_room = room_id
		room_name = world.rooms_by_id[room_id].name
		if not state.visited.has(room_id):
			state.visited.append(room_id)
	ui.update_hud(room_name, player.stamina, state.items, caption)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(ui):
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		ui.using_pad = true
	elif event is InputEventKey or event is InputEventMouseMotion:
		ui.using_pad = false
	if event.is_action_pressed("fullscreen") and not OS.has_feature("mobile"):
		_adjust_setting("fullscreen")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("inventory") and page in ["", "pause", "inventory"]:
		if page == "inventory":
			_back()
		else:
			_command("inventory")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and page in ["", "pause", "map"]:
		if page == "map":
			_back()
		else:
			_command("map")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or (not page.is_empty() and event.is_action_pressed("ui_cancel")):
		_back()
		get_viewport().set_input_as_handled()
		return
	if not page.is_empty():
		return

	if event is InputEventScreenTouch:
		_touch_contact(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and ui.touch_visible:
		_touch_drag(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.turn(event.screen_relative, 0.0022)
	elif event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("attack") and event.device != InputEvent.DEVICE_ID_EMULATION:
		player.attack()
	elif is_instance_valid(combat):
		if event.is_action_pressed("silence"):
			combat.invoke_silence()
			get_viewport().set_input_as_handled()
			return
		for move in ["heavy", "dodge", "spell", "heal"]:
			if event.is_action_pressed(move):
				combat.fighter.request(move)
				get_viewport().set_input_as_handled()
				return

func _touch_contact(event: InputEventScreenTouch) -> void:
	if not ui.touch_visible:
		return
	if not event.pressed or event.canceled:
		if event.index == move_finger:
			move_finger = -1
			player.touch_motion = Vector2.ZERO
		if event.index == look_finger:
			look_finger = -1
		if event.index == guard_finger:
			guard_finger = -1
		if event.index == attack_finger:
			if not event.canceled and is_instance_valid(combat):
				combat.fighter.request("heavy" if attack_hold >= 0.32 else "light")
			attack_finger = -1
		return

	var action := ui.touch_action(event.position)
	match action:
		"pause":
			_show_page("pause")
		"map":
			_command("map")
		"interact":
			_interact()
		"guard":
			if guard_finger < 0:
				guard_finger = event.index
		"attack":
			if not is_instance_valid(combat):
				player.attack()
			elif attack_finger < 0:
				attack_finger = event.index
				attack_hold = 0.0
		"silence":
			if is_instance_valid(combat):
				combat.invoke_silence()
		"dodge", "spell", "heal":
			if is_instance_valid(combat):
				combat.fighter.request(action)
		_:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.5:
				if move_finger < 0:
					move_finger = event.index
					touch_origin = event.position
			elif look_finger < 0:
				look_finger = event.index

func _touch_drag(event: InputEventScreenDrag) -> void:
	var height := maxf(1.0, get_viewport().get_visible_rect().size.y)
	if event.index == move_finger:
		player.touch_motion = ((event.position - touch_origin) / (height * 0.095)).limit_length()
	elif event.index == look_finger:
		player.turn(event.relative / height, 3.15)

func _clear_touch() -> void:
	move_finger = -1
	look_finger = -1
	guard_finger = -1
	attack_finger = -1
	attack_hold = 0.0
	pointer_guard_ready = false
	if is_instance_valid(player):
		player.touch_motion = Vector2.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_instance_valid(player) and page.is_empty():
			_show_page("pause")

func _adjust_setting(key: String) -> void:
	match key:
		"height":
			preferences.height = _next_option(Looks.HEIGHTS, preferences.height)
		"style":
			preferences.style = _next_option(Looks.STYLES.keys(), preferences.style)
		"art":
			preferences.art = _next_option(Looks.ARTS.keys(), preferences.art)
		"render":
			preferences.render = _next_option(Looks.RENDERS.keys(), preferences.render)
		"blend":
			preferences.blend = _next_option(Looks.BLENDS, preferences.blend)
		"look_reset":
			preferences.merge(Looks.DEFAULTS, true)
		"frame_limit":
			preferences.frame_limit = _next_option(Preferences.FRAME_LIMITS, preferences.frame_limit)
		"sensitivity":
			preferences.sensitivity = _next_option([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], preferences.sensitivity)
		"interface_scale":
			preferences.interface_scale = _next_option([0.8, 0.9, 1.0, 1.1, 1.25], preferences.interface_scale)
		"sway", "touch", "fullscreen", "silence_audio":
			preferences[key] = not preferences[key]
		_:
			return
	_apply_settings()
	if key == "interface_scale" and page == "settings":
		_show_page("settings")
		ui.setting_buttons.interface_scale.grab_focus()
	else:
		ui.update_settings(preferences)
	if Preferences.save_preferences(preferences, preferences_path) != OK:
		ui.show_error("Settings changed for this session. They could not be saved.")

func _apply_settings() -> void:
	if is_instance_valid(combat):
		combat.keep_action_sounds = preferences.silence_audio
	Engine.max_fps = preferences.frame_limit
	view.apply_look(preferences)
	view.set_view_angle(player.head.rotation.x, deg_to_rad(player.camera.fov))
	player.sensitivity = preferences.sensitivity
	player.sway_enabled = preferences.sway
	ui.configure(preferences.interface_scale, OS.has_feature("mobile") or preferences.touch)
	if OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return
	var target := Window.MODE_FULLSCREEN if preferences.fullscreen else Window.MODE_WINDOWED
	if get_window().mode != target:
		get_window().mode = target

func _next_option(options: Array, current: Variant) -> Variant:
	return options[(options.find(current) + 1) % options.size()]

func _starting_seed() -> int:
	if seed_override != null:
		return seed_override
	var saved := store.read()
	return int(saved.get("seed", Store.DEFAULT_SEED))

func _read_arguments() -> void:
	for value in OS.get_cmdline_user_args():
		var argument := value.trim_prefix("--seed=")
		if value.begins_with("--seed=") and argument.is_valid_int():
			seed_override = clampi(argument.to_int(), -Store.MAX_SEED, Store.MAX_SEED)

func _notice(text: String, seconds := 2.7) -> void:
	ui.message(text)
	notice_seconds = seconds


func _checkpoint(destination: String) -> Dictionary:
	var updated := state.duplicate(true)
	updated.checkpoint = destination
	if destination in ["hearth", "other_hearth"]:
		updated.combat = Store.COMBAT_DEFAULT.duplicate()
		updated.combat.flasks += int(updated.progress.abilities.has("third_draught"))
	elif is_instance_valid(combat):
		var fighter := combat.fighter
		updated.combat = {"health": fighter.health, "flasks": fighter.flasks, "charges": fighter.charges}
	return updated

func _progress_action(command: String) -> void:
	if page not in ["inventory", "forge", "storage", "scribe"]:
		return
	var at_hearth := world.room_at(player.global_position) == "hearth"
	var action := command.get_slice("/", 1)
	var item := command.get_slice("/", 2)
	var draft: Dictionary = state.progress.duplicate(true)
	var failure := Journal.change(draft, action, item, at_hearth)
	if not failure.is_empty():
		ui.show_error(failure)
		return
	if at_hearth:
		var updated := _checkpoint("hearth")
		updated.progress = draft
		if store.write(updated) != OK:
			ui.show_error("The sanctuary could not save this change.")
			return
		state.checkpoint = "hearth"
		state.combat = updated.combat
	state.progress = draft
	_show_page(page)

func _gateway_action(action: String) -> void:
	if page not in ["hearth_gateway", "watch_gateway", "other_gateway"]:
		return
	if page != "other_gateway" and not state.progress.unlocks.has("watch_gateway"):
		return
	var at_hearth := page == "hearth_gateway"
	if world.room_at(player.global_position) != ("hearth" if at_hearth else page.trim_suffix("_gateway").replace("watch", "watch_post").replace("other", "other_hearth")):
		return
	if action == "turn":
		if at_hearth and Journal.can_turn(state):
			_turn_keep()
		return
	var destination := "watch_post" if at_hearth and action == "travel" else "hearth"
	var updated := _checkpoint(destination)
	if action == "muster":
		if not at_hearth:
			return
		updated.defeated = updated.defeated.filter(func(id): return id in Journal.LASTING)
		updated.progress.claims = updated.progress.claims.filter(func(id): return id in Journal.LASTING)
		updated.progress.musters += 1
	if store.write(updated) != OK:
		ui.show_error("The gateway could not save your progress.")
		return
	_build_run(updated)
	_show_page("")
	if action == "muster":
		_notice("The Barracks have rallied. Depart from Last Hearth.")

func _crown() -> void:
	state.progress.quests.append("unlit_king")
	var spoils := "You take up the Kingsbrand."
	if state.progress.gear.has("kingsbrand") or state.progress.chest.has("kingsbrand"):
		state.progress.marks += 60
		spoils = "Sixty marks were melted into the band."
	else:
		state.progress.gear.append("kingsbrand")
		state.progress.equipped = "kingsbrand"
	if not state.progress.unlocks.has("watch_gateway"):
		state.progress.unlocks.append("watch_gateway")
	_show_page("crowned")
	ui.crown_spoils.text = spoils

func _turn_keep() -> void:
	var candidate := randi_range(1, Store.MAX_SEED)
	for attempt in 64:
		if Expedition.generate(candidate) != state.layout:
			break
		candidate = wrapi(candidate + 1, 1, Store.MAX_SEED)
	var next := Store.turned(state, candidate)
	if store.write(next) != OK:
		ui.show_error("The Keep could not save this turning.")
		return
	_build_run(next)
	_show_page("")
	_notice("The Keep turns over. Depth %d. Its walls and its dead are not where you left them." % (int(next.progress.depth) + 1), 8.0)

func _recover() -> void:
	if page != "fallen" or pending_recovery.is_empty():
		return
	if not recovery_saved and store.write(pending_recovery) != OK:
		ui.show_error("Recovery could not save. Free some storage and retry.")
		return
	var recovered := pending_recovery
	pending_recovery = {}
	_build_run(recovered)
	_show_page("")
	_notice("Returned to Last Hearth with your surviving marks.")

func _on_hurt(dead: bool, bearing: float, strength: float, blocked: bool) -> void:
	if dead:
		pending_recovery = _checkpoint("hearth")
		pending_recovery.progress.marks -= int(pending_recovery.progress.marks) / 2
		recovery_saved = store.write(pending_recovery) == OK
		_show_page("fallen")
		if not recovery_saved:
			ui.show_error("Recovery could not save. Free some storage and retry.")
	else:
		ui.hurt_mark.show_hit(bearing, strength, blocked)
