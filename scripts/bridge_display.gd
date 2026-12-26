extends Node2D

# A single instrument texture drives both the recessed console and its reflection.
const ICE := Color("#9cdef0")
const MILK := Color("#d6f7fa")
const DIM := Color("#386477")
const AMBER := Color("#ffc379")
const SIZE := Vector2i(1200, 180)

var velocity := 0
var distance := 0
var thrust := 0
var bearing := Vector2.ZERO
var version := 3

func update_data(speed: float, meters: float, throttle: float, aim: Vector2) -> void:
	var next := Vector3i(roundi(speed), roundi(meters), roundi(throttle * 100.0))
	var direction := aim.snapped(Vector2.ONE * 0.01)
	if Vector3i(velocity, distance, thrust) == next and direction == bearing:
		return
	velocity = next.x
	distance = next.y
	thrust = next.z
	bearing = direction
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#050c12"))
	for x in [0, 400, 800]:
		draw_rect(Rect2(x + 7, 6, 386, 168), Color("#0e222d"))
		draw_line(Vector2(x + 20, 48), Vector2(x + 377, 48), DIM, 2.0)
		for i in 3:
			draw_rect(Rect2(x + 315 + i * 21, 24, 13, 7), DIM if i == 2 else ICE)
	_text(26, 36, "01   /   KESTREL", 23, ICE)
	_text(24, 115, "%02d" % velocity, 68, MILK)
	_text(130, 112, "m/s", 27, ICE)
	for i in 28:
		var height := 18 if i % 5 == 0 else 10
		draw_rect(Rect2(26 + i * 12.5, 155 - height, 8, height), ICE if i * 62 < velocity * 28 else DIM)
	for i in 4:
		var x := 272 + (i % 2 * 2 - 1) * i * 18
		var y := 73 + i * 12
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 12), Vector2(x - 7, y + 8),
			Vector2(x, y + 4), Vector2(x + 7, y + 8)]), AMBER if i == 0 else DIM)
	_text(426, 36, "02   /   GATE RANGE", 23, AMBER)
	_text(427, 121, "%03d" % distance, 68, AMBER)
	_text(568, 118, "m", 27, AMBER)
	var center := Vector2(702, 109)
	for radius in [24, 49]:
		draw_arc(center, radius, 0, TAU, 48, DIM, 2.0, true)
	draw_line(center - Vector2(66, 0), center + Vector2(66, 0), DIM, 2)
	draw_line(center - Vector2(0, 51), center + Vector2(0, 51), DIM, 2)
	draw_circle(center + bearing.limit_length(1.0) * 45, 7, AMBER)
	_text(430, 154, "OBS 04    V%d   [F8]" % version, 20, ICE)
	_text(826, 36, "03   /   THRUST", 23, ICE)
	_text(826, 127, "%02d" % thrust, 62, MILK)
	_text(959, 122, "%", 27, ICE)
	for row in 2:
		for i in 12:
			var tint := AMBER if i >= 9 else ICE
			draw_rect(Rect2(1009 + i * 13, 73 + row * 40, 9, 29), tint if i * 100 < thrust * 12 else DIM)

func _text(x: int, y: int, value: String, size: int, tint: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)
