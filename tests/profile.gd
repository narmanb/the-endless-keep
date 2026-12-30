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
	game.seed_override = 314159
	game.store = Store.new("user://profile-%d.json" % OS.get_process_id())
	game.preferences_path = "user://profile-preferences-%d.json" % OS.get_process_id()
	var start := Time.get_ticks_usec()
	root.add_child(game)
	print("Title scene construction %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	var state := Store.new_run(314159)
	state.items = ["iron_key", "barracks_oath_token"]
	state.doors = ["barracks_gate", "iron_gate", "tide_gate"]
	start = Time.get_ticks_usec()
	game._build_run(state)
	game._show_page("")
	print("Expedition construction %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	for height in [180, 540]:
		game.preferences.height = height
		game._apply_settings()
		for id in ["hearth", "watch_post", "nave", "stacks"]:
			var room: Node3D = game.world.room_groups[id]
			var depth: float = game.world.rooms_by_id[id].size.z
			game.player.place(Transform3D(room.global_basis, room.to_global(Vector3(0, 0.04, depth * 0.5 - 0.65))))
			game.player.head.rotation.x = 0.10
			# Let the renderer populate its caches and the encounter spawn.
			await create_timer(0.65).timeout
			var samples: Array[float] = []
			var previous := Time.get_ticks_usec()
			var until := previous + 1500000
			while previous < until:
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				samples.append((now - previous) / 1000.0)
				previous = now
			samples.sort()
			print("%dp %s  %d frames  p50 %.2f ms  p95 %.2f ms  world draws %d  primitives %d  static memory %.1f MiB" % [
				height, id, samples.size(), samples[samples.size() / 2], samples[floori((samples.size() - 1) * 0.95)],
				game.view.world.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				game.view.world.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	game.queue_free()
	for frame in 5:
		await process_frame
	quit()
