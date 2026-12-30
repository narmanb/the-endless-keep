extends RefCounted

const WRIST := Vector3(0, -0.14, -0.028)
const FOREARM := 0.35
const UPPER_ARM := 0.34
const SHOULDER := Vector3(0.25, -0.30, -0.08)

# Solve the elbow in camera space. The wrist stays on the grip and the
# off-screen shoulder can follow lowered poses without stretching the cuff.
static func sleeve(pose: Transform3D) -> Transform3D:
	var wrist := pose * WRIST
	var toward := SHOULDER - wrist
	var axis := toward.normalized()
	var distance := clampf(toward.length(), 0.02, UPPER_ARM + FOREARM - 0.01)
	var along := (distance * distance + FOREARM * FOREARM - UPPER_ARM * UPPER_ARM) / (2.0 * distance)
	var bend := Vector3(0.44, -1, 0).slide(axis).normalized()
	var elbow := wrist + axis * along + bend * sqrt(maxf(0.0, FOREARM * FOREARM - along * along))
	var arm := wrist - elbow
	var right := arm.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(right, arm, right.cross(arm).normalized()), elbow)

# Camera space. Aim the point first, then align the sharp edge with the cut.
static func _pose(hand: Vector3, point: Vector3, edge: Vector3) -> Transform3D:
	var axis := point.normalized()
	var face := edge.cross(axis).normalized()
	return Transform3D(Basis(axis.cross(face), axis, face), hand)

static func carry(pitch: float, sway: Vector3) -> Transform3D:
	var down := clampf(-pitch, -0.45, 1.05)
	var hand := Vector3(0.505, -0.53 + down * 0.245, -0.56 - down * 0.05) - sway * 0.58
	var point := Vector3(-0.02, 1.0, -0.12 - down * 0.10) + sway * 0.55
	return _pose(hand, point, Vector3(-0.68, 0, -0.74))

static func slash(rest: Transform3D, time: float, impact: float, duration: float, heavy: bool) -> Transform3D:
	# The wrist and point travel on concentric arcs. Neither stops at impact.
	var half_cut := 0.215 if heavy else 0.17
	var start := impact - half_cut
	var finish := impact + half_cut
	if time < start:
		return rest.interpolate_with(_cut(1.0, heavy), smoothstep(0, start, time))
	if time < finish:
		var phase := smoothstep(start, finish, time)
		return _cut(1.0 - 2.0 * phase, heavy)
	# Recover below the frame. Lifting the sword straight back along the cut
	# would show the flat of the blade moving backwards across the target.
	var low := _pose(Vector3(0.31, -0.55, -0.51), Vector3(0.34, -0.24, -0.92), Vector3(-1, 0, -0.25))
	var t := (time - finish) / (duration - finish)
	if t < 0.40:
		return _cut(-1.0, heavy).interpolate_with(low, smoothstep(0, 0.40, t))
	return low.interpolate_with(rest, smoothstep(0.40, 1.0, t))

# The answering cut. It climbs back along the same arc and ends near the carry.
static func backhand(rest: Transform3D, time: float, impact: float, duration: float) -> Transform3D:
	var half_cut := 0.17
	var start := impact - half_cut
	var finish := impact + half_cut
	if time < start:
		var low := _pose(Vector3(0.31, -0.55, -0.51), Vector3(0.34, -0.24, -0.92), Vector3(-1, 0, -0.25))
		var t := time / start
		if t < 0.45:
			return rest.interpolate_with(low, smoothstep(0, 0.45, t))
		return low.interpolate_with(_cut(-1.0, false), smoothstep(0.45, 1.0, t))
	if time < finish:
		return _cut(-1.0 + 2.0 * smoothstep(start, finish, time), false)
	return _cut(1.0, false).interpolate_with(rest, smoothstep(finish, duration * 0.94, time))

static func _cut(phase: float, heavy: bool) -> Transform3D:
	var incline := 0.83 if heavy else 0.64
	var across := Vector3(cos(incline), sin(incline), 0)
	var lift := Vector3(-across.y, across.x, 0)
	var angle := phase * (1.40 if phase > 0.0 else 1.69)
	var hand := Vector3(0.23, -0.285, -0.43) + across * (0.45 * sin(angle))
	hand.y += 0.09 * maxf(-phase, 0.0)
	hand.z -= (0.37 if heavy else 0.32) * cos(angle)
	var point := across * sin(angle) + Vector3.FORWARD * cos(angle) + lift * 0.69
	var edge := -across * cos(angle) + Vector3.FORWARD * sin(angle)
	return _pose(hand, point, edge)

static func thrust(rest: Transform3D, time: float, impact: float, duration: float) -> Transform3D:
	var ready := _pose(Vector3(0.38, -0.37, -0.44), Vector3(-0.21, 0.16, -1), Vector3(-0.75, -0.65, 0))
	var extended := _pose(Vector3(0.17, -0.23, -0.78), Vector3(-0.134, 0.181, -1), Vector3(-0.75, -0.65, 0))
	var draw := impact * 0.44
	if time < draw:
		return rest.interpolate_with(ready, smoothstep(0, draw, time))
	if time < impact:
		return ready.interpolate_with(extended, smoothstep(draw, impact, time))
	# Withdraw point-first with a stable guard, then rotate back to carry.
	var retract := (time - impact) / (duration - impact)
	if retract < 0.5:
		return extended.interpolate_with(ready, smoothstep(0, 0.5, retract))
	return ready.interpolate_with(rest, smoothstep(0.5, 1.0, retract))

# Struck mid-swing. The sword is batted down and out, then gathered back in.
static func reel(rest: Transform3D, from: Transform3D, t: float, power: float) -> Transform3D:
	var turn := Basis(Vector3.BACK, -0.62 * power) * Basis(Vector3.RIGHT, 0.34 * power)
	var thrown := Transform3D(turn * from.basis, from.origin.lerp(rest.origin, 0.45)
		+ Vector3(0.10, -0.17, 0.05) * power)
	if t < 0.22:
		return from.interpolate_with(thrown, 1.0 - pow(1.0 - t / 0.22, 2.0))
	return thrown.interpolate_with(rest, smoothstep(0.22, 1.0, t))
