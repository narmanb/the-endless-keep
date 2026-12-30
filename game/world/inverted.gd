extends RefCounted

# The Inverted Keep hangs beneath itself. Its furniture stands on the ceiling.
const Kit = preload("res://game/art/keep_kit.gd")
const Paint = preload("res://game/art/pigments.gd")
const Dressing = preload("res://game/art/barracks_kit.gd")
const VOID := Color("b9a2ff")
const COLD := Color("9fe8f2")

static func furnish(k: Kit, room: Dictionary, seed_value: int) -> void:
	k.material.set_shader_parameter("ambient", Vector3(0.36, 0.29, 0.55))
	k.material.set_shader_parameter("haze", Vector3(0.20, 0.12, 0.34))
	match room.id:
		"descent":
			_descent(k, room, seed_value)
		"court":
			_court(k, room, seed_value)
		"other_hearth":
			_other_hearth(k, room, seed_value)
		"throne":
			_throne(k, room)

# A second kit drawn upside down from the ceiling. It shares the room's light.
static func _above(k: Kit, room: Dictionary, seed_value: int) -> Kit:
	var root := Node3D.new()
	root.position = Vector3(0, room.size.y, 0)
	root.rotation.z = PI
	k.host.add_child(root)
	var upper := Kit.new(root, room, seed_value ^ 7741)
	upper.material = k.material
	upper.brush.set_material(k.material)
	return upper

static func _settle(k: Kit, upper: Kit) -> void:
	upper.finish(upper.host)
	upper.host.set_meta("upper", true)
	# Fires above light the room below. The kit allows four lights in all.
	for source: Vector4 in upper.lights:
		if k.lights.size() < 4:
			var at := upper.host.transform * Vector3(source.x, source.y, source.z)
			k.light(at, source.w)

# A stair with no floor to reach, broken into falling pieces.
static func _descent(k: Kit, room: Dictionary, seed_value: int) -> void:
	k.light(Vector3(0, 3.4, -2.2), -8.6)
	var upper := _above(k, room, seed_value)
	upper.steps(Vector3(0, 0, 4.2), 3.0, 9)
	upper.brazier(Vector3(-2.7, 0, -1.6))
	for s in [-1, 1]:
		upper.pier(Vector3(s * 2.9, 0, 2.7), 0.72, 3.1, true)
		k.pier(Vector3(s * 3.1, 0, -2.7), 0.80, 3.2, true)
		k.rubble(Vector3(s * 3.1, 0, -1.4), Vector2(0.9, 0.9), 26)
		k.sconce(Vector3(s * 2.2, 1.9, room.exit_z + 0.24), Vector3.BACK, 5.0)
		k.chain(Vector3(s * 3.4, room.size.y, 1.2), 4.4)
	# Treads caught between the two floors.
	for i in 11:
		var a := i * 0.74
		k.box(Vector3(sin(a) * 2.9, 3.0 + i * 0.44, cos(a) * 2.9), Vector3(1.05, 0.17, 0.66), Paint.ROCK,
			Color.WHITE * (0.95 - i * 0.03), 0.14 * sin(i * 2.1))
		if i % 3 == 0:
			k.box(Vector3(sin(a) * 2.9, 3.14 + i * 0.44, cos(a) * 2.9), Vector3(0.10, 0.26, 0.10), Paint.ROCK, VOID, PI / 4, 0.95)
	Dressing.sun_floor(k, Vector3(0, 0.014, 0.6), 2.1)
	_settle(k, upper)

# Last Hearth as the Keep remembers it, hung overhead with its fire still lit.
static func _court(k: Kit, room: Dictionary, seed_value: int) -> void:
	k.light(Vector3(0, 2.4, 0), 7.2)
	k.light(Vector3(0, 6.2, -3.0), -9.6)
	var upper := _above(k, room, seed_value)
	upper.brazier(Vector3(-2.07, 0, -1.4))
	upper.bench(Vector3(-4.8, 0, 1.2), 3.1)
	upper.coffer(Vector3(-4.82, 0.84, 0.6), 0.78)
	for s in [-1, 1]:
		upper.pier(Vector3(s * 5.4, 0, -4.6), 0.84, 3.4)
		upper.box(Vector3(s * 2.1, 0.45, -5.9), Vector3(0.65, 0.88, 0.94), Paint.ASHLAR)
		upper.box(Vector3(s * 3.9, 0.45, -5.9), Vector3(0.65, 0.88, 0.94), Paint.ASHLAR)
		k.pier(Vector3(s * 4.35, 0, -3.2), 0.92, 7.6)
		k.pier(Vector3(s * 4.35, 0, 3.2), 0.92, 7.6)
		k.arch(Vector3(s * 4.35, 7.6, 0), 2.74, 0.44, 0.66, 0.8, true)
		k.rubble(Vector3(s * 5.6, 0, 0.4), Vector2(0.5, 2.0), 24)
		k.weeds(Vector3(s * 5.2, 0, 5.4), Vector2(0.8, 0.8), 22)
		k.sconce(Vector3(s * 2.3, 1.9, room.exit_z + 0.24), Vector3.BACK, 5.2)
		k.banner(Vector3(s * 3.5, 6.0, room.exit_z + 0.25), 1.3, 3.6)
	upper.crest(Vector3(0, 0.7, -5.4), 0.62, 0.7)
	Dressing.sun_floor(k, Vector3(0, 0.014, 0), 3.3)
	# Shards that never finished falling.
	for i in 9:
		var a := TAU * i / 9.0
		k.box(Vector3(sin(a) * 2.6, 4.6 + 0.6 * sin(i * 1.9), cos(a) * 2.6), Vector3(0.22, 0.62, 0.22), Paint.ROCK, VOID, 0.5 + i, 0.85)
	_settle(k, upper)

