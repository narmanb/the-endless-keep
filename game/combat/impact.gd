extends Node3D

# Short-lived marks where a blow lands. Everything here is cosmetic.
const HOT := Color("#fff0cf")
const STEEL := Color("#ffc46a")
const EMBER := Color("#f0793a")
const ASH := Color("#6b6070")
const MOON := Color("#a6f2ea")
static var star_texture: ImageTexture
static var chip_material: StandardMaterial3D
var bursts: Array[Dictionary] = []

# kind: "steel" throws sparks, "flesh" throws ash and embers, "bolt" is cold light.
func strike(at: Vector3, away: Vector3, kind: String, heavy: bool, cut_angle: Variant = null) -> void:
	var power := 1.45 if heavy else 1.0
	var tint: Color = MOON if kind == "bolt" else HOT
	_mark(at, Vector2.ONE * 0.46 * power, tint, 0.0, 0.10 * power)
	if cut_angle != null:
		_mark(at, Vector2(1.25, 0.10) * power, tint, cut_angle, 0.13 * power)
	var back := (-away + Vector3.UP * 0.55).normalized()
	match kind:
		"steel":
			_chips(at, back, STEEL, roundi(16 * power), 4.6 * power, 0.030, 0.34)
		"bolt":
			_chips(at, back, MOON, 14, 3.6, 0.034, 0.36)
		_:
			_chips(at, back, EMBER, roundi(8 * power), 3.2 * power, 0.032, 0.38)
			_chips(at, (away + Vector3.UP * 0.7).normalized(), ASH, roundi(11 * power), 2.6 * power, 0.052, 0.46)

func collapse(at: Vector3, grand: bool) -> void:
	_chips(at, Vector3.UP, EMBER, 46 if grand else 20, 3.1 if grand else 2.1, 0.036, 0.85, 80.0)
	_chips(at, Vector3.UP, ASH, 34 if grand else 18, 1.7, 0.060, 0.70, 80.0)

# Dust thrown out along the floor to the edge of a slam.
func shockwave(at: Vector3, reach: float) -> void:
	for i in 10:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10.0)
		_chips(at + ray * reach * 0.45 + Vector3.UP * 0.1, (ray + Vector3.UP * 0.8).normalized(), ASH, 5, 3.4, 0.07, 0.5)
		_chips(at + ray * reach * 0.8 + Vector3.UP * 0.1, (ray * 0.4 + Vector3.UP).normalized(), EMBER, 2, 2.6, 0.04, 0.45)

# One mesh per burst, moved on the physics tick with the rest of combat.
func _chips(at: Vector3, heading: Vector3, color: Color, count: int, speed: float,
		size: float, life: float, spread := 42.0) -> void:
	if not chip_material:
		chip_material = StandardMaterial3D.new()
		chip_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		chip_material.vertex_color_use_as_albedo = true
	# Keep chips a few pixels wide. Sparks off the shield start very near the eye.
	var camera := get_viewport().get_camera_3d()
	if camera:
		size *= clampf(camera.global_position.distance_to(at) / 1.8, 0.35, 1.0)
	var chip := BoxMesh.new()
	chip.size = Vector3.ONE * size
	chip.material = chip_material
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_colors = true
	cloud.mesh = chip
	cloud.instance_count = count
	var view := MultiMeshInstance3D.new()
	view.multimesh = cloud
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	add_child(view)
	view.global_position = at
	var burst := {"view": view, "age": 0.0, "life": life, "floor": 0.03 - at.y, "points": [], "speeds": [], "sizes": []}
	var side := heading.cross(Vector3.RIGHT if absf(heading.x) < 0.8 else Vector3.UP).normalized()
	for i in count:
		var ray := heading.rotated(side, deg_to_rad(randf_range(0.0, spread))).rotated(heading, randf() * TAU)
		burst.points.append(Vector3.ZERO)
		burst.speeds.append(ray * speed * randf_range(0.35, 1.0))
		burst.sizes.append(randf_range(0.55, 1.3))
		cloud.set_instance_color(i, color * randf_range(0.8, 1.15))
	bursts.append(burst)
	_place(burst)

func _physics_process(delta: float) -> void:
	for burst: Dictionary in bursts.duplicate():
		burst.age += delta
		if burst.age >= burst.life:
			burst.view.queue_free()
			bursts.erase(burst)
			continue
		for i in burst.points.size():
			burst.speeds[i].y -= 8.5 * delta
			burst.points[i] += burst.speeds[i] * delta
			if burst.points[i].y < burst.floor:
				burst.points[i].y = burst.floor
				burst.speeds[i] = Vector3(burst.speeds[i].x * 0.5, 0, burst.speeds[i].z * 0.5)
		_place(burst)

func _place(burst: Dictionary) -> void:
	var shrink := 1.0 - smoothstep(0.5, 1.0, burst.age / burst.life)
	for i in burst.points.size():
		var turn := Basis(Vector3(1, 1, 0).normalized(), burst.age * 14.0 + i)
		burst.view.multimesh.set_instance_transform(i,
			Transform3D(turn.scaled(Vector3.ONE * maxf(0.01, burst.sizes[i] * shrink)), burst.points[i]))

func _mark(at: Vector3, size: Vector2, color: Color, angle: float, life: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var sprite := QuadMesh.new()
	sprite.size = size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.albedo_texture = _star()
	paint.albedo_color = color
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.no_depth_test = true
	var mark := MeshInstance3D.new()
	mark.mesh = sprite
	mark.material_override = paint
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	mark.global_transform = Transform3D(camera.global_basis.orthonormalized() * Basis(Vector3.BACK, angle), at)
	var fade := create_tween()
	fade.tween_property(mark, "scale", Vector3(1.25, 0.35, 1.0), life).set_delay(0.035)
	fade.parallel().tween_property(paint, "albedo_color:a", 0.0, life).set_delay(0.035)
	fade.tween_callback(mark.queue_free)

# A four-pointed glint, drawn small enough to read as paint at 180p.
static func _star() -> ImageTexture:
	if star_texture:
		return star_texture
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var p := Vector2(absf(x - 15.5), absf(y - 15.5)) / 15.5
			var glow := clampf(1.0 - (sqrt(p.x) + sqrt(p.y)), 0.0, 1.0)
			var level := floorf(minf(glow * 3.2, 1.0) * 5.0) / 5.0
			image.set_pixel(x, y, Color(1, 1, 1, level))
	star_texture = ImageTexture.create_from_image(image)
	return star_texture
