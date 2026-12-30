extends SceneTree
const Game = preload("res://game/keep.tscn")
const Store = preload("res://game/persistence/checkpoints.gd")
func _initialize():
 call_deferred("run")
func run():
 var game = Game.instantiate()
 game.store = Store.new("user://wall-check.json")
 root.add_child(game)
 game._start_new()
 var link: Dictionary = game.world.links.filter(func(item): return item.a == "gatehouse" and item.gate.is_empty())[0]
 var mid: Vector3 = (link.start + link.end) / 2.0
 var along: Vector3 = (link.end - link.start).normalized()
 var side := along.cross(Vector3.UP).normalized()
 game.player.place(Transform3D(Basis.IDENTITY, mid + Vector3.UP * 0.1))
 game.player.rotation.y = atan2(-side.x, -side.z)
 Input.action_press("move_forward")
 for i in 120:
  await physics_frame
 Input.action_release("move_forward")
 var offset: float = absf((game.player.global_position - mid).dot(side))
 print("Passage lateral offset ", offset)
 var result := offset < 1.0
 print("PASS passage wall blocks player" if result else "FAIL passage wall allowed passage")
 game.free()
 DirAccess.remove_absolute("user://wall-check.json")
 quit(0 if result else 1)
