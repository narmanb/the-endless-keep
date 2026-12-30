extends SceneTree

const Motion = preload("res://game/combat/sword_motion.gd")
const Sword = preload("res://game/art/hearthblade.gd")
const Fighter = preload("res://game/combat/fighter.gd")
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
	var passed := _check_poses()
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
	for frame in 28:
		await physics_frame
	fighter.request("heavy")
	passed = passed and fighter.action.is_empty() and fighter.recovery > 0.0
	for frame in 28:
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

func _check_poses() -> bool:
	var carry := Motion.carry(0.0, Vector3.ZERO)
	var down := Motion.carry(-0.85, Vector3.ZERO)
	var half_height := tan(deg_to_rad(76.0 / 2.0))
	var tip := carry * (Vector3.UP * Sword.LENGTH)
	if carry.origin.y > carry.origin.z * half_height or tip.y < -tip.z * half_height:
		return false
	if down.origin.y < down.origin.z * half_height:
		return false
	for kind: String in ["light", "heavy"]:
		var attack: Dictionary = Fighter.ATTACKS[kind]
		var impact: float = attack.windup
		var duration: float = impact + attack.recovery
		var heavy := kind == "heavy"
		for frame in 61:
			var t := duration * frame / 60.0
			for pose: Transform3D in [Motion.slash(carry, t, impact, duration, heavy),
					Motion.thrust(carry, t, impact, duration)]:
				var sleeve := Motion.sleeve(pose)
				if not is_equal_approx(sleeve.basis.y.length(), Motion.FOREARM):
					return false
				if not (sleeve * Vector3.UP).is_equal_approx(pose * Motion.WRIST):
					return false
				if pose.origin.z < -0.81 or sleeve.origin.y > sleeve.origin.z * half_height:
					return false
		var before := Motion.slash(carry, impact - 0.08, impact, duration, heavy)
		var contact := Motion.slash(carry, impact, impact, duration, heavy)
		var after := Motion.slash(carry, impact + 0.08, impact, duration, heavy)
		var travel := (after * Vector3.UP) - (before * Vector3.UP)
		if travel.x > -1.1 or travel.y > -1.0 or travel.normalized().dot(contact.basis.x) < 0.96:
			return false
		var middle := contact * (Vector3.UP * 0.64)
		if Vector2(middle.x, middle.y).length() > 0.10:
			return false
		var stab := Motion.thrust(carry, impact, impact, duration)
		var pull := Motion.thrust(carry, impact + attack.recovery * 0.35, impact, duration)
		if stab.basis.x.dot(pull.basis.x) < 0.98 or pull.origin.z <= stab.origin.z:
			return false
		if not Motion.thrust(carry, duration, impact, duration).is_equal_approx(carry):
			return false
		if not Motion.slash(carry, duration, impact, duration, heavy).is_equal_approx(carry):
			return false
	print("PASS fixed forearm length, framing, edge direction, follow-through and thrust recovery")
	return true
