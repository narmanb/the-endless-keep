extends RefCounted

const Kit = preload("res://game/art/keep_kit.gd")
const Paint = preload("res://game/art/pigments.gd")
const Dressing = preload("res://game/art/barracks_kit.gd")
const Fixture = preload("res://game/world/fixture.gd")
const Foley = preload("res://game/combat/foley.gd")
const ROLLS := [[2, 1, 3, 2], [3, 1, 2, 1], [1, 3, 2, 3], [2, 3, 1, 3]]
const TALLIES := ["I", "II", "III"]
const LINE := -1.65
var order: Array
var solved := false
var step := 0
var bells: Array[Node3D] = []
var lamps: Array[Node3D] = []
var ropes: Array[Fixture] = []
var shutter: Fixture
var prize: Fixture
var sound: Foley
var swings := {}

func furnish(k: Kit, state: Dictionary) -> void:
	order = ROLLS[posmod(int(state.seed), ROLLS.size())]
	solved = state.progress.quests.has("last_roll") or state.items.has("bellheart")
	step = order.size() if solved else int(state.progress.get("tolls", 0))
	k.material.set_shader_parameter("haze", Vector3(0.13, 0.24, 0.36))
	k.light(Vector3(0, 5.8, -3.45), -9.8)
	k.light(Vector3(0, 1.71, -4.85), 4.9)
	Dressing.window(k, Vector3(0, 3.21, -5.8), 3.94)
	k.moonbeams(Vector3(0, 6.8, -5.48))
	k.box(Vector3(0, 5.28, LINE), Vector3(10.2, 0.92, 0.59), Paint.WOOD)
	for s in [-1, 1]:
		k.pier(Vector3(4.04 * s, 0, LINE), 0.88, 5.83)
		k.sconce(Vector3(4.04 * s, 2.04, LINE + 0.47), Vector3.BACK, 6.9)
		k.banner(Vector3(3.43 * s, 6.71, -5.61), 1.62, 5.43)
		k.chain(Vector3(3.32 * s, 8, 2.55), 3.1)
		k.vines(Vector3(3.31 * s, 6.16, LINE + 0.39), 0.55, 1.39)
		k.block(Vector3(1.37 * s, 1.4, -4.86), Vector3(0.51, 2.8, 2.2), Paint.ASHLAR)
		Dressing.vigil(k, Vector3(1.36 * s, 2.8, -4.08), 6)
	k.arch(Vector3(0, 5.76, LINE), 4.02, 0.45, 0.63, 0.45)
	k.arch(Vector3(0, 2.68, -4.04), 1.28, 0.41, 0.44, 0.67)
	k.pier(Vector3(0, 0, -5.09), 0.83, 1.01)
	Dressing.sun_floor(k, Vector3(0, 0.014, 1.7), 2.52)
	for i in order.size():
		var at := _panel(i)
		k.box(at, Vector3(1.29, 0.91, 0.14), Paint.BRASS)
		k.box(at + Vector3.BACK * 0.08, Vector3(1.18, 0.81, 0.07), Paint.IRON)
		_tally(k, at + Vector3.BACK * 0.13, order[i], 1.0)
		if i < 3:
			for s in [-1, 1]:
				k.box(at + Vector3(0.79, 0.083 * s, 0.07), Vector3(0.23, 0.06, 0.07), Paint.BRASS, Kit.GOLD, -0.74 * s, 0.9)
	for i in 3:
		k.shadow(Vector3((i - 1) * 2.46, 0, LINE), Vector3(1.12, 1, 1.12))

func _panel(index: int) -> Vector3:
	return Vector3((index - 1.5) * 1.58, 5.28, LINE + 0.35)

func _tally(k: Kit, p: Vector3, count: int, scale: float) -> void:
	for i in count:
		var x := (i - (count - 1) * 0.5) * 0.24
		k.box(p + Vector3.RIGHT * x * scale, Vector3(0.115, 0.48, 0.049) * scale, Paint.BRASS, Kit.GOLD, 0, 0.93)

# Revolve a flared bronze profile around a hollow mouth. Pivot at the yoke.
func _bell(k: Kit, index: int) -> void:
	var root := Node3D.new()
	root.position = Vector3((index - 1) * 2.46, 4.85, LINE)
	root.scale = Vector3.ONE * (1.08 - 0.12 * index)
	k.host.add_child(root)
	bells.append(root)
	k.box(Vector3(0, -0.28, 0), Vector3(0.25, 0.62, 0.25), Paint.IRON)
	var rings := [Vector2(0.14, -0.41), Vector2(0.57, -0.63), Vector2(0.62, -0.74),
		Vector2(0.69, -1.36), Vector2(0.92, -1.69), Vector2(0.94, -1.83), Vector2(0.8, -1.83), Vector2(0.42, -0.76)]
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 16.0)
		for j in rings.size() - 1:
			var u: Vector2 = rings[j]
			var v: Vector2 = rings[j + 1]
			k.quad(a * u.x + Vector3.UP * u.y, a * v.x + Vector3.UP * v.y,
				b * v.x + Vector3.UP * v.y, b * u.x + Vector3.UP * u.y,
				Paint.IRON if j == 6 else Paint.BRASS, Kit.GOLD if j in [1, 4] else Color.WHITE,
				0.48 if j in [1, 4] else 0.0)
	k.box(Vector3(0, -1.17, 0), Vector3(0.17, 1.5, 0.17), Paint.IRON)
	k.box(Vector3(0, -1.85, 0), Vector3.ONE * 0.34, Paint.BRASS, Kit.GOLD, PI / 4)
	k.box(Vector3(0, -1.03, 0.66), Vector3(0.72, 0.61, 0.13), Paint.IRON)
	_tally(k, Vector3(0, -1.03, 0.74), index + 1, 0.8)
	k.finish(root)

