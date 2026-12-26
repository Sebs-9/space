extends RefCounted

const Craft = preload("res://scripts/craft.gd")

const FRAME := Vector3(0.49, 0.55, 0.60)
const PANEL := Vector3(0.61, 0.59, 0.54)
const RADIATOR := Vector3(0.23, 0.29, 0.33)
const SERVICE := Vector3(0.54, 0.35, 0.23)
const AIRLOCK := Vector3(0.17, 0.20, 0.22)
const BEACON := Vector3(0.88, 0.62, 0.28)
const GUIDE := Vector3(0.31, 0.77, 0.87)

var _batches: Dictionary[Color, SurfaceTool] = {}

func build(center: Vector3, mount: Callable) -> void:
	_build_gantry()
	_build_spine()
	_build_cargo_berths()
	_build_radiators()
	var origin := center + Vector3(-4, 4, 1)
	var attitude := Basis.from_euler(Vector3(0.38, -0.28, -0.32))
	for finish in _batches:
		var tint := Vector3(finish.r, finish.g, finish.b)
		var group: MeshInstance3D = mount.call(_batches[finish].commit(), origin, tint, finish.a)
		group.basis = attitude
	_batches.clear()

# Bake rigid fittings in station space. Each finish needs just one draw, while
# the foil shader still deforms every vertex independently in world space.
func _append(mesh: Mesh, at: Vector3, orientation: Basis, tint: Vector3, marker := 0.0) -> void:
	var finish := Color(tint.x, tint.y, tint.z, marker)
	if not _batches.has(finish):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[finish] = batch
	_batches[finish].append_from(mesh, 0, Transform3D(orientation, at))

func _build_gantry() -> void:
	# The open arc leaves a clear approach slot between the paired cargo jaws.
	var segments := 15
	for index in segments:
		var angle := lerpf(2.61, 7.45, float(index) / segments)
		var next := lerpf(2.61, 7.45, float(index + 1) / segments)
		var low := _arc(angle, 24.6, -2.6)
		var low_next := _arc(next, 24.6, -2.6)
		var high := _arc(angle, 22.1, 2.2)
		var high_next := _arc(next, 22.1, 2.2)
		_beam(low, low_next, 0.68, FRAME)
		_beam(high, high_next, 0.60, FRAME)
		_beam(low, high, 0.34, RADIATOR)
		_beam(low, high_next, 0.27, FRAME)
		if index in [1, 4, 9, 13]:
			var hinge := (low + high) * 0.5
			var facing := Basis(Vector3.UP, -angle)
			_box(hinge, Vector3(3.1, 3.7, 2.5), AIRLOCK, facing)
			for offset in [-1, 1]:
				_box(hinge + facing.z * offset * 0.93, Vector3(3.45, 4.0, 0.40), SERVICE, facing)
			_box(hinge + facing.x * 1.57, Vector3(0.11, 0.13, 1.33), BEACON, facing, 1.35)
			_box(high + Vector3.UP * 0.40, Vector3(0.54, 0.22, 0.52), BEACON, Basis.IDENTITY, 1.35)
		if index in [0, 3, 8, 13]:
			var attachment := low.lerp(high, 0.4)
			var inner := Vector3(attachment.x * 0.66, -0.6, -6.6)
			if index == 0 or index == 13:
				inner = Vector3(-17.72 if index == 0 else 6.32, -2.12, 9.1)
			_beam(attachment, inner, 0.57, RADIATOR)
			_beam(attachment + Vector3.UP * 1.1, inner - Vector3.UP * 1.2, 0.27, FRAME)

