extends RefCounted

# Loft each plate between two chamfered cross-sections, including lateral sweep
# and vertical rise. The whole ship shares one surface and one material.
const FleetSkin = preload("res://shaders/fleet_skin.gdshader")
const SPAN := [2.86, 1.49, 3.21]
const KEEL := Color(0.027, 0.039, 0.055)
const JOINT := Color(0.009, 0.014, 0.020)
const STEEL := Color(0.20, 0.23, 0.26)
const BRASS := Color(0.57, 0.25, 0.061)
const AMBER := Color(1.0, 0.34, 0.045, 0.42)
var _plate := Color(0.39, 0.45, 0.47)
var _inset := Color(0.075, 0.13, 0.17)
var _light := Color(0.25, 0.77, 1.0, 0.37)
var _surface := SurfaceTool.new()

func build(role: int, hostile: bool, observer: bool) -> MeshInstance3D:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_smooth_group(-1)
	if hostile:
		_plate = Color(0.33, 0.115, 0.053)
		_inset = Color(0.13, 0.042, 0.024)
		_light = Color(1.0, 0.20, 0.042, 0.32)
	var span: float = SPAN[role]
	var beam: float = [1.58, 0.87, 2.14][role]
	var bow: float = [-6.86, -7.92, -8.54][role]
	var prow := beam * (0.59 if role == 2 else 0.15)
	_loft(Vector3(0, -0.13, bow), prow, 0.22, Vector3(0, 0, -1.48), beam, 0.71, _plate)
	_loft(Vector3(0, 0, -1.48), beam, 0.71, Vector3(0, 0, 3.84), beam * 0.72, 0.57, KEEL)
	_loft(Vector3(0, 0.04, bow + 0.35), prow * 0.59, 0.12, Vector3(0, 0.64, -1.42), beam * 0.46, 0.23, _inset)
	_loft(Vector3(0, 0.50, -3.81), beam * 0.25, 0.11, Vector3(0, 0.96, -1.21), beam * 0.45, 0.28, JOINT)
	_loft(Vector3(0, 0.68, -3.23), beam * 0.24, 0.066, Vector3(0, 1.09, -1.33), beam * 0.35, 0.19, _inset)
	_block(Vector3(0, 0.82, 0.93), Vector3(beam * 0.81, 0.48, 4.25), STEEL)
	for i in 6:
		_block(Vector3(0, 1.075, 0.52 + i * 0.37), Vector3(beam * 0.60, 0.075, 0.23), KEEL)
	for s: float in [-1.0, 1.0]:
		# Tapered shoulder, exposed dark service trench and overlapping armor.
		_loft(Vector3(s * prow, 0.0, bow + 0.24), 0.047, 0.16,
			Vector3(s * beam, 0, -1.42), 0.27, 0.39, STEEL)
		for i in 3:
			var start := -1.46 + 1.64 * i
			var x := beam * (0.69 - 0.059 * i) * s
			_loft(Vector3(x, 0.37, start), beam * 0.42, 0.39,
				Vector3(x * 0.91, 0.32, start + 1.54), beam * 0.35, 0.34, _plate if i != 1 else STEEL)
		_block(Vector3(s * beam * 0.47, 0.18, 3.93), Vector3(beam * 0.38, 0.69, 0.46), STEEL)
		_block(Vector3(s * beam * 0.47, 0.21, 4.17), Vector3(beam * 0.20, 0.046, 0.04), AMBER)
		_block(Vector3(s * beam * 0.48, -0.14, 4.01), Vector3(beam * 0.30, 0.27, 0.42), KEEL)
		for i in 3:
			_block(Vector3(s * beam * 0.47, -0.23 + i * 0.09, 4.23), Vector3(beam * 0.27, 0.03, 0.053), STEEL)
		# Recessed equipment rack, nav lights and exposed coolant lines.
		_block(Vector3(s * beam * 0.50, 0.73, 0.53), Vector3(0.27, 0.15, 3.85), JOINT)
		for i in 7:
			_block(Vector3(s * beam * 0.50, 0.81, -1.04 + 0.46 * i), Vector3(0.224, 0.052, 0.21), STEEL if i != 1 else _light)
		_loft(Vector3(s * beam * 0.74, 0.75, -1.32), 0.058, 0.044,
			Vector3(s * beam * 0.56, 0.68, 3.35), 0.052, 0.038, _inset)
		_loft(Vector3(s * 0.24, -0.08, -2.8), 0.58, 0.14,
			Vector3(s * span, -0.08, 2.7), 0.71, 0.21, _inset)
		_block(Vector3(s * span * 0.56, -0.12, 1.58), Vector3(span, 0.32, 1.08), KEEL)
		_drive(s, span, role == 2)
		if hostile:
			_loft(Vector3(s * (span + 1.58), -1.66, -4.56), 0.065, 0.15,
				Vector3(s * span, 0, 1.66), 0.49, 0.46, _plate)
		elif role == 2:
			_freighter(s)
		elif role == 1:
			_loft(Vector3(s * 1.09, 0.03, -6.1), 0.052, 0.08,
				Vector3(s * span, 0, 0.7), 0.40, 0.28, STEEL)
			_loft(Vector3(s * span, 0.27, 1.0), 0.17, 0.12,
				Vector3(s * 2.11, 1.36, 3.97), 0.073, 0.37, _inset)
		else:
			_loft(Vector3(s * 1.14, -0.06, -3.21), 0.19, 0.11,
				Vector3(s * 3.81, 0.04, 2.55), 0.53, 0.16, _plate)
			_loft(Vector3(s * 3.28, 0.13, 1.0), 0.21, 0.15,
				Vector3(s * 4.94, 0.89, 4.14), 0.19, 0.33, _inset)
			_loft(Vector3(s * 3.79, 0.49, 2.0), 0.14, 0.05,
				Vector3(s * 4.71, 0.93, 3.79), 0.08, 0.23, BRASS)
	if observer or role == 2:
		_block(Vector3(0, 1.55, 0.15), Vector3(0.31, 1.26, 0.44), KEEL)
		_block(Vector3(0, 2.07, 0.15), Vector3(1.43, 0.17, 0.31), STEEL)
		_block(Vector3(0.59, 2.19, 0.15), Vector3(0.12, 0.09, 0.12), AMBER)
	_surface.generate_normals()
	_surface.index()
	var hull := MeshInstance3D.new()
	hull.mesh = _surface.commit()
	var finish := ShaderMaterial.new()
	finish.shader = FleetSkin
	finish.set_shader_parameter("span", span)
	finish.set_shader_parameter("radius", 0.72 if role == 2 else 0.54)
	hull.material_override = finish
	return hull

