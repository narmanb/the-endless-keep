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
	var thin := type == "watcher"
	var low := type == "scavenger"
	var pilgrim := type == "pilgrim"
	var height := 1.02 if low else 1.40
	var torso := pivot(body, Vector3(0, height, 0))
	var coat := LINEN if type in ["keeper", "pilgrim"] else (Color("#45676e") if thin else IRON)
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

	var legs := []
	var arms := []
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
			grip.rotation.x = -PI / 2
			if thin:
				box(grip, Vector3(0, 0.36, 0), Vector3(0.10, 1.36, 0.11), GOLD)
				taper(grip, Vector3(0, 1.08, 0), 0.20, 0.08, 0.24, MOON, 4)
			else:
				blade(grip, 1.16 if type == "keeper" else 0.78)
		elif type == "guard" or type == "keeper":
			buckler(pivot(arm, Vector3(0, -0.36, -0.19)))

	return {"body": body, "torso": torso, "legs": legs, "arms": arms, "height": height}
