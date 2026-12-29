extends RefCounted

const Kit = preload("res://game/art/keep_kit.gd")
const Paint = preload("res://game/art/pigments.gd")
const Dressing = preload("res://game/art/barracks_kit.gd")
const Expedition = preload("res://game/world/expedition_layout.gd")
const INKS := ["Ash", "Glass", "Salt"]
const COLORS := [Color("f08951"), Color("79ebd8"), Color("f9edcd")]

static func furnish(k: Kit, room: Dictionary) -> void:
	if room.dress == "tidal":
		_cathedral(k, room)
	elif room.dress == "vault":
		_vault(k, room)
	else:
		_archive(k, room)

static func _cathedral(k: Kit, room: Dictionary) -> void:
	var h: float = room.size.y
	var z: float = room.exit_z
	k.material.set_shader_parameter("haze", Vector3(0.08, 0.29, 0.34))
	k.material.set_shader_parameter("ambient", Vector3(0.21, 0.39, 0.5))
	k.light(Vector3(0, 2.8, 0), -8.4)
	k.light(Vector3(0, 5.2, z + 1.0), -9.4)
	# Opaque painted water at ankle depth. No screen copy or reflections.
	var pool := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(room.size.x, room.size.z)
	plane.material = ShaderMaterial.new()
	plane.material.shader = preload("res://game/art/tide.gdshader")
	pool.mesh = plane
	pool.position.y = 0.145
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.host.add_child(pool)
	var vault := h * 0.59
	for s in [-1, 1]:
		k.sconce(Vector3(s * 2.66, 2.06, z + 0.34), Vector3.BACK, 4.7)
		k.vines(Vector3(s * 2.54, h - 0.51, z + 0.33), 1.29, h * 0.53)
	for sign_z in [-1, 1]:
		var rib: float = sign_z * room.size.z * 0.3
		for s in [-1, 1]:
			var p := Vector3(3.11 * s, 0, rib)
			k.pier(p, 0.72, vault)
			for edge in [-1, 1]:
				k.box(p + Vector3(edge * 0.4, vault / 2, 0), Vector3(0.21, vault, 0.29), Paint.ROCK, Color("87bbbb"))
		k.arch(Vector3(0, vault, rib), 3.09, 0.4, 0.69, h * 0.102)
		k.arch(Vector3(0, vault, rib), 2.88, 0.19, 0.37, h * 0.102)
	if room.id == "apse":
		var rose := Vector3(0, 5, z + 0.29)
		for i in 16:
			var a := TAU * i / 16.0
			var axis := Vector3.UP.rotated(Vector3.BACK, a)
			k.box(rose + axis * 1.37, Vector3(0.54, 2.3, 0.11), Paint.IRON, Color.WHITE, a)
			k.box(rose + axis * 1.52 + Vector3.BACK * 0.087, Vector3(0.32, 1.52, 0.07),
				Paint.ROCK, Dressing.ICE if i % 2 else Color("3ba79a"), a, 0.96)
			k.box(rose + axis * 2.53, Vector3(1.01, 0.29, 0.22), Paint.ROCK, Color.WHITE, a)
		k.crest(rose + Vector3.BACK * 0.2, 0.66, 0.87)
		k.pier(Vector3(0, 0, -2.28), 1.06, 1.1)
		for s in [-1, 1]:
			k.steps(Vector3(s * 1.02, 0, -3.16), 2.01, 6)
			Dressing.vigil(k, Vector3(s * 0.91, 1.08, -5.11), 11)
	else:
		Dressing.window(k, Vector3(0, 3.16, z + 0.24), h - 4.1)
	if room.id == "nave":
		k.moonbeams(Vector3(0, 6.8, z + 0.45))
		for s in [-1, 1]:
			for i in 4:
				var bay := 2.85 - i * 1.96
				if room.sockets.has(1 if s == 1 else 3) and absf(bay) < 1.6:
					continue
				var p := Vector3(s * 4.02, 0.37, bay)
				k.block(p, Vector3(3.31, 0.54, 0.52), Paint.WOOD)
				k.box(p + Vector3(0, 0.45, 0.25), Vector3(3.36, 0.62, 0.11), Paint.WOOD, Color("6da496"))
	else:
		for s in [-1, 1]:
			k.weeds(Vector3(s * 3.4, 0.13, z + 1.29), Vector2(1.16, 0.81), 32)

