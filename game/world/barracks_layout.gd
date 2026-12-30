extends RefCounted

const PASSAGE_WIDTH := 2.4
const PASSAGE_HEIGHT := 2.75

# Each template reserves a through lane linking the fixed-width entry and exit sockets.
const LEGACY_ROOM_COUNT := 6
const CHOIR := ["font", "nave", "apse"]
const ARCHIVE := ["bindery", "index", "stacks"]
const INVERTED := ["descent", "court", "other_hearth", "throne"]
const TEMPLATES := [
	{"id": "hearth", "name": "Last Hearth", "size": Vector3(12, 6, 13), "tone": "hearth", "dress": "courtyard"},
	{"id": "gatehouse", "name": "Gatehouse", "size": Vector3(5, 3.7, 8), "tone": "ash", "dress": "piers"},
	{"id": "armory", "name": "Empty Armory", "size": Vector3(9, 4.5, 11), "tone": "bronze", "dress": "benches"},
	{"id": "cells", "name": "Collapsed Cells", "size": Vector3(7.5, 3.5, 10), "tone": "ash", "dress": "cells"},
	{"id": "cistern", "name": "Dry Cistern", "size": Vector3(12, 10.5, 12), "tone": "slate", "dress": "basins"},
	{"id": "watch_post", "name": "Watch Post", "size": Vector3(7, 4, 9), "tone": "bronze", "dress": "watch"},
	{"id": "gallery", "name": "Shield Gallery", "size": Vector3(7, 4.5, 9), "tone": "ash", "dress": "gallery"},
	{"id": "stores", "name": "Quartermaster's Stores", "size": Vector3(8, 4, 8), "tone": "bronze", "dress": "stores"},
	{"id": "cache", "name": "Sealed Reliquary", "size": Vector3(5, 3.8, 6), "tone": "hearth", "dress": "cache"},
	{"id": "hoist", "name": "Counterweight Hall", "size": Vector3(8, 6.5, 8), "tone": "slate", "dress": "hoist"},
	{"id": "crossing", "name": "The Four Arches", "size": Vector3(9, 5.6, 8), "tone": "bronze", "dress": "crossing"},
	{"id": "ward", "name": "Sentry Ward", "size": Vector3(7, 4, 7), "tone": "ash", "dress": "ward"},
	{"id": "belfry", "name": "Belfry of the Last Roll", "size": Vector3(11, 8, 12), "tone": "slate", "dress": "bells"},
	{"id": "font", "name": "Drowned Cathedral · Font", "size": Vector3(10, 7, 10), "tone": "slate", "dress": "tidal"},
	{"id": "nave", "name": "The Flooded Nave", "size": Vector3(13, 12, 14), "tone": "slate", "dress": "tidal"},
	{"id": "apse", "name": "Apse of Tears", "size": Vector3(11, 10, 11), "tone": "slate", "dress": "tidal"},
	{"id": "bindery", "name": "Infinite Archive · Bindery", "size": Vector3(9, 5, 10), "tone": "bronze", "dress": "shelves"},
	{"id": "index", "name": "The Revolving Index", "size": Vector3(11, 8, 11), "tone": "bronze", "dress": "shelves"},
	{"id": "choristers_vault", "name": "Chorister’s Vault", "size": Vector3(8, 5.5, 8), "tone": "slate", "dress": "vault"},
	{"id": "stacks", "name": "The Redacted Stacks", "size": Vector3(12, 11, 13), "tone": "bronze", "dress": "shelves"},
	{"id": "descent", "name": "Inverted Keep · The Falling Stair", "size": Vector3(9, 9, 10), "tone": "ash", "dress": "inverted"},
	{"id": "court", "name": "The Court Above", "size": Vector3(13, 10.5, 14), "tone": "ash", "dress": "inverted"},
	{"id": "other_hearth", "name": "The Other Hearth", "size": Vector3(7, 4.6, 7.5), "tone": "hearth", "dress": "inverted"},
	{"id": "throne", "name": "Throne of the Unlit King", "size": Vector3(13, 10.5, 14), "tone": "slate", "dress": "inverted"},
]

