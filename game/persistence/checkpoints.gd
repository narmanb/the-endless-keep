extends RefCounted

const VERSION := 1
const DEFAULT_SEED := 180013
const MAX_SEED := 2147483647
const CHECKPOINTS := ["hearth", "watch_post"]

var path: String

func _init(file_path := "user://checkpoint.json") -> void:
	path = file_path

static func new_run(seed: int) -> Dictionary:
	return {"version": VERSION, "seed": seed, "checkpoint": "hearth", "items": [], "doors": []}

func read() -> Dictionary:
	var data: Variant = _read_json(path)
	if valid(data):
		return data
	return {}

func write(data: Dictionary) -> Error:
	if not valid(data):
		return ERR_INVALID_DATA
	return write_json(path, data)

static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != VERSION:
		return false
	var seed: Variant = data.get("seed")
	if not _number(seed) or seed != floorf(seed) or seed < -MAX_SEED or seed > MAX_SEED:
		return false
	if not CHECKPOINTS.has(data.get("checkpoint")):
		return false
	for key in ["items", "doors"]:
		if not data.get(key) is Array:
			return false
		for id: Variant in data[key]:
			if not id is String:
				return false
	return true

static func _number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value))

static func _read_json(file_path: String) -> Variant:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return null
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return null
	return json.data

static func write_json(file_path: String, data: Dictionary) -> Error:
	var temporary := file_path + ".writing"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, file_path)
