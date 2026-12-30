extends SceneTree

const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A graphics display is required.")
		quit(1)
		return

	var game := Game.instantiate()
	game.store = Store.new("user://display-probe-%d.json" % OS.get_process_id())
	game.preferences_path = "user://display-probe-%d-prefs.json" % OS.get_process_id()
	root.add_child(game)
	game._start_new()
	game.state.items.append("law_silence")
	game.preferences.touch = true
	game.preferences.interface_scale = 1.25
	game._apply_settings()
	for requested in [Vector2i(960, 540), Vector2i(1080, 486), Vector2i(800, 600)]:
		root.size = requested
		for frame in 6:
			await process_frame
		var canvas := root.get_visible_rect()
		var buttons: Array[Rect2] = []
		for label: Label in game.ui.touch_buttons.values():
			var bounds := label.get_global_rect()
			if not label.visible or not canvas.encloses(bounds):
				printerr("Offscreen touch control at ", requested, ": ", label.text)
				quit(1)
				return
			for other in buttons:
				if bounds.intersects(other):
					printerr("Overlapping touch controls at ", requested, ": ", label.text)
					quit(1)
					return
			buttons.append(bounds)
		var expected_width := roundi(180.0 * root.size.x / root.size.y)
		if root.size != requested or game.view.world.size != Vector2i(expected_width, 180):
			printerr("Incorrect world viewport at ", requested)
			quit(1)
			return
		print("PASS  ", requested, " touch layout and 180p world viewport")
	game.player.touch_motion = Vector2.ONE
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	if game.page != "pause" or not paused or game.player.touch_motion != Vector2.ZERO:
		printerr("Suspend did not pause and clear input")
		quit(1)
		return
	for frame in 4:
		await RenderingServer.frame_post_draw
	if game.view.world.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		printerr("Paused UI continues rendering the 3D world")
		quit(1)
		return
	print("PASS  paused UI retains a single rendered world frame")
	game.preferences.height = 360
	game._apply_settings()
	if game.view.world.render_target_update_mode != SubViewport.UPDATE_ONCE:
		printerr("Paused resolution change did not request a fresh frame")
		quit(1)
		return
	await RenderingServer.frame_post_draw
	game._command("resume")
	if paused or game.page != "" or game.player.touch_motion != Vector2.ZERO or game.view.world.render_target_update_mode != SubViewport.UPDATE_WHEN_VISIBLE:
		printerr("Resume did not restore a neutral play state")
		quit(1)
		return
	print("PASS  application pause and resume clear touch movement")
	DirAccess.remove_absolute(game.store.path)
	game.queue_free()
	for frame in 5:
		await process_frame
	quit()
