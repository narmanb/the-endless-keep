extends Control

signal command(action: String)

const Journal = preload("res://game/progression/journal.gd")
const Looks = preload("res://game/presentation/looks.gd")
const Map = preload("res://game/ui/automap.gd")
const HurtMark = preload("res://game/ui/hurt_mark.gd")

const INK := Color("#151418")
const PAPER := Color("#ebe1cb")
const BRASS := Color("#e6ba83")
const MUTED := Color("#bcb0a2")
const CRIMSON := Color("#c16c64")

var safe: Control
var hud: Control
var overlay: Control
var menu_box: VBoxContainer
var room_label: Label
var item_label: Label
var prompt: Label
var notice: Label
var stamina_bar: ProgressBar
var health_bar: ProgressBar
var enemy_bar: ProgressBar
var enemy_label: Label
var attack_warning: Label
var supplies: Label
var hurt_mark: HurtMark
var touch_buttons: Dictionary = {}
var touch_visible := false
var preferred_scale := 1.0
var safe_insets := Vector4.ZERO
var using_pad := false
var setting_buttons := {}
var default_focus: Button
var menu_error: Label
var automap: Map
var silence_status: Label
var map_heading: Label
var crown_spoils: Label
var map_location: Label

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _create_theme()
	hurt_mark = HurtMark.new()
	add_child(hurt_mark)
	safe = Control.new()
	safe.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(safe)
	safe.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_layout)
	_build_hud()
	_layout()

