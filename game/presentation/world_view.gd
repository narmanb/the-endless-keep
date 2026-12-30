extends TextureRect

var world: SubViewport
var height_limit := 180
var suspended := false

func _ready() -> void:
	expand_mode = EXPAND_IGNORE_SIZE
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	world = SubViewport.new()
	world.own_world_3d = true
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(world)
	texture = world.get_texture()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(update_resolution)
	get_window().size_changed.connect(update_resolution)
	update_resolution()

func suspend_rendering(value: bool) -> void:
	suspended = value
	if suspended:
		_queue_snapshot()
	else:
		world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE

func _queue_snapshot() -> void:
	world.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not RenderingServer.frame_post_draw.is_connected(_snapshot_drawn):
		RenderingServer.frame_post_draw.connect(_snapshot_drawn, CONNECT_ONE_SHOT)

func _snapshot_drawn() -> void:
	if suspended:
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED

func update_resolution() -> void:
	var pixels := get_window().size
	if DisplayServer.get_name() == "headless":
		pixels = Vector2i(get_viewport_rect().size)
	if pixels.x < 2 or pixels.y < 2:
		return
	var height := pixels.y if height_limit == 0 else mini(height_limit, pixels.y)
	var size_needed := Vector2i(maxi(2, roundi(float(height) * pixels.x / pixels.y)), height)
	if world.size == size_needed:
		return
	world.size = size_needed
	if suspended:
		_queue_snapshot()
