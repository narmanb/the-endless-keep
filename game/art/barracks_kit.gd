extends RefCounted

const Kit = preload("res://game/art/keep_kit.gd")
const Paint = preload("res://game/art/pigments.gd")
const ICE := Color("99edf5")
const SOOT := Color("493947")

# A split kite shield, with the brass boss still nailed over its painted boards.
static func shield(k: Kit, p: Vector3, r: float, scar := false) -> void:
	for i in 7:
		var x := (i - 3) * 0.27
		var top := 1.0 - absf(x) * 0.48
		var bottom := -1.38 + absf(x) * 0.91
		var at := p + Vector3(x, (top + bottom) / 2, -absf(x) * 0.13) * r
		k.box(at, Vector3(0.27, top - bottom, 0.14) * r, Paint.BRASS if i in [0, 6] else (Paint.CLOTH if i < 3 else Paint.IRON))
		k.box(p + Vector3(x, top, -absf(x) * 0.13) * r, Vector3(0.31, 0.09, 0.19) * r, Paint.BRASS, Kit.GOLD, -signf(x) * 0.4)
	k.box(p, Vector3(0.1, 1.87, 0.26) * r, Paint.BRASS)
	k.box(p + Vector3.BACK * r * 0.13, Vector3(0.51, 0.51, 0.11) * r, Paint.BRASS, Kit.GOLD, PI / 4, 0.34)
	if scar:
		for i in 3:
			k.box(p + Vector3(0.18 * i, 0.04, 0.23) * r, Vector3(0.076, 1.08, 0.04) * r, Paint.ROCK, ICE, -0.65, 0.78)

# Brass rings set flush into the flagstones. Leave one sector broken.
static func sun_floor(k: Kit, p: Vector3, r: float) -> void:
	for i in 32:
		if i in [21, 22, 26]:
			continue
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 32)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 0.96) / 32)
		k.quad(p + a * r, p + b * r, p + b * (r - 0.11), p + a * (r - 0.11), Paint.BRASS, Kit.GOLD, 0.24)
		if i % 2 == 0:
			k.quad(p + a * (r - 0.15), p + b * (r - 0.15), p + (a * 0.44 + b * 0.56) * r * 0.67,
				p + (a * 0.56 + b * 0.44) * r * 0.67, Paint.BRASS, Kit.GOLD, 0.13)

static func window(k: Kit, p: Vector3, height: float) -> void:
	for i in range(-2, 3):
		var h := height * (1.0 - absf(i) * 0.19)
		var foot := p + Vector3(i * 0.43, 0, 0)
		k.box(foot + Vector3.UP * h * 0.5, Vector3(0.46, h, 0.14), Paint.IRON)
		k.box(foot + Vector3(0, h * 0.5, 0.08), Vector3(0.32, h - 0.13, 0.04), Paint.ROCK, ICE, 0, 0.85)
		for bar in [0.25, 0.55]:
			k.box(foot + Vector3(0, height * bar, 0.11), Vector3(0.46, 0.065, 0.07), Paint.IRON)
	k.arch(p + Vector3.UP * height * 0.48, 1.14, 0.27, 0.23, height * 0.5 / 1.14)

static func vigil(k: Kit, p: Vector3, count: int) -> void:
	for i in count:
		var h := k.rng.randf_range(0.1, 0.36)
		var foot := p + Vector3(k.rng.randf_range(-0.45, 0.45), 0, k.rng.randf_range(-0.21, 0.21))
		k.box(foot + Vector3.UP * h * 0.5, Vector3(0.082, h, 0.082), Paint.ROCK, Kit.GOLD, 0, 0.32)
		k.box(foot + Vector3.UP * (h + 0.05), Vector3(0.044, 0.1, 0.046), Paint.BRASS, Color("fff3af"), 0.16, 1.0)

