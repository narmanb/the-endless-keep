extends RefCounted

# Surface paint from The Unwritten Path (narmanb), revision 71c3752.
# Generators from painter.gd, classic.gd and paint.gd, reduced to the tiles
# a castle can use. Original palettes, seeds and stroke rules are unchanged.
# Iron, brass and cloth have no counterpart there and stay as the Keep's own.
const TILE := 128
# Keep tile -> donor tile: ashlar, paving, rock, wood, moss.
const TILES := {0: 3, 1: 7, 2: 2, 3: 4, 7: 0}

# Returns {Keep tile index: 128 px image} for "painted", "classic" or "modern".
static func tiles(style: String) -> Dictionary:
	var result := {}
	match style:
		"painted":
			var noise := FastNoiseLite.new()
			noise.seed = 391170
			noise.frequency = 1.0
			noise.fractal_type = FastNoiseLite.FRACTAL_NONE
			for tile: int in TILES:
				result[tile] = _painted(TILES[tile], noise)
		"classic":
			var sheet := Classic.new().sheet()
			for tile: int in TILES:
				result[tile] = _double(sheet[TILES[tile]])
		"modern":
			for tile: int in TILES:
				result[tile] = _double(_modern(TILES[tile]))
	return result

static func _double(image: Image) -> Image:
	image.resize(TILE, TILE, Image.INTERPOLATE_NEAREST)
	return image

static func _palette(hexes: Array) -> Array[Color]:
	var colors: Array[Color] = []
	for hex: String in hexes:
		colors.append(Color.html(hex))
	return colors

# --- painter.gd ---
const PAINTED := {
	0: ["202e32", "30443b", "455b3c", "677746", "90954c", "beb66d"],
	2: ["282b40", "41455a", "585d6c", "797e80", "a2a29a", "c9c2a8"],
	3: ["30313e", "474957", "66686b", "898b7f", "ada990", "d3c5a3"],
	4: ["24272d", "373036", "534036", "76563e", "a17a4c", "c49c64"],
	7: ["34363f", "4d5055", "6c6d66", "94907b", "b8ab8e", "d7c8a1"],
}

static func _painted(id: int, noise: FastNoiseLite) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60143 + id * 637
	var pal := _palette(PAINTED[id])
	var tile := Image.create(TILE, TILE, false, Image.FORMAT_RGB8)
	# Palette steps are tracked beside the pixels, replacing a nearest-color search.
	var steps := PackedByteArray()
	steps.resize(TILE * TILE)
	var bark := id == 4
	for y in TILE:
		for x in TILE:
			var a := noise.get_noise_2d(x * 0.035 + id * 31.0, y * 0.046)
			var b := noise.get_noise_2d(x * 0.10, y * 0.16 + id * 43.0)
			if bark:
				b = noise.get_noise_2d(x * 0.26 + id * 43.0, y * 0.035)
			var c := noise.get_noise_2d(x * 0.31 + y * 0.11, y * 0.39)
			var step := roundi(clampf(2.65 + a * 2.6 + b * 1.65 + c * 0.55, 0.0, 5.0))
			steps[y * TILE + x] = step
			tile.set_pixel(x, y, pal[step])
	for k in 1200:
		var x := rng.randi_range(0, 127)
		var y := rng.randi_range(0, 127)
		var step := clampi(steps[y * TILE + x] + rng.randi_range(-1, 1), 0, 5)
		var w := rng.randi_range(3, 13)
		var h := rng.randi_range(1, 4)
		if bark:
			w = rng.randi_range(1, 4)
			h = rng.randi_range(5, 19)
		for yy in h:
			var inset := 1 if yy == 0 or yy == h - 1 else 0
			for xx in range(inset, w - inset):
				var px := posmod(x + xx, TILE)
				var py := posmod(y + yy, TILE)
				steps[py * TILE + px] = step
				tile.set_pixel(px, py, pal[step])
	if id == 3 or id == 7:
		for y in range(0, TILE, 16):
			var off := 16 if (y >> 4) % 2 == 1 else 0
			for x in range(-off, TILE, 32):
				var edge := rng.randi_range(-1, 1)
				for xx in 32:
					var px := posmod(x + xx, TILE)
					var py := posmod(y + edge + (1 if xx > 22 else 0), TILE)
					tile.set_pixel(px, py, pal[0])
					if xx > 1 and xx < 30:
						tile.set_pixel(px, posmod(py + 1, TILE), pal[4])
				for yy in range(1, 16):
					tile.set_pixel(posmod(x, TILE), posmod(y + yy, TILE), pal[1])
	return tile

# --- paint.gd ---
const MODERN := {
	0: [["263b31", "334c37", "48603a", "617844", "819453", "a4a668"], 0, 732],
	2: [["28343e", "3b4951", "53606a", "6f777a", "8d8e83"], 0, 730],
	3: [["303e3a", "46504a", "5b6258", "73776a", "909180"], 2, 729],
	4: [["242b27", "403c30", "5d5140", "796346", "9a7b4d"], 1, 728],
	7: [["343c39", "51584f", "71766a", "8b8e7e", "a29f88"], 2, 726],
}

