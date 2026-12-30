extends RefCounted

# The atlas stores opaque sRGB paint. Keep spaces between value steps so
# the shortest strokes remain distinct at a single screen pixel.
enum { ASHLAR, PAVING, ROCK, WOOD, IRON, BRASS, CLOTH, MOSS }
const TILE := 128
const RAMPS := [
	["25243a", "524d58", "716972", "958d84", "b7ac96", "d6c8aa"],
	["292438", "504a55", "675e62", "827769", "a89a87", "cfb999"],
	["332d43", "615a67", "837978", "a79c8b", "cab995", "ead3ac"],
	["241827", "42252a", "653735", "844d38", "b6794a", "cd9b65"],
	["101323", "191728", "292636", "3b3946", "605963", "b4ac9b"],
	["492636", "754036", "a16234", "cb8847", "eebc6a", "ffe7a7"],
	["360f2c", "611931", "92203a", "b6313c", "d95042", "ee8e4f"],
	["1c2530", "273d3a", "475844", "69713b", "8d914b", "b4ab64"],
]
const Donor = preload("res://game/art/donor/styles.gd")
static var cached: ImageTexture

static func atlas() -> ImageTexture:
	if cached:
		return cached
	var image := Image.create(TILE * 4, TILE * 2, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90607
	for tile in RAMPS.size():
		var colors: Array[Color] = []
		for hex: String in RAMPS[tile]:
			colors.append(Color(hex))
		var offset := Vector2i(tile % 4, tile / 4) * TILE
		var paint := Image.create(TILE, TILE, false, Image.FORMAT_RGB8)
		paint.fill(colors[2])
		for layer in 3:
			var span := [20, 9, 4][layer] as int
			for mark in [580, 1400, 2400][layer]:
				var x := rng.randi_range(0, TILE - 1)
				var y := rng.randi_range(0, TILE - 1)
				var broad := rng.randi_range(2, span)
				var thin := rng.randi_range(1, maxi(1, span / 3))
				var tone := rng.randi_range(1, 4)
				if layer > 0:
					var under := paint.get_pixel(x, y)
					var center := roundi(inverse_lerp(colors[0].r, colors[5].r, under.r) * 5.0)
					tone = clampi(center + rng.randi_range(-1, 1), 1, 4)
				var vertical := tile == WOOD or tile == CLOTH
				for row in thin:
					var trim := int(row == 0 or row == thin - 1)
					for col in range(trim, broad - trim):
						var dx := col + row
						var dy := row - col / 6
						var u := (x + (dy if vertical else dx) + TILE) % TILE
						var v := (y + (dx if vertical else dy) + TILE) % TILE
						var color := colors[tone]
						if layer == 2:
							color = paint.get_pixel(u, v).lerp(color, 0.55)
						paint.set_pixel(u, v, color)
		if tile in [ASHLAR, PAVING, WOOD]:
			_courses(paint, tile, rng)
		image.blit_rect(paint, Rect2i(0, 0, TILE, TILE), offset)
	keep_paint = image.duplicate()
	painted_style = "keep"
	image.generate_mipmaps()
	cached = ImageTexture.create_from_image(image)
	return cached

static var keep_paint: Image
static var painted_style := ""

# Repaint the shared atlas in place. Every room's material follows at once.
static func use_style(style: String) -> void:
	atlas()
	if style == painted_style:
		return
	painted_style = style
	var image: Image = keep_paint.duplicate()
	var tiles := Donor.tiles(style)
	for tile: int in tiles:
		image.blit_rect(tiles[tile], Rect2i(0, 0, TILE, TILE), Vector2i(tile % 4, tile / 4) * TILE)
	image.generate_mipmaps()
	cached.update(image)

static func _courses(image: Image, tile: int, rng: RandomNumberGenerator) -> void:
	var height := 16 if tile != PAVING else 32
	for course in TILE / height:
		var start := rng.randi_range(0, 30)
		var count := 1 if tile == WOOD else (4 if tile == ASHLAR else 3)
		var splits := [0]
		for i in range(1, count):
			splits.append(i * TILE / count + rng.randi_range(-6, 6))
		splits.append(TILE)
		for block in count:
			var tone := rng.randf_range(0.76, 1.14)
			var width: int = splits[block + 1] - splits[block]
			for x in width:
				for y in height:
					var u: int = (start + splits[block] + x) % TILE
					var v := course * height + y
					var edge := minf(x, width - 1 - x) + minf(y, height - 1 - y)
					var weight := tone
					if y == 0 or x == 0 or edge < rng.randf_range(0.5, 2.8):
						weight *= 0.32
					elif x == 1 or y == 1 or (y == 2 and rng.randf() < 0.43):
						weight *= 1.3
					elif y == height - 1 or x == width - 1:
						weight *= 0.66
					var pixel := Vector2i(v, u) if tile == WOOD else Vector2i(u, v)
					image.set_pixelv(pixel, image.get_pixelv(pixel) * weight)

static var cached_combat: ImageTexture

static func combat_texture() -> ImageTexture:
	if cached_combat:
		return cached_combat
	atlas()
	var colors := keep_paint
	var finish := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var pigment := colors.get_pixel(256 + x, y)
			var value := 0.54 + pigment.r * 0.56 + (0.12 if x < 3 or y < 2 else 0.0)
			finish.set_pixel(x, y, Color(value, value * 0.98, value * 0.96))
	cached_combat = ImageTexture.create_from_image(finish)
	return cached_combat
