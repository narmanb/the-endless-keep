extends SceneTree

# Run in the Compatibility renderer. Images go to user://gallery for review.
const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")
const VIEWS := {
	"hearth": ["hearth", 3.5, 0.18],
	"gate": ["hearth", -4.25, 0.05],
	"gatehouse": ["gatehouse", 3.3, 0.08],
	"armory": ["armory", 4.0, 0.0],
	"cistern": ["cistern", 5.05, 0.40],
	"watch": ["watch_post", 5.2, 0.21],
	"belfry": ["belfry", 5.36, 0.24],
	"gallery": ["gallery", 4.05, 0.21],
	"crossing": ["crossing", 3.92, 0.27],
	"cells": ["cells", 4.3, 0.01],
	"stores": ["stores", 3.7, 0.07],
	"cache": ["cache", 2.86, 0.08],
	"ward": ["ward", 3.05, 0.06],
	"hoist": ["hoist", 3.72, 0.27],
	"font": ["font", 4.57, 0.11],
	"nave": ["nave", 6.6, 0.23],
	"apse": ["apse", 4.94, 0.26],
	"choir-vault": ["choristers_vault", 3.65, 0.11],
	"bindery": ["bindery", 4.52, 0.04],
	"index": ["index", 5.13, 0.19],
	"stacks": ["stacks", 6.06, 0.22],
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run gallery.gd with a graphics display.")
		quit(1)
		return
	var game := Game.instantiate()
	game.combat_enabled = false
	var output := "user://gallery/"
	DirAccess.make_dir_recursive_absolute(output)
	print(ProjectSettings.globalize_path(output))
	game.store = Store.new(output + "checkpoint.json")
	game.preferences_path = output + "preferences.json"
	root.add_child(game)
	game._start_new()
	game.ui.message("")
	for key: String in VIEWS:
		var pose: Array = VIEWS[key]
		var group: Node3D = game.world.room_groups[pose[0]]
		var center: Vector3 = game.world.room_center(pose[0])
		var point := center + group.global_basis * Vector3(0.0, 0.01, pose[1])
		game.player.place(Transform3D(group.global_basis, point))
		game.player.head.rotation.x = pose[2]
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