func show_menu(page: String, can_continue: bool, seed: int, prefs: Dictionary, run := {}) -> void:
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
		menu_error = null
	hud.visible = page.is_empty()
	hurt_mark.visible = hud.visible
	if page.is_empty():
		notice.text = ""
		return

	default_focus = null
	setting_buttons.clear()
	overlay = ColorRect.new()
	# Leave the scene visible beside the graphics card so each look can be judged.
	overlay.color = Color("#0e0d1122") if page in ["title", "graphics"] else Color("#0e0d11c7")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30 + roundi(safe_insets.x))
	margin.add_theme_constant_override("margin_top", 16 + roundi(safe_insets.y))
	margin.add_theme_constant_override("margin_right", 30 + roundi(safe_insets.z))
	margin.add_theme_constant_override("margin_bottom", 16 + roundi(safe_insets.w))
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	center.size_flags_vertical = SIZE_EXPAND_FILL
	if page in ["title", "graphics"]:
		center.size_flags_horizontal = SIZE_SHRINK_BEGIN
	scroll.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = minf(670 if page == "map" else (390 if page == "graphics" else 510), size.x - 85)
	card.add_theme_stylebox_override("panel", _style(Color("#19171e"), Color("#725a44"), 18))
	center.add_child(card)
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 8)
	card.add_child(menu_box)

	match page:
		"title":
			_heading("The Endless Keep", 43)
			_caption("Find the Iron Key and reclaim the Warden’s oath.")
			_caption("Below the Archive, something older waits. If you fall, you lose half your loose marks.")
			_button("Continue", "continue", not can_continue)
			_button("New Game", "new")
			_button("Settings", "settings")
			_button("Quit", "quit")
		"confirm_new":
			_heading("Start a new expedition?", 32)
			_caption("Starting over replaces your current checkpoint.")
			_caption(Journal.DEATH_RULE)
			_button("Cancel", "back")
			_button("Start New Game · Seed %d" % seed, "start")
			_button("Start New Game · Different route", "reroll")
		"fallen":
			_heading("You fell in the Keep", 35)
			_caption(Journal.DEATH_RULE)
			_button("Return to Last Hearth", "recover")
		"crowned":
			_heading("The King is out", 40)
			crown_spoils = _heading("", 23)
			_caption("The crown is cold and heavier than it looks. Under it the Keep has already begun to turn.")
			_caption("Depth %d   ·   Foes put down %d   ·   Marks in hand %d" % [int(run.progress.get("depth", 0)) + 1, run.defeated.size(), run.progress.marks])
			_caption("Carry it home. The oath gateway at Last Hearth will turn the Keep over: a new route, harder foes, richer marks and hotter forges. You keep your gear, lessons and marks.")
			_button("Go on", "back")
		"pause":
			_heading("Expedition paused", 35)
			_button("Resume", "resume")
			_button("Automap", "map")
			_button("Inventory", "inventory")
			_button("Controls", "controls")
			_button("Settings", "settings")
			_button("Return to Title", "title")
			_caption("Your progress resumes from the last saved checkpoint.")
		"controls":
			_heading("Controls", 35)
			if touch_visible:
				_caption("Drag on the left half to move and on the right to look. Aim the dot and tap ACT.")
				_caption("Tap STRIKE for a light blow. Hold and release for a heavy strike.")
				_caption("Hold GUARD. Tap DODGE to step away and BOLT to cast. HEAL uses a draught.")
			elif using_pad:
				_caption("Sticks move and look. A interacts. Y opens the map.")
				_caption("RB strikes. RT uses a heavy strike. LB guards. B dodges.")
				_caption("X casts an ember bolt. D-pad Up drinks a draught.")
			else:
				_caption("WASD moves. Mouse looks. E interacts. M opens the map.")
				_caption("Left click strikes. Right click or F uses a heavy strike. Q guards. Space dodges.")
				_caption("R casts an ember bolt. H drinks a draught.")
			_caption("Once learned, use %s to invoke Silence." % silence_control())
			_caption("Raise your guard just before impact for a perfect guard.")
			_button("Back", "back")
		"map":
			map_heading = _heading("Expedition map", 35)
			map_location = Label.new()
			menu_box.add_child(map_location)
			automap = Map.new()
			automap.custom_minimum_size.y = clampf(size.y - 86.0 - 281.0 * preferred_scale, 200.0, 350.0)
			menu_box.add_child(automap)
			_caption(_objective(run))
			_caption("H  Last Hearth    □  Visited    ?  Unexplored\n─  Open passage    dashed  Closed    ×  Locked")
			_button("Close Map", "back")
		"inventory", "storage", "forge", "scribe", "hearth_gateway", "watch_gateway", "other_gateway":
			_progress_page(page, run)
		"settings":
			_heading("Settings", 35)
			_button("Graphics", "graphics")
			_setting("frame_limit")
			_setting("sensitivity")
			_setting("sway")
			_setting("interface_scale")
			_setting("silence_audio")
			if not OS.has_feature("mobile"):
				_setting("touch")
				_setting("fullscreen")
			_button("Credits and licenses", "credits")
			_button("Back", "back")
			update_settings(prefs)
		"graphics":
			_heading("Graphics", 35)
			for key in ["height", "style", "art", "render", "blend"]:
				_setting(key)
			_button("Restore the Keep look", "setting_look_reset")
			_button("Back", "back")
			update_settings(prefs)
		"credits":
			_heading("The Endless Keep", 35)
			_caption("Build " + ProjectSettings.get_setting("application/config/version"))
			_caption("An original game by narmanb. Castle, creatures, painted materials and sounds created for The Endless Keep. Optional graphics styles and effects adapted from The Unwritten Path by narmanb.")
			_button("Back", "back")
			_heading("Godot Engine", 25)
			_caption(Engine.get_license_text())
			_engine_notices()
		_:
			assert(false, "Unknown menu page")
	if page == "title" or page == "pause":
		var depth := int(run.progress.get("depth", 0)) if run.has("progress") else 0
		_caption("Seed %d" % seed + ("   ·   Depth %d" % (depth + 1) if depth > 0 else ""))
	menu_error = Label.new()
	menu_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_error.add_theme_color_override("font_color", Color("#f0a490"))
	menu_box.add_child(menu_error)
	menu_error.hide()
	if default_focus:
		default_focus.grab_focus()

func _engine_notices() -> void:
	var authors := PackedStringArray()
	for component: Dictionary in Engine.get_copyright_info():
		authors.append(component.name)
		for part: Dictionary in component.parts:
			authors.append(" · ".join(part.copyright))
			authors.append(part.license + "\n")
	_caption("\n".join(authors))
	var licenses := Engine.get_license_info()
	for name_key: String in licenses:
		_heading(name_key, 22)
		_caption(licenses[name_key])
	_button("Back", "back")

