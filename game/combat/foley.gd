extends Node

# Short synthesized effects use filtered noise and a decaying impact envelope.
# No recording or music is included.
const RATE := 22050
const EFFECTS := {
	"swing": [0.19, 0.58, 0.05, 0.0],
	"hit": [0.20, 0.48, 0.45, 96.0],
	"guard": [0.24, 0.36, 0.31, 625.0],
	"parry": [0.37, 0.26, 0.40, 1127.0],
	"hurt": [0.23, 0.16, 0.48, 72.0],
	"tell": [0.28, 0.31, 0.36, 173.0],
	"cast": [0.48, 0.15, 0.37, 419.0],
	"heal": [0.41, 0.04, 0.38, 697.0],
	"trap": [0.39, 0.49, 0.46, 57.0],
	"splash": [0.48, 0.61, 0.06, 213.0],
	"drip": [0.83, 0.025, 0.41, 836.0],
	"timber": [1.55, 0.08, 0.32, 83.0],
	"chain": [1.31, 0.11, 0.19, 589.0],
	"coal": [0.26, 0.4, 0.05, 67.0],
	"bell_1": [2.8, 0.04, 0.54, 137.0],
	"bell_2": [2.6, 0.04, 0.54, 216.0],
	"bell_3": [2.4, 0.04, 0.54, 305.0],
}
static var bank := {}
var draft: AudioStreamPlayer
var interval := 1.0
var random := RandomNumberGenerator.new()

func _exit_tree() -> void:
	for voice in get_children():
		voice.stop()

func start_air(seed_value: int) -> void:
	random.seed = seed_value
	if DisplayServer.get_name() == "headless":
		return
	if not bank.has("draft"):
		bank.draft = _draft()
	draft = AudioStreamPlayer.new()
	add_child(draft)
	draft.stream = bank.draft
	draft.volume_db = -32.0

func atmosphere(delta: float, room: String, center: Vector3) -> void:
	if not draft:
		return
	# Title and checkpoint rebuilds can create the arena before it can process.
	# Start the loop when the player actually enters the active world.
	if not draft.playing:
		draft.play()
	var exposed := room in ["cistern", "watch_post", "belfry", "font", "nave", "apse"]
	var level := -15.0 if exposed else (-29.0 if room == "hearth" else -22.0)
	draft.volume_db = move_toward(draft.volume_db, level, delta * 5.0)
	interval -= delta
	if interval > 0.0 or room.is_empty():
		return
	var accent: String = {
		"cistern": "drip", "font": "drip", "nave": "drip", "apse": "drip", "cells": "drip", "hoist": "chain", "belfry": "chain",
		"gatehouse": "chain", "hearth": "coal", "watch_post": "coal", "cache": "coal",
	}.get(room, "timber")
	interval = random.randf_range(3.4, 8.6) if accent != "coal" else random.randf_range(0.82, 3.5)
	var source := center + Vector3(random.randf_range(-1.8, 1.8), 2.6, random.randf_range(-1.8, 1.8))
	play_effect(accent, source, -21.0, random.randf_range(0.79, 1.19))


func play_effect(id: String, world_position: Variant = null, level := -10.0, pitch := 1.0) -> void:
	if not bank.has(id):
		bank[id] = _effect(id)
	if DisplayServer.get_name() == "headless":
		return
	var voice: Node
	if world_position is Vector3:
		var positional := AudioStreamPlayer3D.new()
		positional.max_distance = 15.0
		positional.unit_size = 3.0
		add_child(positional)
		positional.global_position = world_position
		voice = positional
	else:
		voice = AudioStreamPlayer.new()
		add_child(voice)
	voice.stream = bank[id]
	voice.volume_db = level
	voice.pitch_scale = pitch
	voice.finished.connect(voice.queue_free)
	voice.play()

static func _effect(id: String) -> AudioStreamWAV:
	var values: Array = EFFECTS[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var samples := PackedByteArray()
	var length := int(values[0] * RATE)
	samples.resize(length * 2)
	var smoothed := 0.0
	var bell := id.begins_with("bell_")
	for i in length:
		var t := float(i) / RATE
		var progress := float(i) / length
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.47)
		var envelope := smoothstep(0.0, 0.027, progress) * pow(1.0 - progress, 2.4)
		var resonance := sin(TAU * float(values[3]) * t * (1.0 - 0.25 * progress))
		if bell:
			# The clapper attack fades before the detuned modes of the bronze.
			var phase := TAU * float(values[3]) * t
			envelope = smoothstep(0.0, 0.009, t) * pow(1.0 - progress, 2.2)
			resonance = 0.67 * sin(phase) + 0.31 * sin(phase * 2.016) + 0.19 * sin(phase * 2.73) * exp(-3.0 * t)
			smoothed *= exp(-17.0 * t)
		var signal_value := envelope * (smoothed * float(values[1]) + resonance * float(values[2]))
		samples.encode_s16(i * 2, int(clampf(signal_value, -1.0, 1.0) * 32767.0))
	return _pcm(samples, RATE)

# Two low-pass bands and a slow gust envelope. Fade both ends to zero at
# the loop seam and share the resulting mono buffer across expeditions.
static func _draft() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 83117
	var rate := 11025
	var length := rate * 13
	var samples := PackedByteArray()
	samples.resize(length * 2)
	var low := 0.0
	var high := 0.0
	for i in length:
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.041)
		high = lerpf(high, noise, 0.19)
		var t := float(i) / rate
		var gust := 0.66 + 0.19 * sin(1.65 * t) + 0.12 * sin(3.72 * t)
		var fade := smoothstep(0, 0.55, minf(t, 13.0 - t))
		var air := (low * 1.64 + (high - low) * 0.22) * gust * fade
		samples.encode_s16(2 * i, int(clampf(air, -1.0, 1.0) * 32767.0))
	var wind := _pcm(samples, rate)
	wind.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wind.loop_end = length
	return wind

static func _pcm(samples: PackedByteArray, rate: int) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = samples
	return sound
