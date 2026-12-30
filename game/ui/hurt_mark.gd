extends Control

# Shows where a blow came from. The bearing is relative to the view:
# 0 is ahead, positive is to the right, PI is behind.
var bearing := 0.0
var power := 0.0
var guarded := false
var fade: Tween

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	modulate.a = 0.0

func show_hit(angle: float, strength: float, blocked: bool) -> void:
	bearing = angle
	power = clampf(strength, 0.25, 1.0)
	guarded = blocked
	queue_redraw()
	if fade:
		fade.kill()
	modulate.a = 1.0
	fade = create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.34 + 0.32 * power).set_delay(0.09)

func _draw() -> void:
	if power == 0.0:
		return
	var color := Color("#d99b52") if guarded else Color("#b3182a")
	var toward := Vector2(sin(bearing), -cos(bearing))
	# Edge stain, deepest on the side that was struck.
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var amount := (0.16 + 0.62 * maxf(0.0, side.dot(toward))) * power
		_edge(side, Color(color, amount), size.y * (0.12 + 0.16 * power))
	# A torn arc around the reticle points at the attacker.
	var center := size * 0.5
	var radius := size.y * 0.29
	var span := 0.42 + 0.22 * power
	var steps := 12
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var ray := Vector2.UP.rotated(bearing + lerpf(-span, span, t))
		var thickness := sin(t * PI) * size.y * (0.018 + 0.026 * power)
		outer.append(center + ray * (radius + thickness))
		inner.append(center + ray * (radius - thickness * 0.35))
	inner.reverse()
	outer.remove_at(steps)
	outer.append_array(inner)
	outer.remove_at(outer.size() - 1)
	draw_colored_polygon(outer, Color(color.lightened(0.18), 0.55 + 0.35 * power))

func _edge(side: Vector2, tint: Color, depth: float) -> void:
	var clear := Color(tint, 0.0)
	var corners: PackedVector2Array
	if side.x != 0.0:
		var edge := 0.0 if side.x < 0.0 else size.x
		var inside := edge - side.x * depth
		corners = [Vector2(edge, 0), Vector2(edge, size.y), Vector2(inside, size.y), Vector2(inside, 0)]
	else:
		var edge := 0.0 if side.y < 0.0 else size.y
		var inside := edge - side.y * depth
		corners = [Vector2(0, edge), Vector2(size.x, edge), Vector2(size.x, inside), Vector2(0, inside)]
	draw_polygon(corners, PackedColorArray([tint, tint, clear, clear]))
