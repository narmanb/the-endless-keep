extends RefCounted

const Store = preload("res://game/persistence/checkpoints.gd")
const PATH := "user://preferences.json"
const FRAME_LIMITS := [0, 60, 30]
const Looks = preload("res://game/presentation/looks.gd")
const DEFAULTS := {
	"height": 180, "style": "keep", "art": "keep", "render": "native", "blend": 0.5, "frame_limit": 0, "sensitivity": 1.0, "sway": true, "interface_scale": 1.0,
	"touch": false, "fullscreen": false, "silence_audio": false,
}

static func load_preferences(file_path := PATH) -> Dictionary:
	var preferences := DEFAULTS.duplicate()
	var raw: Variant = Store._read_json(file_path)
	if not raw is Dictionary or raw.get("version") != 1:
		return preferences
	if Store._number(raw.get("height")) and raw.height == int(raw.height) and Looks.HEIGHTS.has(int(raw.height)):
		preferences.height = int(raw.height)
	var limit: Variant = raw.get("frame_limit")
	if Store._number(limit) and limit == int(limit) and FRAME_LIMITS.has(int(limit)):
		preferences.frame_limit = int(limit)
	for choice: Array in [["style", Looks.STYLES], ["art", Looks.ARTS], ["render", Looks.RENDERS]]:
		var picked: Variant = raw.get(choice[0])
		if picked is String and choice[1].has(picked):
			preferences[choice[0]] = picked
	if Store._number(raw.get("blend")) and Looks.BLENDS.has(float(raw.blend)):
		preferences.blend = float(raw.blend)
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
