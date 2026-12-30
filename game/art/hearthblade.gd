extends RefCounted

# Local Y points from the crossguard to the point. X is the leading edge.
const LENGTH := 1.27
const BRASS := Color("#e9ad61")
const BRONZE := Color("#965533")
const LEATHER := Color("#503335")
const IRON := Color("#383847")
const Models = preload("res://game/art/combat_models.gd")

static func build(parent: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each row gives the height, half width and depth of the raised ridges.
	var rows := [
		Vector3(0.0, 0.050, 0.012), Vector3(0.10, 0.049, 0.011),
		Vector3(0.132, 0.044, 0.010), Vector3(0.40, 0.042, 0.009),
		Vector3(0.75, 0.038, 0.008), Vector3(0.97, 0.034, 0.007),
		Vector3(1.13, 0.024, 0.005), Vector3(LENGTH, 0, 0)]
	var tones := [0.69, 0.94, 0.84, 1.07, 0.78, 1.1, 0.91, 1.2]
	# Two bright bevels, recessed blue-black fuller and a warm inlaid centre.
	var colors := ["ffefd3", "b9c7d7", "626378", "303041", "ebb66f",
		"303041", "b4b5ba", "7887a1", "e3efff"]
	for side in [-1, 1]:
		for i in rows.size() - 1:
			var lower := _section(rows[i], side)
			var upper := _section(rows[i + 1], side)
			for j in colors.size():
				var pigment := Color(colors[j])
				if j == 4 and i >= 3:
					pigment = Color("515165")
				for k in [j, j+1, j+10, j+1, j+11, j+10]:
					var point: Vector3 = lower[k] if k < 10 else upper[k - 10]
					var shade: float = tones[i if k < 10 else i+1]
					surface.set_color(Color(pigment.r * shade, pigment.g * shade, pigment.b * shade))
					surface.set_uv(Vector2(point.x * 6.0 + 0.5, point.y * 2.8))
					surface.add_vertex(point)
	var steel := MeshInstance3D.new()
	steel.mesh = surface.commit()
	var finish := StandardMaterial3D.new()
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.vertex_color_use_as_albedo = true
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	finish.albedo_texture = preload("res://game/art/pigments.gd").combat_texture()
	finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	steel.material_override = finish
	steel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(steel)
	# Swept, brass-bound quillons and a lozenge echo the hearth seal.
	for side in [-1, 1]:
		Models.box(parent, Vector3(side * 0.074, 0, 0), Vector3(0.113, 0.034, 0.045), IRON, side * 0.12)
		Models.box(parent, Vector3(side * 0.074, 0.016, 0), Vector3(0.112, 0.008, 0.049), BRASS, side * 0.12)
		Models.box(parent, Vector3(side * 0.149, 0.021, 0), Vector3(0.065, 0.031, 0.042), BRONZE, side * 0.48)
		Models.box(parent, Vector3(side * 0.176, 0.036, 0), Vector3(0.021, 0.043, 0.050), BRASS, side * 0.48)
	Models.box(parent, Vector3.ZERO, Vector3(0.089, 0.089, 0.057), BRONZE, PI/4)
	Models.box(parent, Vector3.ZERO, Vector3(0.069, 0.069, 0.063), BRASS, PI/4)
	Models.box(parent, Vector3.ZERO, Vector3(0.049, 0.049, 0.069), IRON, PI/4)
	Models.box(parent, Vector3.ZERO, Vector3(0.019, 0.019, 0.074), Color("#ffa04a"), PI/4)
	grip(parent)

# The wrapped grip and the gloved hand on it. Every weapon is held the same way.
static func grip(parent: Node3D) -> void:
	Models.taper(parent, Vector3(0, -0.145, 0), 0.022, 0.025, 0.25, LEATHER, 8)
	Models.taper(parent, Vector3(0, -0.25, 0), 0.035, 0.028, 0.023, BRASS, 8)
	Models.taper(parent, Vector3(0, -0.282, 0), 0.026, 0.039, 0.046, IRON, 8)
	# Gloved hand around the grip. The independently aimed sleeve meets the wrist.
	Models.taper(parent, Vector3(0, -0.126, 0), 0.053, 0.056, 0.114, LEATHER, 8)
	for i in 4:
		var finger := Models.taper(parent, Vector3(0.009, -0.081 - 0.029*i, 0), 0.059, 0.055, 0.025, IRON, 8)
		finger.scale.x = 1.04 - i * 0.045
	Models.taper(parent, Vector3(-0.019, -0.087, 0.041), 0.026, 0.020, 0.080, BRONZE, 7).rotation.z = -0.89

static func _section(row: Vector3, side: int) -> Array[Vector3]:
	var w := row.y
	var d := row.z * side
	var groove := w * clampf((1.04 - row.x) * 3.0, 0.0, 1.0)
	return [Vector3(-w, row.x, 0), Vector3(-0.8*w, row.x, d*0.52),
		Vector3(-0.31*groove, row.x, d), Vector3(-0.20*groove, row.x, d*0.63),
		Vector3(-0.052*groove, row.x, d*0.63), Vector3(0.052*groove, row.x, d*0.63),
		Vector3(0.20*groove, row.x, d*0.63), Vector3(0.31*groove, row.x, d),
		Vector3(0.8*w, row.x, d*0.52), Vector3(w, row.x, 0)]

static func sleeve(parent: Node3D) -> Node3D:
	var arm := Models.pivot(parent, Vector3.ZERO)
	Models.taper(arm, Vector3(0, 0.5, 0), 0.108, 0.054, 1.0, LEATHER, 9)
	Models.taper(arm, Vector3(0, 0.69, 0), 0.088, 0.064, 0.45, IRON, 9)
	for band in [0.49, 0.87]:
		var radius: float = 0.095 if band < 0.5 else 0.073
		Models.taper(arm, Vector3(0, band, 0), radius, radius, 0.041, BRONZE, 9)
		Models.taper(arm, Vector3(0, band+0.023, 0), radius, radius, 0.011, BRASS, 9)
	return arm
