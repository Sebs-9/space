extends Control

const COLD := Color("#86d7fa")
const LOCKED := Color("#8ef5cc")
var bins := PackedFloat32Array()
var confirmed := false

func display(spectrum: PackedFloat32Array, identified: bool) -> void:
	bins = spectrum
	confirmed = identified
	queue_redraw()

func _draw() -> void:
	var panel := Rect2(Vector2.ZERO, size)
	draw_rect(panel, Color(0.025, 0.06, 0.12, 0.92))
	var frame := panel.grow(-12.0)
	var font := ThemeDB.fallback_font
	draw_string(font, frame.position + Vector2(0, 14), "OPTICAL SPECTRUM", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COLD)
	var bottom := frame.end.y - 17.0
	var graph_height := bottom - frame.position.y - 25.0
	draw_line(Vector2(frame.position.x, bottom), Vector2(frame.end.x, bottom), COLD)
	var step := frame.size.x / 48.0
	for index in mini(bins.size(), 49):
		var x := frame.position.x + index * step
		var bar := clampf(bins[index] / 0.13, 0.0, 1.0) * graph_height
		var expected_bin := index == 12 or index == 22
		var color := LOCKED if expected_bin and confirmed else COLD
		draw_line(Vector2(x, bottom), Vector2(x, bottom - bar), color, 3.0 if expected_bin else 1.0)
	for peak in [12, 22]:
		draw_string(font, Vector2(frame.position.x + peak * step - 12.0, bottom + 15.0),
			"%d Hz" % (peak >> 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COLD)
