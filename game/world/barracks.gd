extends Node3D

signal interacted(kind: String, id: String)

const Layout = preload("res://game/world/barracks_layout.gd")
const Expedition = preload("res://game/world/expedition_layout.gd")
const Fixture = preload("res://game/world/fixture.gd")
const Kit = preload("res://game/art/keep_kit.gd")
const Paint = preload("res://game/art/pigments.gd")
const Encounters = preload("res://game/combat/encounters.gd")
const Models = preload("res://game/art/combat_models.gd")
const Dressing = preload("res://game/art/barracks_kit.gd")
const Wings = preload("res://game/world/wings.gd")
const Caches = preload("res://game/world/caches.gd")
const Inverted = preload("res://game/world/inverted.gd")
const Belfry = preload("res://game/world/belfry.gd")
const SKY = preload("res://game/art/twilight.gdshader")
const ITEM_ID := "barracks_oath_token"

var rooms: Array[Dictionary]
var fixtures := {}
var spawns := {}
var plan: Dictionary
var rooms_by_id := {}
var room_groups := {}
var links: Array = []
var inventory: Array
var legacy: bool
var guard_objective := false
var slain: Array
var bells: Belfry

func build(state: Dictionary) -> void:
	plan = state.layout
	legacy = plan.version == 1
	inventory = state.items
	slain = state.defeated
	_prepare_rooms(int(state.seed))
	# The illustrated sky supplies no image-based lighting. Draw a distant
	# dome so the Compatibility renderer can skip radiance cubemap generation.
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.height = 150.0
	sphere.radius = 75.0
	var sky_paint := ShaderMaterial.new()
	sky_paint.shader = SKY
	sphere.material = sky_paint
	dome.mesh = sphere
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)

	for room in rooms:
		var group: Node3D = room_groups[room.id]
		var kit := Kit.new(group, room, int(state.seed) ^ room.id.hash())
		_shell(kit, room, room.sockets)
		match room.dress:
			"tidal", "shelves", "vault":
				Wings.furnish(kit, room)
			"inverted":
				Inverted.furnish(kit, room, int(state.seed))
			"courtyard":
				_courtyard(kit, room)
			"piers":
				_gatehouse(kit, room)
			"basins":
				_cistern(kit, room)
			"benches", "cells", "watch":
				_quarters(kit, room)
			_:
				_side_room(kit, room)
		if room.id == "belfry":
			bells = Belfry.new()
			bells.furnish(kit, state)
		else:
			Dressing.furnish(kit, room, not legacy and plan.version >= Expedition.BELFRY)
		kit.bake_lights()
		kit.finish(group)
		if room.id == "belfry":
			bells.install(self, kit, state)
		elif room.id == "hearth":
			_hearth_fixtures(kit, room, state)
		elif room.id == "watch_post":
			_watch_fixtures(kit, room, state)
		if room.dress in ["tidal", "shelves"]:
			Wings.install(self, kit, room, state)
		Caches.install(self, kit, room, state)
		if room.dress == "inverted":
			Inverted.install(self, kit, room, state)
		if plan.version >= Expedition.PASSAGE_LAW:
			Wings.install_law(self, kit, room, state)
		if room.id == "ward":
			Dressing.shield(kit, Vector3.ZERO, 0.55, true)
			var cache := _fixture(kit, "sentry_pay", "item", "Search behind the scarred shield",
				Vector3(2.31, 1.62, room.exit_z + 0.26), Vector3(1.08, 1.28, 0.25))
			if state.items.has("sentry_pay"):
				cache.consume()
		if room.id == ("armory" if legacy else "stores") and not state.progress.rescued.has("iven"):
			_person(kit, "rescue", "rescue", "Free the trapped scribe", Vector3(-2.22, 0, room.center_z - 2.35))
		if not legacy:
			if room.id == plan.key_room:
				_collectible(kit, Expedition.KEY, "Take the Iron Key",
					Vector3(0.95, 1.43, room.center_z - 1.8), state.items)
			elif room.id == "cache":
				_collectible(kit, "reliquary_seal", "Recover the reliquary seal",
					Vector3(0, 1.43, room.center_z - 1.8), state.items)
	if not legacy:
		for link: Dictionary in links:
			_build_passage(link, state)

