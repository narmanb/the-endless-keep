extends RefCounted

const Store = preload("res://game/persistence/checkpoints.gd")
const PATH := "user://preferences.json"
const HEIGHTS := [180, 360, 540, 0]
const DEFAULTS := {
	"height": 180, "sensitivity": 1.0, "sway": true, "interface_scale": 1.0,
	"touch": false, "fullscreen": false, "silence_audio": false,
}

static func load_preferences(file_path := PATH) -> Dictionary:
	var preferences := DEFAULTS.duplicate()
	var raw: Variant = Store._read_json(file_path)
	if not raw is Dictionary or raw.get("version") != 1:
		return preferences
	if Store._number(raw.get("height")) and raw.height == int(raw.height) and HEIGHTS.has(int(raw.height)):
		preferences.height = int(raw.height)
	for key in ["sway", "touch", "fullscreen", "silence_audio"]:
		if raw.get(key) is bool:
			preferences[key] = raw[key]
	if Store._number(raw.get("sensitivity")):
		preferences.sensitivity = clampf(raw.sensitivity, 0.35, 2.5)
	if Store._number(raw.get("interface_scale")):
		preferences.interface_scale = clampf(raw.interface_scale, 0.8, 1.25)
	return preferences

static func save_preferences(preferences: Dictionary, file_path := PATH) -> Error:
	var data := preferences.duplicate()
	data.version = 1
	return Store.write_json(file_path, data)
