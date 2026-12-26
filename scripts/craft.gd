extends Node3D

const Canopy = preload("res://shaders/canopy.gdshader")
const FleetHull = preload("res://scripts/fleet_hull.gd")
const DrivePlume = preload("res://shaders/drive_plume.gdshader")
const Cladding = preload("res://shaders/hull_cladding.gdshader")
const Armor = preload("res://assets/materials/armor.tres")
const HullPaint = preload("res://assets/materials/hull_paint.tres")
const SIZE := [1.0, 0.78, 1.50]

var speed := 0.0
var throttle := 0.52
var kind := 0
var _bank := 0.0
var _hull: Node3D
var _fleet_hull: MeshInstance3D
var _jets: Array[MeshInstance3D] = []
var _hostile := false
var _observer := false
var _steel: StandardMaterial3D
var _panels: StandardMaterial3D
var _trim: StandardMaterial3D
var _engine: StandardMaterial3D
var _window: StandardMaterial3D
var _recess: StandardMaterial3D
var _exhaust_metal: StandardMaterial3D
var _strut_metal: StandardMaterial3D
var _halos: Array[MeshInstance3D] = []
var _classic_armor: Array[MeshInstance3D] = []
var _wide_armor: Array[MeshInstance3D] = []

func build(type: int, hostile: bool) -> void:
	kind = type
	_hostile = hostile
	_steel = HullPaint.duplicate() as StandardMaterial3D
	_steel.albedo_color = Color("#7a8582") if not hostile else Color("#835b4e")
	_panels = Armor.duplicate() as StandardMaterial3D
	_panels.albedo_color = Color("#394951") if not hostile else Color("#5e3933")
	_panels.metallic = 0.57
	_panels.normal_scale = 0.16
	_trim = _paint(Color("#c18143") if not hostile else Color("#974e3e"), 0.16)
	_trim.roughness = 0.78
	_engine = _paint(Color("#8bddff") if not hostile else Color("#ff9258"), 0.10, 0.95)
	_window = _paint(Color("#5babc9") if not hostile else Color("#db7850"), 0.14, 0.35)
	_recess = _paint(Color("#191e26"), 0.22)
	_recess.roughness = 0.86
	_exhaust_metal = _paint(Color("#5d6b73") if not hostile else Color("#775548"), 0.78)
	_exhaust_metal.roughness = 0.45
	_strut_metal = _paint(Color("#7a7169") if not hostile else Color("#67615e"), 0.74)
	_strut_metal.roughness = 0.51
	_hull = Node3D.new()
	add_child(_hull)
	_hull.scale = Vector3.ONE * SIZE[kind]
	var width: float = [2.20, 1.23, 2.60][kind]
	var length: float = [1.0, 1.02, 1.40][kind]
	var cladding := ShaderMaterial.new()
	cladding.shader = Cladding
	cladding.set_shader_parameter("livery", Color("#63717a") if not hostile else Color("#68473e"))
	_mesh(hull_mesh(length, width), cladding, Vector3.ZERO)
	_cooling_grille(width, 4.0 * length)
	_box(Vector3(0, 0.67, 0.28), Vector3(width * 0.69, 0.39, 5.5 * length), _panels)
	_box(Vector3(0, 0.89, -1.61), Vector3(width * 0.55, 0.22, 2.12), _recess, 0.09)
	var canopy := ShaderMaterial.new()
	canopy.shader = Canopy
	canopy.set_shader_parameter("glass_tint", Color("#3c94c0") if not hostile else Color("#cc5f33"))
	_box(Vector3(0, 1.035, -1.64), Vector3(width * 0.47, 0.26, 1.87), canopy, 0.12)
	_box(Vector3(0, 1.096, -1.34), Vector3(width * 0.52, 0.16, 0.09), _panels, 0.032)
	_box(Vector3(0, 1.10, 0.31), Vector3(width * 0.58, 0.25, 1.85), _strut_metal)
	_box(Vector3(0, 1.26, 0.27), Vector3(width * 0.49, 0.14, 1.62), _recess)
	for index in 4:
		_box(Vector3(0.0, 1.36, -0.30 + index * 0.34), Vector3(width * 0.39, 0.095, 0.13), _exhaust_metal, 0.014)
	for side in [-1, 1]:
		var wing := _box(Vector3(side * width * 0.98, -0.12, 0.94), Vector3(width * 0.84, 0.32, 4.7), _panels)
		wing.rotation.y = -side * 0.27
		var stripe := _box(Vector3(side * width * 1.19, 0.075, -0.40), Vector3(0.22, 0.04, 1.25), _trim, 0.012)
		stripe.rotation.y = -side * 0.27
		_build_nacelle(side * width * 1.32, side, hostile)
		var armor := _box(Vector3(side * width * 0.57, 0.60, 1.38 * length), Vector3(width * 0.36, 0.14, 2.36 * length), _steel, 0.026)
		armor.rotation.z = -side * 0.47
		armor.rotation.y = side * 0.06
		_classic_armor.append(armor)
		_fit_wide_armor(side, width, length)
		for i in 3:
			_box(Vector3(side * width * 0.57, 0.54, -1.75 * length + i * 0.48), Vector3(0.13, 0.10, 0.19), _window, 0.026)
		if kind == 2:
			var radiator := _box(Vector3(side * width * 1.12, 0.42, -1.46), Vector3(0.56, 0.68, 2.9), _panels, 0.048)
			radiator.rotation.y = -side * 0.13
			_box(Vector3(side * width * 1.11, 0.80, -1.46), Vector3(0.38, 0.10, 2.48), _strut_metal, 0.026)

	set_wide_armor(true)

