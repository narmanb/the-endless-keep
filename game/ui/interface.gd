extends Control

signal command(action: String)

const Map = preload("res://game/ui/automap.gd")

const INK := Color("#151418")
const PAPER := Color("#ebe1cb")
const BRASS := Color("#e6ba83")
const MUTED := Color("#bcb0a2")

var safe: Control
var hud: Control
var overlay: Control
var menu_box: VBoxContainer
var room_label: Label
var item_label: Label
var prompt: Label
var notice: Label
var stamina_bar: ProgressBar
var touch_buttons: Dictionary = {}
var touch_visible := false
var preferred_scale := 1.0
var safe_insets := Vector4.ZERO
var using_pad := false
var setting_buttons := {}
var default_focus: Button
var menu_error: Label
var automap: Map
var map_location: Label

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _create_theme()
	safe = Control.new()
	safe.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(safe)
	safe.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_layout)
	_build_hud()
	_layout()

func show_menu(page: String, can_continue: bool, seed: int, prefs: Dictionary) -> void:
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
		menu_error = null
	hud.visible = page.is_empty()
	if page.is_empty():
		notice.text = ""
		return

	default_focus = null
	setting_buttons.clear()
	overlay = ColorRect.new()
	overlay.color = Color("#0e0d11c7")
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
	scroll.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = minf(670 if page == "map" else 510, size.x - 85)
	card.add_theme_stylebox_override("panel", _style(Color("#19171e"), Color("#725a44"), 18))
	center.add_child(card)
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 8)
	card.add_child(menu_box)

	match page:
		"title":
			_heading("The Endless Keep", 43)
			_caption("Last Hearth  /  Forgotten Barracks")
			_button("Continue", "continue", not can_continue)
			_button("New Game", "new")
			_button("Settings", "settings")
			_button("Quit", "quit")
		"confirm_new":
			_heading("Start a new expedition?", 32)
			_caption("Starting over replaces your current checkpoint.")
			_button("Cancel", "back")
			_button("Start New Game", "start")
		"pause":
			_heading("Expedition paused", 35)
			_button("Resume", "resume")
			_button("Automap", "map")
			_button("Settings", "settings")
			_button("Return to Title", "title")
			_caption("Your progress resumes from the last saved checkpoint.")
		"map":
			_heading("Forgotten Barracks", 35)
			map_location = Label.new()
			menu_box.add_child(map_location)
			automap = Map.new()
			automap.custom_minimum_size.y = clampf(size.y * 0.53, 200.0, 350.0)
			menu_box.add_child(automap)
			_caption("H  Last Hearth    □  Visited    ?  Unexplored\n─  Open passage    dashed  Closed    ×  Locked")
			_button("Close Map", "back")
		"settings":
			_heading("Settings", 35)
			_setting("height")
			_setting("sensitivity")
			_setting("sway")
			_setting("interface_scale")
			if not OS.has_feature("mobile"):
				_setting("touch")
				_setting("fullscreen")
			_button("Back", "back")
			update_settings(prefs)
		_:
			assert(false, "Unknown menu page")
	if page == "title" or page == "pause":
		_caption("Seed %d" % seed)
	menu_error = Label.new()
	menu_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_error.add_theme_color_override("font_color", Color("#f0a490"))
	menu_box.add_child(menu_error)
	menu_error.hide()
	if default_focus:
		default_focus.grab_focus()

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
	setting_buttons.height.text = "World resolution   •   " + ("Native" if prefs.height == 0 else "%dp" % prefs.height)
	setting_buttons.sensitivity.text = "Look sensitivity   •   %d%%" % roundi(prefs.sensitivity * 100.0)
	setting_buttons.sway.text = "Camera sway   •   " + _on_off(prefs.sway)
	setting_buttons.interface_scale.text = "Interface scale   •   %d%%" % roundi(prefs.interface_scale * 100.0)
	if setting_buttons.has("touch"):
		setting_buttons.touch.text = "Touch controls   •   " + _on_off(prefs.touch)
		setting_buttons.fullscreen.text = "Fullscreen   •   " + _on_off(prefs.fullscreen)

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
	for action in ["interact", "attack", "guard", "pause", "map"]:
		if touch_buttons[action].get_global_rect().has_point(at):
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
	notice.offset_left = -285
	notice.offset_right = 285
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.offset_top = -82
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

	for entry in [["move", "MOVE"], ["interact", "ACT"], ["attack", "STRIKE"], ["guard", "GUARD"], ["pause", "PAUSE"], ["map", "MAP"]]:
		var label := Label.new()
		label.text = entry[1]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.add_theme_stylebox_override("normal", _style(Color("#1b171fce"), Color("#b39370"), 0))
		hud.add_child(label)
		touch_buttons[entry[0]] = label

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
	_place_touch("move", PRESET_BOTTOM_LEFT, Rect2(6, -1.55 * unit, 1.35 * unit, 1.35 * unit))
	_place_touch("interact", PRESET_BOTTOM_RIGHT, Rect2(-2.5 * unit, -1.24 * unit, unit, unit))
	_place_touch("attack", PRESET_BOTTOM_RIGHT, Rect2(-1.24 * unit, -1.24 * unit, unit, unit))
	_place_touch("guard", PRESET_BOTTOM_RIGHT, Rect2(-1.24 * unit, -2.5 * unit, unit, unit))
	_place_touch("pause", PRESET_TOP_RIGHT, Rect2(-1.3 * unit, 0, 1.3 * unit, unit * 0.63))
	_place_touch("map", PRESET_TOP_RIGHT, Rect2(-2.57 * unit, 0, 1.08 * unit, unit * 0.63))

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

func _heading(text: String, base_size: int) -> void:
	var label := Label.new()
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	label.add_theme_font_override("font", serif)
	label.add_theme_font_size_override("font_size", roundi(base_size * preferred_scale))
	label.add_theme_color_override("font_color", BRASS)
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_box.add_child(label)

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
