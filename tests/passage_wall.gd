extends SceneTree

const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game := Game.instantiate()
	var path := "user://wall-check-%d.json" % OS.get_process_id()
	game.store = Store.new(path)
	root.add_child(game)
	game._start_new()
	var link: Dictionary = game.world.links.filter(func(edge): return edge.gate == "barracks_gate")[0]
	var midpoint: Vector3 = (link.start + link.end) / 2.0
	var forward: Vector3 = (link.end - link.start).normalized()
	var right := forward.cross(Vector3.UP)
	var passed := true
	for side in [-1.0, 1.0]:
		game.player.place(Transform3D(Basis.IDENTITY, midpoint + Vector3.UP * 0.1))
		var direction: Vector3 = (right * side + forward * 0.12).normalized()
		game.player.rotation.y = atan2(-direction.x, -direction.z)
		Input.action_press("move_forward")
		for frame in 35:
			await physics_frame
		Input.action_release("move_forward")
		var offset: float = absf((game.player.global_position - midpoint).dot(right))
		passed = passed and offset > 0.7 and offset < 1.0
		print("First passage wall offset ", offset)
	game.player.place(Transform3D(Basis.looking_at(forward), midpoint + Vector3.UP * 0.1))
	for frame in 10:
		await physics_frame
	var fighter: Node = game.combat.fighter
	fighter.request("light")
	passed = passed and fighter.action == "light" and not fighter.thrusting
	for frame in 32:
		await physics_frame
	Input.action_press("move_forward")
	for frame in 13:
		await physics_frame
	fighter.request("light")
	Input.action_release("move_forward")
	passed = passed and fighter.action == "light" and fighter.thrusting and fighter.queued_attack.get("thrust", false)
	print("PASS first passage walls, stationary slash and running thrust" if passed else "FAIL passage or combat input")
	game.free()
	DirAccess.remove_absolute(path)
	quit(0 if passed else 1)