static func _bookcase(k: Kit, p: Vector3, side: int, rows: int, span: float) -> void:
	var height := rows * 0.67
	k.block(p + Vector3(0.17 * side, height / 2, 0), Vector3(0.42, height, span), Paint.WOOD, Color("78605c"))
	for row in rows:
		var shelf := p + Vector3.UP * (row * 0.67 + 0.05)
		k.box(shelf, Vector3(0.84, 0.1, span), Paint.WOOD)
		var cursor := -span / 2 + 0.04
		while cursor < span / 2 - 0.24:
			var w := k.rng.randf_range(0.19, 0.38)
			var h := k.rng.randf_range(0.31, 0.57)
			var spine := shelf + Vector3(-0.18 * side, h / 2 + 0.051, cursor + w * 0.5)
			var tile: int = [Paint.WOOD, Paint.CLOTH, Paint.MOSS, Paint.IRON][k.rng.randi_range(0, 3)]
			# Only the spines face the aisle. Embed their rear faces in the dark backing.
			var front := spine - Vector3.RIGHT * side * 0.165
			var along := Vector3.BACK * side * (w - 0.016) / 2.0
			var up := Vector3.UP * h * 0.5
			k.quad(front - along - up, front + along - up, front + along + up, front - along + up, tile)
			if k.rng.randf() < 0.45:
				var band := front + Vector3(-0.012 * side, h * 0.27, 0)
				k.quad(band - along, band + along, band + along + Vector3.UP * 0.051, band - along + Vector3.UP * 0.051, Paint.BRASS)
			cursor += w
	for s in [-1, 1]:
		k.box(p + Vector3(0, height / 2, s * span * 0.5), Vector3(0.89, height, 0.15), Paint.WOOD)

static func _archive(k: Kit, room: Dictionary) -> void:
	var h: float = room.size.y
	var end: float = room.exit_z
	k.material.set_shader_parameter("ambient", Vector3(0.53, 0.35, 0.44))
	k.material.set_shader_parameter("haze", Vector3(0.34, 0.15, 0.28))
	k.light(Vector3(0, 2.18, 0), 6.51)
	k.light(Vector3(0, h - 1.45, end + 0.74), -8.7)
	for s in [-1, 1]:
		var x: float = s * (room.size.x / 2 - 0.58)
		k.sconce(Vector3(s * 2.45, 2.17, end + 0.24), Vector3.BACK, 5.69)
		for half in [-1, 1]:
			var p := Vector3(x, 0, half * room.size.z / 4)
			_bookcase(k, p, s, int((h - 0.3) / 0.67), room.size.z / 2 - 0.52)
		k.box(Vector3(x, 3.41, 0), Vector3(2.43, 0.28, room.size.z), Paint.WOOD)
		k.box(Vector3(x - s * 1.08, 3.97, 0), Vector3(0.12, 0.12, room.size.z), Paint.BRASS)
		for i in 12:
			k.box(Vector3(x - s * 1.08, 3.72, end + i * room.size.z / 11.0), Vector3(0.065, 0.57, 0.065), Paint.IRON)
		for rail in [-1, 1]:
			k.box(Vector3(x - s * 1.22, 2.05, 2.7 + rail * 0.41), Vector3(0.11, 4.11, 0.1), Paint.WOOD, Color.WHITE, -0.1 * s)
		for rung in 10:
			k.box(Vector3(x - s * (1.42 - rung * 0.04), 0.23 + rung * 0.4, 2.7), Vector3(0.12, 0.11, 0.91), Paint.WOOD)
	k.box(Vector3(0, 0.009, 0), Vector3(1.86, 0.015, room.size.z - 0.7), Paint.CLOTH, Color("8e596b"))
	for s in [-1, 1]:
		k.box(Vector3(0.83 * s, 0.021, 0), Vector3(0.067, 0.012, room.size.z - 0.78), Paint.BRASS)
	if room.id == "bindery":
		k.bench(Vector3(-1.94, 0, -0.75), 3.0)
		k.chain(Vector3(-1.94, h, -0.59), 2.46)
		k.crest(Vector3(-1.94, 2.42, -0.59), 0.26, 0.91)
		Dressing.vigil(k, Vector3(-1.93, 0.84, -1.78), 7)
		for i in 7:
			k.box(Vector3(2.13, 0.067 + 0.13 * i, -1.67), Vector3(0.9, 0.123, 0.6), Paint.CLOTH if i % 2 else Paint.WOOD)
	elif room.id == "index":
		for s in [-1, 1]:
			k.chain(Vector3(s * 1.81, h, -0.96), h - 4.83)
		k.box(Vector3(0, 4.92, -0.96), Vector3(4.53, 0.28, 0.43), Paint.IRON)
		for i in 3:
			k.pier(Vector3((i - 1) * 2.08, 0, -1.95), 0.66, 1.01)
	else:
		k.pier(Vector3(0, 0, -2.3), 0.78, 1.08)
		for row in 3:
			for s in [-1, 1]:
				var point := Vector3(s * (1.35 + 1.01 * row), h - 1 - row, end + 0.43)
				k.banner(point, 0.85, 5.14)
				k.chain(Vector3(point.x, h, point.z), row + 1.0)
		for i in 21:
			k.box(Vector3(k.rng.randf_range(-2.2, 2.2), 0.035 + i * 0.002, k.rng.randf_range(-4, 1)),
				Vector3(0.36, 0.012, 0.47), Paint.ROCK, COLORS[2], 0, 0.45)