func _prepare_rooms(seed: int) -> void:
	if legacy:
		rooms = Layout.resolve(seed)
		for index in rooms.size():
			var room := rooms[index]
			room.sockets = []
			if index > 0:
				room.sockets.append(2)
			if index < rooms.size() - 1:
				room.sockets.append(0)
				links.append({"a": room.id, "b": rooms[index + 1].id,
					"gate": "barracks_gate" if index == 0 else ""})
			_register_room(room, Transform3D.IDENTITY)
		return

	var nodes := Expedition.by_id(plan)
	for node: Dictionary in plan.nodes:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed ^ node.id.hash()
		var side := -1 if rng.randi_range(0, 1) == 0 else 1
		var room := Layout.room_at_origin(node.id, side, plan.version >= Expedition.BELFRY)
		room.sockets = []
		if node.id == plan.key_room:
			room.tags.append("key")
		var offset := Expedition.cell(node) * int(Expedition.CELL_SIZE)
		var origin := Vector3(offset.x, 0, offset.y - 2.5) if node.id != "hearth" else Vector3.ZERO
		var transform_for_room := Transform3D(Basis(Vector3.UP, int(node.turn) * PI / 2.0), origin)
		rooms.append(room)
		_register_room(room, transform_for_room)
	for edge: Dictionary in plan.links:
		var link := edge.duplicate()
		var direction := Expedition.direction(nodes[link.a], nodes[link.b])
		var a_socket := Expedition.socket(nodes[link.a], direction)
		var b_socket := Expedition.socket(nodes[link.b], -direction)
		rooms_by_id[link.a].sockets.append(a_socket)
		rooms_by_id[link.b].sockets.append(b_socket)
		link.start = socket_point(link.a, a_socket)
		link.end = socket_point(link.b, b_socket)
		links.append(link)

func _register_room(room: Dictionary, placement: Transform3D) -> void:
	var group := Node3D.new()
	group.name = room.id
	group.transform = placement
	add_child(group)
	room_groups[room.id] = group
	rooms_by_id[room.id] = room

func socket_point(id: String, socket: int) -> Vector3:
	var room: Dictionary = rooms_by_id[id]
	var direction: Vector2i = Expedition.DIRECTIONS[socket]
	var point := Vector3(direction.x * room.size.x * 0.5, 0,
		room.center_z + direction.y * room.size.z * 0.5)
	return room_groups[id].to_global(point)

func room_center(id: String) -> Vector3:
	return room_groups[id].to_global(Vector3(0, 0, rooms_by_id[id].center_z))

func room_at(point: Vector3) -> String:
	for room in rooms:
		var local: Vector3 = room_groups[room.id].to_local(point)
		if absf(local.x) <= room.size.x * 0.5 and local.z >= room.exit_z and local.z <= room.entry_z:
			return room.id
	return ""

func _shell(kit: Kit, room: Dictionary, sockets: Array) -> void:
	var size: Vector3 = room.size
	var z: float = room.center_z
	var courtyard: bool = room.id == "hearth"
	var height := 4.1 if courtyard else size.y
	kit.block(Vector3(0, -0.2, z), Vector3(size.x + 0.6, 0.4, size.z), Paint.PAVING)
	if not courtyard:
		kit.block(Vector3(0, height + 0.16, z), Vector3(size.x, 0.32, size.z), Paint.ASHLAR, Color("858595"))
	for side in [-1, 1]:
		var x: float = side * size.x * 0.5
		var side_socket := 1 if side == 1 else 3
		if sockets.has(side_socket):
			_portal(kit, Vector3(x, 0, z), side, size.z, height, true)
		else:
			_wall(kit, Vector3(x, 0, z), side, size.z, height, true)
		var end_z: float = room.entry_z if side == 1 else room.exit_z
		var end_socket := 2 if side == 1 else 0
		if sockets.has(end_socket):
			_portal(kit, Vector3(0, 0, end_z), side, size.x, height if not courtyard else 5.1)
		else:
			_wall(kit, Vector3(0, 0, end_z), side, size.x, height, false)

func _wall(kit: Kit, base: Vector3, side: int, width: float, height: float, transverse: bool) -> void:
	var normal := Vector3.RIGHT if transverse else Vector3.BACK
	var tangent := Vector3.BACK if transverse else Vector3.RIGHT
	kit.block(base + normal * side * 0.15 + Vector3.UP * height * 0.5,
		tangent * width + normal * 0.3 + Vector3.UP * height, Paint.ASHLAR)
	kit.box(base - normal * side * 0.04 + Vector3.UP * 0.17,
		tangent * width + normal * 0.32 + Vector3.UP * 0.34, Paint.ROCK)
	kit.box(base - normal * side * 0.03 + Vector3.UP * (height - 0.15),
		tangent * width + normal * 0.38 + Vector3.UP * 0.3, Paint.ROCK)

