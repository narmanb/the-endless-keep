extends RefCounted

const Templates = preload("res://game/world/barracks_layout.gd")
const VERSION := 6
const PASSAGE_LAW := 5
const REGIONS := 4
const BELFRY := 3
const ORIGINAL_GRAPH := 2
const CELL_SIZE := 16.0
const DIRECTIONS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const KEY := "iron_key"
const OBJECTIVE := "barracks_oath_token"
const SILENCE := "law_silence"
const PASSAGE := "law_passage"
const PASSAGE_COST := 10
const PASSAGE_GATE := "passage_seal"
const MIRROR_GATE := "mirror_gate"
const CROWN_GATE := "crown_gate"
const VAULT := "choristers_vault"
const GATES := {
	PASSAGE_GATE: PASSAGE,
	"barracks_gate": "",
	"iron_gate": KEY,
	"return_gate": OBJECTIVE,
	"tide_gate": OBJECTIVE,
	"hidden_cache": "",
	MIRROR_GATE: "last_page",
	CROWN_GATE: "tide_pearl",
}

# Author the route and its dependencies first. Place its nodes on a connected
# motif with distinct sockets. A seed selects the mirror and room assignments.
static func generate(seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var side := 1 if rng.randi_range(0, 1) == 0 else -1
	var junction := "armory" if rng.randi_range(0, 1) == 0 else "cells"
	var key_room := "cells" if junction == "armory" else "armory"
	var branch := rng.randi_range(0, 1)
	var nodes := [
		_node("hearth", 0, 0, 0),
		_node("gatehouse", 0, -1, 0),
		_node(junction, 0, -2, 0),
		_node("crossing", 0, -3, 0),
		_node(key_room, -side, -3, 0),
		_node("cistern", side, -3, -side),
		_node("watch_post", 2 * side, -2, 2),
		_node("gallery", -side, -1, 0),
		_node("stores", -side, -2, 0),
		_node("cache", -2 * side if branch == 0 else -side, -3 - branch, side if branch == 0 else 0),
		_node("hoist", 2 * side, -3, 0),
		_node("ward", side, -2, 0),
		_node("belfry", 0, -4, 0),
		_node("font", 2 * side, -4, 0),
		_node("nave", 2 * side, -5, 0),
		_node("apse", 2 * side, -6, 0),
		_node("bindery", 3 * side, -4, -side),
		_node("index", 4 * side, -4, -side),
		_node("stacks", 5 * side, -4, -side),
	]
	var links := [
		_link("hearth", "gatehouse", "barracks_gate"),
		_link("gatehouse", junction),
		_link(junction, "crossing"),
		_link("crossing", key_room),
		_link("crossing", "cistern", "iron_gate"),
		_link("cistern", "hoist"),
		_link("hoist", "watch_post"),
		_link("gatehouse", "gallery"),
		_link("gallery", "stores"),
		_link("stores", junction),
		_link(key_room, "cache", "hidden_cache"),
		_link("watch_post", "ward", "return_gate"),
		_link("ward", junction),
		_link("crossing", "belfry"),
	]
	links.append_array(_wings())
	if rng.randi_range(0, 1) == 1:
		links.append(_link("stores", key_room))
	# Choose a free side of the nave before the expedition begins.
	var vault_side := 1 if rng.randi_range(0, 1) == 0 else -1
	nodes.append(_node(VAULT, 2 * side + vault_side, -5, -vault_side))
	links.append(_link("nave", VAULT, PASSAGE_GATE))
	var hearth_side := 1 if rng.randi_range(0, 1) == 0 else -1
	nodes.append_array([
		_node("descent", 6 * side, -4, -side),
		_node("court", 7 * side, -4, -side),
		_node("throne", 8 * side, -4, -side),
		_node("other_hearth", 7 * side, -4 + hearth_side, 0 if hearth_side < 0 else 2),
	])
	links.append_array(_below())
	var layout := {"version": VERSION, "nodes": nodes, "links": links, "key_room": key_room}
	if validate(layout).is_empty():
		return layout
	# Keep a canonical authored route available if a generator revision fails.
	push_warning("Expedition seed %d failed validation. Using the original Barracks." % seed)
	return {"version": 1}

static func _wings() -> Array:
	return [_link("hoist", "font", "tide_gate"), _link("font", "nave"), _link("nave", "apse"),
		_link("font", "bindery"), _link("bindery", "index"), _link("index", "stacks")]

# The page opens the way down and the pearl opens the throne.
static func _below() -> Array:
	return [_link("stacks", "descent", MIRROR_GATE), _link("descent", "court"),
		_link("court", "other_hearth"), _link("court", "throne", CROWN_GATE)]

static func _node(id: String, x: int, z: int, turn: int) -> Dictionary:
	return {"id": id, "x": x, "z": z, "turn": turn}

static func _link(a: String, b: String, gate := "") -> Dictionary:
	return {"a": a, "b": b, "gate": gate}

static func normalize(layout: Dictionary) -> void:
	layout.version = int(layout.version)
	if layout.version >= ORIGINAL_GRAPH:
		for node: Dictionary in layout.nodes:
			for field in ["x", "z", "turn"]:
				node[field] = int(node[field])

static func by_id(layout: Dictionary) -> Dictionary:
	var result := {}
	for node: Dictionary in layout.nodes:
		result[node.id] = node
	return result

static func cell(node: Dictionary) -> Vector2i:
	return Vector2i(int(node.x), int(node.z))

static func direction(from: Dictionary, to: Dictionary) -> Vector2i:
	return cell(to) - cell(from)

static func socket(from: Dictionary, direction_to: Vector2i) -> int:
	return posmod(DIRECTIONS.find(direction_to) + int(from.turn), 4)

static func requirement(link: Dictionary) -> String:
	return GATES.get(link.gate, "")

static func validate(layout: Variant) -> String:
	if not layout is Dictionary:
		return "Missing layout"
	if layout.get("version") == 1:
		return "" if layout.size() == 1 else "Invalid legacy layout"
	if not _integer(layout.get("version"), ORIGINAL_GRAPH, VERSION):
		return "Unsupported layout"
	if not layout.get("nodes") is Array or not layout.get("links") is Array:
		return "Unsupported layout"
	var expected := Templates.TEMPLATES.size() - int(layout.version < PASSAGE_LAW)
	if layout.version < VERSION:
		expected -= Templates.INVERTED.size()
	if layout.version < REGIONS:
		expected -= Templates.CHOIR.size() + Templates.ARCHIVE.size()
	if layout.version < BELFRY:
		expected -= 1
	if layout.nodes.size() != expected or layout.links.size() > layout.nodes.size() * 2:
		return "Invalid graph size"
	var nodes := {}
	var occupied := {}
	for node: Variant in layout.nodes:
		if not node is Dictionary or not node.get("id") is String or not Templates.has_template(node.id):
			return "Unknown template"
		if not _integer(node.get("x"), -8, 8) or not _integer(node.get("z"), -8, 8) or not _integer(node.get("turn"), -3, 3):
			return "Invalid placement"
		if occupied.has(cell(node)) or nodes.has(node.id):
			return "Overlapping room or duplicate ID"
		occupied[cell(node)] = true
		nodes[node.id] = node
	for id in Templates.CHOIR + Templates.ARCHIVE:
		if nodes.has(id) != (layout.version >= REGIONS):
			return "Wrong regional templates"
	for id in Templates.INVERTED:
		if nodes.has(id) != (layout.version >= VERSION):
			return "Wrong inverted rooms"
	if nodes.has(VAULT) != (layout.version >= PASSAGE_LAW):
		return "Wrong secret vault placement"
	if nodes.has("belfry") != (layout.version >= BELFRY) or not nodes.has(layout.get("key_room")):
		return "Missing required room"
	if cell(nodes.hearth) != Vector2i.ZERO or nodes.hearth.turn != 0:
		return "Moved sanctuary"
	if not layout.key_room in ["armory", "cells"]:
		return "Invalid key location"
	var sockets := {}
	var gates := {}
	for link: Variant in layout.links:
		if not link is Dictionary or not nodes.has(link.get("a")) or not nodes.has(link.get("b")) or not link.get("gate") is String:
			return "Invalid connection"
		var delta := direction(nodes[link.a], nodes[link.b])
		if not DIRECTIONS.has(delta):
			return "Connections need cardinal adjacent sockets"
		var a_socket := socket(nodes[link.a], delta)
		var b_socket := socket(nodes[link.b], -delta)
		if not Templates.accepts_socket(link.a, a_socket) or not Templates.accepts_socket(link.b, b_socket):
			return "Incompatible room socket"
		var a_key := "%s/%d" % [link.a, a_socket]
		var b_key := "%s/%d" % [link.b, b_socket]
		if sockets.has(a_key) or sockets.has(b_key):
			return "Socket connected twice"
		sockets[a_key] = true
		sockets[b_key] = true
		if not link.gate.is_empty():
			if not GATES.has(link.gate) or gates.has(link.gate):
				return "Invalid gate assignment"
			gates[link.gate] = link
	if gates.has("tide_gate") != (layout.version >= REGIONS):
		return "Invalid cathedral gate"
	var expected_gates := GATES.size() - int(layout.version < PASSAGE_LAW) - int(layout.version < REGIONS) - 2 * int(layout.version < VERSION)
	if gates.has(PASSAGE_GATE) != (layout.version >= PASSAGE_LAW) or gates.size() != expected_gates:
		return "Invalid gate set"
	if gates.barracks_gate.a != "hearth" or gates.barracks_gate.b != "gatehouse":
		return "Missing expedition gate"
	if gates.hidden_cache.b != "cache" or gates.return_gate.a != "watch_post":
		return "Invalid secret or shortcut placement"
	if _degree(layout, "cache") != 1 or _degree(layout, "hearth") != 1:
		return "Secret or sanctuary has an extra entrance"
	if layout.version >= PASSAGE_LAW:
		if gates[PASSAGE_GATE] != _link("nave", VAULT, PASSAGE_GATE) or _degree(layout, VAULT) != 1:
			return "Passage needs a single prevalidated vault entrance"
		if cell(nodes.nave).y != cell(nodes[VAULT]).y:
			return "Passage needs a lateral nave socket"
	if layout.version >= REGIONS:
		for link: Dictionary in _wings():
			if not layout.links.has(link):
				return "Missing regional route"
		for id in Templates.CHOIR + Templates.ARCHIVE:
			var degree := 3 if id == "font" else (1 if id in ["apse", "stacks"] else 2)
			if (id == "nave" and layout.version >= PASSAGE_LAW) or (id == "stacks" and layout.version >= VERSION):
				degree += 1
			if _degree(layout, id) != degree:
				return "Unplanned regional exit"
			var node: Dictionary = nodes[id]
			var incoming: Dictionary = nodes[{"font": "hoist", "nave": "font", "apse": "nave",
				"bindery": "font", "index": "bindery", "stacks": "index"}[id]]
			if socket(node, direction(node, incoming)) != 2:
				return "Invalid regional approach"
	if layout.version >= VERSION:
		for link: Dictionary in _below():
			if not layout.links.has(link):
				return "Missing way down"
		for id: String in Templates.INVERTED:
			if _degree(layout, id) != {"descent": 2, "court": 3, "other_hearth": 1, "throne": 1}[id]:
				return "Unplanned inverted exit"
			var above: Dictionary = nodes[{"descent": "stacks", "court": "descent", "other_hearth": "court", "throne": "court"}[id]]
			if socket(nodes[id], direction(nodes[id], above)) != 2:
				return "Invalid inverted approach"
	if layout.version >= BELFRY:
		if not layout.links.has(_link("crossing", "belfry")) or _degree(layout, "belfry") != 1:
			return "Missing belfry approach"
	var before_key := reachable(layout, [], [])
	if not before_key.has(layout.key_room) or before_key.has("watch_post"):
		return "Key dependency violated"
	var critical := reachable(layout, [KEY], [], "hearth", ["return_gate", "hidden_cache"])
	if not critical.has("watch_post"):
		return "Objective unreachable"
	var returned := reachable(layout, [KEY, OBJECTIVE], [], "watch_post", ["hidden_cache"])
	var ordinary := reachable(layout, [KEY, OBJECTIVE], [])
	var optional_vaults := int(layout.version >= PASSAGE_LAW)
	var below: int = Templates.INVERTED.size() if layout.version >= VERSION else 0
	if not returned.has("hearth") or ordinary.size() != nodes.size() - optional_vaults - below or ordinary.has(VAULT):
		return "Disconnected room or blocked return"
	if optional_vaults and not reachable(layout, [KEY, OBJECTIVE, PASSAGE], []).has(VAULT):
		return "Passage cannot reach the vault"
	if below > 0:
		var paged := reachable(layout, [KEY, OBJECTIVE, "last_page"], [])
		if ordinary.has("descent") or not paged.has("other_hearth") or paged.has("throne"):
			return "The way down opens out of order"
		if not reachable(layout, [KEY, OBJECTIVE, "last_page", "tide_pearl"], []).has("throne"):
			return "Throne unreachable"
	var backtrack := reachable(layout, [KEY, OBJECTIVE], [], "watch_post", ["return_gate", "hidden_cache"])
	if not backtrack.has("hearth") or returned.hearth >= backtrack.hearth:
		return "Shortcut does not shorten the return"
	return ""

static func _degree(layout: Dictionary, id: String) -> int:
	var count := 0
	for link: Dictionary in layout.links:
		if link.a == id or link.b == id:
			count += 1
	return count

# When allow_open is false this models the physical passages in a checkpoint.
static func reachable(layout: Dictionary, items: Array, doors: Array, start := "hearth",
		excluded: Array = [], allow_open := true) -> Dictionary:
	var found := {start: 0}
	var queue := [start]
	while not queue.is_empty():
		var room: String = queue.pop_front()
		for link: Dictionary in layout.links:
			var next: String = link.b if link.a == room else (link.a if link.b == room else "")
			if next.is_empty() or found.has(next) or excluded.has(link.gate):
				continue
			var required := requirement(link)
			var can_open := allow_open and (required.is_empty() or items.has(required))
			if not link.gate.is_empty() and not doors.has(link.gate) and not can_open:
				continue
			found[next] = found[room] + 1
			queue.append(next)
	return found

static func _integer(value: Variant, lo: int, hi: int) -> bool:
	return (value is int or value is float) and value >= lo and value <= hi and value == floorf(value)
