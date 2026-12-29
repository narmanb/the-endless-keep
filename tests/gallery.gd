extends SceneTree

# Run in the Compatibility renderer. Images go to user://gallery for review.
const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")
const VIEWS := {
	"hearth": Vector3(0, 1.0, 0.18),
	"gate": Vector3(0, -6.75, 0.05),
	"gatehouse": Vector3(0, -9.7, 0.08),
	"armory": Vector3(0, -18.5, 0.0),
	"cistern": Vector3(0, -38.95, 0.40),
	"watch": Vector3(0, -51.5, 0.0),
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run gallery.gd with a graphics display.")
		quit(1)
		return
	var game := Game.instantiate()
	var output := "user://gallery/"
	DirAccess.make_dir_recursive_absolute(output)
	print(ProjectSettings.globalize_path(output))
	game.store = Store.new(output + "checkpoint.json")
	game.preferences_path = output + "preferences.json"
	root.add_child(game)
	game._start_new()
	game.ui.message("")
	for key: String in VIEWS:
		var pose: Vector3 = VIEWS[key]
		game.player.place(Transform3D(Basis.IDENTITY, Vector3(pose.x, 0.01, pose.y)))
		game.player.head.rotation.x = pose.z
		for height in [180, 360]:
			game.preferences.height = height
			game._apply_settings()
			for frame in 4:
				await RenderingServer.frame_post_draw
			var file := output + key + str(height)
			var world: Image = game.view.world.get_texture().get_image()
			if world.get_height() != height or game.ui.get_viewport() != root:
				printerr("Unexpected world resolution or HUD target")
				quit(1)
				return
			if world.save_png(file + ".png") != OK or root.get_texture().get_image().save_png(file + "-hud.png") != OK:
				quit(1)
				return
		if key == "gate":
			game._interact()
			for frame in 26:
				await physics_frame
			if game.world.fixtures.barracks_gate.visible:
				printerr("Failed to open gate")
				quit(1)
				return
	quit()
