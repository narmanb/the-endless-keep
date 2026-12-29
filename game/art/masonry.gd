extends RefCounted

const Paint = preload("res://game/art/pigments.gd")
const STONE = preload("res://game/art/stone.gdshader")
const FLAME = preload("res://game/art/flame.gdshader")

var host: Node3D
var material: ShaderMaterial
var lights: Array[Vector4] = []
var brush := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var contact := Image.create(96, 96, false, Image.FORMAT_L8)
var room_bounds: Vector3
var flame_material := ShaderMaterial.new()

func _init(parent: Node3D, room: Dictionary, seed_value: int) -> void:
	host = parent
	rng.seed = seed_value
	material = ShaderMaterial.new()
	material.shader = STONE
	material.set_shader_parameter("pigments", Paint.atlas())
	material.set_shader_parameter("room_from_world", host.global_transform.affine_inverse())
	room_bounds = Vector3(room.size.x / 2, room.center_z, room.size.z / 2)
	material.set_shader_parameter("bounds", room_bounds)
	contact.fill(Color.WHITE)
	var colors := {
		"hearth": Vector3(0.43, 0.49, 0.73),
		"bronze": Vector3(0.42, 0.38, 0.51),
		"ash": Vector3(0.28, 0.29, 0.46),
		"slate": Vector3(0.27, 0.38, 0.52),
	}
	material.set_shader_parameter("ambient", colors[room.tone])
	material.set_shader_parameter("haze", Vector3(0.145, 0.133, 0.23))
	flame_material.shader = FLAME
	_begin()

func _begin() -> void:
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	brush.set_material(material)

func finish(parent: Node3D) -> void:
	var instance := MeshInstance3D.new()
	brush.index()
	instance.mesh = brush.commit()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	brush.clear()
	_begin()

func bake_lights() -> void:
	assert(lights.size() <= 4)
	while lights.size() < 4:
		lights.append(Vector4.ZERO)
	material.set_shader_parameter("lights", PackedVector4Array(lights))
	material.set_shader_parameter("contact_map", ImageTexture.create_from_image(contact))

func light(point: Vector3, reach: float) -> void:
	lights.append(Vector4(point.x, point.y, point.z, reach))

func fire(point: Vector3, width: float, reach: float) -> void:
	light(point + Vector3.UP * width * 0.15, reach)
	var instance := MeshInstance3D.new()
	var sprite := QuadMesh.new()
	sprite.size = Vector2.ONE * width
	sprite.material = flame_material
	instance.mesh = sprite
	instance.position = point + Vector3.UP * width * 0.12
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = width
	host.add_child(instance)

func solid(center: Vector3, size: Vector3) -> void:
	if center.y > 0 and center.y - size.y * 0.5 < 0.4:
		shadow(center, size)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.position = center
	body.add_child(collision)
	host.add_child(body)

# Bake overlapping footprints with a soft falloff into one floor mask.
func shadow(center: Vector3, size: Vector3) -> void:
	var pixel := Vector2(room_bounds.x, room_bounds.z) * 2.0 / contact.get_width()
	var p := Vector2(center.x, center.z - room_bounds.y)
	var extent := Vector2(size.x, size.z) * 0.5
	var pad := extent + Vector2.ONE * 0.7
	var half := Vector2.ONE * contact.get_width() * 0.5
	var start := ((p - pad) / pixel + half).floor().max(Vector2.ZERO)
	var end := ((p + pad) / pixel + half).ceil().min(half * 2)
	for y in range(int(start.y), int(end.y)):
		for x in range(int(start.x), int(end.x)):
			var local := (Vector2(x + 0.5, y + 0.5) - half) * pixel - p
			var distance := (local.abs() - extent).max(Vector2.ZERO).length()
			var value := 0.29 + 0.71 * smoothstep(-0.07, 0.68, distance)
			if value < contact.get_pixel(x, y).r:
				contact.set_pixel(x, y, Color(value, value, value))