func _objective(run: Dictionary) -> String:
	if run.items.has("unlit_crown"):
		return "Carry the crown to the oath gateway at Last Hearth and turn the Keep."
	if run.layout.version >= 6 and run.items.has("barracks_oath_token"):
		if run.doors.has("crown_gate"):
			return "Defeat the Unlit King."
		if run.doors.has("mirror_gate"):
			return "Go down through the Inverted Keep." if run.items.has("tide_pearl") else "The throne door wants the Tide Pearl from the Cathedral."
		if run.items.has("last_page"):
			return "Read the page to the blank door in the Redacted Stacks."
		if run.doors.has("tide_gate"):
			return "Find the Tide Pearl in the Cathedral and the last page in the Archive."
		return "Open the tide gate in Counterweight Hall. Two relics wait beyond."
	if run.items.has("barracks_oath_token"):
		return "Oath recovered · Save at a shrine or take a gateway."
	if run.defeated.has(Journal.WARDEN):
		return "Claim the Oath Token at the Watch Post."
	if run.layout.version == 1 or run.doors.has("iron_gate"):
		return "Defeat the Cinder Warden at the Watch Post."
	if run.items.has("iron_key"):
		return "Open the iron gate at the Four Arches."
	return "Find the Iron Key near the Four Arches."

func _progress_page(page: String, run: Dictionary) -> void:
	var journal: Dictionary = run.progress
	var title: String = {
		"inventory": "Inventory", "storage": "Sanctuary chest", "forge": "Mara’s forge",
		"scribe": "Iven the scribe", "hearth_gateway": "Oath gateway", "watch_gateway": "Oath gateway", "other_gateway": "Oath gateway",
	}[page]
	_heading(title, 35)
	if page in ["inventory", "storage", "forge"]:
		_caption("%d loose marks   ·   %d banked" % [journal.marks, journal.bank])
	match page:
		"inventory":
			for item: String in journal.gear:
				_weapon(journal, item)
				var selected: bool = journal.equipped == item
				_button("Unequip" if selected else "Equip " + Journal.GEAR[item].name,
					"progress/unequip" if selected else "progress/equip/" + item)
			if journal.equipped.is_empty():
				_caption("Unarmed · Short strikes with reduced damage.")
			for charm: String in journal.get("charms", []):
				var worn: bool = journal.get("charm", "") == charm
				_caption("%s%s · %s" % [Journal.CHARMS[charm].name, " · Worn" if worn else "", Journal.CHARMS[charm].description])
				_button(("Take off " if worn else "Wear ") + Journal.CHARMS[charm].name, "progress/charm/" + charm)
			for item: String in run.items:
				var description: String = {
					"iron_key": "Iron Key · Opens the way to the Dry Cistern.",
					"barracks_oath_token": "Oath Token · Opens the return shortcut and oath gateways.",
					"sentry_pay": "Desertion order · Leave the cells barred. Take the last pay and flee.",
					"law_silence": "Silence · Spend one bolt charge to quiet your actions for 12 seconds.",
					"law_passage": "Passage · Open the sealed choir door for ten loose marks.",
					"choir_votive": "Choir’s votive · An offering for those who return.",
					"unlit_crown": "The unlit crown · Turns the Keep over at the Last Hearth gateway.",
					"index_seal": "Index seal · Unbinds the last page and weakens the Censor.",
					"last_page": "Last page · The names of those left in the cells.",
					"tide_pearl": "Tide pearl · The choir fell silent when the water rose.",
					"bellheart": "Bellheart · Draughts restore 57 health instead of 42.",
					"reliquary_seal": "Reliquary Seal · A keepsake recovered behind loose masonry.",
				}.get(item, item)
				_caption(description)
			if journal.abilities.has("kindled_bolt"):
				_caption("Kindled Bolt · Ember bolts deal 14 more damage.")
			for perk: String in Journal.PERKS:
				if journal.abilities.has(perk):
					_caption("%s · %s" % [Journal.PERKS[perk].name, Journal.PERKS[perk].description])
		"storage":
			_button("Bank loose marks", "progress/bank", journal.marks == 0)
			_button("Withdraw banked marks", "progress/withdraw", journal.bank == 0)
			for item: String in journal.gear:
				_button("Store " + Journal.GEAR[item].name, "progress/store/" + item)
			for item: String in journal.chest:
				_button("Take " + Journal.GEAR[item].name, "progress/take/" + item)
		"forge":
			_caption(Journal.smith_line(run))
			for item: String in Journal.GEAR:
				var ware: Dictionary = Journal.GEAR[item]
				if ware.price == 0 or journal.gear.has(item) or journal.chest.has(item):
					continue
				_caption(ware.description)
				_button("Buy %s · %d marks" % [ware.name, ware.price], "progress/buy/" + item, journal.marks < ware.price)
			for item: String in journal.gear:
				_weapon(journal, item)
				if journal.ranks.get(item, 0) < Journal.max_rank(journal):
					var cost := Journal.price(journal, item)
					_button("Temper · %d marks · +6 damage" % cost, "progress/temper/" + item,
						journal.marks < cost)
		"scribe":
			_caption(Journal.scribe_line(run))
			_caption("%d loose marks" % journal.marks)
			if not journal.abilities.has("kindled_bolt"):
				_button("Learn Kindled Bolt · Free", "progress/learn")
			for perk: String in Journal.PERKS:
				var lesson: Dictionary = Journal.PERKS[perk]
				if journal.abilities.has(perk):
					_caption("%s · Learned" % lesson.name)
					continue
				_caption(lesson.description)
				_button("Learn %s · %d marks" % [lesson.name, lesson.price], "progress/learn/" + perk, journal.marks < lesson.price)
		_:
			if page == "other_gateway":
				_button("Return to Last Hearth", "travel")
			elif journal.unlocks.has("watch_gateway"):
				_button("Travel to Watch Post" if page == "hearth_gateway" else "Return to Last Hearth",
					"travel")
				if page == "hearth_gateway":
					_caption("Rally restores ordinary foes and their loot. Your map, gates and Warden victory stay recorded.")
					_button("Rally the Barracks", "muster")
					if Journal.can_turn(run):
						_caption("Turning the Keep builds a new route at depth %d. Foes are stronger and pay more, and Mara can temper two ranks further. You keep marks, gear, lessons, laws and the Bellheart. Keys and relics stay behind." % (int(journal.get("depth", 0)) + 2))
						_button("Turn the Keep", "turn")
			else:
				_caption("Claim the Oath Token at the Watch Post to awaken the gateways.")
	_button("Back", "back")

