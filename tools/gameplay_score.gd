extends SceneTree
## Generate the three original gameplay loops as PCM WAV files for Vorbis encoding.

const RATE := 32000
const BAR := 4.4
const LENGTH := BAR * 4.0
const FRAMES := int(LENGTH * RATE)
const NAMES := ["voyage", "contact", "anomaly"]
const PROGRESSIONS := [
	[[38, 50, 57, 64], [33, 52, 59, 62], [31, 50, 55, 62], [36, 48, 55, 59]],
	[[35, 47, 50, 54], [31, 43, 50, 54], [37, 49, 52, 57], [33, 45, 52, 55]],
	[[37, 49, 56, 64], [34, 46, 57, 61], [36, 48, 55, 63], [32, 44, 51, 61]],
]
const VOYAGE_PHRASE := [69, 74, 71, 66, 67, 71, 67, 64]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not DirAccess.dir_exists_absolute(args[0]):
		push_error("Pass an existing output directory after --.")
		quit(1)
		return
	for track in NAMES.size():
		var result := _render(track).save_to_wav(args[0].path_join(NAMES[track] + ".wav"))
		if result != OK:
			push_error("Could not save " + NAMES[track])
			quit(1)
			return
	quit()

func _render(track: int) -> AudioStreamWAV:
	var mix := PackedVector2Array()
	mix.resize(FRAMES)
	for bar in 4:
		var chord: Array = PROGRESSIONS[track][bar]
		for voice in chord.size():
			var pan := [-0.16, -0.49, 0.49, 0.24]
			_add_note(mix, bar * BAR - 0.65 + voice * 0.13, BAR + 1.85, chord[voice],
				0.118 if voice == 0 else 0.077, pan[voice], track)
		match track:
			0:
				_add_note(mix, bar * BAR + 0.9, 3.6, VOYAGE_PHRASE[bar * 2], 0.048, -0.31, 3)
				_add_note(mix, bar * BAR + 2.55, 3.0, VOYAGE_PHRASE[bar * 2 + 1], 0.039, 0.33, 3)
			1:
				for beat: float in [0.0, 0.66, 1.76, 2.42, 3.30]:
					_add_note(mix, bar * BAR + beat, 0.68, chord[0] + 12, 0.086, 0.12, 4)
				_add_note(mix, bar * BAR + 2.11, 2.1, chord[2] + 12, 0.035, -0.42, 3)
			2:
				_add_note(mix, bar * BAR + 0.78, 5.2, chord[2] + 12, 0.055, -0.35, 3)
				_add_note(mix, bar * BAR + 2.85, 3.3, chord[3] + 12, 0.032, 0.44, 3)
	var byte_data := PackedByteArray()
	byte_data.resize(FRAMES * 4)
	var peak := 0.0
	for sample in mix:
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	var gain := 21000.0 / maxf(peak, 0.001)
	for frame in FRAMES:
		byte_data.encode_s16(frame * 4, roundi(mix[frame].x * gain))
		byte_data.encode_s16(frame * 4 + 2, roundi(mix[frame].y * gain))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = true
	stream.data = byte_data
	return stream

func _add_note(mix: PackedVector2Array, start: float, length: float, midi: int, gain: float, pan: float, voice: int) -> void:
	var first := roundi(start * RATE)
	var frequency := 440.0 * pow(2.0, (midi - 69.0) / 12.0)
	var stereo := Vector2(sqrt((1.0 - pan) * 0.5), sqrt((1.0 + pan) * 0.5)) * gain
	for frame in roundi(length * RATE):
		var t := float(frame) / RATE
		var phase := TAU * frequency * t
		var swell := smoothstep(0.0, 1.2, t) * (1.0 - smoothstep(length - 1.65, length, t))
		var sample := 0.0
		match voice:
			0:
				sample = swell * (0.55 * sin(phase + 0.22 * sin(t * 2.7))
					+ 0.31 * sin(phase * 1.004) + 0.14 * sin(phase * 2.003))
			1:
				sample = swell * (0.61 * sin(phase) + 0.21 * sin(phase * 1.99) + 0.14 * sin(phase * 3.02))
			2:
				sample = swell * (0.56 * sin(phase) + 0.27 * sin(phase * 2.0) + 0.17 * sin(phase * 3.0))
			3:
				var bell := smoothstep(0.0, 0.039, t) * exp(-t * 1.2) * (1.0 - smoothstep(length - 0.9, length, t))
				sample = bell * (0.64 * sin(phase) + 0.21 * sin(phase * 2.0) + 0.15 * sin(phase * 3.32))
			4:
				var rhythm := smoothstep(0.0, 0.019, t) * exp(-t * 8.0) * (1.0 - smoothstep(0.47, 0.68, t))
				sample = rhythm * (0.59 * sin(phase + 4.3 * (1.0 - exp(-t * 7.0))) + 0.16 * sin(phase * 2.42))
		mix[posmod(first + frame, FRAMES)] += stereo * sample