func set_visual_version(version: int) -> void:
	_hull.visible = version < 4
	set_wide_armor(version >= 2)
	if version >= 4 and not _fleet_hull:
		_fleet_hull = FleetHull.new().build(kind, _hostile, _observer)
		add_child(_fleet_hull)
		_fleet_hull.scale = _hull.scale
		_fleet_hull.rotation = _hull.rotation
		var span: float = FleetHull.SPAN[kind]
		for s: float in [-1.0, 1.0]:
			_engine_glow(Vector3(s * span, 0, 4.38), Color("#ff7639") if _hostile else Color("#79ddff"), true)
	if _fleet_hull:
		_fleet_hull.visible = version >= 4
		_fleet_hull.material_override.set_shader_parameter("detailed", version >= 5)
		_fleet_hull.material_override.set_shader_parameter("hostile", _hostile)
	if version >= 5 and _jets.is_empty():
		_fit_drives()
	for jet in _jets:
		jet.visible = version >= 5

func _fit_drives() -> void:
	var volume := BoxMesh.new()
	var gas := ShaderMaterial.new()
	gas.shader = DrivePlume
	gas.set_shader_parameter("tint", Color("#ff7639") if _hostile else Color("#60cfff"))
	for side: float in [-1.0, 1.0]:
		var jet := MeshInstance3D.new()
		jet.mesh = volume
		jet.material_override = gas
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jet.position.x = side * FleetHull.SPAN[kind]
		_fleet_hull.add_child(jet)
		_jets.append(jet)
	_update_drives(false)

func _update_drives(boosting: bool) -> void:
	var length := 0.46 + speed * 0.105 + (1.45 if boosting else 0.0)
	var diameter := 1.74 if kind == 2 else 1.26
	for jet in _jets:
		jet.scale = Vector3(diameter, diameter, length)
		jet.position.z = 4.26 + length * 0.5

func set_wide_armor(enabled: bool) -> void:
	for item in _classic_armor:
		item.visible = not enabled
	for item in _wide_armor:
		item.visible = enabled

