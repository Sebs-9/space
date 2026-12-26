extends RefCounted

# In-place radix-2 decimation in time. Vector2 stores real and imaginary parts.
static func transform(values: PackedVector2Array, inverse: bool = false) -> void:
	var count := values.size()
	assert(count > 0 and (count & (count - 1)) == 0)
	var reversed := 0
	for index in range(1, count):
		var bit := count >> 1
		while (reversed & bit) != 0:
			reversed ^= bit
			bit >>= 1
		reversed ^= bit
		if index < reversed:
			var value := values[index]
			values[index] = values[reversed]
			values[reversed] = value

	var width := 2
	while width <= count:
		var half := width >> 1
		for offset in half:
			var angle := (TAU if inverse else -TAU) * float(offset) / float(width)
			var twiddle := Vector2(cos(angle), sin(angle))
			for first in range(offset, count, width):
				var even := values[first]
				var odd := values[first + half]
				var rotated := Vector2(odd.x * twiddle.x - odd.y * twiddle.y,
					odd.x * twiddle.y + odd.y * twiddle.x)
				values[first] = even + rotated
				values[first + half] = even - rotated
		width <<= 1
	if inverse:
		for index in count:
			values[index] /= float(count)

static func inverse_square(spectrum: PackedVector2Array, size: int) -> PackedVector2Array:
	assert(spectrum.size() == size * size)
	var output := spectrum.duplicate()
	var line := PackedVector2Array()
	line.resize(size)
	for y in size:
		for x in size:
			line[x] = output[y * size + x]
		transform(line, true)
		for x in size:
			output[y * size + x] = line[x]
	for x in size:
		for y in size:
			line[y] = output[y * size + x]
		transform(line, true)
		for y in size:
			output[y * size + x] = line[y]
	return output
