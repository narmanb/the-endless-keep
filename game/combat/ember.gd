extends Node3D

# A slow, visible bolt. Guard it, step past it, or turn it back with a
# perfect guard. The Kingsbrand throws the same bolt the other way.
const Models = preload("res://game/art/combat_models.gd")
const Creature = preload("res://game/combat/creature.gd")

var arena: Node3D
var caster: Node3D
var velocity := Vector3.ZERO
var damage := 18.0
var hostile := true
var life := 4.0
var clock := 0.0
var core: Node3D

func _ready() -> void:
	core = Models.pivot(self, Vector3.ZERO)
	var hue := Models.MOON if damage < 17.0 or not hostile else Models.FIRE
	Models.box(core, Vector3.ZERO, Vector3.ONE * 0.19, hue, PI / 4)
	Models.box(core, Vector3.ZERO, Vector3.ONE * 0.13, Color("#fff4d8"))
	for i in 3:
		Models.box(core, Vector3(0, 0, 0.15 + i * 0.13), Vector3.ONE * (0.13 - i * 0.034), hue, i * 0.5)
	_face()

func _face() -> void:
	if velocity.length_squared() > 0.01:
		look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.95 else Vector3.RIGHT)

func _physics_process(delta: float) -> void:
	life -= delta
	clock += delta
	core.rotation.z = floorf(clock * 12.0) * 0.7
	core.scale = Vector3.ONE * (1.12 if int(clock * 12.0) % 2 else 0.92)
	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [arena.explorer.get_rid()])
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if life <= 0.0 or not wall.is_empty():
		_burst(wall.get("position", from))
		return
	global_position = to
	if hostile:
		var offset: Vector3 = arena.explorer.global_position - to
		var height := -offset.y
		offset.y = 0.0
		if offset.length() < 0.44 and height > 0.0 and height < 1.85 and arena.fighter.dodge_time <= 0.08:
			# A perfect guard calls rebound(), which sends the bolt home.
			arena.fighter.receive(damage, to - velocity.normalized(), self)
			if hostile:
				_burst(to)
		return
	for foe in arena.creatures.duplicate():
		if not is_instance_valid(foe) or foe.behavior == "dead":
			continue
		var gap: Vector3 = foe.global_position - to
		var height := -gap.y
		gap.y = 0.0
		if gap.length() < foe.radius + 0.24 and height > 0.0 and height < 1.95 * foe.stats.size:
			var away := Vector3(velocity.x, 0, velocity.z).normalized()
			arena.tracked = foe
			foe.damage(damage, not foe.poised(), away * 2.4)
			arena.sound.play_effect("cut", to, -4.0, 1.2)
			arena.impact.strike(to, away, "bolt", false)
			queue_free()
			return

func _burst(at: Vector3) -> void:
	arena.impact.strike(at, velocity.normalized(), "bolt" if damage < 17.0 or not hostile else "steel", false)
	queue_free()

# fighter.receive() treats the bolt as its attacker.
func stagger(_duration: float) -> void:
	pass

func rebound(away: Vector3) -> void:
	hostile = false
	damage = 42.0
	life = 3.0
	var heading := away.normalized()
	if is_instance_valid(caster) and caster.behavior != "dead":
		heading = global_position.direction_to(caster.point())
	velocity = heading * 13.0
	_face()
