extends RefCounted

# Later creatures. Same rigid skeleton contract as combat_models.creature().
const Models = preload("res://game/art/combat_models.gd")
const FUR := Color("#4a3b45")
const ROBE := Color("#7a3a3e")
const NIGHT := Color("#2c2a45")
const PALE := Color("#cfe9ee")
const ROPE := Color("#b08d62")

static func creature(parent: Node3D, type: String, height_scale: float) -> Dictionary:
	var body := Models.pivot(parent, Vector3.ZERO)
	body.scale = Vector3.ONE * height_scale
	var model: Dictionary
	match type:
		"hound":
			model = _hound(body)
		"acolyte":
			model = _acolyte(body)
		"brute":
			model = _brute(body)
		_:
			model = _king(body)
	Models._batch_parts(body)
	model.body = body
	return model

static func _limbs(body: Node3D, torso: Node3D, hip: float, spread: float, shoulder: float,
		thick: float, coat: Color, plate: Color) -> Dictionary:
	var legs := []
	var arms := []
	for side in [-1, 1]:
		var leg := Models.pivot(body, Vector3(side * spread, hip, 0))
		Models.box(leg, Vector3(0, -hip * 0.46, 0), Vector3(0.18, hip * 0.86, 0.21) * thick, coat)
		Models.box(leg, Vector3(0, -hip + 0.08, -0.09), Vector3(0.21, 0.15, 0.36) * thick, plate)
		legs.append(leg)
		var arm := Models.pivot(torso, Vector3(side * shoulder, 0.0, 0))
		Models.taper(arm, Vector3(0, -0.24, 0), 0.11 * thick, 0.19 * thick, 0.56, coat)
		Models.box(arm, Vector3(0, -0.52, -0.03), Vector3(0.17, 0.24, 0.17) * thick, plate)
		arms.append(arm)
	return {"legs": legs, "arms": arms}

static func _hound(body: Node3D) -> Dictionary:
	var torso := Models.pivot(body, Vector3(0, 0.68, 0))
	Models.box(torso, Vector3(0, 0, -0.02), Vector3(0.34, 0.34, 0.92), FUR)
	Models.box(torso, Vector3(0, 0.05, -0.36), Vector3(0.44, 0.44, 0.36), FUR)
	for i in 5:
		# A burning spine, tallest at the shoulder.
		var h := 0.24 - i * 0.03
		Models.box(torso, Vector3(0, 0.25 + h * 0.3, -0.36 + i * 0.18), Vector3(0.07, h, 0.11), Models.FIRE, 0.1 if i % 2 else -0.1)
	for side in [-1, 1]:
		for i in 3:
			Models.box(torso, Vector3(side * 0.178, -0.02, -0.02 + i * 0.13), Vector3(0.03, 0.25, 0.055), Models.EDGE)
	Models.box(torso, Vector3(0, 0.10, 0.60), Vector3(0.08, 0.09, 0.38), FUR, 0.0)
	Models.box(torso, Vector3(0, 0.12, 0.80), Vector3(0.11, 0.11, 0.10), Models.FIRE, PI / 4)
	var head := Models.pivot(torso, Vector3(0, 0.20, -0.56))
	Models.box(head, Vector3(0, 0.02, -0.10), Vector3(0.29, 0.27, 0.30), FUR)
	Models.box(head, Vector3(0, -0.03, -0.33), Vector3(0.18, 0.14, 0.24), Models.IRON)
	Models.box(head, Vector3(0, -0.13, -0.29), Vector3(0.14, 0.05, 0.25), Models.COAL)
	for side in [-1, 1]:
		Models.box(head, Vector3(side * 0.085, 0.065, -0.26), Vector3(0.062, 0.048, 0.03), Models.FIRE)
		Models.box(head, Vector3(side * 0.12, 0.22, -0.02), Vector3(0.09, 0.20, 0.08), FUR, -side * 0.3)
		Models.box(head, Vector3(side * 0.055, -0.115, -0.42), Vector3(0.026, 0.09, 0.03), Models.EDGE)
	var legs := []
	var arms := []
	for side in [-1, 1]:
		var hind := Models.pivot(body, Vector3(side * 0.16, 0.62, 0.36))
		Models.box(hind, Vector3(0, -0.17, 0.02), Vector3(0.15, 0.36, 0.22), FUR)
		Models.box(hind, Vector3(0, -0.44, 0.05), Vector3(0.09, 0.32, 0.10), FUR)
		Models.box(hind, Vector3(0, -0.58, -0.02), Vector3(0.12, 0.08, 0.20), Models.IRON)
		legs.append(hind)
		var fore := Models.pivot(torso, Vector3(side * 0.18, -0.06, -0.38))
		Models.box(fore, Vector3(0, -0.22, 0), Vector3(0.12, 0.46, 0.14), FUR)
		Models.box(fore, Vector3(0, -0.52, -0.05), Vector3(0.14, 0.12, 0.23), Models.IRON)
		for claw in [-1, 0, 1]:
			Models.box(fore, Vector3(claw * 0.045, -0.55, -0.18), Vector3(0.025, 0.05, 0.08), Models.EDGE)
		arms.append(fore)
	return {"torso": torso, "legs": legs, "arms": arms, "height": 0.68, "head": head, "weapon": null}

