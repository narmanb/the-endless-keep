extends TextureRect

const Looks = preload("res://game/presentation/looks.gd")
const ART = preload("res://game/art/donor/art_canvas.gdshader")
const RECONSTRUCT = preload("res://game/art/donor/pixel_reconstruct.gdshader")
const MAX_SOURCE := 1080

var world: SubViewport
var height_limit := 180
var suspended := false
# Optional second pass at the final pixel size. Idle in the default look.
var finish: SubViewport
var finish_paint := ShaderMaterial.new()
var look := Looks.DEFAULTS.duplicate()
var finishing := false
var output := Vector2i.ZERO
var snapshot_step := 0

func _ready() -> void:
	expand_mode = EXPAND_IGNORE_SIZE
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	world = SubViewport.new()
	world.own_world_3d = true
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(world)
	finish = SubViewport.new()
	finish.disable_3d = true
	finish.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(finish)
	var sheet := TextureRect.new()
	sheet.texture = world.get_texture()
	sheet.expand_mode = EXPAND_IGNORE_SIZE
	sheet.texture_filter = TEXTURE_FILTER_NEAREST
	sheet.material = finish_paint
	finish.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture = world.get_texture()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(update_resolution)
	get_window().size_changed.connect(update_resolution)
	update_resolution()

func apply_look(prefs: Dictionary) -> void:
	for key: String in Looks.DEFAULTS:
		look[key] = prefs[key]
	height_limit = look.height
	Looks.apply_materials(look)
	var van_gogh: bool = look.style == "van_gogh"
	# As in the original, multisampled renders replace the picture effects.
	var rebuild: bool = look.render != "native"
	finishing = rebuild or van_gogh or Looks.CANVAS.has(look.art)
	if finishing:
		finish_paint.shader = RECONSTRUCT if rebuild else ART
		finish_paint.set_shader_parameter("world_image", world.get_texture())
		finish_paint.set_shader_parameter("van_gogh", van_gogh)
		finish_paint.set_shader_parameter("preset", Looks.CANVAS.get(look.art, 0))
		finish_paint.set_shader_parameter("retain_grain", look.render.begins_with("grain"))
		finish_paint.set_shader_parameter("selective_paint", look.render.begins_with("paint"))
		finish_paint.set_shader_parameter("reconstruction_strength", look.blend)
	texture = finish.get_texture() if finishing else world.get_texture()
	update_resolution()
	if suspended:
		_queue_snapshot()
	else:
		_resume_rendering()

func set_view_angle(pitch: float, vertical_fov: float) -> void:
	if finishing:
		finish_paint.set_shader_parameter("camera_pitch", pitch)
		finish_paint.set_shader_parameter("vertical_fov", vertical_fov)

func suspend_rendering(value: bool) -> void:
	suspended = value
	if suspended:
		_queue_snapshot()
	else:
		_resume_rendering()

func _resume_rendering() -> void:
	# The world is only drawn through the second pass while that is active.
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS if finishing else SubViewport.UPDATE_WHEN_VISIBLE
	finish.render_target_update_mode = SubViewport.UPDATE_ALWAYS if finishing else SubViewport.UPDATE_DISABLED

func _queue_snapshot() -> void:
	snapshot_step = 0
	world.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not RenderingServer.frame_post_draw.is_connected(_snapshot_drawn):
		RenderingServer.frame_post_draw.connect(_snapshot_drawn)

# Draw the world once, then the finishing pass from that image, then stop.
func _snapshot_drawn() -> void:
	snapshot_step += 1
	if suspended:
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if finishing and snapshot_step == 1:
			finish.render_target_update_mode = SubViewport.UPDATE_ONCE
			return
		finish.render_target_update_mode = SubViewport.UPDATE_DISABLED
	RenderingServer.frame_post_draw.disconnect(_snapshot_drawn)

func update_resolution() -> void:
	var pixels := get_window().size
	if DisplayServer.get_name() == "headless":
		pixels = Vector2i(get_viewport_rect().size)
	if pixels.x < 2 or pixels.y < 2:
		return
	var height := pixels.y if height_limit == 0 else mini(height_limit, pixels.y)
	output = Vector2i(maxi(2, roundi(float(height) * pixels.x / pixels.y)), height)
	var samples := Looks.scale(look.render)
	while samples > 1 and output.y * samples > MAX_SOURCE:
		samples /= 2
	if finishing:
		finish.size = output
		finish_paint.set_shader_parameter("output_size", Vector2(output))
		finish_paint.set_shader_parameter("source_size", Vector2(output * samples))
		finish_paint.set_shader_parameter("sample_scale", samples)
	if world.size == output * samples:
		return
	world.size = output * samples
	if suspended:
		_queue_snapshot()