static func _folio(k: Kit, color: Color) -> void:
	k.box(Vector3(0, -0.02, 0.33), Vector3(0.21, 0.21, 0.04), Paint.ROCK, color, PI / 4, 1)
	for s in [-1, 1]:
		k.box(Vector3(s * 0.21, -0.02, 0), Vector3(0.43, 0.22, 0.63), Paint.CLOTH, Color.WHITE, 0.14 * s)
		k.box(Vector3(s * 0.21, 0.11, 0), Vector3(0.41, 0.13, 0.56), Paint.ROCK, color, 0.14 * s, 0.86)
		for i in 5:
			k.box(Vector3(s * 0.21, 0.182, i * 0.082 - 0.17), Vector3(0.31, 0.012, 0.024), Paint.IRON, Color.WHITE, 0.14 * s)

static func install(world: Node3D, k: Kit, room: Dictionary, state: Dictionary) -> void:
	match room.id:
		"apse", "stacks":
			var pearl: bool = room.id == "apse"
			var id := "tide_pearl" if pearl else "last_page"
			if pearl:
				k.box(Vector3.ZERO, Vector3.ONE * 0.38, Paint.ROCK, Dressing.ICE, PI / 4, 0.89)
				k.crest(Vector3.BACK * 0.24, 0.25, 0.87)
			else:
				_folio(k, COLORS[2])
			var reward = world._fixture(k, id, "item", "Take the Tide Pearl" if pearl else "Unbind the last page",
				Vector3(0, 1.44, -2.3), Vector3(0.81, 0.65, 0.56))
			if state.items.has(id):
				reward.consume()
		"bindery":
			_folio(k, COLORS[posmod(int(state.seed), 3)])
			world._fixture(k, "ledger", "catalogue", "Read the binder’s ledger",
				Vector3(-1.94, 1.04, -0.59), Vector3(1.01, 0.52, 0.75))
		"index":
			var wheel := Node3D.new()
			wheel.name = "Catalogue"
			wheel.position = Vector3(0, 3.53, -0.96)
			k.host.add_child(wheel)
			for i in 24:
				var angle := TAU * i / 24.0
				var axis := Vector3.UP.rotated(Vector3.BACK, angle)
				k.box(axis * 1.16, Vector3(0.32, 0.37, 0.21), Paint.BRASS, Kit.GOLD, angle)
				if i % 8 == 0:
					k.box(axis * 0.61, Vector3(0.22, 1.08, 0.22), Paint.ROCK, COLORS[i / 8], angle, 0.89)
			k.crest(Vector3.BACK * 0.22, 0.31, 0.7)
			k.finish(wheel)
			if state.items.has("index_seal"):
				wheel.rotation.z = _angle(int(state.seed))
			for i in 3:
				_folio(k, COLORS[i])
				world._fixture(k, INKS[i], "catalogue", "Turn the Index to " + INKS[i],
					Vector3((i - 1) * 2.08, 1.34, -1.95), Vector3(0.9, 0.64, 0.64))

