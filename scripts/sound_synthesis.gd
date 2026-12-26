extends RefCounted

enum Cue { GATE, TRANSIT, ARRIVAL, ALLIED_FIRE, HOSTILE_FIRE, IMPACT, PHOTOID_INBOUND, PHOTOID_IMPACT, FOIL, LENS, ACK, CROSSING }
const Transit := preload("res://scripts/transit.gd")
const RATE := 24000
const LENGTHS := [6.0, Transit.DURATION, 1.25, 0.34, 0.47, 0.72, 1.65, 3.65, 7.1, 8.0, 0.62, Transit.LONG_CROSSING]

static func render(cue: int) -> AudioStreamWAV:
	var length: float = LENGTHS[cue]
	var loop := cue == Cue.GATE or cue == Cue.LENS
	var stereo := loop or cue in [Cue.TRANSIT, Cue.CROSSING, Cue.ARRIVAL, Cue.PHOTOID_INBOUND, Cue.PHOTOID_IMPACT, Cue.FOIL]
	var frames := roundi(length * RATE)
	var channels := 2 if stereo else 1
	var data := PackedByteArray()
	data.resize(frames * channels * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7389 + cue * 113
	var low := 0.0
	var mid := 0.0
	var air := 0.0
	for frame in frames:
		var t := float(frame) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.035)
		mid = lerpf(mid, noise, 0.16)
		air = lerpf(air, noise, 0.56)
		var raw := _signal(cue, t, Vector3(low * 5.0, (mid - low) * 3.0, air - mid))
		var fade := 1.0 if loop else smoothstep(0.0, 0.004, t) * (1.0 - smoothstep(length - 0.08, length, t))
		var side := 0.0
		if stereo:
			side = 0.065 * _tone(t, 123.0) * _tone(t, 2.0 / length)
		if cue == Cue.CROSSING:
			side = 0.072 * _tone(t, 165.0, 5.5) * sin(TAU * t / length)
		data.encode_s16(frame * channels * 2, _pcm((raw - side) * fade))
		if stereo:
			data.encode_s16((frame * channels + 1) * 2, _pcm((raw + side) * fade))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = stereo
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = frames
	return stream

