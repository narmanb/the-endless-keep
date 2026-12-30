extends "res://tests/combat.gd"

# Checks what a blow does on both sides. On a graphics display, pass
# --capture to write numbered frames to user://impact/ for review.
var capture := false
var shot := 0
var clip := ""

func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute("user://impact")
	_launch()
	keep.ui.default_focus.pressed.emit()
	keep._notice("", 0.01)
	await _ticks(4)
	var arena: Node3D = keep.combat
	var fighter: Node = arena.fighter
	var foe: CharacterBody3D = await _enter("gatehouse", "guard")
	if not foe:
		_finish()
		return
	keep.ui.message("")

	for move: String in ["light", "heavy"]:
		foe.health = foe.stats.health
		_stage(foe, Vector3(0, 0, 1.72))
		if move == "light":
			foe.behavior = "windup"
			foe.attack_duration = 9.0
			foe.timer = 9.0
		await _ticks(6)
		var stood: Vector3 = foe.global_position
		clip = move
		shot = 0
		fighter.request(move)
		await _film(20 if move == "light" else 33)
		_check(foe.flash > 0.0 and foe.freeze > 0.0, move + " blow lights and holds the enemy")
		await _film(5)
		_check(foe.model.body.quaternion.get_angle() > 0.1, move + " blow rocks the enemy")
		_check(arena.impact.get_child_count() > 0, move + " blow leaves a mark in the world")
		_check(keep.ui.notice.text.is_empty(), move + " blow adds no hit message")
		await _film(40)
		var moved: float = foe.global_position.distance_to(stood)
		if move == "light":
			_check(moved < 0.05 and foe.behavior == "windup", "a light blow does not move a braced attacker")
		else:
			_check(moved > 0.25 and moved < 0.8, "a heavy blow drives the enemy back")
		_check(fighter.bite_lag < 0.01, move + " sword recovers its lost time")
		await _ticks(30)

	# Pushed against the far wall, the enemy stays in its own room.
	_stage(foe, Vector3(0, 0, 1.6))
	foe.damage(1.0, true, Vector3(0, 0, -60.0))
	await _ticks(40)
	_check(arena.inside_room(foe, foe.global_position), "a shove cannot carry an enemy out of its room")

	for label: String in ["struck", "side", "blocked", "parried"]:
		fighter.rest()
		fighter.hurt_cooldown = 0.0
		foe.health = foe.stats.health
		_stage(foe, Vector3(0, 0, 1.72))
		await _ticks(30)
		if label == "side":
			keep.player.rotation.y += 1.2
		clip = label
		shot = 0
		if label == "struck":
			fighter.request("light")
			await _film(17)
			_check(fighter.swing_clock > 0.0, "the sword is mid-swing before the blow")
		elif label != "side":
			await _key(KEY_Q, true)
			await _ticks(20)
			# Input timing for a perfect guard is covered in combat.gd.
			fighter.parry = 0.1 if label == "parried" else 0.0
		var held: Transform3D = fighter.blade.transform
		var side_step: Vector3 = keep.player.global_position
		fighter.receive(24.0, foe.global_position, foe)
		_check(fighter.blade.transform.is_equal_approx(held), label + ": the sword does not jump at contact")
		_check(keep.ui.notice.text.is_empty(), label + ": no combat message")
		await _film(4)
		if label == "parried":
			_check(foe.behavior == "stagger" and foe.flinch_clock < 0.2, "a perfect guard throws the attacker back")
			_check(keep.ui.hurt_mark.modulate.a == 0.0, "a perfect guard shows no wound")
		else:
			_check(keep.ui.hurt_mark.modulate.a > 0.5, label + ": the screen marks the wound")
			_check(keep.player.camera.rotation.length() > 0.004, label + ": the view recoils")
			_check(absf(keep.ui.hurt_mark.bearing) > 0.8 if label == "side" else absf(keep.ui.hurt_mark.bearing) < 0.2,
				label + ": the wound mark points at the attacker")
		if label == "struck":
			_check(fighter.swing_clock == 0.0 and fighter.reel_clock < 0.2, "the blow stops the swing and bats the sword aside")
		await _film(44)
		_check(keep.player.camera.rotation.length() < 0.01, label + ": the view settles")
		_check(keep.player.global_position.distance_to(side_step) < 0.6, label + ": the player keeps their footing")
		await _key(KEY_Q, false)

	keep.player.sway_enabled = false
	keep.player.jolt(Vector3.ONE)
	_check(keep.player.kick_speed == Vector3.ZERO, "turning off camera sway also stops hit shake")
	keep.player.sway_enabled = true

	foe.health = 5.0
	_stage(foe, Vector3(0, 0, 1.72))
	fighter.rest()
	await _ticks(30)
	clip = "death"
	shot = 0
	fighter.request("light")
	await _film(20)
	_check(foe.behavior == "dead" and keep.state.defeated.has(foe.id), "the killing blow counts at once")
	await _film(62)
	_check(not is_instance_valid(foe), "the fallen enemy breaks apart")
	_finish()

func _film(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
		if capture:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://impact/%s-%03d.png" % [clip, shot])
		shot += 1
