extends RefCounted

# Held weapons. Local Y points from the grip to the business end.
const Models = preload("res://game/art/combat_models.gd")
const Sword = preload("res://game/art/hearthblade.gd")
const LENGTHS := {"vigil_spear": 1.30, "gallows_maul": 1.12, "longblade": 1.40, "kingsbrand": 1.36}

static func length(item: String) -> float:
	return LENGTHS.get(item, Sword.LENGTH)

static func build(parent: Node3D, item: String) -> void:
	match item:
		"":
			return
		"vigil_spear":
			_spear(parent)
		"gallows_maul":
			_maul(parent)
		_:
			Sword.build(parent)
			if item == "longblade":
				_ash_edge(parent)
			elif item == "kingsbrand":
				_king_edge(parent)

static func _shaft(parent: Node3D, bottom: float, top: float, width: float) -> void:
	Models.taper(parent, Vector3(0, (top + bottom) * 0.5, 0), width, width * 0.86, top - bottom, Color("#6d4a3d"), 8)
	Sword.grip(parent)

static func _spear(parent: Node3D) -> void:
	_shaft(parent, -0.62, 0.92, 0.021)
	Models.taper(parent, Vector3(0, 0.89, 0), 0.026, 0.034, 0.09, Sword.BRASS, 8)
	for side in [-1, 1]:
		Models.box(parent, Vector3(side * 0.052, 0.97, 0), Vector3(0.088, 0.024, 0.022), Sword.BRONZE, side * 0.62)
	# A leaf blade from two flattened tapers.
	var lower := Models.taper(parent, Vector3(0, 1.01, 0), 0.020, 0.062, 0.14, Color("#8d9bb0"), 4)
	lower.scale.z = 0.3
	var upper := Models.taper(parent, Vector3(0, 1.19, 0), 0.062, 0.0, 0.22, Color("#dde8f4"), 4)
	upper.scale.z = 0.3
	Models.box(parent, Vector3(0, 1.10, 0), Vector3(0.012, 0.28, 0.026), Models.MOON)
	for i in 3:
		Models.box(parent, Vector3((i - 1) * 0.028, 0.77 - 0.02 * i, 0.012), Vector3(0.024, 0.15, 0.010), Models.LINEN, (i - 1) * 0.12)

static func _maul(parent: Node3D) -> void:
	_shaft(parent, -0.34, 1.02, 0.026)
	Models.box(parent, Vector3(0, 0.94, 0), Vector3(0.36, 0.19, 0.19), Models.IRON)
	for side in [-1, 1]:
		Models.box(parent, Vector3(side * 0.195, 0.94, 0), Vector3(0.055, 0.225, 0.225), Color("#9a9aa6"))
		Models.box(parent, Vector3(side * 0.10, 0.94, 0), Vector3(0.028, 0.205, 0.205), Sword.BRASS)
	Models.box(parent, Vector3(0, 0.94, 0.098), Vector3(0.082, 0.082, 0.016), Models.FIRE, PI / 4)
	Models.taper(parent, Vector3(0, 1.08, 0), 0.034, 0.0, 0.10, Color("#c6cbd6"), 5)
	for i in 4:
		Models.box(parent, Vector3(0, 0.80 - i * 0.055, 0), Vector3(0.058, 0.026, 0.058), Models.LINEN, 0.16)

static func _ash_edge(parent: Node3D) -> void:
	parent.get_child(0).scale.y = 1.10
	for side in [-1, 1]:
		Models.box(parent, Vector3(side * 0.031, 0.46, 0), Vector3(0.007, 0.70, 0.014), Models.MOON, side * 0.007)

static func _king_edge(parent: Node3D) -> void:
	parent.get_child(0).scale = Vector3(1.22, 1.07, 1.1)
	for side in [-1, 1]:
		Models.box(parent, Vector3(side * 0.043, 0.52, 0), Vector3(0.012, 0.86, 0.018), Models.FIRE, side * 0.013)
		for i in 3:
			Models.box(parent, Vector3(side * (0.09 + i * 0.048), 0.05 + i * 0.035, 0), Vector3(0.022, 0.12 + i * 0.03, 0.036), Sword.BRASS, -side * 0.35)