func _weapon(journal: Dictionary, item: String) -> void:
	var weapon: Dictionary = Journal.GEAR[item]
	var rank: int = journal.ranks.get(item, 0)
	var detail := "%s%s%s" % [weapon.name, " +%d" % rank if rank > 0 else "",
		" · Equipped" if journal.equipped == item else ""]
	_heading(detail, 23)
	_caption(weapon.description)

func message(text: String) -> void:
	notice.text = text

func show_error(text: String) -> void:
	if is_instance_valid(overlay):
		menu_error.text = text
		menu_error.show()
	else:
		message(text)

func update_settings(prefs: Dictionary) -> void:
	if setting_buttons.is_empty():
		return
	if setting_buttons.has("height"):
		_describe_look(prefs)
		return
	setting_buttons.frame_limit.text = "Frame limit   •   " + ("Display default" if prefs.frame_limit == 0 else "%d FPS" % prefs.frame_limit)
	setting_buttons.sensitivity.text = "Look sensitivity   •   %d%%" % roundi(prefs.sensitivity * 100.0)
	setting_buttons.sway.text = "Camera sway and hit shake   •   " + _on_off(prefs.sway)
	setting_buttons.interface_scale.text = "Interface scale   •   %d%%" % roundi(prefs.interface_scale * 100.0)
	setting_buttons.silence_audio.text = "Keep action sounds during Silence   •   " + _on_off(prefs.silence_audio)
	if setting_buttons.has("touch"):
		setting_buttons.touch.text = "Touch controls   •   " + _on_off(prefs.touch)
		setting_buttons.fullscreen.text = "Fullscreen   •   " + _on_off(prefs.fullscreen)