func _portal(kit: Kit, center: Vector3, side: int, width: float, height: float, transverse := false) -> void:
	var normal := Vector3.RIGHT if transverse else Vector3.BACK
	var tangent := Vector3.BACK if transverse else Vector3.RIGHT
	var gap := Layout.PASSAGE_WIDTH / 2
	var lintel := Layout.PASSAGE_HEIGHT
	var wing := (width - Layout.PASSAGE_WIDTH) * 0.5
	var at := center - normal * side * 0.095
	for sign_x in [-1, 1]:
		kit.block(at + tangent * sign_x * (gap + wing / 2) + Vector3.UP * height / 2,
			tangent * wing + normal * 0.19 + Vector3.UP * height, Paint.ASHLAR)
		kit.pier(at + tangent * sign_x * (gap + 0.17) - normal * side * 0.19, 0.35, 2.08)
	kit.block(at + Vector3.UP * (lintel + height) / 2,
		tangent * gap * 2 + normal * 0.19 + Vector3.UP * (height - lintel), Paint.ASHLAR)
	kit.arch(at + Vector3.UP * 2.08 - normal * side * 0.19, gap, 0.33, 0.39, 0.64, transverse)
	kit.box(at + Vector3.UP * (lintel + 0.09) - normal * side * 0.02,
		tangent * 2.42 + normal * 0.21 + Vector3.UP * 0.18, Paint.IRON)

func _build_passage(link: Dictionary, state: Dictionary) -> void:
	var start: Vector3 = link.start
	var end: Vector3 = link.end
	var span := start.distance_to(end)
	var passage := Node3D.new()
	var forward := (end - start).normalized()
	passage.transform = Transform3D(Basis.looking_at(forward), (start + end) / 2)
	add_child(passage)
	var kit := Kit.new(passage, {"size": Vector3(2.4, 2.75, span), "center_z": 0.0, "tone": "ash"},
		int(state.seed) ^ str(link.a).hash())
	kit.block(Vector3(0, -0.213, 0), Vector3(2.9, 0.4, span + 0.02), Paint.PAVING)
	# Extend the roof into the lintels while keeping their undersides on
	# separate planes. The overlap used to flicker along the doorway seam.
	kit.block(Vector3(0, Layout.PASSAGE_HEIGHT + 0.22, 0), Vector3(2.9, 0.36, span + 0.02), Paint.ROCK)
	for side in [-1, 1]:
		kit.block(Vector3(side * 1.37, 1.375, 0), Vector3(0.34, 2.75, span + 0.02), Paint.ASHLAR)
	kit.sconce(Vector3(-1.18, 1.48, 0), Vector3.RIGHT, 4.6)
	kit.light(Vector3(0, 2.02, -span / 2), -4.0)
	kit.bake_lights()
	kit.finish(passage)
	var gate: String = link.gate
	if gate.is_empty() or gate == "barracks_gate":
		return
	var label: String = {
		Expedition.PASSAGE_GATE: "Read the sealed choir door",
		"iron_gate": "Unlock the iron gate",
		"return_gate": "Open the return shortcut",
		"tide_gate": "Open the Drowned Cathedral with the Oath Token",
		"hidden_cache": "Shift the loose masonry",
		Expedition.MIRROR_GATE: "Read the missing name to the door",
		Expedition.CROWN_GATE: "Set the Tide Pearl in the door",
	}[gate]
	var gate_z := 0.0
	var kind := "door"
	if gate == Expedition.PASSAGE_GATE:
		Wings.paint_seal(kit)
		kind = "passage"
		gate_z = span / 2.0 - 0.24
		if inventory.has(Expedition.PASSAGE):
			label = "Invoke Passage · %d marks" % Expedition.PASSAGE_COST
	elif gate == "hidden_cache":
		kit.box(Vector3.ZERO, Vector3(2.38, 2.67, 0.26), Paint.ASHLAR)
		for index in 6:
			var chip := Vector3(-0.7 + index * 0.1, -0.6 + index * 0.19, 0.14)
			kit.box(chip, Vector3(0.045, 0.24, 0.025), Paint.IRON, Color.WHITE, -0.54 + 0.36 * (index % 2))
		kit.box(Vector3(-0.22, 0.34, 0.15), Vector3(0.1, 0.1, 0.02), Paint.BRASS, Kit.GOLD, PI / 4, 0.7)
	else:
		kit.gate()
	var fixture := _fixture(kit, gate, kind, label,
		Vector3(0, 1.32, gate_z), Vector3(2.39, 2.64, 0.26))
	fixture.required_item = Expedition.requirement(link)
	if state.doors.has(gate):
		fixture.consume()