const DETAILS := {
	"descent": {"tags": ["optional", "entrance"], "difficulty": 1, "landmark": "Falling treads"},
	"court": {"tags": ["optional"], "difficulty": 2, "landmark": "A hearth on the ceiling"},
	"other_hearth": {"tags": ["optional", "safe", "checkpoint"], "difficulty": 0, "landmark": "Second brazier"},
	"throne": {"tags": ["optional", "objective"], "difficulty": 3, "landmark": "Unlit sun"},
	"choristers_vault": {"tags": ["optional", "secret"], "difficulty": 0, "landmark": "The silent choir"},
	"font": {"tags": ["optional", "entrance"], "difficulty": 0, "landmark": "Floodline"},
	"nave": {"tags": ["optional"], "difficulty": 2, "landmark": "Sunken pews"},
	"apse": {"tags": ["optional"], "difficulty": 0, "landmark": "Tide rose"},
	"bindery": {"tags": ["optional", "entrance"], "difficulty": 0, "landmark": "Reader’s ledger"},
	"index": {"tags": ["optional", "puzzle"], "difficulty": 0, "landmark": "Rotating catalogue"},
	"stacks": {"tags": ["optional"], "difficulty": 2, "landmark": "Quill seal"},
	"hearth": {"tags": ["required", "safe", "checkpoint"], "difficulty": 0, "landmark": "Brazier"},
	"gatehouse": {"tags": ["required", "entrance"], "difficulty": 1, "landmark": "Three ribs"},
	"armory": {"tags": ["required"], "difficulty": 1, "landmark": "Weapon benches"},
	"cells": {"tags": ["required"], "difficulty": 1, "landmark": "Barred cells"},
	"cistern": {"tags": ["required"], "difficulty": 2, "landmark": "Suspended wheel"},
	"watch_post": {"tags": ["required", "objective", "checkpoint"], "difficulty": 3, "landmark": "Oath shrine"},
	"gallery": {"tags": ["optional", "loop"], "difficulty": 1, "landmark": "Paired banners"},
	"stores": {"tags": ["optional", "loop"], "difficulty": 1, "landmark": "Supply coffers"},
	"cache": {"tags": ["optional", "secret"], "difficulty": 0, "landmark": "Reliquary"},
	"hoist": {"tags": ["required"], "difficulty": 2, "landmark": "Hanging weights"},
	"crossing": {"tags": ["required", "junction"], "difficulty": 1, "landmark": "Four arches"},
	"belfry": {"tags": ["optional", "puzzle"], "difficulty": 0, "landmark": "Three bronze bells"},
	"ward": {"tags": ["optional", "shortcut"], "difficulty": 1, "landmark": "Sentry bench"},
}

static func resolve(seed: int) -> Array[Dictionary]:
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var result: Array[Dictionary] = []
	var entry := 4.0
	for i in LEGACY_ROOM_COUNT:
		var room := _room(TEMPLATES[i].id)
		room.entry_z = entry
		room.exit_z = entry - room.size.z
		room.center_z = (room.entry_z + room.exit_z) / 2.0
		room.detail_side = -1.0 if random.randi_range(0, 1) == 0 else 1.0
		result.append(room)
		entry = room.exit_z
	return result

# North and south sockets follow the authored center aisle. Side openings
# are reserved in the templates that support transverse traffic.
static func accepts_socket(id: String, index: int) -> bool:
	match id:
		"hearth", "cache", "belfry", "choristers_vault", "throne", "other_hearth":
			return index == 0 if id == "hearth" else index == 2
		"cistern":
			return index in [0, 2]
		"watch_post":
			return index != 0
		_:
			return true

static func has_template(id: String) -> bool:
	return not template(id).is_empty()

static func template(id: String) -> Dictionary:
	for entry: Dictionary in TEMPLATES:
		if entry.id == id:
			return entry
	return {}

static func room_at_origin(id: String, side: int, expanded := false) -> Dictionary:
	var room := _room(id)
	if expanded and id == "watch_post":
		room.size = Vector3(11, 8.5, 12)
	# Keep the sanctuary's existing origin and exact spawn.
	room.center_z = -2.5 if id == "hearth" else 0.0
	room.entry_z = room.center_z + room.size.z * 0.5
	room.exit_z = room.center_z - room.size.z * 0.5
	room.detail_side = side
	return room

static func _room(id: String) -> Dictionary:
	var room := template(id).duplicate()
	room.merge(DETAILS[id].duplicate(true))
	room.region = "Last Hearth" if id == "hearth" else "Forgotten Barracks"
	if id in CHOIR or id == "choristers_vault":
		room.region = "Drowned Cathedral"
	elif id in ARCHIVE:
		room.region = "Infinite Archive"
	elif id in INVERTED:
		room.region = "Inverted Keep"
	room.floor_y = 0.0
	return room
