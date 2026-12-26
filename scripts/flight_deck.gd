extends "res://scripts/observer_cockpit.gd"

const Craft := preload("res://scripts/craft.gd")
const Display := preload("res://scripts/bridge_display.gd")
const Windscreen := preload("res://shaders/flight_glass.gdshader")
const Metal := preload("res://shaders/bridge_metal.gdshader")

var _frame_metal := _finish(Color("#50606c"))
var _shell := _finish(Color("#273844"))
var _seal := _paint(Color("#11161a"), 0.09)
var _alloy := _paint(Color("#93a4aa"), 0.77)
var _brass := _paint(Color("#bd7e43"), 0.56)
var _ice := _paint(Color("#84d8ed"), 0.05, 1.00)
var _amber := _paint(Color("#ffaf5e"), 0.07, 1.20)
var _batches: Dictionary[Material, SurfaceTool] = {}
var _boxes: Dictionary[Vector3, ArrayMesh] = {}
var _display := Display.new()
var _screen := SubViewport.new()
var _glass := ShaderMaterial.new()
var _spill: OmniLight3D
var _origin := Vector3.ZERO

func _ready() -> void:
	_screen.size = Display.SIZE
	_screen.disable_3d = true
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_screen)
	_screen.add_child(_display)
	_glass.shader = Windscreen
	_glass.set_shader_parameter("instruments", _screen.get_texture())
	_patch([Vector3(-3.1, -1.9, -2.14), Vector3(3.1, -1.9, -2.14),
		Vector3(3.1, 1.9, -2.14), Vector3(-3.1, 1.9, -2.14)], _glass)
	_arch()
	_origin = Vector3(0.0, 0.0, -0.188)
	_console()
	for material in _batches:
		_mesh(_batches[material].commit(), material)
	_batches.clear()
	_boxes.clear()
	_spill = _light(Vector3(-0.9, 0.38, -0.76), Color("#7dceff"), 1.2)
	_light(Vector3(1.1, -0.45, -0.48), Color("#f5ac76"), 0.63)
	_light(Vector3(0, -0.87, -0.64), Color("#83c4de"), 0.34)
	hide()

func _arch() -> void:
	# Forward arch, stepped pressure seals, and return rails running back past the eye.
	for s: float in [-1.0, 1.0]:
		var arch: Array[Vector3] = [
			Vector3(2.02 * s, -1.15, -1.67), Vector3(2.00 * s, 0.46, -1.84),
			Vector3(1.71 * s, 1.08, -1.9), Vector3(1.13 * s, 1.39, -1.95),
			Vector3(0.0, 1.47, -1.97)]
		for i in arch.size() - 1:
			var a := arch[i]
			var b := arch[i + 1]
			var inward := (b - a).cross(Vector3.FORWARD).normalized() * s
			_rail(a, b, 0.15, 0.18, _shell)
			_rail(a + inward * 0.086, b + inward * 0.086, 0.042, 0.19, _seal)
			_rail(a + inward * 0.073, b + inward * 0.073, 0.014, 0.21, _alloy)
			_rail(a, b, 0.078, 0.218, _frame_metal)
			if i == 1 or i == 3:
				_rail(a.lerp(b, 0.26), a.lerp(b, 0.71), 0.009, 0.224, _ice)
			_box(a + Vector3.BACK * 0.027, Vector3(0.17, 0.20, 0.19), _frame_metal)
			for sign_y in [-1, 1]:
				_box(a + Vector3(0, sign_y * 0.056, 0.129), Vector3(0.043, 0.032, 0.022), _seal)
		var joint := arch[1]
		var rear := Vector3(1.47 * s, 0.36, -0.91)
		_rail(joint, rear, 0.11, 0.1, _shell)
		_rail(joint + Vector3.DOWN * 0.07, rear + Vector3.DOWN * 0.07, 0.028, 0.05, _brass)
		for i in 5:
			var at := arch[0].lerp(joint, 0.38 + i * 0.026) + Vector3.BACK * 0.113
			_box(at, Vector3(0.068, 0.019, 0.012), _brass, Basis(Vector3.BACK, s * -0.35))
		for i in 3:
			var led := arch[0].lerp(joint, 0.74 + i * 0.024) + Vector3.BACK * 0.116
			_box(led, Vector3(0.044, 0.009, 0.009), _ice if s < 0 else _amber)
		# Handles are mounted inboard of the wraparound side panes.
		var grip := Vector3(s * 1.66, -0.51, -1.47)
		_rail(grip + Vector3.DOWN * 0.24, grip + Vector3.UP * 0.24, 0.045, 0.055, _seal)
		for end: float in [-1.0, 1.0]:
			var tip := grip + Vector3.UP * end * 0.24
			_rail(tip, tip + Vector3(0.32 * s, end * 0.07, -0.26), 0.05, 0.052, _frame_metal)
			_box(tip, Vector3(0.064, 0.079, 0.063), _brass)
		for i in 8:
			var at := Vector3(s * (0.16 + i * 0.088), 1.233, -1.68)
			_box(at, Vector3(0.057, 0.085, 0.1), _seal)
	_box(Vector3(0, 1.34, -1.78), Vector3(1.86, 0.26, 0.24), _shell)
	_box(Vector3(0, 1.23, -1.65), Vector3(1.47, 0.024, 0.035), _alloy)
	_box(Vector3(0, 1.222, -1.62), Vector3(0.15, 0.022, 0.03), _amber)