func _courtyard(kit: Kit, room: Dictionary) -> void:
	var end: float = room.exit_z
	kit.material.set_shader_parameter("haze", Vector3(0.36, 0.32, 0.49))
	kit.light(Vector3(3, 6.8, -4), -7.5)
	kit.brazier(Vector3(-2.07, 0, -2.65))
	kit.shadow(Vector3(0.96, 0, room.center_z + 1), Vector3(0.75, 1, 0.65))
	kit.bench(Vector3(-4.8, 0, -2.4), 3.1)
	kit.coffer(Vector3(-4.82, 0.84, -3.1), 0.78)
	kit.steps(Vector3(4.4, 0, end + 2.0), 2.4, 5)
	kit.pier(Vector3(4.4, 0, end + 0.51), 1.15, 3.7, true)
	kit.rubble(Vector3(4.35, 0, end + 2.35), Vector2(1.13, 0.43), 23)
	for s in [-1, 1]:
		kit.sconce(Vector3(s * 1.97, 1.81, end + 0.23), Vector3.BACK, 5.6)
		kit.pier(Vector3(s * 2.69, 0, end + 0.47), 0.83, 5.92)
		kit.banner(Vector3(s * 2.69, 4.87, end + 0.98), 1.11, 3.5)
		for i in 7:
			kit.box(Vector3(s * 6.0, 4.52, end + i * 2.0 + 0.4), Vector3(0.65, 0.88, 0.94), Paint.ASHLAR)
		for i in 3:
			kit.pier(Vector3(s * 5.71, 0, end + 2.8 + i * 3.96), 0.72, 4.42)
		for i in 3:
			kit.box(Vector3(s * (0.91 + i * 1.98), 5.52, end + 0.06), Vector3(0.88, 0.91, 0.54), Paint.ROCK)
		kit.vines(Vector3(s * 4.8, 4.95, end + 0.25), 0.94, 2.46)
		kit.rubble(Vector3(s * 5.28, 0, -1), Vector2(0.4, 4.4), 21)
		kit.weeds(Vector3(s * 3.1, 0, end + 1.1), Vector2(0.89, 0.71), 25)
		kit.weeds(Vector3(s * 4.0, 0, -2.15), Vector2(0.55, 2.3), 22)
		kit.weeds(Vector3(s * 1.12, 0, -4.7), Vector2(0.22, 1.1), 8)
	kit.crest(Vector3(0, 4.14, end + 0.26), 0.65, 0.58)
	kit.box(Vector3(0, 5.06, end + 0.1), Vector3(12.1, 0.18, 0.49), Paint.ROCK)
	for tower: Vector3 in [Vector3(-7, 14, -15), Vector3(-3, 10, -23),
			Vector3(12, 14, -19), Vector3(8, 9, -14), Vector3(-12, 11, -8)]:
		_tower(kit, tower)

func _tower(kit: Kit, top: Vector3) -> void:
	var shade := Color("717185")
	kit.box(top - Vector3.UP * (top.y - 4.8) / 2, Vector3(3.7, top.y - 4.8, 3.7), Paint.ASHLAR, shade)
	if top.y >= 13:
		kit.box(top + Vector3.UP * 1.77, Vector3(0.095, 4.12, 0.095), Paint.IRON)
		for i in 8:
			var dy := sin(i * 0.97) * 0.11
			kit.box(top + Vector3(-0.16 - i * 0.31, 3.27 + dy, 0), Vector3(0.32, 0.91 - i * 0.098, 0.043), Paint.CLOTH)
	kit.box(top, Vector3(4.22, 0.45, 4.22), Paint.ROCK, shade)
	for i in 3:
		for side in [-1, 1]:
			kit.box(top + Vector3((i - 1) * 1.77, 0.54, side * 1.77), Vector3(0.81, 1.05, 0.79), Paint.ROCK, shade)
			if i == 1:
				kit.box(top + Vector3(side * 1.77, 0.54, 0), Vector3(0.79, 1.05, 0.8), Paint.ROCK, shade)
			if top.y - 1.55 - i * 2.5 < 5.4:
				continue
			kit.box(top + Vector3(side * 0.68, -1.55 - i * 2.5, 1.86),
					Vector3(0.23, 0.87, 0.06), Paint.BRASS, Kit.GOLD, 0, 0.84)

