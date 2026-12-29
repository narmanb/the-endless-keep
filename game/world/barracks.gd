extends Node3D

signal interacted(kind: String, id: String)

const Layout = preload("res://game/world/barracks_layout.gd")
const Fixture = preload("res://game/world/fixture.gd")
const Kit = preload("res://game/art/keep_kit.gd")
const Paint = preload("res://game/art/pigments.gd")
const SKY = preload("res://game/art/twilight.gdshader")
const ITEM_ID := "barracks_oath_token"

var rooms: Array[Dictionary]
var fixtures := {}
var spawns := {}

func build(state: Dictionary) -> void:
	rooms = Layout.resolve(int(state.seed))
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
		var group := Node3D.new()
		group.name = room.id
		add_child(group)
		var kit := Kit.new(group, room, int(state.seed) ^ room.id.hash())
		_shell(kit, room)
		match room.dress:
			"courtyard":
				_courtyard(kit, room)
			"piers":
				_gatehouse(kit, room)
			"basins":
				_cistern(kit, room)
			"benches", "cells", "watch":
				_quarters(kit, room)
		kit.bake_lights()
		kit.finish(group)
		if room.id == "hearth":
			_hearth_fixtures(kit, room, state)
		elif room.id == "watch_post":
			_watch_fixtures(kit, room, state)

func room_name(at_z: float) -> String:
	for room: Dictionary in rooms:
		if at_z <= room.entry_z and at_z >= room.exit_z:
			return room.name
	return rooms[0].name

func _shell(kit: Kit, room: Dictionary) -> void:
	var size: Vector3 = room.size
	var z: float = room.center_z
	var courtyard: bool = room.id == "hearth"
	var height := 4.1 if courtyard else size.y
	kit.block(Vector3(0, -0.2, z), Vector3(size.x + 0.6, 0.4, size.z), Paint.PAVING)
	if not courtyard:
		kit.block(Vector3(0, height + 0.16, z), Vector3(size.x, 0.32, size.z), Paint.ASHLAR, Color("858595"))
	for side in [-1, 1]:
		var x: float = side * (size.x * 0.5 + 0.15)
		kit.block(Vector3(x, height / 2, z), Vector3(0.3, height, size.z), Paint.ASHLAR)
		kit.box(Vector3(x - side * 0.19, 0.17, z), Vector3(0.32, 0.34, size.z), Paint.ROCK)
		kit.box(Vector3(x - side * 0.18, height - 0.15, z), Vector3(0.38, 0.3, size.z), Paint.ROCK)
		var end_z: float = room.entry_z if side == 1 else room.exit_z
		if (courtyard and side == 1) or (room.id == "watch_post" and side == -1):
			kit.block(Vector3(0, height / 2, end_z), Vector3(size.x, height, 0.32), Paint.ASHLAR)
		else:
			_portal(kit, end_z, side, size.x, height if not courtyard else 5.1)

# Each room owns the inward-facing half of its end walls and frame.
func _portal(kit: Kit, boundary: float, side: int, width: float, height: float) -> void:
	var gap := Layout.PASSAGE_WIDTH / 2
	var lintel := Layout.PASSAGE_HEIGHT
	var wing := (width - Layout.PASSAGE_WIDTH) * 0.5
	var z := boundary - side * 0.095
	for sign_x in [-1, 1]:
		kit.block(Vector3(sign_x * (gap + wing / 2), height / 2, z), Vector3(wing, height, 0.19), Paint.ASHLAR)
		kit.pier(Vector3(sign_x * (gap + 0.17), 0, z - side * 0.19), 0.35, 2.08)
	kit.block(Vector3(0, (lintel + height) / 2, z), Vector3(gap * 2, height - lintel, 0.19), Paint.ASHLAR)
	kit.arch(Vector3(0, 2.08, z - side * 0.19), gap, 0.33, 0.39, 0.64)
	kit.box(Vector3(0, lintel + 0.09, z - side * 0.02), Vector3(2.42, 0.18, 0.21), Paint.IRON)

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
		for s in [-1, 1]:
			kit.pier(Vector3(s * 1.99, 0, rib), 0.63, 2.11)
			kit.box(Vector3(s * 1.4, 0.013, rib), Vector3(0.19, 0.03, 2.65), Paint.ROCK)
		kit.arch(Vector3(0, 2.11, rib), 1.68, 0.51, 0.63, 0.79)
	kit.sconce(Vector3(-1.66, 1.54, z + 2.65), Vector3.RIGHT, 3.8)
	kit.sconce(Vector3(1.66, 1.51, z), Vector3.LEFT, 4.8)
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
				kit.bench(Vector3(3.2 * s, 0, z), 4.1)
				kit.coffer(Vector3(3.2 * s, 0.84, z - side), 0.7)
				kit.banner(Vector3(s * 2.48, 3.67, room.exit_z + 0.31), 1.4, 2.75)
		"cells":
			for index in 9:
				kit.block(Vector3(2.05, 1.2, z + 2.8 - index * 0.7), Vector3(0.11, 2.4, 0.11), Paint.IRON)
			kit.box(Vector3(2.05, 2.5, z), Vector3(0.22, 0.2, 6.2), Paint.WOOD)
			kit.pier(Vector3(-2.85, 0, z - side), 0.8, 1.52, true)
			kit.rubble(Vector3(-2.61, 0, z), Vector2(1.02, 3.4), 58)
		"watch":
			kit.bench(Vector3(-2.45, 0, z - 1.1), 2.6)
			kit.coffer(Vector3(2.48, 0, z - 2.42), 1.1)
			kit.solid(Vector3(2.48, 0.45, z - 2.42), Vector3(1.32, 0.91, 0.94))
			kit.banner(Vector3(0, 3.82, room.exit_z + 0.28), 1.9, 3.42)
			kit.light(Vector3(0, 2.6, z - 1.6), -4.2)
			kit.pier(Vector3(0, 0, z - 1.45), 0.62, 1.0)

func _hearth_fixtures(kit: Kit, room: Dictionary, state: Dictionary) -> void:
	spawns.hearth = Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 1.0))
	kit.shrine()
	_fixture(kit,"hearth", "checkpoint", "Rest and save at the Last Hearth",
		Vector3(0.96, 0.82, room.center_z + 1), Vector3(0.73, 1.64, 0.62))
	kit.gate()
	var gate := _fixture(kit,"barracks_gate", "door", "Raise the Barracks gate",
		Vector3(0, 1.3, room.exit_z), Vector3(2.22, 2.6, 0.22))
	if state.doors.has("barracks_gate"):
		gate.consume()

func _watch_fixtures(kit: Kit, room: Dictionary, state: Dictionary) -> void:
	spawns.watch_post = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.1, room.center_z))
	kit.crest(Vector3.ZERO, 0.22, 1.0)
	var token := _fixture(kit, ITEM_ID,"item", "Take the Oath Token",
		Vector3(0, 1.35, room.center_z - 1.45), Vector3(0.46, 0.65, 0.36))
	if state.items.has(ITEM_ID):
		token.consume()
	kit.shrine()
	_fixture(kit,"watch_post", "checkpoint", "Save at the Watch Post",
		Vector3(1.85, 0.86, room.center_z - 0.8), Vector3(0.7, 1.72, 0.7))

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
	add_child(fixture)
	fixtures[id] = fixture
	return fixture

func _fixture_used(fixture: Fixture) -> void:
	match fixture.kind:
		"door":
			fixture.raise_gate()
		"item":
			fixture.consume()
	interacted.emit(fixture.kind, fixture.id)