static func _lances(k: Kit, p: Vector3, count: int) -> void:
	k.box(p + Vector3.UP * 0.94, Vector3(count * 0.28, 0.16, 0.26), Paint.WOOD)
	for i in count:
		var at := p + Vector3((i - (count - 1) * 0.5) * 0.26, 0, 0.08)
		var h := k.rng.randf_range(1.71, 2.24)
		k.box(at + Vector3.UP * h * 0.5, Vector3(0.068, h, 0.07), Paint.WOOD)
		k.box(at + Vector3.UP * (h - 0.08), Vector3(0.09, 0.17, 0.09), Paint.BRASS)
		var tip := at + Vector3.UP * h
		k.slab([tip, tip + Vector3(0.11, 0.12, 0), tip + Vector3.UP * 0.49,
			tip + Vector3(-0.11, 0.12, 0)], Vector3.FORWARD * 0.048, Paint.ROCK, ICE, 0.22)

static func _arena(k: Kit) -> void:
	k.material.set_shader_parameter("haze", Vector3(0.33, 0.14, 0.20))
	k.light(Vector3(0, 5.8, -4.1), -8.5)
	k.light(Vector3(0, 1.9, -1.65), 5.8)
	sun_floor(k, Vector3(0, 0.012, 0.4), 3.52)
	window(k, Vector3(0, 3.1, -5.76), 4.2)
	k.moonbeams(Vector3(0, 6.8, -5.55))
	k.crest(Vector3(0, 4.54, -5.44), 1.25, 0.7)
	for s in [-1, 1]:
		k.banner(Vector3(s * 2.41, 6.85, -5.61), 1.56, 5.78)
		k.chain(Vector3(s * 1.28, 8.5, -5.38), 4.0)
		k.steps(Vector3(0.95 * s, 0, -3.96), 1.9, 5)
		vigil(k, Vector3(1.21 * s, 0.9, -5.55), 9)
		k.rubble(Vector3(s * 4.5, 0, -4.54), Vector2(0.65, 0.81), 32)
		k.arch(Vector3(0, 5.54, s * 3.92), 3.91, 0.61, 0.81, 0.56)
		for end in [-1, 1]:
			var p := Vector3(s * 3.94, 0, end * 3.92)
			k.pier(p, 1.06, 5.54)
			k.banner(p + Vector3(0, 5.25, 0.66), 1.1, 3.42)
		k.arch(Vector3(s * 3.94, 5.54, 0), 3.91, 0.61, 0.81, 0.56, true)
		k.box(Vector3(s * 3.94, 1.03, -3.23), Vector3(0.86, 0.26, 0.81), Paint.IRON)
		vigil(k, Vector3(s * 3.94, 1.16, -3.18), 8)