static func _brush(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py in range(y, y + h):
		for px in range(x, x + w):
			img.set_pixel(posmod(px, 64), posmod(py, 64), color)

static func _modern(id: int) -> Image:
	var pal := _palette(MODERN[id][0])
	var kind: int = MODERN[id][1]
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	img.fill(pal[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = MODERN[id][2]
	for k in 520:
		var x := rng.randi_range(0, 63)
		var y := rng.randi_range(0, 63)
		var wave := 0.50 + 0.17 * sin(TAU * x / 64.0 + cos(TAU * y / 64.0)) + 0.15 * cos(TAU * y * 2.0 / 64.0 + sin(TAU * x / 64.0))
		var i := clampi(floori(wave * float(pal.size() - 1) + rng.randf_range(-1.2, 1.8)), 0, pal.size() - 1)
		var w := rng.randi_range(2, 9)
		var h := rng.randi_range(1, 4)
		if kind == 1:
			w = rng.randi_range(1, 3)
			h = rng.randi_range(4, 17)
		_brush(img, x, y, w, h, pal[i])
	if kind == 2:
		for y in range(0, 64, 8):
			var offset := 8 if (y >> 3) % 2 == 1 else 0
			for x in range(-offset, 64, 16):
				_brush(img, x, y, 16, 1, pal[0])
				_brush(img, x, y, 1, 8, pal[0])
				_brush(img, x + 1, y + 1, 14, 1, pal[3])
				if rng.randf() > 0.25:
					_brush(img, x + 2, y + 3, rng.randi_range(5, 10), 2, pal[2])
	return img

# --- classic.gd --- One generator runs through all tiles in order, so the
# unused ones before stone and paving are still drawn to keep the sequence.
class Classic:
	const PALETTES := [
		["263b31", "334c37", "48603a", "617844", "819453", "a4a668"],
		["615143", "77634b", "927b54", "aa9162", "c2aa7b"],
		["28343e", "3b4951", "53606a", "6f777a", "8d8e83"],
		["303e3a", "46504a", "5b6258", "73776a", "909180"],
		["242b27", "403c30", "5d5140", "796346", "9a7b4d"],
		["192d2b", "28443a", "3c5940", "57734a", "7e8c51"],
		["24392b", "36533b", "4b6b42", "6d884e", "92a85f"],
		["293638", "4b4f49", "776c50", "a39766", "c3ad79"]]
	const KINDS := ["grass", "dirt", "rock", "stone", "bark", "leaf", "leaf", "stone"]
	var seed_value := 762132

	func random() -> float:
		seed_value = (seed_value * 1664525 + 1013904223) & 0xffffffff
		return float(seed_value) / 4294967296.0

	func between(a: float, b: float) -> float:
		return lerpf(a, b, random())

	static func noise_hash(x: float, y: float) -> float:
		var v := sin(x * 127.1 + y * 311.7 + 4.3) * 43758.5453
		return v - floorf(v)

	static func value_noise(x: float, y: float) -> float:
		var i := floorf(x)
		var j := floorf(y)
		var u := x - i
		var v := y - j
		u = u * u * (3.0 - 2.0 * u)
		v = v * v * (3.0 - 2.0 * v)
		return lerpf(lerpf(noise_hash(i, j), noise_hash(i + 1, j), u), lerpf(noise_hash(i, j + 1), noise_hash(i + 1, j + 1), u), v)

	func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
		if w > 0 and h > 0:
			img.fill_rect(Rect2i(x, y, w, h), c)

	func sheet() -> Array[Image]:
		var result: Array[Image] = []
		for id in PALETTES.size():
			var p: Array[Color] = []
			for hex: String in PALETTES[id]:
				p.append(Color.html(hex))
			var kind: String = KINDS[id]
			var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
			img.fill(p[1])
			for k in 390:
				var x := floori(random() * 64.0)
				var y := floori(random() * 64.0)
				var n := value_noise(x * 0.11, y * 0.11)
				var i := clampi(floori(n * 4.0 + between(-1.0, 1.5)), 0, p.size() - 1)
				var w := floori(between(2, 9))
				var h := floori(between(1, 5))
				if kind == "bark":
					w = floori(between(1, 4))
					h = floori(between(4, 17))
				if kind == "leaf":
					w = floori(between(2, 7))
					h = floori(between(1, 5))
				rect(img, x, y, mini(64 - x, w), mini(64 - y, h), p[i])
			if kind == "stone":
				for y in range(0, 64, 8):
					var off := ((y >> 3) % 2) * 8
					for x in range(-off, 64, 16):
						var a := maxi(0, x)
						var b := mini(64, x + 16)
						rect(img, a, y, b - a, 1, p[0])
						if x >= 0:
							rect(img, x, y, 1, 8, p[0])
						rect(img, a + 1, y + 1, maxi(0, b - a - 2), 1, p[3])
						if random() > 0.3:
							rect(img, a + 2, y + 3, maxi(0, b - a - 5), 2, p[2])
			result.append(img)
		return result