func _fit_wide_armor(side: int, width: float, length: float) -> void:
	var armor := _mesh(_tapered_plate(width * 0.49, 2.78 * length), _steel,
		Vector3(side * width * 0.58, 0.60, 1.31 * length))
	armor.rotation.z = -side * 0.47
	armor.rotation.y = side * 0.06
	var lip := _box(Vector3(side * width * 0.74, 0.36, 2.0 * length), Vector3(0.12, 0.14, 1.32 * length), _strut_metal, 0.024)
	lip.rotation.y = side * 0.16
	_wide_armor.append_array([armor, lip])
	# Swept heat sinks on the nacelles give the heavy escort a taller silhouette.
	var span: float = [1.64, 0.91, 2.36][kind]
	var anchor := Vector3(side * (width * 1.32 + 0.27), 0.33, 1.74)
	var sweep: float = [0.65, 0.33, 1.07][kind]
	var rotation := Basis(Vector3.BACK, side * sweep) * Basis(Vector3.UP, -side * 0.41)
	var blade := _mesh(_tapered_plate(span, 2.12), _panels, anchor + rotation.x * (side * span * 0.29))
	blade.basis = rotation
	_wide_armor.append(blade)
	var spar := _box(blade.position - rotation.y * 0.079, Vector3(span * 0.60, 0.045, 0.12), _strut_metal, 0.012)
	spar.basis = rotation
	_wide_armor.append(spar)
	for i in 3:
		var offset := Vector3(side * span * (0.32 + i * 0.115), 0.075, 0.14)
		var vane := _box(anchor + rotation * offset, Vector3(span * 0.065, 0.07, 1.26 - i * 0.14),
			_trim if i == 2 else _exhaust_metal, 0.016)
		vane.basis = rotation
		_wide_armor.append(vane)
	if kind == 2:
		# Separate the two decks with a recessed line of habitation windows.
		var gallery := Vector3(side * width * 0.77, 0.32, 0.16)
		_wide_armor.append(_box(gallery, Vector3(0.48, 0.36, 5.91), _recess))
		for i in 8:
			var port := gallery + Vector3(side * 0.25, 0.06, -2.31 + i * 0.66)
			_wide_armor.append(_box(port, Vector3(0.04, 0.091, 0.34), _window, 0.009))

func fit_observation_hardware() -> void:
	_observer = true
	var sensor := CylinderMesh.new()
	sensor.top_radius = 0.31
	sensor.bottom_radius = 0.50
	sensor.height = 0.26
	sensor.radial_segments = 12
	var mount := _mesh(sensor, _strut_metal, Vector3(0.58, 1.26, 1.73))
	mount.rotation.z = 0.31
	_box(Vector3(0.67, 1.49, 1.73), Vector3(0.15, 0.44, 0.16), _recess, 0.028)
	_box(Vector3(0.69, 1.72, 1.72), Vector3(0.85, 0.15, 0.24), _panels, 0.054)

func _tapered_plate(width: float, length: float) -> ArrayMesh:
	var edge := [
		Vector2(-0.42, -0.46), Vector2(0.16, -0.58), Vector2(0.50, -0.16),
		Vector2(0.41, 0.39), Vector2(-0.24, 0.51), Vector2(-0.50, 0.27)
	]
	var top := PackedVector3Array()
	var base := PackedVector3Array()
	for corner: Vector2 in edge:
		top.append(Vector3(corner.x * width * 0.88, 0.075, corner.y * length * 0.95))
		base.append(Vector3(corner.x * width, -0.060, corner.y * length))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in range(1, edge.size() - 1):
		for point: Vector3 in [top[0], top[i], top[i + 1], base[0], base[i + 1], base[i]]:
			surface.add_vertex(point)
	for i in edge.size():
		var next := (i + 1) % edge.size()
		for point: Vector3 in [top[i], base[i], base[next], top[i], base[next], top[next]]:
			surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()

func _build_nacelle(x: float, side: int, hostile: bool) -> void:
	_box(Vector3(x, 0.13, 0.85), Vector3(1.02, 0.68, 2.20), _steel, 0.10)
	_box(Vector3(x, 0.34, 1.21), Vector3(0.79, 0.31, 1.32), _panels, 0.047)
	var casing := CylinderMesh.new()
	casing.top_radius = 0.34
	casing.bottom_radius = 0.39
	casing.height = 1.67
	casing.radial_segments = 14
	var drive := _mesh(casing, _exhaust_metal, Vector3(x, 0.14, 2.80))
	drive.rotate_x(PI * 0.5)
	for brace in 2:
		var mount := _box(Vector3(x, 0.15, 2.27 + brace * 1.08), Vector3(1.01, 0.76, 0.25), _recess, 0.092)
		mount.rotation.z = side * 0.08
	_box(Vector3(x + side * 0.43, 0.20, 2.86), Vector3(0.12, 0.15, 1.25), _strut_metal, 0.038)
	_box(Vector3(x - side * 0.41, 0.09, 2.76), Vector3(0.11, 0.14, 1.38), _strut_metal, 0.034)
	_engine_nozzle(Vector3(x, 0.14, 3.89))
	_engine_glow(Vector3(x, 0.14, 4.02), Color("#81e2ff") if not hostile else Color("#ff7c4f"))

