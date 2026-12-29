extends SceneTree

const Foley = preload("res://game/combat/foley.gd")
const Store = preload("res://game/persistence/checkpoints.gd")
const Barracks = preload("res://game/world/barracks.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var wind := Foley._draft()
	var pcm := wind.data
	if wind.loop_end != pcm.size() / 2 or wind.loop_mode != AudioStreamWAV.LOOP_FORWARD or pcm.decode_s16(0) != 0 or pcm.decode_s16(pcm.size() - 2) != 0:
		_fail("wind loop has an invalid seam")
		return
	for id in ["draft", "splash", "drip", "timber", "chain", "coal", "bell_1", "bell_2", "bell_3"]:
		var audio := wind if id == "draft" else Foley._effect(id)
		var buffer := audio.data
		var peak := 0
		for i in range(0, buffer.size(), 2):
			peak = maxi(peak, absi(buffer.decode_s16(i)))
		if peak == 0 or peak >= 32767:
			_fail("silent or clipped signal in " + id)
			return
		print("PASS  %s peak %d" % [id, peak])
	var store := Store.new("user://roll-%d.json" % OS.get_process_id())
	var state := Store.new_run(1)
	state.progress.tolls = 2
	state.visited.append_array(["gatehouse", "crossing", "belfry"])
	state.doors.append("barracks_gate")
	for solved in [false, true]:
		if store.write(state) != OK:
			_fail("could not save the roll")
			return
		state = store.read()
		var dungeon := Barracks.new()
		root.add_child(dungeon)
		dungeon.build(state)
		var roll := dungeon.bells
		if not solved:
			if roll.step != 2 or not roll.lamps[1].visible or roll.lamps[2].visible:
				_fail("partial roll missing")
				return
			for note: int in roll.order.slice(2):
				roll.ring("bell_%d" % note, state)
			if not roll.solved:
				_fail("resumed roll could not be finished")
				return
			print("PASS  resumed a half-finished roll")
		else:
			if not roll.solved or not roll.prize.available or roll.shutter.visible:
				_fail("unclaimed Bellheart did not survive a checkpoint")
				return
			print("PASS  unclaimed Bellheart restored behind open grille")
		dungeon.free()
	DirAccess.remove_absolute(store.path)
	quit()

func _fail(issue: String) -> void:
	printerr("FAIL  ", issue)
	quit(1)
