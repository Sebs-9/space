extends Node3D

const Glass := preload("res://shaders/observer_glass.gdshader")
const REFERENCE_ASPECT := 1.60
const REFERENCE_FOV := 77.0
const INTERIOR_LAYER := 1 << 19

var _speed: Label3D
var _gate: Label3D
var _thrust: Label3D

func _ready() -> void:
	var metal := _paint(Color("#354750"), 0.50)
	var plate := _paint(Color("#586e77"), 0.64)
	var gasket := _paint(Color("#141c24"), 0.06)
	var brass := _paint(Color("#9b764f"), 0.54)
	var active := _paint(Color("#67cbdb"), 0.13, 0.95)
	var amber := _paint(Color("#ffb665"), 0.16, 0.86)
	var glass := ShaderMaterial.new()
	glass.shader = Glass
	_patch([
		Vector3(-2.48, -1.55, -1.94), Vector3(2.48, -1.55, -1.94),
		Vector3(2.48, 1.74, -1.94), Vector3(-2.48, 1.74, -1.94)
	], glass)

	_patch([
		Vector3(-2.68, 1.29, -1.77), Vector3(2.68, 1.29, -1.77),
		Vector3(2.85, 2.03, -1.75), Vector3(-2.85, 2.03, -1.75)
	], metal)
	_bar(Vector3(-2.44, 1.31, -1.78), Vector3(2.44, 1.31, -1.78), 0.035, plate)
	_patch([
		Vector3(-2.66, -2.0, -1.69), Vector3(2.66, -2.0, -1.69),
		Vector3(2.59, -0.96, -1.72), Vector3(-2.57, -0.98, -1.72)
	], metal)
	_patch([
		Vector3(-1.74, -1.30, -1.66), Vector3(1.74, -1.30, -1.66),
		Vector3(1.35, -0.96, -1.67), Vector3(-1.27, -0.97, -1.67)
	], gasket)
	for side in [-1, 1]:
		var bottom := Vector3(side * 2.00, -1.16, -1.86)
		var elbow := Vector3(side * 1.76, 0.36, -1.90)
		var top := Vector3(side * 1.45, 1.34, -1.78)
		_bar(bottom, elbow, 0.086, metal)
		_bar(elbow, top, 0.116, metal)
		_bar(bottom + Vector3(side * 0.082, 0, 0.02), elbow + Vector3(side * 0.081, 0, 0.03), 0.019, plate)
		_bar(elbow + Vector3(side * 0.088, 0, 0.03), top + Vector3(side * 0.078, 0, 0.02), 0.019, plate)
		_bar(Vector3(side * 1.45, -1.03, -1.71), Vector3(side * 2.38, -0.95, -1.69), 0.036, brass)
		# Reinforced joints, inner seals and recessed status strips.
		var inset := Vector3(-side * 0.049, 0, 0.036)
		_bar(bottom + inset, elbow + inset, 0.021, gasket)
		_bar(elbow + inset, top + inset, 0.024, gasket)
		for anchor: Vector3 in [bottom.lerp(elbow, 0.24), elbow, elbow.lerp(top, 0.74)]:
			_bar(anchor - Vector3.UP * 0.04, anchor + Vector3.UP * 0.04, 0.138, plate)
			_bar(anchor + Vector3(-0.035, 0, 0.072), anchor + Vector3(0.035, 0, 0.072), 0.012, brass)
		_bar(Vector3(side * 1.16, -0.983, -1.65), Vector3(side * 0.11, -0.983, -1.65), 0.012, plate)
		for i in 7:
			var x: float = side * (1.04 + i * 0.044)
			_bar(Vector3(x, -1.13, -1.61), Vector3(x + 0.019, -1.13, -1.61), 0.009,
				(amber if side > 0 else active) if i < 4 else plate)
	_speed = _instrument(-0.74, "KESTREL   /   VELOCITY")
	_gate = _instrument(0.0, "GATE   /   RANGE")
	_thrust = _instrument(0.74, "KESTREL   /   THRUST")
	var cabin_light := OmniLight3D.new()
	cabin_light.position = Vector3(0.32, -0.44, -0.54)
	cabin_light.light_color = Color("#9bc9ef")
	cabin_light.light_energy = 0.54
	cabin_light.omni_range = 2.9
	cabin_light.light_cull_mask = INTERIOR_LAYER
	add_child(cabin_light)
	hide()

func frame(amount: float, fov: float, aspect: float) -> void:
	visible = amount > 0.66
	if visible:
		# Draw the rim in from the edges without crossing the pilot's line of sight.
		var reveal := lerpf(1.63, 1.0, smoothstep(0.66, 0.97, amount))
		var lens := reveal * tan(deg_to_rad(fov * 0.5)) / tan(deg_to_rad(REFERENCE_FOV * 0.5))
		scale = Vector3(lens * aspect / REFERENCE_ASPECT, lens, 1.0)

func telemetry(speed: float, distance: float, throttle: float) -> void:
	_speed.text = "%02d m/s" % roundi(speed)
	_gate.text = "%03d m" % roundi(distance)
	_thrust.text = "%02d %%" % roundi(throttle * 100.0)

func _instrument(x: float, caption: String) -> Label3D:
	var title := Label3D.new()
	title.text = caption
	title.font_size = 36
	title.pixel_size = 0.00093
	title.modulate = Color("#7eb9c8")
	title.position = Vector3(x, -1.035, -1.63)
	title.layers = INTERIOR_LAYER
	add_child(title)
	var value := Label3D.new()
	value.font_size = 52
	value.pixel_size = 0.00132
	value.modulate = Color("#ffd599") if x == 0.0 else Color("#c6f4ff")
	value.position = Vector3(x, -1.122, -1.63)
	value.layers = INTERIOR_LAYER
	add_child(value)
	return value

func _paint(color: Color, metallic: float, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.56
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material

func _bar(from: Vector3, to: Vector3, width: float, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(width, width, from.distance_to(to))
	var bar := _mesh(box, material)
	bar.position = (from + to) * 0.5
	var direction := from.direction_to(to)
	bar.basis = Basis.looking_at(direction, Vector3.RIGHT if absf(direction.y) > 0.99 else Vector3.UP)

func _patch(points: Array[Vector3], material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for index: int in [0, 1, 2, 0, 2, 3]:
		surface.set_uv(uv[index])
		surface.add_vertex(points[index])
	surface.generate_normals()
	_mesh(surface.commit(), material)

func _mesh(geometry: Mesh, material: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = geometry
	model.material_override = material
	model.layers = INTERIOR_LAYER
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.extra_cull_margin = 0.5
	add_child(model)
	return model
