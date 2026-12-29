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
}
static var bank := {}

func play_effect(id: String, world_position: Variant = null) -> void:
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
	voice.volume_db = -10.0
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
	for i in length:
		var t := float(i) / RATE
		var progress := float(i) / length
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.47)
		var envelope := smoothstep(0.0, 0.027, progress) * pow(1.0 - progress, 2.4)
		var resonance := sin(TAU * float(values[3]) * t * (1.0 - 0.25 * progress))
		var signal_value := envelope * (smoothed * float(values[1]) + resonance * float(values[2]))
		samples.encode_s16(i * 2, int(clampf(signal_value, -1.0, 1.0) * 32767.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = samples
	return sound