func _freighter(s: float) -> void:
	# Stacked pressure modules, horizontal galleries and a cantilevered bridge.
	for i in 4:
		var z := -4.65 + 1.96 * i
		_block(Vector3(s * 2.51, 0.0, z), Vector3(1.43, 2.22, 1.80), _plate if i % 2 == 0 else STEEL)
		_block(Vector3(s * 2.51, 0.0, z), Vector3(1.54, 2.29, 0.14), _inset)
		_block(Vector3(s * 3.226, 0.08, z), Vector3(0.14, 0.54, 1.55), KEEL)
		for j in 4:
			_block(Vector3(s * 3.31, 0.16, z - 0.56 + j * 0.36), Vector3(0.04, 0.087, 0.16), _light if j != 2 else STEEL)
		_block(Vector3(s * 3.34, -0.28, z), Vector3(0.09, 0.066, 1.98), STEEL)
	_block(Vector3(s * 1.16, 1.06, -1.6), Vector3(1.58, 0.77, 6.16), KEEL)
	_block(Vector3(s * 1.08, 1.48, -1.83), Vector3(1.74, 0.24, 5.62), _plate)
	for i in 12:
		_block(Vector3(s * 1.96, 1.20, -4.10 + i * 0.45), Vector3(0.05, 0.089, 0.25), _light if i % 3 else AMBER)
	_block(Vector3(s * 1.06, 1.20, 1.50), Vector3(1.44, 0.10, 0.08), _light)

func _drive(s: float, span: float, heavy: bool) -> void:
	var x := s * span
	var r := 0.72 if heavy else 0.54
	_loft(Vector3(x, 0, -1.92), r * 0.37, 0.24, Vector3(x, 0, 1.5), r, r, _plate)
	_block(Vector3(x, 0, 2.65), Vector3(r * 1.77, r * 1.77, 2.65), JOINT)
	for i in 4:
		_block(Vector3(x, 0, 1.67 + i * 0.48), Vector3(r * 2, r * 2, 0.25), STEEL if i != 2 else BRASS)
	for side: float in [-1.0, 1.0]:
		_block(Vector3(x + side * r * 0.96, 0, 2.51), Vector3(0.11, 0.21, 2.56), KEEL)
		_block(Vector3(x + side * r * 1.05, -0.04, 2.55), Vector3(0.04, 0.056, 2.44), STEEL)
		for i in 6:
			_block(Vector3(x + side * r * 1.08, 0.14, 1.76 + i * 0.31), Vector3(0.064, 0.18, 0.085), STEEL)
	_block(Vector3(x, r, 1.46), Vector3(0.26, 0.14, 3.0), _inset)
	_block(Vector3(x, 0, 3.89), Vector3(r * 2.14, r * 2.14, 0.43), STEEL)
	_block(Vector3(x, 0, 4.12), Vector3(r * 1.83, r * 1.83, 0.18), JOINT)
	_block(Vector3(x, 0, 4.23), Vector3(r * 1.66, r * 1.66, 0.05), Color(_light, 0.0))

func _block(center: Vector3, size: Vector3, finish: Color) -> void:
	var dz := Vector3.BACK * size.z * 0.5
	_loft(center - dz, size.x * 0.5, size.y * 0.5, center + dz, size.x * 0.5, size.y * 0.5, finish)

func _section(center: Vector3, w: float, h: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for corner: Vector2 in [Vector2(-0.64, 1), Vector2(0.64, 1), Vector2(1, 0.54), Vector2(1, -0.54),
			Vector2(0.64, -1), Vector2(-0.64, -1), Vector2(-1, -0.54), Vector2(-1, 0.54)]:
		ring.append(center + Vector3(corner.x * w, corner.y * h, 0))
	return ring

func _loft(a: Vector3, w: float, h: float, b: Vector3, width: float, height: float, finish: Color) -> void:
	var front := _section(a, w, h)
	var back := _section(b, width, height)
	_surface.set_color(finish)
	for i in 8:
		var j := (i + 1) % 8
		for v: Vector3 in [front[i], front[j], back[j], front[i], back[j], back[i]]:
			_surface.add_vertex(v)
	for i in range(1, 7):
		for v: Vector3 in [front[0], front[i + 1], front[i], back[0], back[i], back[i + 1]]:
			_surface.add_vertex(v)