static func _other_hearth(k: Kit, room: Dictionary, seed_value: int) -> void:
	k.material.set_shader_parameter("haze", Vector3(0.17, 0.19, 0.32))
	k.light(Vector3(0, 2.7, -1.0), 5.8)
	var upper := _above(k, room, seed_value)
	upper.bench(Vector3(1.9, 0, 0.6), 1.9)
	upper.coffer(Vector3(-2.1, 0, -1.2), 0.9)
	k.brazier(Vector3(0, 0, -1.7))
	for s in [-1, 1]:
		Dressing.vigil(k, Vector3(s * 2.2, 0, -2.9), 11)
		k.pier(Vector3(s * 2.9, 0, -2.9), 0.52, room.size.y)
	k.crest(Vector3(0, 3.1, room.exit_z + 0.24), 0.72, 0.9)
	Dressing.sun_floor(k, Vector3(0, 0.014, 1.0), 1.7)
	_settle(k, upper)

static func _throne(k: Kit, room: Dictionary) -> void:
	k.material.set_shader_parameter("ambient", Vector3(0.27, 0.27, 0.58))
	k.material.set_shader_parameter("haze", Vector3(0.10, 0.13, 0.34))
	var end: float = room.exit_z
	k.light(Vector3(0, 3.6, end + 2.4), -9.6)
	k.light(Vector3(0, 2.0, 1.4), 6.4)
	Dressing.sun_floor(k, Vector3(0, 0.013, 0.9), 3.9)
	Dressing.window(k, Vector3(0, 3.7, end + 0.24), 5.2)
	k.moonbeams(Vector3(0, 6.8, end + 0.46))
	# The seat, and a sun behind it that no longer burns.
	for i in 3:
		k.block(Vector3(0, 0.09 + i * 0.18, end + 1.5 - i * 0.22), Vector3(4.6 - i * 0.9, 0.18 + 0.001 * i, 2.4 - i * 0.45), Paint.ROCK)
	k.block(Vector3(0, 0.95, end + 0.86), Vector3(1.5, 0.8, 0.8), Paint.IRON)
	k.block(Vector3(0, 2.2, end + 0.52), Vector3(1.6, 3.0, 0.3), Paint.IRON)
	for s in [-1, 1]:
		k.box(Vector3(s * 0.82, 1.55, end + 0.9), Vector3(0.24, 0.5, 0.9), Paint.BRASS)
		for i in 4:
			k.box(Vector3(s * (0.3 + i * 0.36), 4.1 + i * 0.12 - i * i * 0.16, end + 0.56), Vector3(0.14, 1.5 - i * 0.2, 0.12), Paint.BRASS, Kit.GOLD, -s * (0.12 + i * 0.22), 0.3)
		for z in [-3.4, 3.6]:
			var p := Vector3(s * 4.6, 0, z)
			k.pier(p, 1.0, 7.2)
			k.banner(p + Vector3(0, 6.7, 0.62), 1.05, 4.2)
		k.arch(Vector3(s * 4.6, 7.2, 0.1), 3.04, 0.5, 0.74, 0.62, true)
		Dressing.vigil(k, Vector3(s * 3.1, 0, end + 0.9), 13)
		k.chain(Vector3(s * 2.0, room.size.y, 2.2), 3.4)
		k.rubble(Vector3(s * 5.7, 0, 0), Vector2(0.4, 3.4), 34)
	for z in [-3.4, 3.6]:
		k.arch(Vector3(0, 7.2, z), 4.1, 0.5, 0.74, 0.44)
	# Every crown he has outlived hangs over the hall.
	for i in 5:
		var at := Vector3((i - 2) * 1.5, 7.6 - absf(i - 2) * 0.5, -0.6)
		k.chain(Vector3(at.x, room.size.y, at.z), room.size.y - at.y - 0.2)
		for tooth in 8:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * tooth / 8.0)
			k.box(at + ray * 0.34, Vector3(0.13, 0.34, 0.13), Paint.BRASS, Kit.GOLD, 0.0, 0.35)

static func install(world: Node3D, k: Kit, room: Dictionary, state: Dictionary) -> void:
	match room.id:
		"other_hearth":
			world.spawns.other_hearth = k.host.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 1.6))
			k.shrine()
			world._fixture(k, "other_hearth", "checkpoint", "Rest and save at the Other Hearth",
				Vector3(1.75, 0.82, -0.7), Vector3(0.73, 1.64, 0.62))
			world._gateway(k, "other_gateway", Vector3(-1.95, 0, -0.7))
		"descent":
			k.box(Vector3.ZERO, Vector3(0.30, 0.42, 0.05), Paint.ROCK, COLD, 0.0, 0.7)
			for i in 4:
				k.box(Vector3(0, 0.13 - i * 0.08, 0.03), Vector3(0.21, 0.018, 0.012), Paint.IRON)
			world._fixture(k, "descent_note", "note", "Read the pinned order", Vector3(-3.1, 1.36, -2.25), Vector3(0.5, 0.6, 0.24))
		"throne":
			k.crest(Vector3.ZERO, 0.26, 1.0)
			for i in 7:
				var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 7.0)
				k.box(ray * 0.24 + Vector3.UP * 0.05, Vector3(0.09, 0.34, 0.09), Paint.BRASS, Kit.GOLD, 0, 0.8)
			var crown = world._fixture(k, "unlit_crown", "item", "Take the unlit crown",
				Vector3(0, 1.62, room.exit_z + 1.05), Vector3(0.9, 0.7, 0.7))
			if state.items.has("unlit_crown"):
				crown.consume()