func _build_spine() -> void:
	_box(Vector3(-3.0, -0.6, -6.6), Vector3(52.0, 2.8, 3.0), RADIATOR)
	for offset: float in [-1.97, 1.97]:
		_box(Vector3(-3.0, 1.25, -6.6 + offset), Vector3(51.0, 0.54, 0.61), FRAME)
	for i in 7:
		var x := -24.0 + i * 6.7
		_box(Vector3(x, 0.38, -6.6), Vector3(0.67, 3.65, 4.25), FRAME)
		_beam(Vector3(x, -1.6, -4.85), Vector3(x + 5.9, 1.1, -4.85), 0.28, SERVICE)
	_cylinder(Vector3(-15, 3.4, -9.1), Vector3(4.8, 3.4, -9.1), 3.1, 3.1, PANEL)
	for x: float in [-14.85, -10.2, -5.7, -0.8, 4.6]:
		_cylinder(Vector3(x - 0.28, 3.4, -9.1), Vector3(x + 0.28, 3.4, -9.1), 3.22, 3.22, FRAME)
	_cylinder(Vector3(-19.8, 3.4, -9.1), Vector3(-15, 3.4, -9.1), 1.53, 3.1, FRAME)
	_cylinder(Vector3(4.8, 3.4, -9.1), Vector3(8.0, 3.4, -9.1), 3.1, 1.49, FRAME)
	_cylinder(Vector3(8.0, 3.4, -9.1), Vector3(11.2, 3.4, -9.1), 1.55, 1.55, AIRLOCK)
	for y: float in [2.4, 4.9]:
		var z := -6.08 if y < 3.0 else -6.36
		_cylinder(Vector3(-16.4, y, z), Vector3(5.9, y, z), 0.16, 0.16, SERVICE)
	for section in 4:
		var x := -12.55 + 4.82 * section
		_box(Vector3(x, 3.62, -6.02), Vector3(3.72, 0.83, 0.31), AIRLOCK)
		for port in 6:
			var at := Vector3(x - 1.45 + port * 0.58, 3.62, -5.84)
			_box(at, Vector3(0.36, 0.27, 0.05), BEACON if section == 0 else GUIDE, Basis.IDENTITY, 1.35)
	_box(Vector3(-17.0, 5.5, -11.4), Vector3(7.8, 3.0, 4.8), SERVICE)
	var mast := Vector3(-18.7, 7.0, -12.1)
	_beam(mast, mast + Vector3(-1.6, 6.9, -1.6), 0.19, FRAME)
	_box(mast + Vector3(-1.60, 7.12, -1.60), Vector3(0.42, 0.31, 0.34), BEACON, Basis.IDENTITY, 0.75)

func _build_cargo_berths() -> void:
	# Twin docking rails and recessed cargo floors read as working bays in the close pass.
	for bay in 2:
		var x := -13.2 + bay * 15.0
		var lip := 10.8 + bay * 3.1
		var floor := Vector3(x, -3.5, lip)
		_box(floor, Vector3(9.7, 1.4, 25.0), AIRLOCK)
		_box(floor + Vector3(0.0, -1.1, 0.0), Vector3(7.9, 1.2, 21.5), FRAME)
		for i in 11:
			var at := floor + Vector3(0.0, 0.72, -11.1 + i * 2.20)
			_box(at, Vector3(7.3, 0.11, 2.04), RADIATOR)
			_box(at + Vector3(0, 0.07, 0), Vector3(0.15, 0.04, 1.1), PANEL)
		for side in [-1, 1]:
			var wall := floor + Vector3(side * 4.52, 1.38, 0.0)
			_beam(wall - Vector3.BACK * 11.0, Vector3(wall.x, -1.0, -6.6), 1.1, FRAME)
			_box(wall, Vector3(0.92, 2.9, 24.1), RADIATOR)
			_box(wall + Vector3(-side * 0.60, 0.67, 0.0), Vector3(0.28, 0.23, 23.1), SERVICE)
			for i in 8:
				var clamp_at := wall + Vector3(0.0, 0.0, -10.4 + i * 3.04)
				_box(clamp_at, Vector3(1.13, 3.09, 0.42), FRAME)
				_box(clamp_at + Vector3(0, 1.56, 0), Vector3(0.52, 0.11, 0.27), GUIDE, Basis.IDENTITY, 1.35)
			_box(wall + Vector3(0, 0.15, 12.12), Vector3(0.63, 1.73, 0.15), AIRLOCK)
			_box(wall + Vector3(0, 0.42, 12.22), Vector3(0.19, 0.98, 0.09), BEACON, Basis.IDENTITY, 1.35)
		for i in 3:
			var jamb := floor + Vector3(0, 3.4, -9.1 + 4.9 * i)
			_box(jamb, Vector3(9.5, 0.60, 0.72), FRAME)
			_box(jamb + Vector3(0, 0.0, 0.36), Vector3(4.7, 0.13, 0.08), GUIDE, Basis.IDENTITY, 1.35)
		if bay == 0:
			_build_tender(floor + Vector3(0.0, 1.62, 6.2))
		else:
			for lane in [-1, 1]:
				for i in 3:
					var cargo := floor + Vector3(lane * 1.89, 1.62, -7.0 + i * 4.3)
					_box(cargo, Vector3(2.52, 1.73, 3.81), SERVICE if i == 0 else FRAME)
					for end in [-1, 1]:
						_box(cargo + Vector3(0, 0, end * 1.42), Vector3(2.64, 1.84, 0.18), AIRLOCK)