func install(world: Node3D, k: Kit, state: Dictionary) -> void:
	sound = Foley.new()
	k.host.add_child(sound)
	for i in 3:
		_bell(k, i)
		var y := 1.46
		var top := 4.85 - 1.85 * (1.08 - 0.12 * i) - y
		k.chain(Vector3.UP * top, top)
		k.box(Vector3.ZERO, Vector3(0.62, 0.56, 0.24), Paint.BRASS)
		k.box(Vector3.BACK * 0.13, Vector3(0.52, 0.48, 0.05), Paint.IRON)
		_tally(k, Vector3.BACK * 0.17, i + 1, 0.67)
		k.box(Vector3.DOWN * 0.37, Vector3(0.77, 0.13, 0.16), Paint.WOOD)
		ropes.append(world._fixture(k, "bell_%d" % (i + 1), "bell", "Pull bell " + TALLIES[i],
			Vector3((i - 1) * 2.46, y, LINE), Vector3(0.79, 1.23, 0.36)))
	for i in order.size():
		var lamp := Node3D.new()
		lamp.position = _panel(i) + Vector3(0, -0.48, 0.14)
		k.host.add_child(lamp)
		k.box(Vector3.ZERO, Vector3(1.21, 0.096, 0.12), Paint.ROCK, Dressing.ICE, 0, 1)
		k.finish(lamp)
		lamps.append(lamp)
	k.box(Vector3.ZERO, Vector3(2.21, 2.67, 0.19), Paint.IRON)
	for i in 9:
		k.box(Vector3(0.25 * (i - 4), 0, 0.14), Vector3(0.08, 2.69, 0.09), Paint.BRASS)
	k.crest(Vector3.BACK * 0.22, 0.48, 0.89)
	shutter = world._fixture(k, "roll", "inscription", "Read the last roll",
		Vector3(0, 1.33, -3.82), Vector3(2.24, 2.68, 0.4))
	k.box(Vector3.ZERO, Vector3.ONE * 0.38, Paint.ROCK, Dressing.ICE, PI / 4, 0.92)
	k.crest(Vector3.BACK * 0.23, 0.24, 0.98)
	prize = world._fixture(k, "bellheart", "item", "Claim the Bellheart",
		Vector3(0, 1.48, -5.09), Vector3(0.67, 0.71, 0.6))
	if not solved or state.items.has("bellheart"):
		prize.consume()
	if solved:
		shutter.consume()
	_update()

func _update() -> void:
	for i in lamps.size():
		lamps[i].visible = i < step
	for i in ropes.size():
		ropes[i].caption = "Pull bell %s · %d/4" % [TALLIES[i], step] if step else "Pull bell %s · Read the beam above" % TALLIES[i]
		if solved:
			ropes[i].available = false

func inscription() -> String:
	var marks := PackedStringArray()
	for note: int in order:
		marks.append(TALLIES[note - 1])
	return "Call the fallen from left to right. Ring the marks above the bells.   " + "  ›  ".join(marks)

func ring(id: String, state: Dictionary) -> String:
	if solved:
		return "The last roll is complete."
	var note := id.get_slice("_", 1).to_int()
	var bell := bells[note - 1]
	if swings.has(note):
		swings[note].kill()
	var motion := bell.create_tween()
	swings[note] = motion
	for angle in [0.16, -0.12, 0.07, -0.04, 0.0]:
		motion.tween_property(bell, "rotation:z", angle, 0.21).set_trans(Tween.TRANS_SINE)
	sound.play_effect(id, bell.global_position)
	step = step + 1 if note == order[step] else 0
	solved = step == order.size()
	state.progress.tolls = 0 if solved else step
	_update()
	if solved:
		state.progress.quests.append("last_roll")
		shutter.raise_gate()
		prize.show()
		prize.collision_layer = 1
		prize.available = true
		return "Four voices answer. The sun grille rises behind the bells."
	if step == 0:
		return "The roll breaks. Start again from the left tablet above the bells."
	return "Bell %s answers.   %d / 4" % [TALLIES[note - 1], step]
