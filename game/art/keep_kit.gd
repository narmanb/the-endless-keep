extends "res://game/art/masonry.gd"

const GOLD := Color("ffbc58")
const COAL := Color("403345")

func sconce(p: Vector3, normal: Vector3, reach := 5.0) -> void:
	var point := p + normal * 0.42
	box(p, Vector3(0.24, 0.68, 0.24), Paint.IRON)
	box((p + point) * 0.5, normal.abs() * 0.38 + Vector3.ONE * 0.1, Paint.IRON)
	box(point, Vector3(0.11, 0.77, 0.11), Paint.WOOD)
	for y in [-0.28, 0.23, 0.36]:
		box(point + Vector3.UP * y, Vector3(0.18, 0.09, 0.18), Paint.BRASS)
	fire(point + Vector3.UP * 0.39, 1.27, reach)

func brazier(base: Vector3) -> void:
	solid(base + Vector3.UP * 0.45, Vector3(1.66, 0.9, 1.66))
	for i in 12:
		var angle := TAU * i / 12.0
		var a := Vector3.RIGHT.rotated(Vector3.UP, angle)
		var b := Vector3.RIGHT.rotated(Vector3.UP, angle + TAU / 12.0 - 0.012)
		for j in 3:
			var r: float = [1.0, 0.81, 0.91][j]
			var p := base + Vector3.UP * (j + 1) * 0.22
			slab([p + a * r, p + b * r, p + b * 0.53, p + a * 0.53], Vector3.DOWN * 0.22, Paint.ROCK)
		var rim := base + Vector3.UP * 0.8
		slab([rim + a * 0.87, rim + b * 0.87, rim + b * 0.6, rim + a * 0.6], Vector3.DOWN * 0.14, Paint.IRON)
		if i % 2 == 0:
			box(rim + a * 0.77, Vector3(0.11, 0.55, 0.11), Paint.BRASS)
		box(rim + a * 0.38, Vector3(0.33, 0.12, 0.32), Paint.ROCK, Color("e15318"), angle, 0.68)
	for i in 4:
		box(base + Vector3(0, 0.91, 0.28 - i * 0.19), Vector3(1.12, 0.14, 0.16), Paint.WOOD, COAL, 0.3 if i % 2 else -0.26)
	fire(base + Vector3.UP * 0.94, 3.24, 6.5)

func rubble(p: Vector3, extent: Vector2, count: int) -> void:
	for i in count:
		var offset := Vector3(rng.randf_range(-extent.x, extent.x), 0, rng.randf_range(-extent.y, extent.y))
		var w := rng.randf_range(0.075, 0.38)
		box(p + offset, Vector3(w, w * 0.67, w * 0.8), Paint.ROCK,
				Color.WHITE * rng.randf_range(0.55, 1.0), rng.randf_range(-0.74, 0.74))

func steps(front: Vector3, width: float, count: int) -> void:
	for i in count:
		var h := (i + 1) * 0.18
		block(front + Vector3(0, h * 0.5, -0.36 * (i + 0.5)), Vector3(width, h, 0.36), Paint.ROCK)
		box(front + Vector3(0, h - 0.03, -0.36 * i), Vector3(width + 0.04, 0.06, 0.06), Paint.ROCK)

func bench(center: Vector3, length: float) -> void:
	solid(center + Vector3.UP * 0.4, Vector3(0.8, 0.8, length))
	for i in [-1, 1]:
		var end: Vector3 = center + Vector3.BACK * i * (length / 2 - 0.22)
		box(end + Vector3.UP * 0.36, Vector3(0.61, 0.72, 0.17), Paint.WOOD)
		box(end + Vector3.UP * 0.12, Vector3(0.74, 0.12, 0.2), Paint.IRON)
	for x in [-0.27, 0.0, 0.27]:
		box(center + Vector3(x, 0.77, 0), Vector3(0.258, 0.13, length), Paint.WOOD)

func coffer(p: Vector3, scale: float) -> void:
	box(p + Vector3.UP * 0.4 * scale, Vector3(1.2, 0.8, 0.85) * scale, Paint.WOOD)
	box(p + Vector3.UP * 0.58 * scale, Vector3(1.23, 0.06, 0.88) * scale, Paint.IRON)
	for x in [-0.45, 0.45]:
		box(p + Vector3(x, 0.4, 0) * scale, Vector3(0.12, 0.84, 0.91) * scale, Paint.IRON)
	box(p + Vector3(0, 0.5, 0.45) * scale, Vector3(0.2, 0.24, 0.06) * scale, Paint.BRASS)

func banner(top: Vector3, width: float, length: float) -> void:
	box(top, Vector3(width + 0.36, 0.075, 0.08), Paint.BRASS)
	for i in 9:
		var x := (i - 4) * width / 9.0
		var h := length - absf(x) * 0.9 - rng.randf_range(0.0, 0.13)
		var fold := sin(i * 2.4)
		box(top + Vector3(x, -h * 0.5, fold * 0.035), Vector3(width / 9.0 + 0.002, h, 0.06),
				Paint.CLOTH, Color.WHITE * (0.82 + fold * 0.16))
		if i in [0, 8]:
			box(top + Vector3(x, -h * 0.5, 0.07), Vector3(0.035, h, 0.02), Paint.BRASS)
	crest(top + Vector3(0, -length * 0.4, 0.092), width * 0.31, 0.24)

