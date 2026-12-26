extends RefCounted

# Radio and hull-transmitted combat cues. Render once, then spatialize at the
# muzzle, closest point of approach, or contact point in the game world.
enum Cue { RAIL, SALVO, PASS, ARMOR, FIELD }
const RATE := 32000
const LENGTH := [0.93, 1.06, 0.53, 1.34, 1.16]
const TRIM_DB := [-8.5, -8.0, -10.0, -6.5, -7.0]

static func render(cue: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 73109 + cue * 337
	var duration: float = LENGTH[cue]
	var data := PackedByteArray()
	data.resize(roundi(duration * RATE) * 2)
	# Short, unequal delay lines give metal a diffuse tail without a periodic echo.
	var memory := PackedFloat32Array()
	memory.resize(4096)
	var rumble := 0.0
	var body := 0.0
	var air := 0.0
	var tail := 0.0
	for i in data.size() / 2:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		rumble += 0.019 * (noise - rumble)
		body += 0.091 * (noise - body)
		air += 0.52 * (noise - air)
		var bands := Vector3(8.0 * rumble, 4.0 * (body - rumble), 1.8 * (air - body))
		var dry := _voice(cue, t, bands)
		var reflection := memory[(i - 1079) & 4095] * 0.48 + memory[(i - 1997) & 4095] * 0.32 \
			- memory[(i - 3121) & 4095] * 0.36
		tail += 0.38 * (reflection - tail)
		memory[i & 4095] = dry + tail * 0.66
		var envelope := smoothstep(0.0, 0.0012, t) * (1.0 - smoothstep(duration * 0.76, duration, t))
		var sample := tanh((dry + tail * 0.57) * 1.65) * envelope
		data.encode_s16(i * 2, roundi(sample * 29000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream

static func _voice(cue: int, t: float, n: Vector3) -> float:
	match cue:
		Cue.RAIL:
			var arc := (n.z + 0.56 * n.y) * exp(-t * 95.0)
			arc += 0.39 * _drop(t, 306.0, 1360.0, 64.0) * exp(-t * 27.0)
			var kick := _drop(t, 72.0, 215.0, 59.0) * exp(-t * 16.0)
			var latch := maxf(0.0, t - 0.086)
			var breech := (0.32 * n.y + 0.17 * sin(latch * TAU * 872.0)) * _attack(latch, 54.0)
			return arc + kick * 0.82 + breech + (0.28 * n.x + 0.21 * n.y) * exp(-t * 9.6)
		Cue.SALVO:
			var pressure := _drop(t, 46.0, 105.0, 31.0) * exp(-t * 8.3)
			var crack := (n.y + 0.48 * n.z) * exp(-t * 46.0)
			var plasma := _drop(t, 122.0, 375.0, 13.0) * (0.27 + 0.14 * n.y) * exp(-t * 12.0)
			return pressure + crack + plasma + 0.50 * n.x * exp(-t * 5.1)
		Cue.PASS:
			var x := t - 0.117
			var rush := 1.0 / (1.0 + x * x * 320.0)
			return rush * (0.44 * n.y + 0.17 * n.z + 0.40 * n.x + 0.24 * _drop(t, 126.0, 941.0, 9.0))
		Cue.ARMOR, Cue.FIELD:
			var armor := cue == Cue.ARMOR
			var shock := (0.82 * n.y + 0.76 * n.z) * exp(-t * 72.0)
			var crush := (n.x * 0.68 + n.y * 0.44) * exp(-t * 4.8)
			var resonance := _drop(t, 49.0 if armor else 58.0, 94.0, 36.0) * exp(-t * 6.9)
			var shell := 0.0
			if armor:
				shell = (0.25 * sin(t * TAU * 157.0) + 0.12 * sin(t * TAU * 482.0)
					+ 0.08 * sin(t * TAU * 1035.0)) * exp(-t * 6.5)
				shell += (0.32 * n.z + 0.18 * n.y) * (_attack(t - 0.057, 39.0)
					+ 0.7 * _attack(t - 0.126, 34.0) + 0.46 * _attack(t - 0.229, 48.0))
			else:
				shell = 0.37 * _drop(t, 96.0, 508.0, 21.0) * exp(-t * 7.0)
				shell += 0.23 * n.y * sin(t * TAU * 34.0) * exp(-t * 6.6)
			return shock + crush + 0.86 * resonance + shell
	return 0.0

static func _drop(t: float, base: float, span: float, fall: float) -> float:
	return sin(TAU * (base * t + span * (1.0 - exp(-t * fall)) / fall))

static func _attack(t: float, decay: float) -> float:
	return 0.0 if t < 0.0 else smoothstep(0.0, 0.002, t) * exp(-decay * t)