func _gatehouse(kit: Kit, room: Dictionary) -> void:
	var z: float = room.center_z
	for i in [-1, 0, 1]:
		var rib: float = z + i * 2.65
		if i == 0 and (room.sockets.has(1) or room.sockets.has(3)):
			rib += 1.2
		for s in [-1, 1]:
			kit.pier(Vector3(s * 1.99, 0, rib), 0.63, 2.11)
			kit.box(Vector3(s * 1.4, 0.013, rib), Vector3(0.19, 0.03, 2.65), Paint.ROCK)
		kit.arch(Vector3(0, 2.11, rib), 1.68, 0.51, 0.63, 0.79)
	kit.sconce(Vector3(-1.66, 1.54, z + 2.65), Vector3.RIGHT, 3.8)
	kit.sconce(Vector3(1.66, 1.51, z + (1.2 if room.sockets.has(1) or room.sockets.has(3) else 0.0)), Vector3.LEFT, 4.8)
	kit.light(Vector3(0, 2.6, z - 3.8), -4.6)
	kit.chain(Vector3(-0.89, 3.7, z - 2.38), 1.35)
	kit.chain(Vector3(-1.27, 3.7, z - 2.38), 1.99)
	kit.rubble(Vector3(room.detail_side * 1.91, 0, z - 1.4), Vector2(0.43, 1.2), 21)

func _cistern(kit: Kit, room: Dictionary) -> void:
	var z: float = room.center_z
	var end: float = room.exit_z
	kit.material.set_shader_parameter("haze", Vector3(0.1, 0.23, 0.31))
	kit.light(Vector3(-1.2, 4.5, z - 2.3), -9.5)
	kit.light(Vector3(0, 7.6, end + 0.9), -6.1)
	for s in [-1, 1]:
		kit.sconce(Vector3(s * 1.94, 1.79, end + 0.26), Vector3.BACK, 5.4)
		var x: float = s * 3.54
		kit.block(Vector3(x, 0.14, z), Vector3(3.33, 0.28, 6.0), Paint.PAVING, Color("47465e"))
		for dx in [-1.57, 1.57]:
			kit.block(Vector3(x + dx, 0.32, z), Vector3(0.27, 0.64, 6.0), Paint.ROCK)
		for dz in [-2.94, 2.94]:
			kit.block(Vector3(x, 0.32, z + dz), Vector3(3.4, 0.64, 0.27), Paint.ROCK)
		kit.rubble(Vector3(x, 0.28, z), Vector2(1.42, 2.7), 60)
		for i in [-1, 0, 1]:
			var broken: bool = s == 1 and i == 0
			var base := 0.28 if i == 0 else 0.0
			kit.pier(Vector3(s * 2.7, base, z + 3.85 * i), 0.91, 2.15 if broken else 6.34 - base, broken)
			if i < 1:
				# Only the half attached to a standing pier survives the collapse.
				var start := 9 if s == 1 and i == -1 else 0
				var stop := 4 if s == 1 and i == 0 else 13
				kit.arch(Vector3(s * 2.7, 6.34, z + 3.85 * (i + 0.5)), 1.87, 0.43, 0.9, 1.34, true, start, stop)
		kit.vines(Vector3(s * 1.9, 8.52, end + 0.32), 0.74, 3.3)
		kit.chain(Vector3(s * 1.51, 10.5, z - 1.03), 5.6)
		for i in 3:
			kit.chain(Vector3(s * (2.03 + 0.33 * i), 10.5, z + 2.1), kit.rng.randf_range(3.8, 7.6))
		kit.vines(Vector3(s * 2.72, 6.48, z + 4.46), 0.47, 2.81)
		kit.weeds(Vector3(s * 2.84, 0.28, z), Vector2(0.63, 2.12), 27)
		kit.pier(Vector3(s * 5.5, 0, z), 0.8, 8.72)
		kit.rubble(Vector3(s * 1.62, 0, z + 1.83), Vector2(0.31, 2.78), 38)
	for i in [-1, 0, 1]:
		if i != 0:
			kit.arch(Vector3(0, 6.34, z + 3.85 * i), 2.61, 0.7, 0.99, 1.34)
		else:
			kit.arch(Vector3(0, 6.34, z), 2.61, 0.7, 0.99, 1.34, false, 9)
	# The old lifting wheel hangs between two chains with a missing spoke.
	var axle := Vector3(0, 4.94, z - 1.03)
	for i in 24:
		var angle := TAU * i / 24.0
		var spoke := Vector3.RIGHT.rotated(Vector3.BACK, angle)
		kit.box(axle + spoke * 1.51, Vector3(0.18, 0.41, 0.23), Paint.BRASS, Color("c8834e"), angle, 0.33)
		if i % 3 == 0 and i != 15:
			kit.box(axle + spoke * 0.76, Vector3(1.47, 0.11, 0.13), Paint.IRON, Color.WHITE, angle)
	kit.crest(axle + Vector3.BACK * 0.15, 0.43, 0.84)
	kit.moonbeams(Vector3(0, 6.8, end + 0.36))
	for i in range(-2, 3):
		var height := 3.45 - absf(i) * 0.61
		var p := Vector3(i * 0.67, 5.12 + height * 0.5, end + 0.23)
		kit.box(p, Vector3(0.61, height, 0.11), Paint.IRON)
		kit.box(p + Vector3.BACK * 0.063, Vector3(0.44, height - 0.38, 0.03), Paint.ROCK, Color("98ebff"), 0, 0.92)
	kit.arch(Vector3(0, 6.13, end + 0.32), 1.91, 0.43, 0.34, 1.52)