# UV stores brush coordinates in meters projected along the dominant face.
# UV2 selects an atlas tile and the fraction of self-lit pigment.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile: int, tint := Color.WHITE, glow := 0.0) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var axis := normal.abs().max_axis_index()
	var span := 4.0 if tile in [Paint.ASHLAR, Paint.PAVING] else 1.8
	brush.set_normal(normal)
	brush.set_color(tint)
	brush.set_uv2(Vector2(tile, glow))
	for v: Vector3 in [a, c, b, a, d, c]:
		var uv := Vector2(v.x, -v.y)
		if axis == Vector3.AXIS_Y:
			uv = Vector2(v.x, v.z)
		elif axis == Vector3.AXIS_X:
			uv.x = v.z
		brush.set_uv(uv / span)
		brush.add_vertex(v)

# Extrude a counterclockwise outline toward the back of a feature.
func slab(front: PackedVector3Array, depth: Vector3, tile: int, tint := Color.WHITE, glow := 0.0) -> void:
	var a := front[0]
	var b := front[1]
	var c := front[2]
	var d := front[3]
	quad(a, b, c, d, tile, tint, glow)
	quad(d + depth, c + depth, b + depth, a + depth, tile, tint, glow)
	for i in 4:
		var next := front[(i + 1) % 4]
		quad(front[i], front[i] + depth, next + depth, next, tile, tint, glow)

func box(center: Vector3, size: Vector3, tile: int, tint := Color.WHITE, tilt := 0.0, glow := 0.0) -> void:
	var right := Vector3.RIGHT.rotated(Vector3.BACK, tilt) * size.x * 0.5
	var up := Vector3.UP.rotated(Vector3.BACK, tilt) * size.y * 0.5
	var p := center + Vector3.BACK * size.z * 0.5
	slab([p - right - up, p + right - up, p + right + up, p - right + up], Vector3.FORWARD * size.z, tile, tint, glow)

func block(center: Vector3, size: Vector3, tile: int, tint := Color.WHITE) -> void:
	solid(center, size)
	box(center, size, tile, tint)

func pier(base: Vector3, width: float, height: float, broken := false) -> void:
	var courses := maxi(2, roundi(height / 0.48))
	var step := height / courses
	solid(base + Vector3.UP * height * 0.5, Vector3(width, height, width))
	for i in courses:
		var w := width * rng.randf_range(0.96, 1.01)
		var lean := rng.randf_range(-0.16, 0.2) if broken and i == courses - 1 else 0.0
		var color := Color.WHITE * rng.randf_range(0.74, 1.0)
		box(base + Vector3.UP * (i + 0.5) * step, Vector3(w, step - 0.007, w), Paint.ROCK, color, lean)
	for y: float in [0.0, height]:
		if y > 0 and broken:
			break
		var sign_y := 1 if y == 0 else -1
		for i in 3:
			var w := width + 0.24 - i * 0.077
			var p := base + Vector3.UP * (y + sign_y * (0.06 + i * 0.12))
			box(p, Vector3(w, 0.119, w), Paint.ROCK if i != 1 else Paint.IRON)

# Each voussoir has a separate face, a recessed joint and a deep soffit.
func arch(origin: Vector3, radius: float, band: float, depth: float,
		rise := 1.0, side_wall := false, first_block := 0, past_last := 13) -> void:
	var axis := Vector3.BACK if side_wall else Vector3.RIGHT
	var out := axis.cross(Vector3.UP)
	var count := 13
	for i in range(first_block, past_last):
		var first := PI * i / count + 0.003
		var last := PI * (i + 1) / count - 0.003
		var from := axis * cos(first) + Vector3.UP * sin(first) * rise
		var to := axis * cos(last) + Vector3.UP * sin(last) * rise
		var projection := 0.09 if i == 6 else rng.randf_range(0.0, 0.022)
		var p := origin + out * (depth * 0.5 + projection)
		var outer := radius + band + projection
		var inner := radius - projection * 0.45
		var tone := Color.WHITE * rng.randf_range(0.69, 1.0)
		slab([p + from * inner, p + from * outer, p + to * outer, p + to * inner],
				-out * (depth + 2 * projection), Paint.ROCK, tone)
