extends RefCounted

const Fourier = preload("res://scripts/fourier.gd")
const SIZE := 64
const INTERVAL := 0.075
const MODES := ["FLAT", "FFT DISPLACEMENT", "FFT DISPLACEMENT + NORMALS"]
# Wave number (x,y), height amplitude, angular frequency.
const WAVES := [
	Vector4(3, 1, 0.81, 1.21), Vector4(1, 4, 0.64, -0.91),
	Vector4(5, -2, 0.42, 1.84), Vector4(2, 6, 0.26, 2.24),
	Vector4(7, 3, 0.22, -1.94), Vector4(8, -4, 0.16, 2.64),
]
var mode := 2
var texture: ImageTexture
var _time := 0.0
var _remaining := 0.0

func advance(delta: float) -> void:
	_time += delta
	_remaining -= delta
	if _remaining > 0.0 or mode == 0:
		return
	_remaining = INTERVAL
	var spectrum := PackedVector2Array()
	spectrum.resize(SIZE * SIZE)
	for wave: Vector4 in WAVES:
		var x := int(wave.x)
		var y := int(wave.y)
		var phase := wave.w * _time
		var coefficient := Vector2(cos(phase), sin(phase)) * (0.5 * SIZE * SIZE * wave.z)
		spectrum[posmod(y, SIZE) * SIZE + posmod(x, SIZE)] = coefficient
		spectrum[posmod(-y, SIZE) * SIZE + posmod(-x, SIZE)] = Vector2(coefficient.x, -coefficient.y)
	var samples := Fourier.inverse_square(spectrum, SIZE)
	var heights := PackedFloat32Array()
	heights.resize(samples.size())
	for index in samples.size():
		heights[index] = samples[index].x
	var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RF, heights.to_byte_array())
	if texture == null:
		texture = ImageTexture.create_from_image(image)
	else:
		texture.update(image)
