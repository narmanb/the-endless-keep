extends Control

const Expedition = preload("res://game/world/expedition_layout.gd")

const PAPER := Color("#ebe1cb")
const GOLD := Color("#e6ba83")
const LOCKED := Color("#f09c86")
const OPEN := Color("#98c6be")
const UNKNOWN := Color("#8e889a")

var positions := {}
var visited: Array
var shown_links: Array[Dictionary] = []
var player_point: Vector2
var heading: Vector2
var current: String

func configure(world: Node3D, state: Dictionary, point: Vector3, facing: Vector3, current_room: String) -> void:
	visited = state.visited
	current = current_room
	player_point = Vector2(point.x, point.z)
	heading = Vector2(facing.x, facing.z).normalized()
	positions.clear()
	shown_links.clear()
	var known := {}
	for room_id: String in visited:
		known[room_id] = true
	for link: Dictionary in world.links:
		var opened: bool = link.gate.is_empty() or state.doors.has(link.gate)
		if link.gate in ["hidden_cache", Expedition.PASSAGE_GATE] and not opened:
			continue
		if not visited.has(link.a) and not visited.has(link.b):
			continue
		known[link.a] = true
		known[link.b] = true
		var key := Expedition.requirement(link)
		var locked: bool = not opened and not key.is_empty() and not state.items.has(key)
		shown_links.append({"a": link.a, "b": link.b, "opened": opened, "locked": locked})
	for room_id: String in known:
		var center: Vector3 = world.room_center(room_id)
		positions[room_id] = Vector2(center.x, center.z)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#131319"))
	if positions.is_empty():
		return

	var bounds := Rect2(player_point, Vector2.ZERO)
	for point: Vector2 in positions.values():
		bounds = bounds.expand(point)
	var scale_factor := minf((size.x - 68.0) / maxf(bounds.size.x, 16.0),
		(size.y - 40.0) / maxf(bounds.size.y, 16.0))
	var origin := size * 0.5 - bounds.get_center() * scale_factor
	for link in shown_links:
		var a: Vector2 = origin + positions[link.a] * scale_factor
		var b: Vector2 = origin + positions[link.b] * scale_factor
		if link.opened:
			draw_line(a, b, OPEN, 2.0, true)
			continue
		draw_dashed_line(a, b, LOCKED if link.locked else GOLD, 2.0, 7.0)
		if link.locked:
			var center := (a + b) * 0.5
			draw_line(center - Vector2(4, 4), center + Vector2(4, 4), LOCKED, 2.0, true)
			draw_line(center - Vector2(4, -4), center + Vector2(4, -4), LOCKED, 2.0, true)

	var font := get_theme_default_font()
	for room_id: String in positions:
		var at: Vector2 = origin + positions[room_id] * scale_factor
		var radius := clampf(6.6 * scale_factor, 6.0, 15.0)
		var discovered := visited.has(room_id)
		var color := GOLD if current == room_id else (PAPER if discovered else UNKNOWN)
		draw_rect(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2), Color("#25222b"))
		draw_rect(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2), color, false, 2.0)
		if room_id == "hearth" or not discovered:
			draw_string(font, at + Vector2(-5, 6), "H" if discovered else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)

	var at := origin + player_point * scale_factor
	var normal := heading.orthogonal()
	var arrow := PackedVector2Array([at + heading * 12,
		at - heading * 6 + normal * 6, at - heading * 3, at - heading * 6 - normal * 6])
	draw_colored_polygon(arrow, GOLD)