static func _angle(seed_value: int) -> float:
	return TAU - TAU * posmod(seed_value, 3) / 3.0

static func read_index(world: Node3D, state: Dictionary, id: String) -> String:
	var seed_value := int(state.seed)
	var answer: String = INKS[posmod(seed_value, 3)]
	if id == "ledger":
		if not state.progress.quests.has("read_ledger"):
			state.progress.quests.append("read_ledger")
		return "The binder wrote, “I hid their names under %s.” Turn the Index to %s." % [answer, answer]
	if state.items.has("index_seal"):
		return "The seal is broken. Find the last page in the Stacks."
	if not state.progress.quests.has("read_ledger"):
		return "An empty entry. Read the open ledger in the Bindery."
	if id != answer:
		return "The binding holds. Check the ledger in the Bindery."
	state.items.append("index_seal")
	var wheel: Node3D = world.room_groups.index.get_node("Catalogue")
	wheel.create_tween().tween_property(wheel, "rotation:z", _angle(seed_value), 1.14).set_trans(Tween.TRANS_SINE)
	return "The Index turns. The Censor’s armour cracks. The last page is free."

static func _vault(k: Kit, room: Dictionary) -> void:
	k.material.set_shader_parameter("haze", Vector3(0.16, 0.22, 0.29))
	k.light(Vector3(0, 3.61, -2.22), -7.0)
	Dressing.sun_floor(k, Vector3(0, 0.016, 0), 2.74)
	for side in [-1, 1]:
		k.sconce(Vector3(1.78 * side, 1.77, -3.69), Vector3.BACK, 5.4)
		k.pier(Vector3(2.16 * side, 0, -3.14), 0.59, 3.35)
		for row in 3:
			var point := Vector3(side * 2.83, 0, 1.48 - row * 1.35)
			k.block(point + Vector3.UP * 0.21, Vector3(1.16, 0.42, 0.96), Paint.ROCK)
			Dressing.vigil(k, point + Vector3.UP * 0.42, 7)
	k.arch(Vector3(0, 3.35, -3.14), 2.14, 0.49, 0.57, 0.67)
	k.crest(Vector3(0, 3.14, -3.66), 0.79, 0.85)
	k.pier(Vector3(0, 0, -1.68), 0.73, 1.08)
	k.rubble(Vector3(-2.87, 0, -2.5), Vector2(0.51, 0.62), 16)

static func paint_seal(k: Kit) -> void:
	k.box(Vector3.ZERO, Vector3(2.39, 2.64, 0.26), Paint.ASHLAR)
	var symbol := Vector3(0, 0.18, 0.15)
	k.box(symbol, Vector3(0.73, 0.95, 0.065), Paint.IRON, Color.WHITE, PI / 4.0)
	k.crest(symbol + Vector3.BACK * 0.085, 0.3, 0.83)
	for side in [-1, 1]:
		k.box(Vector3(0.76 * side, 0.0, 0.144), Vector3(0.058, 2.4, 0.045), Paint.BRASS, Dressing.ICE, 0, 0.64)

static func install_law(world: Node3D, k: Kit, room: Dictionary, state: Dictionary) -> void:
	var id: String
	var caption: String
	var point: Vector3
	match room.id:
		"font":
			id = Expedition.SILENCE
			caption = "Learn the Law of Silence"
			point = Vector3(-1.74, 1.38, -2.28)
		"apse":
			id = Expedition.PASSAGE
			caption = "Learn the Law of Passage"
			point = Vector3(1.74, 1.38, -2.20)
		Expedition.VAULT:
			id = "choir_votive"
			caption = "Recover the choir’s votive"
			point = Vector3(0, 1.43, -1.68)
		_:
			return
	if room.id != Expedition.VAULT:
		k.pier(Vector3(point.x, 0, point.z), 0.55, 1.04)
		k.finish(k.host)
	_folio(k, Dressing.ICE if id == Expedition.SILENCE else Kit.GOLD)
	var item = world._fixture(k, id, "item", caption, point, Vector3(0.83, 0.63, 0.64))
	if state.items.has(id):
		item.consume()