func _quarters(kit: Kit, room: Dictionary) -> void:
	var z: float = room.center_z
	var side: float = room.detail_side
	for s in [-1, 1]:
		var wall_x: float = s * room.size.x * 0.5
		kit.sconce(Vector3(wall_x, 1.71, z + side * s * 1.68), Vector3.LEFT * s, 6.35)
		kit.box(Vector3(0, room.size.y - 0.12, z + 2 * s), Vector3(room.size.x, 0.29, 0.29), Paint.WOOD)
	match room.dress:
		"benches":
			for s in [-1, 1]:
				if room.sockets.has(1 if s == 1 else 3):
					kit.bench(Vector3(3.2 * s, 0, z - 3.1), 2.0)
					kit.coffer(Vector3(3.2 * s, 0.84, z - 3.1), 0.7)
				else:
					kit.bench(Vector3(3.2 * s, 0, z), 4.1)
					kit.coffer(Vector3(3.2 * s, 0.84, z - side), 0.7)
				kit.banner(Vector3(s * 2.48, 3.67, room.exit_z + 0.31), 1.4, 2.75)
		"cells":
			for index in 9:
				if room.sockets.has(1) and index in [2, 3, 4, 5, 6]:
					continue
				kit.block(Vector3(2.05, 1.2, z + 2.8 - index * 0.7), Vector3(0.11, 2.4, 0.11), Paint.IRON)
			kit.box(Vector3(2.05, 2.5, z), Vector3(0.22, 0.2, 6.2), Paint.WOOD)
			kit.pier(Vector3(-2.85, 0, z - 2.35 * side), 0.8, 1.52, true)
			kit.rubble(Vector3(-2.61, 0, z), Vector2(1.02, 3.4), 58)
		"watch":
			if room.size.y > 5:
				kit.pier(Vector3(0, 0, z - 1.45), 0.62, 1.0)
				return
			kit.bench(Vector3(-2.45, 0, z - 2.5), 2.6)
			kit.coffer(Vector3(2.48, 0, z - 2.42), 1.1)
			kit.solid(Vector3(2.48, 0.45, z - 2.42), Vector3(1.32, 0.91, 0.94))
			kit.banner(Vector3(0, 3.82, room.exit_z + 0.28), 1.9, 3.42)
			kit.light(Vector3(0, 2.6, z - 1.6), -4.2)
			kit.pier(Vector3(0, 0, z - 1.45), 0.62, 1.0)

