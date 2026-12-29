extends RefCounted

static var installed := false

static func install() -> void:
	if installed:
		return
	installed = true
	var keys := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"sprint": [KEY_SHIFT], "interact": [KEY_E], "pause": [KEY_ESCAPE],
		"inventory": [KEY_I], "map": [KEY_M], "fullscreen": [KEY_F11], "attack": [], "guard": [KEY_Q],
		"heavy": [KEY_F], "dodge": [KEY_SPACE], "spell": [KEY_R], "heal": [KEY_H], "silence": [KEY_G],
	}
	for action: String in keys:
		InputMap.add_action(action)
		for code: int in keys[action]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			InputMap.action_add_event(action, key)

	var buttons := {
		"sprint": JOY_BUTTON_LEFT_STICK, "interact": JOY_BUTTON_A,
		"pause": JOY_BUTTON_START, "map": JOY_BUTTON_Y, "attack": JOY_BUTTON_RIGHT_SHOULDER,
		"guard": JOY_BUTTON_LEFT_SHOULDER, "dodge": JOY_BUTTON_B,
		"spell": JOY_BUTTON_X, "heal": JOY_BUTTON_DPAD_UP, "silence": JOY_BUTTON_DPAD_DOWN,
	}
	for action: String in buttons:
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[action]
		InputMap.action_add_event(action, button)

	var axes := {
		"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
		"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	}
	for action: String in axes:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_set_deadzone(action, 0.2)
		var axis := InputEventJoypadMotion.new()
		axis.axis = axes[action][0]
		axis.axis_value = axes[action][1]
		InputMap.action_add_event(action, axis)

	InputMap.action_set_deadzone("heavy", 0.42)
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	InputMap.action_add_event("heavy", trigger)
	var heavy_mouse := InputEventMouseButton.new()
	heavy_mouse.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("heavy", heavy_mouse)

	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mouse)