func _cooling_grille(width: float, stern: float) -> void:
	_box(Vector3(0.0, -0.04, stern + 0.01), Vector3(width * 0.85, 0.56, 0.16), _recess)
	for rib in 5:
		var x := (rib - 2) * width * 0.14
		_box(Vector3(x, -0.04, stern + 0.10), Vector3(width * 0.075, 0.42, 0.045), _exhaust_metal, 0.016)

func pilot(delta: float, yaw: float, pitch: float, roll: float, thrust: float, boosting: bool) -> void:
	throttle = clampf(throttle + thrust * delta * 0.64, 0.0, 1.0)
	speed = move_toward(speed, throttle * (62.0 if boosting else 36.0), delta * 26.0)
	rotate_object_local(Vector3.UP, yaw * delta * 0.95)
	rotate_object_local(Vector3.RIGHT, pitch * delta * 0.78)
	rotate_object_local(Vector3.BACK, roll * delta * 0.90)
	basis = basis.orthonormalized()
	position -= basis.z * speed * delta
	visual_bank(yaw * 0.37, delta, boosting)

func follow(course: Vector3, target_speed: float, delta: float) -> void:
	if course.length_squared() > 0.01:
		var forward := course.normalized()
		var up := Vector3.UP if absf(forward.y) < 0.96 else Vector3.RIGHT
		var target_basis := Basis.looking_at(forward, up)
		basis = basis.slerp(target_basis, 1.0 - exp(-2.75 * delta)).orthonormalized()
	speed = move_toward(speed, target_speed, delta * 26.0)
	position -= basis.z * speed * delta
	visual_bank(0.0, delta, false)

func visual_bank(value: float, delta: float, boosting: bool) -> void:
	_bank = lerpf(_bank, value, 1.0 - exp(-5.0 * delta))
	_hull.rotation.z = _bank
	if _fleet_hull:
		_fleet_hull.rotation.z = _bank
	if not _jets.is_empty() and _jets[0].visible:
		_update_drives(boosting)
	var glow := 1.0 + speed * 0.016 + float(boosting) * 0.24
	for halo in _halos:
		halo.scale = Vector3.ONE * glow
		if halo.get_parent() == _fleet_hull:
			halo.position.z = 4.38 + (glow - 1.0) * 0.57

static func hull_mesh(length: float, width: float) -> ArrayMesh:
	var rings: Array[PackedVector3Array] = []
	for slice: Vector3 in [Vector3(-6.8, 0.06, 0.18), Vector3(-3.8, 0.54, 0.54), Vector3(-1.65, 1.0, 0.81), Vector3(1.5, 0.92, 1.0), Vector3(4.0, 0.65, 0.75)]:
		var x := width * slice.y
		var y := slice.z * 0.71
		var z := slice.x * length
		var corners := PackedVector3Array([
			Vector3(-x * 0.59, y, z), Vector3(x * 0.59, y, z), Vector3(x, 0.0, z),
			Vector3(x * 0.78, -y, z), Vector3(-x * 0.78, -y, z), Vector3(-x, 0.0, z)
		])
		var ring := PackedVector3Array()
		for i in corners.size():
			var corner := corners[i]
			ring.append(corner.lerp(corners[posmod(i - 1, corners.size())], 0.13))
			ring.append(corner.lerp(corners[(i + 1) % corners.size()], 0.13))
		rings.append(ring)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var sides := rings[0].size()
	for section in range(rings.size() - 1):
		var front := rings[section]
		var rear := rings[section + 1]
		for side in sides:
			var next := (side + 1) % sides
			var underside := (front[side].y + front[next].y) < 0.0
			var tone := 0.64 if underside else 0.91
			if section == 1 or section == 3:
				tone *= 0.89
			surface.set_color(Color(tone, tone, tone))
			for point: Vector3 in [front[side], front[next], rear[next], front[side], rear[next], rear[side]]:
				surface.add_vertex(point)
	surface.set_color(Color("#79848e"))
	for side in range(1, sides - 1):
		for point: Vector3 in [rings[0][0], rings[0][side + 1], rings[0][side], rings[-1][0], rings[-1][side], rings[-1][side + 1]]:
			surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()

