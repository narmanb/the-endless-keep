extends SceneTree

# Renders every graphics choice from the paused Graphics page and checks that
# each one changes the picture, stops drawing while paused and can be undone.
# Images go to user://looks/ for review. Needs a graphics display.
const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")
const Looks = preload("res://game/presentation/looks.gd")
var game: Node
var output := "user://looks/"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run looks.gd with a graphics display.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	game = Game.instantiate()
	game.combat_enabled = false
	game.store = Store.new(output + "checkpoint.json")
	game.preferences_path = output + "preferences.json"
	DirAccess.remove_absolute(game.preferences_path)
	root.add_child(game)
	game._start_new()
	var group: Node3D = game.world.room_groups.gatehouse
	game.player.place(Transform3D(group.global_basis, game.world.room_center("gatehouse") + group.global_basis * Vector3(0, 0.01, 3.3)))
	game.player.head.rotation.x = 0.08
	for frame in 4:
		await RenderingServer.frame_post_draw
	# Shader time follows the engine clock. Hold it so torches cannot flicker
	# between the pictures being compared.
	Engine.time_scale = 0.0
	game._show_page("pause")
	game._command("settings")
	game._command("graphics")
	var base := await _picture("default")
	for entry: Array in [["style", Looks.STYLES], ["art", Looks.ARTS], ["render", Looks.RENDERS]]:
		for step in entry[1].size():
			game._command("setting_" + entry[0])
			var choice: String = game.preferences[entry[0]]
			var image := await _picture("%s-%s" % [entry[0], choice])
			var same := image.get_data() == base.get_data()
			var expected: bool = choice == Looks.DEFAULTS[entry[0]]
			_check(same == expected, "%s %s %s" % [entry[0], choice, "restores the original picture" if expected else "changes the picture"])
			_check(game.view.world.render_target_update_mode == SubViewport.UPDATE_DISABLED and
				game.view.finish.render_target_update_mode == SubViewport.UPDATE_DISABLED, "  and rests while paused")
	for step in Looks.HEIGHTS.size():
		game._command("setting_height")
		await _picture("height")
		var expected: int = root.size.y if game.preferences.height == 0 else mini(game.preferences.height, root.size.y)
		_check(game.view.world.size.y == expected, "height %d" % game.preferences.height)
	game._adjust_setting("style")
	game._command("setting_look_reset")
	_check((await _picture("reset")).get_data() == base.get_data(), "one button restores the Keep look")
	game.queue_free()
	for frame in 5:
		await process_frame
	print("Looks: %d failures" % failures)
	quit(1 if failures else 0)

func _picture(label: String) -> Image:
	for frame in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output + label + "-screen.png")
	var image: Image = game.view.texture.get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(output + label + ".png")
	return image

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS  ", label)
	else:
		printerr("FAIL  ", label)
		failures += 1