static func _signal(cue: int, t: float, noise: Vector3) -> float:
	match cue:
		Cue.GATE:
			var sway := 0.74 + 0.22 * _tone(t, 0.5) + 0.07 * _tone(t, 5.0 / 6.0)
			return sway * (0.30 * _tone(t, 42.0) + 0.19 * _tone(t, 63.0) + 0.11 * _tone(t, 112.0)
				+ 0.045 * _tone(t, 169.0 + 1.0 / 6.0) + 0.035 * _tone(t, 271.0))
		Cue.TRANSIT:
			var swell := smoothstep(0.04, 0.69, t)
			var compression := 1.0 - 0.90 * exp(-pow((t - 1.78) / 0.17, 2.0))
			var release := 1.0 - smoothstep(2.48, 3.45, t)
			var strain := _tone(t, 77.0, 22.0) * _tone(t, 5.0) + 0.44 * _tone(t, 210.0, 16.0)
			return swell * compression * release * (0.33 * _tone(t, 39.0, 6.0)
				+ 0.19 * strain + 0.20 * noise.x + 0.25 * noise.y + 0.11 * noise.z)
		Cue.CROSSING:
			# Gate harmonics rise into a brief pressure drop at the sector swap.
			# The descending tail settles into D under the next music cue.
			var phase := t / Transit.LONG_CROSSING
			var lift := smoothstep(0.0, 0.27, phase) * (1.0 - smoothstep(0.39, 0.525, phase))
			var settle := smoothstep(0.52, 0.66, phase) * (1.0 - smoothstep(0.76, 1.0, phase))
			var rise := 0.35 * _tone(t, 42.0, 5.2) + 0.15 * _tone(t, 84.0, 10.45) + 0.11 * _tone(t, 126.1, 15.6)
			var tail := 0.34 * _tone(t, 73.4) + 0.16 * _tone(t, 110.0) + 0.11 * _tone(t, 260.0, -11.7)
			var wave := (noise.x * 0.14 + noise.y * 0.085 + noise.z * 0.052) * (0.83 + 0.17 * _tone(t, 1.1, 0.49))
			return (rise + wave) * lift + (tail + wave) * settle
		Cue.ARRIVAL:
			return _thump(t, 48.0, 6.2) * 0.72 + noise.y * exp(-t * 5.5) * 0.30
		Cue.ALLIED_FIRE:
			var snap := (noise.z * 1.30 + noise.y * 0.53) * exp(-t * 94.0)
			var coil := (_tone(t, 350.0, -461.0) + 0.37 * _tone(t, 592.0, -886.0)) * exp(-t * 29.0)
			return snap * 0.54 + coil * 0.34 + _thump(t, 94.0, 18.0) * 0.42 + noise.y * exp(-t * 12.0) * 0.21
		Cue.HOSTILE_FIRE:
			var snap := (noise.y * 0.74 + noise.z) * exp(-t * 78.0)
			var actuator := maxf(0.0, t - 0.038)
			var recoil := (_thump(actuator, 81.0, 15.0) + 0.23 * _tone(actuator, 408.0, -186.0) * exp(-actuator * 19.0))
			var scrape := noise.y * exp(-t * 9.7) * (0.52 + 0.48 * _tone(t, 44.0, -7.0))
			return 0.57 * snap + 0.25 * _thump(t, 57.0, 11.0) + recoil * smoothstep(0.038, 0.048, t) * 0.36 + scrape * 0.21
		Cue.IMPACT:
			var shock := (noise.z * 0.88 + noise.y * 0.56) * exp(-t * 61.0)
			var hull := _tone(t, 193.0, -54.0) + 0.46 * _tone(t, 359.0) + 0.25 * _tone(t, 518.0)
			var fragments := exp(-pow((t - 0.064) / 0.016, 2.0)) + 0.49 * exp(-pow((t - 0.114) / 0.013, 2.0))
			return (0.50 * _thump(t, 62.0, 8.6) + 0.22 * hull * exp(-t * 12.8) + 0.55 * shock
				+ 0.34 * (noise.z + noise.y * 0.36) * fragments)
		Cue.PHOTOID_INBOUND:
			var gap := 1.0 - smoothstep(1.47, 1.60, t)
			return smoothstep(0.02, 1.42, t) * gap * (0.25 * _tone(t, 94.0, 104.0) + 0.17 * _tone(t, 206.0, 140.0) + 0.26 * noise.y)
		Cue.PHOTOID_IMPACT:
			var fracture := noise.z * exp(-t * 27.0) + 0.35 * _tone(t, 361.0, -45.0) * exp(-t * 8.0)
			return 0.62 * _thump(t, 36.0, 2.1) + 0.37 * fracture + 0.28 * noise.x * exp(-t * 0.92)
		Cue.FOIL:
			var fold := smoothstep(0.02, 0.29, t) * (1.0 - smoothstep(5.1, 7.0, t))
			var tearing := noise.y * (0.47 + 0.31 * _tone(t, 3.0, 0.44))
			return fold * (0.24 * _tone(t, 71.0, -3.3) + 0.13 * _tone(t, 148.0, -7.0)
				+ 0.24 * tearing + 0.19 * noise.z) + 0.34 * _thump(t, 48.0, 3.2)
		Cue.LENS:
			var breath := 0.68 + 0.22 * _tone(t, 0.375)
			return breath * (0.27 * _tone(t, 37.0) + 0.15 * _tone(t, 55.125) + 0.14 * _tone(t, 83.0) + 0.095 * _tone(t, 111.5))
		Cue.ACK:
			return 0.23 * _tone(t, 516.0) * exp(-t * 8.0) + 0.14 * _tone(t, 772.0) * smoothstep(0.10, 0.13, t) * exp(-t * 4.0)
	return 0.0

static func _thump(t: float, frequency: float, decay: float) -> float:
	return sin(TAU * (frequency * t + 29.0 * (1.0 - exp(-t * 7.0)) / 7.0)) * exp(-t * decay)

static func _tone(t: float, frequency: float, glide: float = 0.0) -> float:
	return sin(TAU * (frequency * t + glide * t * t))

static func _pcm(sample: float) -> int:
	return roundi(clampf(sample / (1.0 + absf(sample) * 0.40), -1.0, 1.0) * 26000.0)