func _engine_glow(at: Vector3, color: Color, fleet := false) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (2.18 if fleet else 1.18)
	var surface := _paint(color, 1.0)
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var gradient := Gradient.new()
	gradient.set_color(0, Color(color, 0.46 if fleet else 0.34))
	gradient.set_color(1, Color(color, 0.0))
	if fleet:
		gradient.add_point(0.44, Color(color, 0.10))
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 1.0)
	glow.width = 32
	glow.height = 32
	surface.albedo_color = Color.WHITE
	surface.albedo_texture = glow
	var node := _mesh(quad, surface, at)
	if fleet:
		node.reparent(_fleet_hull, false)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halos.append(node)

func _engine_nozzle(at: Vector3) -> void:
	var neck := CylinderMesh.new()
	neck.top_radius = 0.34
	neck.bottom_radius = 0.37
	neck.height = 0.20
	neck.radial_segments = 16
	var housing := _mesh(neck, _recess, at - Vector3(0, 0, 0.11))
	housing.rotate_x(PI * 0.5)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.23
	ring.outer_radius = 0.36
	ring.rings = 16
	ring.ring_segments = 8
	var shell := _mesh(ring, _exhaust_metal, at)
	shell.rotate_x(PI * 0.5)
	var chamber := CylinderMesh.new()
	chamber.top_radius = 0.24
	chamber.bottom_radius = 0.24
	chamber.height = 0.10
	chamber.radial_segments = 16
	var recess := _mesh(chamber, _recess, at - Vector3(0, 0, 0.015))
	recess.rotate_x(PI * 0.5)
	_box(at + Vector3(0, 0, 0.043), Vector3(0.32, 0.083, 0.03), _engine)

func _box(at: Vector3, dimensions: Vector3, material: Material, bevel: float = 0.075) -> MeshInstance3D:
	var detail := _mesh(beveled_box(dimensions, bevel), material, at)
	if dimensions.x * dimensions.y * dimensions.z < 0.12:
		detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return detail

static func beveled_box(dimensions: Vector3, bevel: float) -> ArrayMesh:
	var half_size := dimensions * 0.5
	var radius := minf(bevel, minf(half_size.x, minf(half_size.y, half_size.z)) * 0.75)
	var inset := half_size - Vector3.ONE * radius
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3.RIGHT if absf(face.y) > 0.5 else Vector3.UP.cross(face)
		var v := face.cross(u)
		var u_coords := _bevel_axis(half_size.dot(u.abs()), radius)
		var v_coords := _bevel_axis(half_size.dot(v.abs()), radius)
		var center := face * half_size.dot(face.abs())
		for row in 3:
			for col in 3:
				var corners := [
					Vector2i(col, row), Vector2i(col, row + 1), Vector2i(col + 1, row + 1),
					Vector2i(col, row), Vector2i(col + 1, row + 1), Vector2i(col + 1, row)
				]
				for corner: Vector2i in corners:
					var point := center + u * u_coords[corner.x] + v * v_coords[corner.y]
					var inner := point.clamp(-inset, inset)
					var normal := (point - inner).normalized()
					surface.set_normal(normal)
					surface.add_vertex(inner + normal * radius)
	surface.index()
	return surface.commit()

static func _bevel_axis(half_extent: float, radius: float) -> PackedFloat32Array:
	return PackedFloat32Array([-half_extent, -half_extent + radius, half_extent - radius, half_extent])

func _mesh(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_hull.add_child(instance)
	return instance

func _paint(color: Color, metallic: float, emission: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.52
	material.metallic = metallic
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material
