extends RefCounted

# Five chests a route, in corners the seed picks. Contents are fixed by the
# seed too, so reloading a checkpoint never changes what a chest holds.
const Paint = preload("res://game/art/pigments.gd")
const Kit = preload("res://game/art/keep_kit.gd")
const Journal = preload("res://game/progression/journal.gd")
const COUNT := 5
# Room: x, z from the room's center, then the facing.
const CORNERS := {
	"armory": Vector3(-3.6, 4.5, PI / 2), "gallery": Vector3(2.75, 3.7, -PI / 2),
	"stores": Vector3(-3.3, 3.2, PI / 2), "cells": Vector3(-2.95, 4.1, PI / 2),
	"hoist": Vector3(-3.3, -3.2, PI / 2), "cistern": Vector3(5.1, 5.1, -PI / 2),
	"ward": Vector3(2.75, 2.7, -PI / 2), "font": Vector3(4.2, 4.1, -PI / 2),
	"descent": Vector3(3.7, 4.0, -PI / 2), "court": Vector3(5.6, -5.9, -PI / 2),
}

static func chosen(state: Dictionary) -> Array:
	if int(state.layout.version) < 6:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(state.seed) ^ 0x5EA1
	var rooms := CORNERS.keys()
	for i in range(rooms.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: String = rooms[i]
		rooms[i] = rooms[j]
		rooms[j] = held
	return rooms.slice(0, COUNT)

static func install(world: Node3D, k: Kit, room: Dictionary, state: Dictionary) -> void:
	if room.id not in chosen(state):
		return
	var id := "chest/" + str(room.id)
	var opened: bool = state.progress.claims.has(id)
	var spot: Vector3 = CORNERS[room.id]
	_chest(k, opened)
	var fixture = world._fixture(k, id, "chest", "Open the coffer", Vector3(spot.x, 0.36, room.center_z + spot.y), Vector3(1.0, 0.72, 0.66))
	fixture.rotation.y = spot.z
	fixture.available = not opened
	fixture.set_meta("paint", k.material)

static func _chest(k: Kit, opened: bool) -> void:
	k.box(Vector3(0, -0.10, 0), Vector3(0.98, 0.50, 0.62), Paint.WOOD)
	for x in [-0.40, 0.0, 0.40]:
		k.box(Vector3(x, -0.10, 0), Vector3(0.10, 0.53, 0.66), Paint.IRON)
	if opened:
		k.box(Vector3(0, 0.40, -0.30), Vector3(0.98, 0.52, 0.12), Paint.WOOD)
		k.box(Vector3(0, 0.16, 0.0), Vector3(0.86, 0.02, 0.50), Paint.IRON, Color("403345"))
	else:
		k.box(Vector3(0, 0.24, 0), Vector3(1.02, 0.20, 0.66), Paint.WOOD)
		k.box(Vector3(0, 0.16, 0), Vector3(1.04, 0.06, 0.69), Paint.BRASS)
		k.box(Vector3(0, 0.12, 0.35), Vector3(0.20, 0.24, 0.05), Paint.BRASS, Kit.GOLD, 0.0, 0.55)

# Returns what was found. Records the claim on the state it is given.
static func open(world: Node3D, id: String, state: Dictionary) -> String:
	var progress: Dictionary = state.progress
	if progress.claims.has(id):
		return ""
	progress.claims.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(state.seed) ^ id.hash()
	var order := chosen(state).find(id.get_slice("/", 1))
	var missing: Array = Journal.CHARMS.keys().filter(func(charm): return charm not in progress.get("charms", []))
	var found := ""
	# Two of the five always hold a charm while there are charms left to find.
	if order < 2 and not missing.is_empty():
		var charm: String = missing[rng.randi_range(0, missing.size() - 1)]
		if not progress.has("charms"):
			progress.charms = []
		progress.charms.append(charm)
		if progress.get("charm", "").is_empty():
			progress.charm = charm
		found = "%s. %s" % [Journal.CHARMS[charm].name, Journal.CHARMS[charm].description]
	else:
		var marks := roundi(rng.randi_range(12, 24) * (1.0 + 0.35 * int(progress.get("depth", 0))))
		progress.marks += marks
		found = "%d ember marks under a folded cloak." % marks
	var fixture: Node3D = world.fixtures[id]
	fixture.available = false
	for part in fixture.get_children():
		if part is MeshInstance3D:
			part.queue_free()
	var room: Dictionary = world.rooms_by_id[id.get_slice("/", 1)]
	# Rebuild the lid with the room's own paint and light.
	var kit := Kit.new(fixture, room, 1)
	kit.material = fixture.get_meta("paint")
	kit.brush.set_material(kit.material)
	_chest(kit, true)
	kit.finish(fixture)
	return found
