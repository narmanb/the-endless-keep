extends SceneTree

const Expedition = preload("res://game/world/expedition_layout.gd")
const Store = preload("res://game/persistence/checkpoints.gd")

func _initialize() -> void:
	var signatures := {}
	var seeds: Array = range(-256, 256)
	seeds.append_array([180013, 314159, -2147483647, 2147483647])
	for seed: int in seeds:
		var layout := Expedition.generate(seed)
		if layout.get("version") != Expedition.VERSION:
			_fail(seed, "Unexpected legacy fallback")
			return
		var issue := Expedition.validate(layout)
		if not issue.is_empty():
			_fail(seed, issue)
			return
		if layout != Expedition.generate(seed):
			_fail(seed, "Generation is nondeterministic")
			return
		var save := Store.new_run(seed)
		var round_trip: Variant = JSON.parse_string(JSON.stringify(save))
		if not Store.valid(round_trip):
			_fail(seed, "Serialized checkpoint was rejected")
			return
		Expedition.normalize(round_trip.layout)
		if round_trip.layout != layout:
			_fail(seed, "Layout did not survive serialization")
			return
		signatures[JSON.stringify(layout)] = true
		var before := Expedition.reachable(layout, [], [])
		var entered := Expedition.reachable(layout, [Expedition.KEY], [])
		var back := Expedition.reachable(layout, [Expedition.KEY, Expedition.OBJECTIVE], [], "watch_post")
		if before.has("watch_post") or not before.has(layout.key_room) or not entered.has("watch_post") or not back.has("hearth"):
			_fail(seed, "Objective or return route violates the lock order")
			return
		if entered.has("font") or not back.has("apse") or not back.has("stacks"):
			_fail(seed, "Optional regions bypassed their oath requirement or became unreachable")
			return
		var laws := [Expedition.KEY, Expedition.OBJECTIVE, Expedition.PASSAGE]
		var vault_return := Expedition.reachable(layout, laws, [], Expedition.VAULT)
		if back.has(Expedition.VAULT) or not vault_return.has("hearth") or Expedition.reachable(layout, [Expedition.PASSAGE], []).has("watch_post"):
			_fail(seed, "Passage bypassed a lock or marooned the player")
			return
		# A key cannot be an incidental kill or drop. Its placement must
		# survive leaving the layout untouched across a checkpoint.
		if not before.has("crossing") or not before.has("belfry"):
			_fail(seed, "Key approach missing")
			return
	if signatures.size() < 8:
		_fail(0, "Too few distinct room graphs")
		return
	var bad := Expedition.generate(0)
	bad.nodes[1].z = 0
	if Expedition.validate(bad).is_empty():
		_fail(0, "Overlapping rooms accepted")
		return
	bad = Expedition.generate(0)
	bad.nodes[5].turn += 1
	if Expedition.validate(bad).is_empty():
		_fail(0, "Invalid oriented socket accepted")
		return
	bad = Expedition.generate(0)
	bad.links[4].a = "cache"
	if Expedition.validate(bad).is_empty():
		_fail(0, "Broken objective graph accepted")
		return
	bad = Expedition.generate(0)
	bad.links[3].gate = "iron_gate"
	bad.links[4].gate = ""
	if Expedition.validate(bad).is_empty():
		_fail(0, "Key behind its own lock accepted")
		return
	bad = Expedition.generate(1)
	bad.links = bad.links.filter(func(link): return link.b != "belfry")
	if Expedition.validate(bad).is_empty():
		_fail(1, "Disconnected belfry accepted")
		return
	bad = Expedition.generate(0)
	bad.links = bad.links.filter(func(link): return link.gate != Expedition.PASSAGE_GATE)
	if Expedition.validate(bad).is_empty():
		_fail(0, "Vault without a sealed entrance accepted")
		return
	var save := Store.new_run(0)
	save.doors.append(Expedition.PASSAGE_GATE)
	if Store.valid(save):
		_fail(0, "Passage door opened without the law")
		return
	save.doors.clear()
	save.progress.tolls = 4
	if Store.valid(save):
		_fail(0, "Impossible partial puzzle accepted")
		return
	save.progress.erase("tolls")
	save.checkpoint = "watch_post"
	if Store.valid(save):
		_fail(0, "Unreachable saved checkpoint accepted")
		return
	print("Generation: %d seeds, %d layouts, all checks passed." % [seeds.size(), signatures.size()])
	quit()

func _fail(seed: int, issue: String) -> void:
	printerr("FAIL seed %d: %s" % [seed, issue])
	quit(1)