static func furnish(k: Kit, room: Dictionary, expanded: bool) -> void:
	var z: float = room.center_z
	var end: float = room.exit_z
	match room.id:
		"watch_post":
			if expanded:
				_arena(k)
		"armory":
			for s in [-1, 1]:
				_lances(k, Vector3(s * 3.56, 0, end + 0.6), 5)
				shield(k, Vector3(s * 2.52, 1.25, end + 0.58), 0.61)
				k.pier(Vector3(s * 3.98, 0, z + 3.1), 0.51, 4.45)
			k.arch(Vector3(0, 3.22, z + 3.1), 3.83, 0.34, 0.47, 0.26)
			k.light(Vector3(0, 3.36, end + 1.8), -6.6)
		"cells":
			# Tally marks and a blanket behind the last bars.
			for i in 14:
				k.box(Vector3(-1.96 - i * 0.094, 1.45 + 0.06 * sin(i), end + 0.014),
					Vector3(0.037, 0.38, 0.028), Paint.ROCK, Color("ffdda1"), 0.11, 0.51)
			for i in 3:
				k.box(Vector3(-2.13 - i * 0.47, 1.41, end + 0.053), Vector3(0.48, 0.034, 0.023), Paint.ROCK, Kit.GOLD, 0.48, 0.67)
			k.block(Vector3(2.94, 0.15, z + 3.45), Vector3(1.19, 0.3, 2.34), Paint.WOOD)
			k.box(Vector3(2.94, 0.34, z + 3.65), Vector3(1.17, 0.09, 1.89), Paint.CLOTH, SOOT)
			k.chain(Vector3(2.96, 3.5, z + 2.48), 2.41)
			k.light(Vector3(2.17, 2.35, z + 2.9), -4.6)
			k.pier(Vector3(2.88, 0, z - 2.35 * room.detail_side), 0.49, 2.42)
			k.arch(Vector3(0, 2.42, z - 2.35 * room.detail_side), 2.76, 0.37, 0.74, 0.32, false, 0, 5)
		"gallery":
			for i in 5:
				shield(k, Vector3((i - 2) * 1.18, 3.36, z + 0.11), 0.51)
			k.box(Vector3(0, 3.34, z - 0.12), Vector3(7, 0.43, 0.44), Paint.WOOD)
			k.light(Vector3(0, 3.04, z + 1.43), -5.9)
			for s in [-1, 1]:
				k.chain(Vector3(s * 1.8, 4.5, z), 1.1)
				shield(k, Vector3(s * 2.31, 1.49, end + 0.46), 0.59)
		"stores":
			k.sconce(Vector3(-1.97, 1.81, end + 0.19), Vector3.BACK, 4.81)
			k.banner(Vector3(2.56, 3.48, end + 0.25), 1.23, 2.04)
			for row in 3:
				for col in range(3 - row):
					k.coffer(Vector3(1.89 + col * 0.8 + row * 0.4, row * 0.54, z + 3.33), 0.66)
			k.solid(Vector3(2.68, 0.55, z + 3.33), Vector3(2.4, 1.1, 0.64))
			k.light(Vector3(1.8, 2.68, z + 2.68), -5.8)
			for s in [-1, 1]:
				k.box(Vector3(0, 3.57, z + 2.22 * s), Vector3(8, 0.4, 0.44), Paint.WOOD)
				k.box(Vector3(3.16 * s, 3.18, z + 2.22), Vector3(2, 0.29, 0.35), Paint.WOOD, Color.WHITE, 0.73 * s)
		"cache":
			for s in [-1, 1]:
				for row in 3:
					var p := Vector3(1.65 * s, row * 0.41, end + 0.55)
					k.block(p + Vector3.UP * 0.19, Vector3(1.47 - row * 0.13, 0.41, 1.07), Paint.ROCK)
				vigil(k, Vector3(1.65 * s, 1.23, end + 0.62), 13)
				k.pier(Vector3(s * 1.65, 1.23, end + 0.28), 0.34, 1.14)
			k.arch(Vector3(0, 2.34, end + 0.58), 1.63, 0.35, 0.41, 0.68)
			sun_floor(k, Vector3(0, 0.013, z), 1.46)
		"crossing":
			sun_floor(k, Vector3(0, 0.013, z), 2.09)
			k.light(Vector3(0, 3.98, z), -7.8)
			for s in [-1, 1]:
				k.arch(Vector3(s * 2.72, 3.35, z), 2.3, 0.47, 0.48, 0.64, true)
				k.chain(Vector3(s * 0.91, 5.6, z), 1.97)
			k.crest(Vector3(0, 3.85, z), 0.88, 0.87)
		"ward":
			k.light(Vector3(2.14, 2.5, end + 1.04), -4.8)
			_lances(k, Vector3(-2.46, 0, end + 0.49), 4)
			k.box(Vector3(2.31, 1.62, end + 0.09), Vector3(1.06, 1.42, 0.15), Paint.WOOD)
			k.box(Vector3(2.31, 1.62, end + 0.18), Vector3(0.59, 0.42, 0.044), Paint.IRON)
		"hoist":
			for s in [-1, 1]:
				k.chain(Vector3(s * 2.45, 6.5, z - 1.9), 2.5)
				k.box(Vector3(s * 2.45, 3.56, z - 1.9), Vector3(0.92, 1.13, 0.92), Paint.ROCK)
				for h in [0.87, 1.92, 3.22, 3.89]:
					k.box(Vector3(s * 2.45, h, z + (1.9 if h < 2 else -1.9)), Vector3(0.96, 0.14, 0.96), Paint.BRASS)
			window(k, Vector3(0, 3.28, end + 0.18), 2.64)
			k.light(Vector3(0, 4.81, end + 0.83), -7.1)