func _hearth_fixtures(kit: Kit, room: Dictionary, state: Dictionary) -> void:
	spawns.hearth = Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 1.0))
	kit.shrine()
	_fixture(kit, "hearth", "checkpoint", "Rest and save at the Last Hearth",
		Vector3(0.96, 0.82, room.center_z + 1), Vector3(0.73, 1.64, 0.62))
	kit.gate()
	var gate := _fixture(kit,"barracks_gate", "door", "Raise the Barracks gate",
		Vector3(0, 1.3, room.exit_z), Vector3(2.22, 2.6, 0.22))
	if state.doors.has("barracks_gate"):
		gate.consume()
	var tender := Node3D.new()
	var point := Vector3(3.62, 0.0, room.center_z - 0.9)
	kit.host.add_child(tender)
	tender.position = point
	tender.rotation.y = 0.42
	Models.creature(tender, "pilgrim", 0.94)
	var actor := Fixture.new()
	actor.id = "hearth_tender"
	actor.kind = "talk"
	actor.caption = "Talk to the hearth tender"
	actor.position = point + Vector3.UP * 0.88
	var interact_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.76
	interact_shape.shape = capsule
	actor.add_child(interact_shape)
	kit.host.add_child(actor)
	actor.used.connect(_fixture_used)
	fixtures[actor.id] = actor
	kit.coffer(Vector3(0, -0.65, 0), 1.3)
	_fixture(kit, "storage", "service", "Open the sanctuary chest",
		Vector3(-4.2, 0.65, room.center_z + 2.0), Vector3(1.6, 1.3, 1.14))
	_person(kit, "forge", "service", "Trade or temper steel with Mara",
		Vector3(-3.55, 0, room.center_z - 2.8))
	var anvil := Vector3(-4.48, 0, room.center_z - 2.10)
	kit.block(anvil + Vector3.UP * 0.4, Vector3(0.72, 0.8, 0.52), Paint.WOOD)
	kit.box(anvil + Vector3.UP * 0.82, Vector3(0.52, 0.1, 0.37), Paint.IRON)
	kit.box(anvil + Vector3.UP * 0.94, Vector3(0.92, 0.17, 0.31), Paint.IRON)
	kit.box(anvil + Vector3(0.34, 1.03, 0.09), Vector3(0.26, 0.08, 0.12), Paint.BRASS)
	kit.finish(kit.host)
	var scribe := _person(kit, "scribe", "service", "Speak to Iven",
		Vector3(3.65, 0, room.center_z + 3.3))
	if not state.progress.rescued.has("iven"):
		scribe.consume()
	_gateway(kit, "hearth_gateway", Vector3(-3.1, 0, room.center_z + 3.9))


func _watch_fixtures(kit: Kit, room: Dictionary, state: Dictionary) -> void:
	spawns.watch_post = kit.host.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.1, room.center_z))
	kit.crest(Vector3.ZERO, 0.22, 1.0)
	var token := _fixture(kit, ITEM_ID,"item", "Take the Oath Token",
		Vector3(0, 1.35, room.center_z - 1.45), Vector3(0.46, 0.65, 0.36))
	if state.items.has(ITEM_ID):
		token.consume()
	kit.shrine()
	_fixture(kit,"watch_post", "checkpoint", "Save at the Watch Post",
		Vector3(1.85, 0.86, room.center_z - 0.8), Vector3(0.7, 1.72, 0.7))

	_gateway(kit, "watch_gateway", Vector3(-2.12, 0, room.center_z + 2.15))

func _gateway(kit: Kit, id: String, point: Vector3) -> void:
	kit.box(Vector3.ZERO, Vector3(0.67, 1.52, 0.56), Paint.IRON)
	kit.crest(Vector3(0, 0.12, 0.32), 0.22, 1.0)
	_fixture(kit, id, "service", "Inspect the oath gateway",
		point + Vector3.UP * 0.82, Vector3(0.69, 1.64, 0.62))

func _person(kit: Kit, id: String, kind: String, label: String, point: Vector3) -> Fixture:
	var actor := Fixture.new()
	actor.id = id
	actor.kind = kind
	actor.caption = label
	actor.position = point
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.76
	collider.shape = capsule
	collider.position.y = 0.88
	actor.add_child(collider)
	kit.host.add_child(actor)
	Models.creature(actor, "pilgrim", 0.9)
	actor.used.connect(_fixture_used)
	fixtures[id] = actor
	return actor

func _fixture(kit: Kit, id: String, kind: String, label: String, point: Vector3, size: Vector3) -> Fixture:
	var fixture := Fixture.new()
	fixture.id = id
	fixture.kind = kind
	fixture.caption = label
	fixture.position = point
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	fixture.add_child(collider)
	kit.finish(fixture)
	fixture.used.connect(_fixture_used)
	kit.host.add_child(fixture)
	fixtures[id] = fixture
	return fixture