func _build_tender(at: Vector3) -> void:
	# One launch-ready tender gives the hangar a scale reference.
	_append(Craft.hull_mesh(0.63, 1.41), at, Basis(Vector3.UP, PI), Vector3(0.49, 0.55, 0.53))
	_box(at + Vector3(0, 0.67, -0.74), Vector3(1.05, 0.23, 1.35), RADIATOR)
	for i in 4:
		_box(at + Vector3(0, 0.81, -1.22 + i * 0.29), Vector3(0.83, 0.09, 0.12), FRAME)
	_box(at + Vector3(0, 0.47, 0.81), Vector3(0.91, 0.58, 1.67), AIRLOCK)
	_box(at + Vector3(0, 0.64, 1.65), Vector3(0.73, 0.18, 0.12), GUIDE, Basis.IDENTITY, 1.35)
	for side in [-1, 1]:
		var wing := at + Vector3(side * 1.62, -0.15, -0.91)
		_box(wing, Vector3(2.36, 0.24, 1.80), FRAME, Basis(Vector3.UP, side * 0.52))
		_box(wing + Vector3(side * 0.89, 0.13, -0.33), Vector3(0.54, 0.61, 3.37), RADIATOR)
		_box(wing + Vector3(side * 0.89, 0.13, 1.38), Vector3(0.36, 0.36, 0.09), SERVICE)
		_box(wing + Vector3(side * 0.89, 0.13, 1.45), Vector3(0.21, 0.10, 0.08), BEACON, Basis.IDENTITY, 1.35)

func _build_radiators() -> void:
	for side in [-1, 1]:
		var rack := Vector3(side * 10.7 - 1.3, 0.0, -13.4 - (2.1 if side > 0 else 0.0))
		var bay_angle := Basis(Vector3.UP, side * 0.22)
		_beam(rack + Vector3(0.0, 0.0, 7.1), rack - Vector3(0.0, 0.0, 10.3), 0.83, FRAME)
		for i in 4:
			var at := rack + Vector3(0.0, 0.0, -9.3 + i * 4.1)
			_box(at, Vector3(14.5 if side < 0 else 11.3, 0.33, 3.7), PANEL, bay_angle)
			_box(at + Vector3(0, 0.24, 0), Vector3(13.6 if side < 0 else 10.4, 0.16, 2.85), RADIATOR, bay_angle)
			for fin in 3:
				_box(at + Vector3(0, 0.35, (fin - 1) * 0.67), Vector3(13.1 if side < 0 else 9.9, 0.08, 0.13), FRAME, bay_angle)

func _arc(angle: float, radius: float, height: float) -> Vector3:
	return Vector3(cos(angle) * radius, height, sin(angle) * radius - 2.1)

func _beam(from: Vector3, to: Vector3, width: float, tint: Vector3) -> void:
	var direction := from.direction_to(to)
	var up := Vector3.RIGHT if absf(direction.y) > 0.92 else Vector3.UP
	_box((from + to) * 0.5, Vector3(width, width, from.distance_to(to) + 0.16), tint, Basis.looking_at(direction, up))

func _box(at: Vector3, size: Vector3, tint: Vector3, orientation := Basis.IDENTITY, marker := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.subdivide_width = mini(22, ceili(size.x * 0.56))
	mesh.subdivide_height = mini(22, ceili(size.y * 0.56))
	mesh.subdivide_depth = mini(22, ceili(size.z * 0.56))
	_append(mesh, at, orientation, tint, marker)

func _cylinder(from: Vector3, to: Vector3, near_radius: float, far_radius: float, tint: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = near_radius
	mesh.top_radius = far_radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 20
	mesh.rings = maxi(1, ceili(mesh.height * 0.56))
	var orientation := Basis(Vector3.BACK, -PI / 2.0) if to.x > from.x else Basis(Vector3.BACK, PI / 2.0)
	_append(mesh, (from + to) * 0.5, orientation, tint)