# Broken sun with a long downward ray. Repeat on the order's relic and shrines.
func crest(point: Vector3, radius: float, glow: float) -> void:
	for i in 12:
		if i in [8, 10]:
			continue
		var angle := TAU * i / 12.0
		var offset := Vector3.RIGHT.rotated(Vector3.BACK, angle) * radius
		box(point + offset, Vector3(0.19, 0.56, 0.12) * radius, Paint.BRASS, GOLD, angle, glow)
	box(point, Vector3(0.6, 0.6, 0.18) * radius, Paint.BRASS, GOLD, PI / 4, glow)
	box(point - Vector3.UP * radius, Vector3(0.16, 1.65, 0.1) * radius, Paint.BRASS, GOLD, 0, glow)

func shrine() -> void:
	box(Vector3(0, -0.1, 0), Vector3(0.55, 1.37, 0.51), Paint.ROCK)
	for y in [-0.7, 0.46, 0.64]:
		box(Vector3(0, y, 0), Vector3(0.71, 0.15, 0.63), Paint.ROCK)
	for y in [-0.52, 0.33, 0.55]:
		box(Vector3(0, y, 0), Vector3(0.61, 0.055, 0.55), Paint.BRASS)
	for sign_z in [-1, 1]:
		box(Vector3(0, -0.05, sign_z * 0.26), Vector3(0.43, 0.61, 0.031), Paint.IRON)
		crest(Vector3(0, -0.03, sign_z * 0.29), 0.16, 0.98)
	for x in [-0.17, 0.0, 0.17]:
		var h := 0.27 if x == 0.0 else 0.14
		box(Vector3(x, 0.71 + h / 2, 0), Vector3(0.08, h, 0.08), Paint.ROCK, GOLD, 0.0, 0.58)
		box(Vector3(x, 0.77 + h, 0), Vector3(0.047, 0.1, 0.047), Paint.BRASS, Color("fff7ae"), 0, 1)

func gate() -> void:
	for i in 9:
		var x := (i - 4) * 0.247
		box(Vector3(x, 0, 0), Vector3(0.236, 2.59, 0.19), Paint.WOOD)
	for y in [-1.16, -0.58, 0.52, 1.16]:
		box(Vector3(0, y, 0), Vector3(2.22, 0.13, 0.26), Paint.IRON)
		for i in 9:
			box(Vector3((i - 4) * 0.247, y, 0.14), Vector3(0.047, 0.047, 0.04), Paint.BRASS)
	for x in [-0.99, 0.0, 0.99]:
		box(Vector3(x, 0, 0), Vector3(0.11, 2.6, 0.24), Paint.IRON)
	box(Vector3(0, 0, 0.16), Vector3(0.64, 0.64, 0.065), Paint.IRON, Color.WHITE, PI / 4)
	crest(Vector3(0, 0, 0.21), 0.32, 0.72)

func vines(top: Vector3, spread: float, length: float) -> void:
	for i in 12:
		var p := top + Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(0.0, 0.08))
		for step in rng.randi_range(2, maxi(3, int(length * 10))):
			p += Vector3(rng.randf_range(-0.05, 0.05), -0.1, 0.0)
			var w := rng.randf_range(0.09, 0.2)
			box(p, Vector3(w, w, 0.042), Paint.MOSS, Color.WHITE, 0.73)

func chain(start: Vector3, length: float) -> void:
	for i in ceili(length / 0.21):
		var p := start - Vector3.UP * i * 0.21
		var offset := (Vector3.RIGHT if i % 2 == 0 else Vector3.BACK) * 0.065
		for side in [-1, 1]:
			box(p + offset * side, Vector3(0.04, 0.25, 0.04), Paint.IRON)
			box(p + Vector3.UP * side * 0.126, offset * 2.0 + Vector3.ONE * 0.04, Paint.IRON)

func weeds(p: Vector3, extent: Vector2, count: int) -> void:
	for i in count:
		var root := p + Vector3(rng.randf_range(-extent.x, extent.x), 0, rng.randf_range(-extent.y, extent.y))
		for blade in 5:
			var along := Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(-PI, PI))
			var tip := root + along * rng.randf_range(0.05, 0.23) + Vector3.UP * rng.randf_range(0.1, 0.35)
			quad(root - along * 0.05, root + along * 0.05, tip + along * 0.012, tip, Paint.MOSS)
			quad(tip, tip + along * 0.012, root + along * 0.05, root - along * 0.05, Paint.MOSS)

func moonbeams(window: Vector3) -> void:
	var shafts := MeshInstance3D.new()
	var rays := SurfaceTool.new()
	rays.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moon := ShaderMaterial.new()
	moon.shader = preload("res://game/art/dust.gdshader")
	rays.set_material(moon)
	for i in range(-2, 3):
		var top := window + Vector3(i * 0.67, 0, -0.025 * i)
		var foot := top + Vector3(-2.32, -6.8, 5.3)
		var span := Vector3(0.24, 0.13, 0.0)
		var points := [top - span, top + span, foot + 2 * span, foot - 2 * span]
		var corners := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
		for index in [0, 1, 2, 0, 2, 3]:
			rays.set_uv(corners[index])
			rays.add_vertex(points[index])
	shafts.mesh = rays.commit()
	shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(shafts)