func _fixture_used(fixture: Fixture) -> void:
	if fixture.id == "last_page" and not inventory.has("index_seal"):
		interacted.emit("locked", "index_seal")
		return
	if guard_objective and fixture.id == "unlit_crown" and not slain.has(Encounters.KING_ID):
		interacted.emit("locked", "king")
		return
	if guard_objective and fixture.id == ITEM_ID and not slain.has(Encounters.KEEPER_ID):
		interacted.emit("locked", "warden")
		return
	if not fixture.required_item.is_empty() and not inventory.has(fixture.required_item):
		interacted.emit("locked", fixture.required_item)
		return
	match fixture.kind:
		"door":
			fixture.raise_gate()
		"item", "rescue":
			fixture.consume()
	interacted.emit(fixture.kind, fixture.id)

func _side_room(kit: Kit, room: Dictionary) -> void:
	var z: float = room.center_z
	match room.dress:
		"gallery":
			for side in [-1, 1]:
				var x: float = side * (room.size.x * 0.5 - 0.47)
				kit.pier(Vector3(x, 0, z - 2.55), 0.64, room.size.y)
				kit.sconce(Vector3(x, 1.8, z + 2.7), Vector3.LEFT * side, 5.2)
				kit.banner(Vector3(side * 2.3, 4.15, room.exit_z + 0.2), 1.03, 2.6)
		"stores":
			kit.sconce(Vector3(-3.8, 1.62, z + 2.4), Vector3.RIGHT, 6.1)
			for side in [-1, 1]:
				kit.bench(Vector3(side * 2.85, 0, z - 2.25), 2.5)
				kit.coffer(Vector3(side * 2.85, 0.84, z - 2.21), 0.85)
		"cache":
			kit.sconce(Vector3(-2.22, 1.65, z - 1.8), Vector3.RIGHT, 5.4)
			kit.light(Vector3(0, 2.51, z - 2.1), -3.9)
			kit.banner(Vector3(0, 3.5, room.exit_z + 0.22), 1.12, 2.1)
			kit.pier(Vector3(0, 0, z - 1.8), 0.66, 1.02)
		"hoist":
			for side in [-1, 1]:
				kit.chain(Vector3(side * 2.45, room.size.y, z + 1.9), 4.46)
				kit.block(Vector3(side * 2.45, 1.4, z + 1.9), Vector3(0.85, 1.45, 0.85), Paint.ROCK)
				kit.sconce(Vector3(side * 3.8, 1.62, z - 2.7), Vector3.LEFT * side, 5.5)
			kit.box(Vector3(0, room.size.y - 0.25, z + 1.9), Vector3(7.8, 0.5, 0.56), Paint.IRON)
		"crossing":
			for side in [-1, 1]:
				for end in [-1, 1]:
					var at := Vector3(side * 2.72, 0, z + end * 2.34)
					kit.pier(at, 0.68, 3.45)
					if side == end:
						kit.sconce(at + Vector3(0, 1.7, -end * 0.4), Vector3.FORWARD * end, 5.5)
			for end in [-1, 1]:
				kit.arch(Vector3(0, 3.35, z + end * 2.34), 2.62, 0.43, 0.47, 0.55)
		"ward":
			kit.sconce(Vector3(-3.33, 1.66, z + 2.3), Vector3.RIGHT, 6.1)
			kit.bench(Vector3(2.73, 0, z - 2.21), 1.54)
			kit.banner(Vector3(-2.38, 3.67, room.exit_z + 0.19), 1.03, 2.6)

func _collectible(kit: Kit, id: String, label: String, point: Vector3, items: Array) -> void:
	if id == Expedition.KEY:
		kit.pier(Vector3(point.x, 0, point.z), 0.59, 1.05)
		kit.finish(kit.host)
		kit.box(Vector3(0, -0.03, 0), Vector3(0.41, 0.11, 0.11), Paint.BRASS, Kit.GOLD, PI / 5, 1.0)
		kit.crest(Vector3(0.125, 0.09, 0), 0.087, 1.0)
	else:
		kit.crest(Vector3.ZERO, 0.19, 1.0)
	var item := _fixture(kit, id, "item", label, point, Vector3(0.63, 0.73, 0.46))
	if items.has(id):
		item.consume()