static func _acolyte(body: Node3D) -> Dictionary:
	var torso := Models.pivot(body, Vector3(0, 1.36, 0))
	Models.taper(torso, Vector3(0, -0.24, 0), 0.29, 0.21, 0.66, ROBE, 7)
	Models.taper(torso, Vector3(0, -0.88, 0), 0.47, 0.28, 0.78, ROBE, 8)
	Models.box(torso, Vector3(0, -0.47, 0), Vector3(0.58, 0.07, 0.50), ROPE)
	Models.box(torso, Vector3(0, -0.66, -0.35), Vector3(0.18, 0.80, 0.05), Models.GOLD)
	Models.box(torso, Vector3(0, -0.12, -0.24), Vector3(0.15, 0.15, 0.06), Models.FIRE, PI / 4)
	for side in [-1, 1]:
		Models.box(torso, Vector3(side * 0.24, 0.10, 0), Vector3(0.26, 0.09, 0.34), Models.GOLD, -side * 0.35)
	var head := Models.pivot(torso, Vector3(0, 0.30, -0.03))
	Models.taper(head, Vector3(0, 0.10, 0.03), 0.25, 0.03, 0.58, ROBE, 7)
	Models.box(head, Vector3(0, -0.02, -0.17), Vector3(0.24, 0.24, 0.09), Models.COAL)
	# No face, only a candle flame inside the hood.
	Models.box(head, Vector3(0, 0.0, -0.225), Vector3(0.075, 0.13, 0.03), Models.FIRE, 0.1)
	var limbs := _limbs(body, torso, 0.70, 0.13, 0.33, 0.85, ROBE, Models.COAL)
	for arm: Node3D in limbs.arms:
		Models.taper(arm, Vector3(0, -0.43, 0), 0.17, 0.11, 0.30, ROBE, 6)
		Models.box(arm, Vector3(0, -0.70, -0.04), Vector3.ONE * 0.13, Models.FIRE, PI / 4)
	return {"torso": torso, "legs": limbs.legs, "arms": limbs.arms, "height": 1.36, "head": head, "weapon": null}

static func _brute(body: Node3D) -> Dictionary:
	var torso := Models.pivot(body, Vector3(0, 1.28, 0))
	Models.taper(torso, Vector3(0, -0.22, 0), 0.42, 0.50, 0.86, Models.ASH, 7)
	Models.box(torso, Vector3(0, -0.30, -0.36), Vector3(0.60, 0.52, 0.16), Models.IRON)
	Models.box(torso, Vector3(0, -0.60, 0), Vector3(0.92, 0.12, 0.80), ROPE)
	Models.box(torso, Vector3(0, -0.84, -0.30), Vector3(0.50, 0.48, 0.07), Models.LINEN)
	for i in 3:
		Models.box(torso, Vector3(-0.22 + i * 0.22, 0.02 - i * 0.15, -0.44), Vector3(0.30, 0.07, 0.06), ROPE, -0.6)
	for side in [-1, 1]:
		Models.box(torso, Vector3(side * 0.44, 0.18, 0), Vector3(0.42, 0.24, 0.48), Models.IRON, -side * 0.24)
		for spike in [-1, 1]:
			Models.taper(torso, Vector3(side * 0.47 + spike * 0.09, 0.37, 0), 0.055, 0.0, 0.19, Models.EDGE, 4)
	var head := Models.pivot(torso, Vector3(0, 0.30, -0.14))
	# A sack hood with one torn eye and a noose still round the neck.
	Models.taper(head, Vector3(0, 0.02, 0), 0.20, 0.16, 0.38, Color("#8c7a63"), 7)
	Models.box(head, Vector3(-0.07, 0.05, -0.175), Vector3(0.10, 0.075, 0.05), Models.COAL)
	Models.box(head, Vector3(-0.07, 0.05, -0.20), Vector3(0.045, 0.045, 0.03), Models.FIRE)
	Models.box(head, Vector3(0.08, 0.04, -0.18), Vector3(0.09, 0.022, 0.03), Models.COAL, 0.7)
	Models.taper(head, Vector3(0, -0.17, 0), 0.24, 0.24, 0.08, ROPE, 9)
	Models.box(head, Vector3(0.10, -0.36, -0.22), Vector3(0.05, 0.36, 0.05), ROPE, 0.12)
	var limbs := _limbs(body, torso, 0.70, 0.25, 0.56, 1.42, Models.ASH, Models.IRON)
	var grip := Models.pivot(limbs.arms[1], Vector3(0, -0.62, -0.18))
	grip.rotation.x = -PI / 2
	Models.box(grip, Vector3(0, 0.34, 0), Vector3(0.10, 1.30, 0.10), Color("#6d4a3d"))
	Models.box(grip, Vector3(0, 0.98, 0), Vector3(0.64, 0.36, 0.36), Models.IRON)
	for side in [-1, 1]:
		Models.box(grip, Vector3(side * 0.34, 0.98, 0), Vector3(0.10, 0.42, 0.42), Models.EDGE)
	return {"torso": torso, "legs": limbs.legs, "arms": limbs.arms, "height": 1.28, "head": head, "weapon": grip}