func _describe_look(prefs: Dictionary) -> void:
	setting_buttons.height.text = "Resolution   •   " + ("Native" if prefs.height == 0 else "%dp" % prefs.height)
	setting_buttons.style.text = "Style   •   " + Looks.STYLES[prefs.style]
	setting_buttons.art.text = "Art   •   " + Looks.ARTS[prefs.art]
	setting_buttons.render.text = "Render   •   " + Looks.RENDERS[prefs.render]
	setting_buttons.blend.text = "Paint blend   •   %d%%" % roundi(prefs.blend * 100.0)
	setting_buttons.blend.disabled = not prefs.render.begins_with("paint")

func update_hud(room: String, stamina: float, items: Array, target_caption: String) -> void:
	room_label.text = room
	var carried := PackedStringArray()
	if items.has("iron_key"):
		carried.append("Iron Key")
	if items.has("barracks_oath_token"):
		carried.append("Oath Token")
	if items.has("reliquary_seal"):
		carried.append("Reliquary Seal")
	item_label.text = "  ·  ".join(carried)
	stamina_bar.value = stamina
	stamina_bar.visible = stamina < 99.5
	var control := "ACT" if touch_visible else ("A" if using_pad else "E")
	prompt.text = "[%s] %s" % [control, target_caption] if not target_caption.is_empty() else ""

func silence_control() -> String:
	return "HUSH" if touch_visible else ("D-pad Down" if using_pad else "G")

func update_silence(learned: bool, remaining: float, cooldown: float, charges: int) -> void:
	touch_buttons.silence.visible = touch_visible and learned
	silence_status.visible = learned
	if not learned:
		return
	if remaining > 0.0:
		silence_status.text = "Silence · %ds" % ceili(remaining)
		silence_status.modulate = Color("#97f0ed")
	elif cooldown > 0.0:
		silence_status.text = "Silence recovers · %ds" % ceili(cooldown)
		silence_status.modulate = MUTED
	else:
		silence_status.text = "Silence · %s" % (silence_control() if charges > 0 else "no charges")
		silence_status.modulate = BRASS

func configure(scale_factor: float, show_touch: bool) -> void:
	preferred_scale = scale_factor
	touch_visible = show_touch
	theme.default_font_size = roundi(19.0 * preferred_scale)
	_layout()
	for button: Button in setting_buttons.values():
		button.custom_minimum_size.y = roundf(37.0 * preferred_scale)

func update_touch_state(moving: bool, guarding: bool) -> void:
	touch_buttons.move.modulate = BRASS if moving else Color.WHITE
	touch_buttons.guard.modulate = BRASS if guarding else Color.WHITE

func touch_action(at: Vector2) -> String:
	if not touch_visible:
		return ""
	for action in ["interact", "attack", "guard", "pause", "map", "dodge", "spell", "heal", "silence"]:
		if touch_buttons[action].visible and touch_buttons[action].get_global_rect().has_point(at):
			return action
	return ""

