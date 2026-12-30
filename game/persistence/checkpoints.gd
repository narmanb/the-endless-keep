extends RefCounted

const Expedition = preload("res://game/world/expedition_layout.gd")
const Journal = preload("res://game/progression/journal.gd")
const VERSION := 3
const DEFAULT_SEED := 180013
const MAX_SEED := 2147483647
const COMBAT_DEFAULT := {"health": 100.0, "flasks": 2, "charges": 3}
const CHECKPOINTS := ["hearth", "watch_post", "other_hearth"]

var path: String

func _init(file_path := "user://checkpoint.json") -> void:
	path = file_path

static func new_run(seed: int) -> Dictionary:
	return {
		"version": VERSION, "seed": seed, "checkpoint": "hearth", "items": [], "doors": [],
		"layout": Expedition.generate(seed), "visited": ["hearth"],
		"combat": COMBAT_DEFAULT.duplicate(), "defeated": [], "progress": Journal.fresh(),
	}

# A new Keep around the same traveller. Knowledge, steel and marks come along.
# Keys, relics and the route do not.
const KEPT := ["law_silence", "law_passage", "bellheart"]
static func turned(state: Dictionary, seed: int) -> Dictionary:
	var next := new_run(seed)
	next.items = state.items.filter(func(id): return id in KEPT)
	var old: Dictionary = state.progress
	for field in ["marks", "bank", "gear", "chest", "equipped", "ranks", "rescued", "abilities"]:
		next.progress[field] = old[field].duplicate() if old[field] is Array or old[field] is Dictionary else old[field]
	for field in ["charms", "charm"]:
		if old.has(field):
			next.progress[field] = old[field].duplicate() if old[field] is Array else old[field]
	next.progress.depth = int(old.get("depth", 0)) + 1
	next.combat.flasks += int(old.abilities.has("third_draught"))
	return next

func read() -> Dictionary:
	var data: Variant = _read_json(path)
	if valid(data):
		if data.version == 1:
			data.erase("combat")
			data.erase("defeated")
			data.layout = {"version": 1}
			data.visited = ["hearth"]
			if data.checkpoint != "hearth":
				data.visited.append(data.checkpoint)
		var needs_journal: bool = data.version != VERSION or not data.has("progress")
		data.version = VERSION
		data.seed = int(data.seed)
		Expedition.normalize(data.layout)
		if not data.has("combat"):
			data.combat = COMBAT_DEFAULT.duplicate()
		if not data.has("defeated"):
			data.defeated = []
		if needs_journal:
			data.progress = Journal.fresh()
			if data.items.has("barracks_oath_token"):
				data.progress.quests.append("barracks_oath")
				data.progress.unlocks.append("watch_gateway")
		return data
	return {}

func write(data: Dictionary) -> Error:
	if not valid(data):
		return ERR_INVALID_DATA
	return write_json(path, data)

static func valid(data: Variant) -> bool:
	if not data is Dictionary or (data.get("version") != 1 and data.get("version") != 2 and data.get("version") != VERSION):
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
	if data.version == 1:
		return true
	if data.version == VERSION and not Journal.valid(data.get("progress")):
		return false
	if not Expedition.validate(data.get("layout")).is_empty() or not data.get("visited") is Array:
		return false
	if data.has("defeated"):
		if not data.defeated is Array:
			return false
		for id: Variant in data.defeated:
			if not id is String:
				return false
	if data.has("combat"):
		if not data.combat is Dictionary:
			return false
		for key: String in COMBAT_DEFAULT:
			var value: Variant = data.combat.get(key)
			if not _number(value) or value < 0.0 or value > COMBAT_DEFAULT[key] + int(key == "flasks"):
				return false
			if (key == "health" and value == 0.0) or (key != "health" and value != floorf(value)):
				return false
	var known := ["hearth", "gatehouse", "armory", "cells", "cistern", "watch_post"]
	if data.layout.version >= Expedition.ORIGINAL_GRAPH:
		known = Expedition.by_id(data.layout).keys()
		if data.doors.has(Expedition.PASSAGE_GATE) and not known.has(Expedition.VAULT):
			return false
		var walked := Expedition.reachable(data.layout, [], data.doors, "hearth", [], false)
		if not walked.has(data.checkpoint):
			return false
		for id: String in data.doors:
			var required: String = Expedition.GATES.get(id, "")
			if not required.is_empty() and not data.items.has(required):
				return false
		for id: Variant in data.visited:
			if not walked.has(id):
				return false
	for id: Variant in data.visited:
		if not known.has(id):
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
