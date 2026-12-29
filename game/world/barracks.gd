extends Node3D

signal interacted(kind: String, id: String)

const Layout = preload("res://game/world/barracks_layout.gd")
const Fixture = preload("res://game/world/fixture.gd")
const ITEM_ID := "barracks_oath_token"

var rooms: Array[Dictionary]
var fixtures := {}
var spawns := {}
var materials := {}

func build(state: Dictionary) -> void:
	rooms = Layout.resolve(int(state.seed))
	materials = {
		"hearth": _material(Color("#594d45")),
		"ash": _material(Color("#42444a")),
		"bronze": _material(Color("#4f4640")),
		"slate": _material(Color("#39434d")),
		"floor": _material(Color("#343237")),
		"metal": _material(Color("#312b2d")),
		"trim": _material(Color("#6e5c4d")),
		"ember": _material(Color("#dc8b44"), 1.8),
		"token": _material(Color("#b4aa76"), 0.9),
	}

	var environment_node := WorldEnvironment.new()
	var ambiance := Environment.new()
	ambiance.background_mode = Environment.BG_COLOR
	ambiance.background_color = Color("#282633")
	ambiance.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiance.ambient_light_color = Color("#beb1bb")
	ambiance.ambient_light_energy = 0.47
	ambiance.fog_enabled = true
	ambiance.fog_light_color = Color("#4a4250")
	ambiance.fog_density = 0.024
	environment_node.environment = ambiance
	add_child(environment_node)

	for index in rooms.size():
		var room := rooms[index]
		_shell(room, index == 0, index == rooms.size() - 1)
		_dress(room)
		if index > 0:
			var previous_size: Vector3 = rooms[index - 1].size
			_portal(room.entry_z, maxf(room.size.x, previous_size.x), maxf(room.size.y, previous_size.y))
	_build_interactions(state)

func room_name(at_z: float) -> String:
	for room: Dictionary in rooms:
		if at_z <= room.entry_z and at_z >= room.exit_z:
			return room.name
	return rooms[0].name

func _shell(room: Dictionary, first: bool, last: bool) -> void:
	var size: Vector3 = room.size
	var z: float = room.center_z
	var wall: Material = materials[room.tone]
	_box(Vector3(0, -0.2, z), Vector3(size.x + 0.6, 0.4, size.z), materials.floor)
	if not first:
		_box(Vector3(0, size.y + 0.15, z), Vector3(size.x + 0.6, 0.3, size.z), wall)
	for side in [-1, 1]:
		var x: float = side * (size.x * 0.5 + 0.15)
		_box(Vector3(x, size.y * 0.5, z), Vector3(0.3, size.y, size.z), wall)
		_box(Vector3(x - side * 0.19, 0.18, z), Vector3(0.32, 0.36, size.z), materials.trim, false)
	if first:
		_box(Vector3(0, size.y * 0.5, room.entry_z), Vector3(size.x + 0.6, size.y, 0.4), wall)
	if last:
		_box(Vector3(0, size.y * 0.5, room.exit_z), Vector3(size.x + 0.6, size.y, 0.4), wall)

func _portal(z: float, width: float, height: float) -> void:
	var half_gap := Layout.PASSAGE_WIDTH * 0.5
	var wing := width * 0.5 + 0.3 - half_gap
	for side in [-1, 1]:
		_box(Vector3(side * (half_gap + wing * 0.5), height * 0.5, z),
			Vector3(wing, height, 0.34), materials.ash)
		_box(Vector3(side * (half_gap + 0.14), Layout.PASSAGE_HEIGHT * 0.5, z),
			Vector3(0.28, Layout.PASSAGE_HEIGHT, 0.64), materials.trim, false)
	_box(Vector3(0, Layout.PASSAGE_HEIGHT + (height - Layout.PASSAGE_HEIGHT) * 0.5, z),
		Vector3(Layout.PASSAGE_WIDTH, height - Layout.PASSAGE_HEIGHT, 0.36), materials.ash)
	_box(Vector3(0, Layout.PASSAGE_HEIGHT + 0.1, z),
		Vector3(Layout.PASSAGE_WIDTH + 0.56, 0.2, 0.62), materials.trim, false)