func _console() -> void:
	_box(Vector3(0, -1.31, -1.56), Vector3(4.8, 0.48, 0.48), _shell)
	_box(Vector3(0, -0.96, -1.28), Vector3(1.92, 0.37, 0.28), _frame_metal)
	_box(Vector3(0, -0.895, -1.25), Vector3(1.72, 0.34, 0.26), _seal)
	_box(Vector3(0, -0.736, -1.28), Vector3(1.81, 0.038, 0.31), _frame_metal)
	_box(Vector3(0, -0.722, -1.29), Vector3(1.52, 0.022, 0.17), _seal)
	for i in range(-15, 16):
		var inset := 0.096 if i % 5 == 0 else 0.048
		_box(Vector3(0.045 * i, -0.71, -1.245), Vector3(0.012, 0.008, inset),
			_amber if i == 0 else _frame_metal)
	var instrument := StandardMaterial3D.new()
	instrument.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instrument.albedo_texture = _screen.get_texture()
	instrument.cull_mode = BaseMaterial3D.CULL_DISABLED
	_patch([_origin + Vector3(-0.77, -0.978, -1.103), _origin + Vector3(0.77, -0.978, -1.103),
		_origin + Vector3(0.77, -0.747, -1.105), _origin + Vector3(-0.77, -0.747, -1.105)], instrument)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s * 0.257, -0.869, -1.10), Vector3(0.016, 0.235, 0.034), _frame_metal)
		var at := Vector3(s * 1.262, -0.937, -1.28)
		var tilt := Basis(Vector3.UP, -0.27 * s) * Basis(Vector3.RIGHT, -0.18)
		_box(at, Vector3(0.77, 0.41, 0.28), _shell, tilt)
		_box(at + tilt.z * 0.136, Vector3(0.72, 0.35, 0.05), _frame_metal, tilt)
		_box(at + tilt.z * 0.164, Vector3(0.674, 0.30, 0.021), _seal, tilt)
		for i in 7:
			var switch_pos := at + tilt * Vector3(s * (i * 0.092 - 0.27), 0.088, 0.185)
			_box(switch_pos, Vector3(0.078, 0.086, 0.047), _shell, tilt)
			var paint: Material = _amber if i == 1 or i == 6 else (_ice if i < 5 else _frame_metal)
			_box(switch_pos + tilt.z * 0.026, Vector3(0.045, 0.013, 0.008), paint, tilt)
			_box(switch_pos - tilt.y * 0.114, Vector3(0.036, 0.074, 0.082), _alloy, tilt)
		_rail(Vector3(0.80 * s, -0.81, -1.36), Vector3(2.12 * s, -0.83, -1.72), 0.049, 0.062, _frame_metal)

func frame(amount: float, fov: float, aspect: float) -> void:
	super.frame(amount, fov, aspect)
	_screen.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if visible else SubViewport.UPDATE_DISABLED

func set_version(version: int) -> void:
	_display.version = version
	_display.queue_redraw()

func read_instruments(speed: float, distance: float, throttle: float, bearing: Vector2, look: Vector2) -> void:
	_display.update_data(speed, distance, throttle, bearing)
	# Head motion gives nearby hardware more parallax than the distant gate.
	position = Vector3(look.x * 0.18, -look.y * 0.14, 0)
	_spill.light_energy = lerpf(0.66, 1.68, 1.0 - smoothstep(18.0, 94.0, distance))
	if _display.version >= 4:
		var proximity := 1.0 - smoothstep(8.0, 82.0, distance)
		_spill.light_energy += proximity * 1.75
		_spill.position.x = -0.9 + proximity * 0.68 - look.x
	else:
		_spill.position.x = -0.9
	_glass.set_shader_parameter("look", look)

func _finish(color: Color) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = Metal
	finish.set_shader_parameter("finish", color)
	return finish

func _light(at: Vector3, color: Color, energy: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 2.4
	light.light_cull_mask = INTERIOR_LAYER
	add_child(light)
	return light

func _rail(a: Vector3, b: Vector3, width: float, depth: float, paint: Material) -> void:
	var axis := a.direction_to(b)
	var x := axis.cross(Vector3.BACK).normalized()
	_box((a + b) * 0.5, Vector3(width, a.distance_to(b) + 0.012, depth), paint, Basis(x, axis, x.cross(axis)))

func _box(at: Vector3, dimensions: Vector3, paint: Material, orientation := Basis.IDENTITY) -> void:
	if not _batches.has(paint):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[paint] = batch
	if not _boxes.has(dimensions):
		_boxes[dimensions] = Craft.beveled_box(dimensions, 0.019)
	_batches[paint].append_from(_boxes[dimensions], 0, Transform3D(orientation, at + _origin))