func _build_hud() -> void:
	hud = Control.new()
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	safe.add_child(hud)
	hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	room_label = _hud_text(PRESET_TOP_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	item_label = _hud_text(PRESET_TOP_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	item_label.position.y = 31
	item_label.modulate = BRASS
	# Anchor to the camera center even on devices with asymmetric safe areas.
	var reticle := Panel.new()
	reticle.mouse_filter = MOUSE_FILTER_IGNORE
	reticle.add_theme_stylebox_override("panel", _style(PAPER, INK, 0))
	add_child(reticle)
	reticle.set_anchors_and_offsets_preset(PRESET_CENTER)
	reticle.offset_left = -3
	reticle.offset_top = -3
	reticle.offset_right = 3
	reticle.offset_bottom = 3
	hud.visibility_changed.connect(func() -> void: reticle.visible = hud.visible)

	prompt = _hud_text(PRESET_CENTER, HORIZONTAL_ALIGNMENT_CENTER)
	prompt.offset_left = -250
	prompt.offset_right = 250
	prompt.offset_top = 31
	notice = _hud_text(PRESET_CENTER_BOTTOM, HORIZONTAL_ALIGNMENT_CENTER)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.grow_vertical = GROW_DIRECTION_BEGIN
	notice.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	notice.offset_top = -42
	notice.offset_bottom = -42
	notice.modulate = BRASS

	stamina_bar = ProgressBar.new()
	stamina_bar.show_percentage = false
	stamina_bar.mouse_filter = MOUSE_FILTER_IGNORE
	stamina_bar.add_theme_stylebox_override("background", _style(INK, Color("#725a44"), 0))
	stamina_bar.add_theme_stylebox_override("fill", _style(BRASS, BRASS, 0))
	hud.add_child(stamina_bar)
	stamina_bar.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	stamina_bar.offset_left = -95
	stamina_bar.offset_right = 95
	stamina_bar.offset_top = -32
	stamina_bar.offset_bottom = -24

	health_bar = _meter(PRESET_TOP_LEFT, Rect2(0, 64, 156, 9), CRIMSON, 100.0)
	supplies = _hud_text(PRESET_TOP_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	supplies.position.y = 78
	silence_status = _hud_text(PRESET_TOP_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	silence_status.position.y = 108
	silence_status.hide()
	enemy_label = _hud_text(PRESET_CENTER_TOP, HORIZONTAL_ALIGNMENT_CENTER)
	enemy_label.offset_left = -180
	enemy_label.offset_right = 180
	enemy_label.offset_top = 8
	enemy_bar = _meter(PRESET_CENTER_TOP, Rect2(-107, 41, 214, 7), CRIMSON, 1.0)
	enemy_bar.hide()
	attack_warning = _hud_text(PRESET_CENTER_TOP, HORIZONTAL_ALIGNMENT_CENTER)
	attack_warning.offset_top = 50
	attack_warning.offset_left = -176
	attack_warning.offset_right = 176
	attack_warning.modulate = Color("#ffbf80")

	for entry in [["move", "MOVE"], ["interact", "ACT"], ["attack", "STRIKE"], ["guard", "GUARD"], ["pause", "PAUSE"], ["map", "MAP"], ["dodge", "DODGE"], ["spell", "BOLT"], ["heal", "HEAL"], ["silence", "HUSH"]]:
		var label := Label.new()
		label.text = entry[1]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.add_theme_stylebox_override("normal", _style(Color("#1b171fce"), Color("#b39370"), 0))
		hud.add_child(label)
		touch_buttons[entry[0]] = label

func _meter(anchor: int, bounds: Rect2, color: Color, maximum: float) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.max_value = maximum
	meter.show_percentage = false
	meter.mouse_filter = MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("background", _style(INK, Color("#725a44"), 0))
	meter.add_theme_stylebox_override("fill", _style(color, color, 0))
	hud.add_child(meter)
	meter.set_anchors_and_offsets_preset(anchor)
	meter.offset_left = bounds.position.x
	meter.offset_top = bounds.position.y
	meter.offset_right = bounds.end.x
	meter.offset_bottom = bounds.end.y
	return meter

func update_combat(health: float, flasks: int, charges: int, threat: String, remaining: float, warning := "") -> void:
	health_bar.visible = health >= 0.0
	supplies.visible = health >= 0.0
	health_bar.value = health
	supplies.text = "Draughts %d   ·   Bolts %d" % [flasks, charges]
	attack_warning.text = warning
	enemy_label.text = threat
	enemy_bar.visible = not threat.is_empty()
	enemy_bar.value = remaining

func _layout() -> void:
	if not is_instance_valid(hud):
		return
	safe_insets = Vector4(22, 16, 22, 16)
	if OS.has_feature("mobile"):
		var bounds := DisplayServer.get_display_safe_area()
		var pixels := get_window().size
		if bounds.has_area() and pixels.x > 0 and pixels.y > 0:
			var scale_to_canvas := size / Vector2(pixels)
			safe_insets += Vector4(maxi(0, bounds.position.x) * scale_to_canvas.x,
				maxi(0, bounds.position.y) * scale_to_canvas.y,
				maxi(0, pixels.x - bounds.end.x) * scale_to_canvas.x,
				maxi(0, pixels.y - bounds.end.y) * scale_to_canvas.y)
	safe.offset_left = safe_insets.x
	safe.offset_top = safe_insets.y
	safe.offset_right = -safe_insets.z
	safe.offset_bottom = -safe_insets.w
	var unit := clampf(size.y * 0.105, 50.0, 82.0) * preferred_scale
	# Grow wrapped notices upward, clear of stamina and the nearest touch target.
	var margin := unit * 3.74 + 12.0 if touch_visible else 0.0
	var half_width := minf(348.0, (size.x - safe_insets.x - safe_insets.z) * 0.5 - margin)
	notice.offset_left = -half_width
	notice.offset_right = half_width
	_place_touch("move", PRESET_BOTTOM_LEFT, Rect2(6, -1.55 * unit, 1.35 * unit, 1.35 * unit))
	_place_touch("interact", PRESET_BOTTOM_RIGHT, Rect2(-2.5 * unit, -1.24 * unit, unit, unit))
	_place_touch("attack", PRESET_BOTTOM_RIGHT, Rect2(-1.24 * unit, -1.24 * unit, unit, unit))
	_place_touch("guard", PRESET_BOTTOM_RIGHT, Rect2(-1.24 * unit, -2.5 * unit, unit, unit))
	_place_touch("pause", PRESET_TOP_RIGHT, Rect2(-1.3 * unit, 0, 1.3 * unit, unit * 0.63))
	_place_touch("map", PRESET_TOP_RIGHT, Rect2(-2.57 * unit, 0, 1.08 * unit, unit * 0.63))
	_place_touch("spell", PRESET_TOP_RIGHT, Rect2(-2.57 * unit, unit * 0.79, 1.08 * unit, unit * 0.71))
	_place_touch("heal", PRESET_TOP_RIGHT, Rect2(-1.3 * unit, unit * 0.79, 1.3 * unit, unit * 0.71))
	_place_touch("silence", PRESET_BOTTOM_RIGHT, Rect2(-2.5 * unit, -2.5 * unit, unit, unit))
	touch_buttons.silence.visible = touch_visible and silence_status.visible
	_place_touch("dodge", PRESET_BOTTOM_RIGHT, Rect2(-3.74 * unit, -1.24 * unit, unit, unit))

func _place_touch(action: String, anchor: int, bounds: Rect2) -> void:
	var label: Label = touch_buttons[action]
	label.set_anchors_and_offsets_preset(anchor)
	label.offset_left = bounds.position.x
	label.offset_top = bounds.position.y
	label.offset_right = bounds.end.x
	label.offset_bottom = bounds.end.y
	label.visible = touch_visible
	label.add_theme_font_size_override("font_size", roundi(16.0 * preferred_scale))

func _hud_text(anchor: int, alignment: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = alignment
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_outline_color", Color("#17121be6"))
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(label)
	label.set_anchors_and_offsets_preset(anchor)
	return label

func _heading(text: String, base_size: int) -> Label:
	var label := Label.new()
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	label.add_theme_font_override("font", serif)
	label.add_theme_font_size_override("font_size", roundi(base_size * preferred_scale))
	label.add_theme_color_override("font_color", BRASS)
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_box.add_child(label)
	return label

func _caption(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", MUTED)
	menu_box.add_child(label)

func _button(text: String, action: String, disabled := false) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = disabled
	button.custom_minimum_size.y = roundf(37.0 * preferred_scale)
	button.pressed.connect(func() -> void: command.emit(action))
	menu_box.add_child(button)
	if default_focus == null and not disabled:
		default_focus = button
	return button

func _setting(key: String) -> void:
	setting_buttons[key] = _button("", "setting_" + key)

func _create_theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 19
	result.set_color("font_color", "Label", PAPER)
	result.set_color("font_color", "Button", PAPER)
	result.set_color("font_disabled_color", "Button", Color("#857c75"))
	result.set_color("font_hover_color", "Button", BRASS)
	result.set_color("font_pressed_color", "Button", BRASS)
	result.set_stylebox("normal", "Button", _style(Color("#26212a"), Color("#564a46"), 7))
	result.set_stylebox("hover", "Button", _style(Color("#372b32"), BRASS, 7))
	result.set_stylebox("pressed", "Button", _style(INK, BRASS, 7))
	result.set_stylebox("disabled", "Button", _style(INK, Color("#373033"), 7))
	var focus := _style(Color.TRANSPARENT, BRASS, 0)
	result.set_stylebox("focus", "Button", focus)
	return result

func _style(fill: Color, border: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

func _on_off(value: bool) -> String:
	return "On" if value else "Off"