func _dress(room: Dictionary) -> void:
	var z: float = room.center_z
	var side: float = room.detail_side
	var light_color := Color("#ffbd7d") if room.tone != "slate" else Color("#96bad8")
	_lantern(Vector3(side * (room.size.x * 0.5 - 0.38), 2.3, z + 1.3), light_color)
	match room.dress:
		"courtyard":
			_box(Vector3(-3.4, 0.32, z), Vector3(2.0, 0.64, 2.0), materials.trim)
			_box(Vector3(-3.4, 0.71, z), Vector3(0.74, 0.16, 0.74), materials.ember, false)
			_light(Vector3(-3.4, 1.1, z), Color("#ff9e61"), 10.0, 2.4)
			for x in [-4.85, 4.85]:
				_box(Vector3(x, 2.4, z - 4), Vector3(0.8, 4.8, 0.9), materials.trim)
		"piers":
			for x in [-1.85, 1.85]:
				_box(Vector3(x, 1.65, z - 0.8), Vector3(0.46, 3.3, 0.62), materials.trim)
		"benches":
			for x in [-3.2, 3.2]:
				_box(Vector3(x, 0.42, z - 0.4), Vector3(0.76, 0.84, 4.1), materials.trim)
				_box(Vector3(x, 1.0, z - 1.4), Vector3(0.53, 0.3, 0.8), materials.metal)
		"cells":
			for index in 9:
				_box(Vector3(2.05, 1.2, z + 2.8 - index * 0.7),
					Vector3(0.11, 2.4, 0.11), materials.metal)
			_box(Vector3(2.05, 2.5, z), Vector3(0.22, 0.2, 6.2), materials.trim, false)
			_box(Vector3(-2.85, 0.42, z - side), Vector3(0.8, 0.84, 1.5), materials.ash)
		"basins":
			for x in [-3.1, 3.1]:
				_box(Vector3(x, 0.24, z), Vector3(2.1, 0.48, 4.8), materials.metal)
				for offset in [-0.93, 0.93]:
					_box(Vector3(x + offset, 0.52, z), Vector3(0.24, 0.4, 4.8), materials.trim)
		"watch":
			_box(Vector3(-2.45, 0.38, z - 1.1), Vector3(1.2, 0.76, 2.6), materials.trim)
			_box(Vector3(2.45, 0.55, z - 2.0), Vector3(1.1, 1.1, 1.45), materials.metal)

func _build_interactions(state: Dictionary) -> void:
	var hearth: Dictionary = rooms[0]
	var watch: Dictionary = rooms.back()
	spawns.hearth = Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 1.0))
	spawns.watch_post = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.1, watch.center_z))
	var hearth_stone := _fixture("hearth", "checkpoint", "Rest and save at the Last Hearth",
		Vector3(0.96, 0.82, hearth.center_z + 1.0), Vector3(0.73, 1.64, 0.62), materials.trim)
	_marker("LAST HEARTH", hearth_stone.position + Vector3(0, 1.15, 0.34))
	var gate := _fixture("barracks_gate", "door", "Raise the Barracks gate",
		Vector3(0, 1.3, hearth.exit_z), Vector3(2.22, 2.6, 0.22), materials.metal)
	for x in [-0.76, -0.38, 0, 0.38, 0.76]:
		_mesh(gate, Vector3(x, 0, 0.15), Vector3(0.12, 2.48, 0.11), materials.trim)
	_marker("FORGOTTEN BARRACKS", Vector3(0, 2.9, hearth.exit_z + 0.33))
	_marker("LAST HEARTH", Vector3(0, 2.9, hearth.exit_z - 0.33))
	if state.doors.has("barracks_gate"):
		gate.consume()

	var token_z: float = watch.center_z - 1.45
	_box(Vector3(0, 0.5, token_z), Vector3(0.68, 1.0, 0.68), materials.trim)
	var token := _fixture(ITEM_ID, "item", "Take the Oath Token",
		Vector3(0, 1.35, token_z), Vector3(0.42, 0.65, 0.36), materials.token)
	if state.items.has(ITEM_ID):
		token.consume()
	var beacon := _fixture("watch_post", "checkpoint", "Save at the Watch Post",
		Vector3(1.85, 0.86, watch.center_z - 0.8), Vector3(0.63, 1.72, 0.7), materials.trim)
	_marker("WATCH POST", beacon.position + Vector3(0, 1.17, 0.36))

func _fixture(id: String, kind: String, label: String, point: Vector3, size: Vector3, material: Material) -> Fixture:
	var fixture := Fixture.new()
	fixture.id = id
	fixture.kind = kind
	fixture.caption = label
	fixture.position = point
	_attach_collision(fixture, size)
	_mesh(fixture, Vector3.ZERO, size, material)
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

func _box(point: Vector3, size: Vector3, material: Material, solid := true) -> void:
	if solid:
		var body := StaticBody3D.new()
		body.position = point
		_attach_collision(body, size)
		_mesh(body, Vector3.ZERO, size, material)
		add_child(body)
	else:
		_mesh(self, point, size, material)

func _attach_collision(body: StaticBody3D, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)

func _mesh(parent: Node3D, point: Vector3, size: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	instance.mesh = cube
	instance.position = point
	instance.material_override = material
	parent.add_child(instance)

func _marker(title: String, point: Vector3) -> void:
	var marker := Label3D.new()
	marker.text = title
	marker.font_size = 40
	marker.pixel_size = 0.009
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.modulate = Color("#edc394")
	marker.position = point
	add_child(marker)

func _lantern(point: Vector3, color: Color) -> void:
	_box(point, Vector3(0.18, 0.34, 0.19), materials.ember, false)
	_light(point + Vector3(0, -0.16, 0), color, 8.5, 1.85)

func _light(point: Vector3, color: Color, reach: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = point
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.4
	add_child(light)

func _material(color: Color, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.96
	if emission > 0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material