static func _king(body: Node3D) -> Dictionary:
	var torso := Models.pivot(body, Vector3(0, 1.46, 0))
	Models.taper(torso, Vector3(0, -0.26, 0), 0.31, 0.36, 0.84, NIGHT, 7)
	Models.taper(torso, Vector3(0, -1.00, 0), 0.50, 0.32, 0.74, NIGHT, 9)
	for row in 4:
		for side in [-1, 1]:
			Models.box(torso, Vector3(side * 0.155, 0.02 - row * 0.13, -0.31), Vector3(0.30, 0.10, 0.10), Models.IRON, side * 0.2)
			Models.box(torso, Vector3(side * 0.26, 0.05 - row * 0.13, -0.36), Vector3(0.05, 0.05, 0.03), PALE, PI / 4)
	Models.box(torso, Vector3(0, -0.50, 0), Vector3(0.72, 0.10, 0.62), Models.GOLD)
	# A hearth in his chest with nothing left to burn.
	Models.box(torso, Vector3(0, -0.12, -0.35), Vector3(0.24, 0.24, 0.10), Models.COAL, PI / 4)
	Models.box(torso, Vector3(0, -0.12, -0.41), Vector3(0.10, 0.10, 0.03), Models.MOON, PI / 4)
	for side in [-1, 1]:
		Models.box(torso, Vector3(side * 0.42, 0.14, 0), Vector3(0.40, 0.16, 0.44), Models.IRON, -side * 0.30)
		for i in 3:
			Models.taper(torso, Vector3(side * (0.34 + i * 0.11), 0.32 + i * 0.03, 0.05), 0.045, 0.0, 0.26 + i * 0.07, Models.GOLD, 4)
		for i in 4:
			Models.box(torso, Vector3(side * (0.08 + i * 0.12), -0.62, 0.34 + i * 0.012), Vector3(0.13, 1.44 - i * 0.13, 0.06),
				Models.LINEN if i % 2 else NIGHT, side * 0.05 * i)
	var head := Models.pivot(torso, Vector3(0, 0.34, -0.04))
	Models.taper(head, Vector3(0, 0.02, 0), 0.17, 0.19, 0.40, PALE, 7)
	Models.box(head, Vector3(0, 0.05, -0.17), Vector3(0.30, 0.10, 0.08), Models.COAL)
	Models.box(head, Vector3(0, -0.12, -0.16), Vector3(0.16, 0.12, 0.08), Models.COAL)
	for side in [-1, 1]:
		Models.box(head, Vector3(side * 0.08, 0.05, -0.215), Vector3(0.055, 0.055, 0.03), Models.MOON)
	Models.taper(head, Vector3(0, 0.22, 0), 0.22, 0.24, 0.10, Models.GOLD, 9)
	for i in 9:
		var ray := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0)
		var h := 0.42 if i % 3 == 0 else 0.22
		Models.taper(head, ray * 0.21 + Vector3.UP * (0.26 + h * 0.5), 0.045, 0.0, h, Models.GOLD, 4)
	var limbs := _limbs(body, torso, 0.80, 0.19, 0.50, 1.12, NIGHT, Models.IRON)
	var grip := Models.pivot(limbs.arms[1], Vector3(0, -0.60, -0.17))
	grip.rotation.x = -PI / 2
	Models.blade(grip, 1.42)
	for side in [-1, 1]:
		Models.box(grip, Vector3(side * 0.13, 0.66, 0), Vector3(0.036, 1.25, 0.08), Models.MOON)
	return {"torso": torso, "legs": limbs.legs, "arms": limbs.arms, "height": 1.46, "head": head, "weapon": grip}
