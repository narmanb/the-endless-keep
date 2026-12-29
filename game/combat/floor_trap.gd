extends Node3D

const Models = preload("res://game/art/combat_models.gd")

var arena: Node3D
var cycle := "ready"
var clock := 0.0
var spikes := Node3D.new()
var strips: Array[MeshInstance3D] = []

func _ready() -> void:
	Models.box(self, Vector3.ZERO, Vector3(2.34, 0.052, 1.48), Models.IRON)
	add_child(spikes)
	for i in 7:
		var x := (i - 3) * 0.30
		strips.append(Models.box(self, Vector3(x, 0.03, 0), Vector3(0.069, 0.042, 1.37), Models.GOLD))
		for z in [-0.49, 0.0, 0.49]:
			Models.taper(spikes, Vector3(x, 0.43, z), 0.082, 0.0, 0.87, Models.EDGE, 4)
	spikes.hide()

func _physics_process(delta: float) -> void:
	clock = maxf(0.0, clock - delta)
	match cycle:
		"ready":
			if _contains(arena.explorer.global_position) or arena.creatures.any(func(foe): return _contains(foe.global_position)):
				cycle = "warning"
				clock = 0.68
				arena.sound.play_effect("tell", global_position)
		"warning":
			for strip in strips:
				strip.material_override.albedo_color = Models.FIRE if int(clock * 12.0) % 2 == 0 else Models.IRON
			if clock == 0.0:
				cycle = "active"
				clock = 0.27
				spikes.show()
				arena.sound.play_effect("trap", global_position)
				if _contains(arena.explorer.global_position):
					arena.fighter.receive(28.0, global_position)
				for foe in arena.creatures.duplicate():
					if _contains(foe.global_position):
						foe.damage(44.0, true)
		"active":
			if clock == 0.0:
				cycle = "cooldown"
				clock = 2.15
				spikes.hide()
				for strip in strips:
					strip.material_override.albedo_color = Models.IRON
		"cooldown":
			if clock == 0.0:
				cycle = "ready"
				for strip in strips:
					strip.material_override.albedo_color = Models.GOLD

func _contains(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < 1.16 and absf(local.z) < 0.73 and absf(local.y) < 0.64
