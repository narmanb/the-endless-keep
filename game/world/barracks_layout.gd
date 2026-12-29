extends RefCounted

const VERSION := 1
const PASSAGE_WIDTH := 2.4
const PASSAGE_HEIGHT := 2.75

# Each template reserves a through lane linking the fixed-width entry and exit sockets.
const TEMPLATES := [
	{"id": "hearth", "name": "Last Hearth", "size": Vector3(12, 6, 13), "tone": "hearth", "dress": "courtyard"},
	{"id": "gatehouse", "name": "Gatehouse", "size": Vector3(5, 3.7, 8), "tone": "ash", "dress": "piers"},
	{"id": "armory", "name": "Empty Armory", "size": Vector3(9, 4.5, 11), "tone": "bronze", "dress": "benches"},
	{"id": "cells", "name": "Collapsed Cells", "size": Vector3(7.5, 3.5, 10), "tone": "ash", "dress": "cells"},
	{"id": "cistern", "name": "Dry Cistern", "size": Vector3(12, 10.5, 12), "tone": "slate", "dress": "basins"},
	{"id": "watch_post", "name": "Watch Post", "size": Vector3(7, 4, 9), "tone": "bronze", "dress": "watch"},
]

static func resolve(seed: int) -> Array[Dictionary]:
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var result: Array[Dictionary] = []
	var entry := 4.0
	for template: Dictionary in TEMPLATES:
		var room := template.duplicate()
		room.entry_z = entry
		room.exit_z = entry - room.size.z
		room.center_z = (room.entry_z + room.exit_z) / 2.0
		room.detail_side = -1.0 if random.randi_range(0, 1) == 0 else 1.0
		result.append(room)
		entry = room.exit_z
	return result
