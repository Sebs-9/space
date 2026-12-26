extends CanvasLayer

const SpectrumView = preload("res://scripts/spectrum_view.gd")
const CONTROLS := (
	"W/S throttle   A/D yaw   ↑/↓ pitch   Q/Z roll   Shift boost   RMB orbit   Wheel zoom   C tactical\n"
	+ "G autopilot   E transit   Space effects   F2 asteroid mode   F3 volume quality   F4 gate waves   F5 film lighting   H HUD   R restart\n"
	+ "1 Photoid   2 Dual-vector foil   3 Black hole   F transmit   Backspace return   F6 music on/off   F7 track   F8 view version   N story"
)

var _container := Control.new()
var _spectrum := SpectrumView.new()
var _position_readout: Label
var _title: Label
var _mission: Label
var _prompt: Label
var _flight: Label
var _metrics: Label
var _controls: Label
var _station: Control

func _ready() -> void:
	layer = 3
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)

	_container.add_child(_spectrum)
	_spectrum.position = Vector2(44, 170)
	_spectrum.size = Vector2(252, 107)
	_spectrum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spectrum.hide()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_bottom", 30)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.add_child(margin)

	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 0)
	margin.add_child(stack)
	_position_readout = _label(stack, 15, Color("#9bccdd"))
	_title = _label(stack, 36, Color("#f2f9ff"))
	_mission = _label(stack, 16, Color("#c3d7e4"))

	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(space)

	_prompt = _label(stack, 23, Color("#fff3d5"))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_constant_override("line_spacing", 4)
	_flight = _label(stack, 19, Color("#e5f7ff"))
	_metrics = _label(stack, 14, Color("#b5d3df"))
	_controls = _label(stack, 14, Color("#a7beca"))
	_controls.text = CONTROLS
	_station = Control.new()
	_station.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_station)
	_station.hide()

func set_content_visible(enabled: bool) -> void:
	_container.visible = enabled

func display_spectrum(enabled: bool, bins: PackedFloat32Array, confirmed: bool) -> void:
	_spectrum.visible = enabled
	if enabled:
		_spectrum.display(bins, confirmed)

func display_readouts(location: String, title: String, mission: String, prompt: String, flight: String, metrics: String, cockpit := false, deck := false) -> void:
	_position_readout.text = location + ("    /    OBS 04     V2   [ F8 ]" if cockpit else "")
	_position_readout.visible = not deck
	_title.visible = not deck
	_mission.visible = not deck
	_station.visible = cockpit
	_station.custom_minimum_size.y = _container.size.y * (0.205 if deck else 0.13)
	_controls.visible = not cockpit
	_metrics.visible = not cockpit
	_flight.visible = not cockpit
	_title.text = title
	_mission.text = mission
	_prompt.text = prompt
	_flight.text = flight
	_metrics.text = metrics

func _label(parent: Control, size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.006, 0.009, 0.016, 0.92))
	label.add_theme_color_override("font_outline_color", Color(0.006, 0.012, 0.022, 0.85))
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
	return label
