extends RefCounted

const EDGE := Color("#aaa9a5")
const IRON := Color("#3a394b")
const GOLD := Color("#ca8951")
const LINEN := Color("#8a4348")
const ASH := Color("#787367")
const FIRE := Color("#ffbf63")
const MOON := Color("#88e0da")
const COAL := Color("#191823")

static func box(parent: Node3D, point: Vector3, extent: Vector3, color: Color, angle := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = extent
	return _mesh(parent, mesh, point, color, angle)

static func taper(parent: Node3D, point: Vector3, bottom: float, top: float,
		height: float, color: Color, sides := 5) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.height = height
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.radial_segments = sides
	mesh.rings = 0
	return _mesh(parent, mesh, point, color, 0.0)

static func _mesh(parent: Node3D, mesh: Mesh, point: Vector3, color: Color, angle: float) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color = color
	surface.albedo_texture = preload("res://game/art/pigments.gd").combat_texture()
	surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	instance.mesh = mesh
	instance.material_override = surface
	instance.position = point
	instance.rotation.z = angle
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

static func pivot(parent: Node3D, point: Vector3) -> Node3D:
	var part := Node3D.new()
	part.position = point
	parent.add_child(part)
	return part

static func blade(parent: Node3D, scale_value := 1.0) -> void:
	box(parent, Vector3(0, -0.145, 0), Vector3(0.10, 0.29, 0.11) * scale_value, LINEN)
	box(parent, Vector3.ZERO, Vector3(0.46, 0.09, 0.13) * scale_value, GOLD, 0.025)
	box(parent, Vector3(0, 0.48, 0) * scale_value, Vector3(0.17, 0.97, 0.078) * scale_value, EDGE)
	box(parent, Vector3(0, 0.44, 0.043) * scale_value, Vector3(0.045, 0.84, 0.014) * scale_value, IRON)
	box(parent, Vector3(0, 0.986, 0) * scale_value, Vector3(0.121, 0.121, 0.076) * scale_value, EDGE, PI / 4)

# Diamond cross-section with a tapered point and two thin cutting edges.
static func hearthblade(parent: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Vector3] = [
		Vector3(0.069, 0.035, 0.024), Vector3(0.060, 0.69, 0.019),
		Vector3(0.043, 0.88, 0.012), Vector3(0.0, 1.04, 0.0)]
	for row in 3:
		var lower := rings[row]
		var upper := rings[row + 1]
		for face in 4:
			var a := _blade_corner(lower, face)
			var b := _blade_corner(lower, (face + 1) % 4)
			var c := _blade_corner(upper, (face + 1) % 4)
			var d := _blade_corner(upper, face)
			for point: Vector3 in ([a, b, d] if row == 2 else [a, b, d, b, c, d]):
				surface.set_uv(Vector2(point.x * 4.0, point.y * 1.3))
				surface.set_color(Color("#bab3a4") if face in [0, 2] else Color("#6e7181"))
				surface.add_vertex(point)
	var blade_mesh := _mesh(parent, surface.commit(), Vector3.ZERO, Color.WHITE, 0.0)
	blade_mesh.material_override.vertex_color_use_as_albedo = true
	blade_mesh.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	taper(parent, Vector3(0, -0.129, 0), 0.034, 0.039, 0.24, COAL, 8)
	taper(parent, Vector3(0, -0.253, 0), 0.043, 0.041, 0.05, GOLD, 6)
	box(parent, Vector3.ZERO, Vector3(0.25, 0.048, 0.067), IRON)
	for side in [-1, 1]:
		box(parent, Vector3(side * 0.135, 0.014, 0), Vector3(0.086, 0.041, 0.061), GOLD, side * 0.36)

static func _blade_corner(ring: Vector3, side: int) -> Vector3:
	match side:
		0: return Vector3(ring.x, ring.y, 0)
		1: return Vector3(0, ring.y, ring.z)
		2: return Vector3(-ring.x, ring.y, 0)
		_: return Vector3(0, ring.y, -ring.z)

static func buckler(parent: Node3D) -> void:
	var plate := taper(parent, Vector3.ZERO, 0.38, 0.31, 0.12, IRON, 8)
	plate.rotation.x = PI / 2
	var boss := taper(parent, Vector3(0, 0, -0.09), 0.16, 0.13, 0.12, GOLD, 6)
	boss.rotation.x = PI / 2
	for i in 8:
		var offset := Vector3.UP.rotated(Vector3.BACK, TAU * i / 8) * 0.30
		box(parent, offset + Vector3.FORWARD * 0.066, Vector3.ONE * 0.065, EDGE)

# One rigid skeleton with independent limbs. Shape and cadence distinguish foes at 180p.
static func creature(parent: Node3D, type: String, height_scale: float) -> Dictionary:
	var body := pivot(parent, Vector3.ZERO)
	body.scale = Vector3.ONE * height_scale
	var wide := 1.25 if type == "keeper" else 1.0
	var thin := type in ["watcher", "chorister"]
	var low := type == "scavenger"
	var pilgrim := type == "pilgrim"
	var height := 1.02 if low else 1.40
	var torso := pivot(body, Vector3(0, height, 0))
	var coat := LINEN if type in ["keeper", "pilgrim", "censor"] else (Color("#45676e") if thin else IRON)
	taper(torso, Vector3(0, -0.35, 0), (0.35 if thin else 0.31) * wide, 0.26 * wide, 0.89, coat, 6)
	if low:
		box(torso, Vector3(0, -0.20, -0.22), Vector3(0.53, 0.37, 0.16), ASH)
		for rib in 4:
			box(torso, Vector3((rib - 1.5) * 0.125, -0.17, -0.31), Vector3(0.07, 0.28, 0.06), IRON, (rib - 1.5) * 0.12)
	elif not pilgrim:
		for row in 4:
			for side in [-1, 1]:
				var plate := Vector3(side * (0.143 - row * 0.01), -0.07 - row * 0.112, -0.27) * wide
				box(torso, plate, Vector3(0.29 - row * 0.014, 0.105, 0.11) * wide,
					IRON if thin else EDGE, 0.14 * side)
				box(torso, plate + Vector3(side * 0.1, 0.03, -0.061),
					Vector3(0.052, 0.04, 0.028), GOLD if type == "keeper" else ASH)
		if type == "keeper":
			for strip in 5:
				var y := -0.61 - absf(strip - 2) * 0.012
				box(torso, Vector3((strip - 2) * 0.12, y, -0.24), Vector3(0.118, 0.63 - absf(strip - 2) * 0.09, 0.075), LINEN)
			box(torso, Vector3(0, -0.43, -0.28), Vector3(0.58, 0.085, 0.13), GOLD)
			box(torso, Vector3(0, -0.43, -0.36), Vector3(0.215, 0.215, 0.088), IRON, PI / 4)
			box(torso, Vector3(0, -0.43, -0.41), Vector3(0.10, 0.10, 0.024), FIRE, PI / 4)
	var head := pivot(torso, Vector3(0, 0.31, -0.04))
	taper(head, Vector3.ZERO, 0.26 if low else 0.21, 0.13, 0.39, ASH if low else IRON, 6)
	box(head, Vector3(0, 0.03, -0.188), Vector3(0.33, 0.09, 0.09), COAL)
	if type == "keeper" or type == "guard":
		box(head, Vector3(0, -0.12, -0.174), Vector3(0.24, 0.18, 0.08), IRON)
		for vent in [-1, 0, 1]:
			box(head, Vector3(vent * 0.061, -0.078, -0.224), Vector3(0.021, 0.09, 0.024), EDGE)
		box(head, Vector3(0, 0.14, -0.116), Vector3(0.28, 0.06, 0.21), GOLD if type == "keeper" else EDGE)
	for sign_x in [-1, 1]:
		box(head, Vector3(sign_x * 0.092, 0.035, -0.24), Vector3(0.053, 0.064, 0.041), ASH if pilgrim else (MOON if thin else FIRE))
		if type == "keeper" or thin:
			box(head, Vector3(sign_x * 0.24, 0.18, 0.015), Vector3(0.09, 0.41, 0.12), GOLD, -sign_x * 0.39)

	if type == "keeper":
		# A broken sun crown and split crimson mantle, visible in the retreat pose.
		for i in range(-2, 3):
			var ray := Vector3.UP.rotated(Vector3.BACK, i * 0.48)
			var h := 0.32 if i % 2 == 0 else 0.18
			box(head, ray * (0.18 + h * 0.5) + Vector3.BACK * 0.12,
				Vector3(0.078, h, 0.08), GOLD, i * 0.48)
		box(head, Vector3(0, 0.15, -0.24), Vector3(0.115, 0.115, 0.045), FIRE, PI / 4)
		for s in [-1, 1]:
			box(head, Vector3(s * 0.163, -0.053, -0.21), Vector3(0.05, 0.21, 0.07), GOLD, -0.24 * s)
			box(torso, Vector3(s * 0.32, 0.069, -0.22), Vector3(0.51, 0.14, 0.17), LINEN, 0.21 * s)
			box(torso, Vector3(s * 0.22, 0.05, -0.316), Vector3(0.127, 0.127, 0.05), GOLD, PI / 4)
			var mantle := pivot(torso, Vector3(s * 0.29, 0.03, 0.22))
			mantle.rotation.x = -0.25
			box(mantle, Vector3(0, -0.6, 0), Vector3(0.48, 1.18, 0.078), LINEN, 0.16 * s)
			box(mantle, Vector3(s * 0.19, -0.6, 0), Vector3(0.046, 1.14, 0.088), GOLD, 0.16 * s)
	elif type == "chorister":
		box(head, Vector3(0, 0.046, -0.265), Vector3(0.42, 0.135, 0.081), Color("3c716d"))
		for s in [-1, 1]:
			for i in 3:
				box(torso, Vector3(s * (0.35 + 0.047 * i), 0.09, 0.13),
					Vector3(0.05, 0.9 - i * 0.13, 0.081), MOON, -s * (0.23 + 0.16 * i))
		taper(torso, Vector3(0, -0.79, 0), 0.55, 0.31, 0.84, Color("235b69"), 8)
	elif type == "censor":
		box(head, Vector3(0, 0.04, -0.216), Vector3(0.34, 0.41, 0.07), Color("fdd98d"))
		box(head, Vector3(0, 0.064, -0.263), Vector3(0.43, 0.08, 0.042), COAL)
		for s in [-1, 1]:
			for i in 5:
				box(torso, Vector3(s * (0.25 + i * 0.13), -0.13 + i * 0.092, 0.29),
					Vector3(0.16, 0.79, 0.083), GOLD if i % 2 else LINEN, -s * i * 0.19)
	elif type == "guard":
		for i in 4:
			box(head, Vector3(0, 0.245 - 0.03 * i, -0.07 + 0.09 * i), Vector3(0.09, 0.19, 0.1), LINEN, 0.09)
	elif thin:
		for i in range(-2, 3):
			box(head, Vector3(i * 0.071, -0.12, -0.19), Vector3(0.047, 0.26 - absf(i) * 0.048, 0.04), GOLD)
	elif low:
		for s in [-1, 1]:
			box(head, Vector3(0.12 * s, -0.12, -0.228), Vector3(0.067, 0.25, 0.066), EDGE, -0.41 * s)
	elif pilgrim:
		taper(head, Vector3(0, 0.085, 0.04), 0.257, 0.16, 0.31, LINEN, 7)
		box(torso, Vector3(0, -0.19, -0.265), Vector3(0.13, 0.13, 0.07), GOLD, PI / 4)
		box(torso, Vector3(0, -0.45, 0), Vector3(0.56, 0.09, 0.56), IRON)

	var legs := []
	var arms := []
	var weapon: Node3D
	for sign_x in [-1, 1]:
		var leg := pivot(body, Vector3(sign_x * 0.19 * wide, 0.6 if low else 0.73, 0))
		box(leg, Vector3(0, -0.33, 0), Vector3(0.18, 0.62, 0.21), coat)
		box(leg, Vector3(0, -0.59, -0.1), Vector3(0.21, 0.14, 0.37), IRON)
		legs.append(leg)
		var arm := pivot(torso, Vector3(sign_x * (0.47 if thin else 0.39) * wide, -0.035, 0))
		taper(arm, Vector3(0, -0.22, 0), 0.13 if low else 0.10, 0.21 if thin else 0.25, 0.55, coat)
		box(arm, Vector3(0, -0.47, -0.03), Vector3(0.18, 0.23, 0.18), ASH if low else IRON)
		if type == "keeper" or type == "guard":
			taper(arm, Vector3(0, -0.025, -0.026), 0.255 * wide, 0.165 * wide, 0.26, IRON)
			taper(arm, Vector3(0, -0.145, -0.026), 0.239 * wide, 0.26 * wide, 0.056, GOLD if type == "keeper" else EDGE)
			for rivet in [-1, 1]:
				box(arm, Vector3(rivet * 0.10, -0.107, -0.265), Vector3(0.048, 0.048, 0.035), EDGE, PI / 4)
		arms.append(arm)
		if low:
			for offset in [-0.07, 0.0, 0.07]:
				box(arm, Vector3(offset, -0.595, -0.065), Vector3(0.038, 0.25, 0.06), EDGE, offset)
		elif sign_x == 1 and not pilgrim:
			var grip := pivot(arm, Vector3(0, -0.55, -0.16))
			weapon = grip
			grip.rotation.x = -PI / 2
			if thin:
				box(grip, Vector3(0, 0.36, 0), Vector3(0.10, 1.36, 0.11), GOLD)
				taper(grip, Vector3(0, 1.08, 0), 0.25, 0.09, 0.32, GOLD, 8)
				taper(grip, Vector3(0, 0.91, 0), 0.29, 0.26, 0.07, MOON, 8)
				box(grip, Vector3(0, 0.82, 0), Vector3.ONE * 0.13, MOON, PI / 4)
			else:
				blade(grip, 1.16 if type == "keeper" else 0.78)
				if type == "keeper":
					for side in [-1, 1]:
						box(grip, Vector3(side * 0.11, 0.52, 0), Vector3(0.037, 1.06, 0.08), FIRE)
						box(grip, Vector3(side * 0.24, 0.057, 0), Vector3(0.08, 0.26, 0.1), GOLD, side * 0.52)
		elif type == "guard" or type == "keeper":
			buckler(pivot(arm, Vector3(0, -0.36, -0.19)))

	_batch_parts(body)
	return {"body": body, "torso": torso, "legs": legs, "arms": arms,
		"height": height, "head": head, "weapon": weapon}

static var outfit: ShaderMaterial

# Retain the pivot hierarchy, merging all rigid plates on each moving part.
static func _batch_parts(root: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var empty := true
	for child in root.get_children():
		if not child is MeshInstance3D:
			_batch_parts(child)
			continue
		empty = false
		var arrays: Array = child.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		surface.set_color(child.material_override.albedo_color)
		for index in arrays[Mesh.ARRAY_INDEX]:
			surface.set_normal(child.basis * normals[index])
			surface.set_uv(uv[index])
			surface.add_vertex(child.transform * points[index])
		child.free()
	if empty:
		return
	if not outfit:
		outfit = ShaderMaterial.new()
		outfit.shader = preload("res://game/art/regalia.gdshader")
		outfit.set_shader_parameter("brush", preload("res://game/art/pigments.gd").combat_texture())
	var rigid := MeshInstance3D.new()
	surface.index()
	rigid.mesh = surface.commit()
	rigid.material_override = outfit
	rigid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rigid)
