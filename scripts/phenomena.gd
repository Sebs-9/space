extends Node3D

const BlackHole = preload("res://shaders/black_hole.gdshader")
const FoilCollapse = preload("res://shaders/foil_collapse.gdshader")
const FoilFront = preload("res://shaders/foil_front.gdshader")
const HarborStructure = preload("res://scripts/harbor_structure.gd")
const PhotoidStar = preload("res://shaders/photoid_star.gdshader")
const PhotoidFlare = preload("res://shaders/photoid_flare.gdshader")

enum View { FLIGHT, PHOTOID, FOIL, BLACK_HOLE }

const TITLES := ["", "PHOTOID STRIKE", "DUAL-VECTOR FOIL", "BLACK HOLE"]
const DURATIONS := [0.0, 5.4, 8.2, 0.0]
const PHOTOID_HIT := 1.65
const FOIL_OPEN := 1.05
const FOIL_SPEED := 9.7
const CENTER := Vector3(-175.0, 161.0, -268.0)
const HOLE := Vector3(355.0, 147.0, -485.0)
const STRIKE_AXIS := Vector3(0.77, 0.40, 0.53)
const FOIL_AXIS := Vector3(0.10, 0.78, 0.62)
const STAR_RADIUS := 13.5
const FLARE_WIDTH := 126.0
const FOIL_WIDTH := 172.0
const EJECTA_COUNT := 43

var mode := View.FLIGHT
var elapsed := 0.0
var extended := false
var playback_rate := 1.0
var _follow_harbor := false
var _lens_start := Vector3.ZERO
var _photoid := Node3D.new()
var _foil := Node3D.new()
var _classic_harbor := Node3D.new()
var _wide_harbor := Node3D.new()
var _wide_framing := true
var _lens: MeshInstance3D
var _flare_plane: MeshInstance3D
var _pulse := Node3D.new()
var _ejecta: MultiMeshInstance3D
var _ejecta_velocity := PackedVector3Array()
var _star_surface: ShaderMaterial
var _flare_surface: ShaderMaterial
var _front_surface: ShaderMaterial
var _projections: Dictionary[String, ShaderMaterial] = {}

func _ready() -> void:
	add_child(_photoid)
	add_child(_foil)
	_build_photoid()
	_build_foil()
	_lens = _quad(self, HOLE, 167.0, _surface(BlackHole))
	_lens.visible = false
	_photoid.hide()
	_foil.hide()

func start(view: View, follow_harbor := false) -> void:
	mode = View.FLIGHT if view == mode else view
	_follow_harbor = follow_harbor and not _lens_start.is_zero_approx()
	if mode == View.FOIL:
		_lens_start = Vector3.ZERO
	elapsed = 0.0
	# Sound and animation share the same local clock. Keep the hit frame fixed.
	playback_rate = 1.0
	if extended and mode == View.PHOTOID:
		playback_rate = 0.75
	elif extended and mode == View.FOIL:
		playback_rate = 0.82
	_photoid.visible = mode == View.PHOTOID
	_foil.visible = mode == View.FOIL
	if mode == View.PHOTOID:
		_update_photoid()
	elif mode == View.FOIL:
		_update_foil()

func advance(delta: float) -> void:
	if mode == View.FLIGHT:
		return
	elapsed += delta * playback_rate
	if DURATIONS[mode] > 0.0 and elapsed >= DURATIONS[mode]:
		start(View.FLIGHT)
		return
	if mode == View.PHOTOID:
		_update_photoid()
	elif mode == View.FOIL:
		_update_foil()

func update_view(camera: Camera3D, sector: int, drive_camera: bool = true) -> void:
	_lens.visible = sector == 1 or mode == View.BLACK_HOLE
	if drive_camera and mode != View.FLIGHT:
		var target := CENTER
		var offset := Vector3(9.0, 10.0, 86.0)
		var up := Vector3.UP
		camera.fov = 58.0
		match mode:
			View.PHOTOID:
				offset = Vector3(8.0 - elapsed * 1.8, 8.0 + elapsed * 0.70, 82.0 + elapsed * 1.4)
				if extended:
					var approach := smoothstep(0.0, PHOTOID_HIT + 0.29, elapsed)
					var recoil := smoothstep(PHOTOID_HIT, 4.8, elapsed)
					offset += Vector3(-31.0, 1.8, 27.0 - 35.0 * approach + 18.0 * recoil)
					target += Vector3(8.0, 4.0, 0.0) * (1.0 - approach)
					camera.fov = 61.0 - 8.0 * approach + 7.0 * recoil
			View.FOIL:
				if _wide_framing:
					var retreat := smoothstep(0.38, 7.85, elapsed)
					var sweep := smoothstep(0.0, 7.85, elapsed)
					offset = Vector3(-26.0, 6.6, 30.0).lerp(Vector3(83.0, -39.0, 122.0), retreat)
					target += Vector3(-9.0, 1.2, 6.0).lerp(Vector3(1.0, -1.6, -3.0), sweep)
					up = Basis(Vector3.FORWARD, lerpf(-0.16, 0.105, sweep)) * Vector3.UP
					camera.fov = lerpf(67.0, 75.0, retreat)
					if extended:
						var handoff := smoothstep(5.54, 8.2, elapsed)
						var eye := target + offset
						var gaze := eye.direction_to(target).slerp(eye.direction_to(HOLE), handoff)
						target = eye + gaze * 120.0
						offset = eye - target
						up = up.slerp(Vector3.UP, handoff)
						camera.fov = lerpf(camera.fov, 58.0, handoff)
						_lens_start = eye - HOLE
				else:
					offset = Vector3(18.0 + elapsed * 6.2, 22.0 - elapsed * 8.0, 112.0 - elapsed * 1.3)
			View.BLACK_HOLE:
				target = HOLE
				offset = Vector3(34.0 * sin(elapsed * 0.38), 13.0 + 8.0 * sin(elapsed * 0.49), 127.0 + 13.0 * cos(elapsed * 0.42))
				if _follow_harbor and elapsed < 2.6:
					# Continue from the harbor camera, keeping the lens centered during the approach.
					var travel := smoothstep(0.0, 2.6, elapsed)
					var direction := _lens_start.normalized().slerp(offset.normalized(), travel)
					offset = direction * exp(lerpf(log(_lens_start.length()), log(offset.length()), travel))
		camera.position = target + offset
		camera.look_at(target, up)
	if _lens.visible and _lens.position.distance_squared_to(camera.position) > 1.0:
		_lens.look_at(camera.position)
		var incidence := absf((camera.position - HOLE).normalized().y)
		(_lens.material_override as ShaderMaterial).set_shader_parameter("inclination", 0.21 + incidence * 0.39)
	if _flare_plane.visible and _photoid.visible:
		var towards_camera := CENTER.direction_to(camera.position)
		_flare_plane.position = CENTER + towards_camera * (STAR_RADIUS + 0.8)
		_flare_plane.look_at(camera.position)
		var strike := _flare_plane.to_local(CENTER + STRIKE_AXIS.normalized() * STAR_RADIUS)
		_flare_surface.set_shader_parameter("strike_center", Vector2(strike.x, -strike.y) * (2.0 / FLARE_WIDTH))

func caption() -> String:
	match mode:
		View.PHOTOID:
			return "INCOMING PHOTOID" if elapsed < PHOTOID_HIT else "STELLAR SHOCK FRONT"
		View.FOIL:
			return "FOIL ENVELOPE DETECTED" if elapsed < FOIL_OPEN else "DIMENSIONAL FRONT  /  %02d m" % maxf(0.0, frontier())
		View.BLACK_HOLE:
			return "ACCRETION DISK  /  PHOTON RING"
	return ""

func frontier() -> float:
	return (elapsed - FOIL_OPEN) * FOIL_SPEED

func set_wide_framing(enabled: bool) -> void:
	_wide_framing = enabled
	_wide_harbor.visible = enabled
	_classic_harbor.visible = not enabled

func _update_photoid() -> void:
	var strike := STRIKE_AXIS.normalized()
	var from := CENTER + strike * 62.0
	var impact_point := CENTER + strike * STAR_RADIUS
	_pulse.visible = elapsed < PHOTOID_HIT
	if _pulse.visible:
		_pulse.position = from.lerp(impact_point, pow(clampf(elapsed / PHOTOID_HIT, 0.0, 1.0), 2.3))
		_pulse.look_at(impact_point - strike)
	var after := elapsed - PHOTOID_HIT
	_star_surface.set_shader_parameter("impact", after)
	_flare_surface.set_shader_parameter("impact", after)
	_ejecta.visible = after > 0.0 and after < 3.4
	if _ejecta.visible:
		var gain := 1.0 - smoothstep(0.62, 3.4, after)
		for i in EJECTA_COUNT:
			var velocity := _ejecta_velocity[i]
			var forward := velocity.normalized()
			var up := Vector3.RIGHT if absf(forward.y) > 0.94 else Vector3.UP
			var stretch := Basis.looking_at(forward, up).scaled_local(Vector3(0.14, 0.14, 0.45 + 0.035 * velocity.length()) * gain)
			var origin := impact_point + forward * 1.1
			_ejecta.multimesh.set_instance_transform(i, Transform3D(stretch, origin + velocity * after))

func _update_foil() -> void:
	var radius := frontier()
	_front_surface.set_shader_parameter("frontier", radius)
	for material: ShaderMaterial in _projections.values():
		material.set_shader_parameter("frontier", radius)

func _build_photoid() -> void:
	_star_surface = _surface(PhotoidStar)
	_star_surface.set_shader_parameter("strike_axis", STRIKE_AXIS.normalized())
	_sphere(_photoid, CENTER, STAR_RADIUS, _star_surface)
	_flare_surface = _surface(PhotoidFlare)
	_flare_plane = _quad(_photoid, CENTER + Vector3(0.0, 0.0, 14.0), FLARE_WIDTH, _flare_surface)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1.0, 0.96, 0.84)
	var streak := CylinderMesh.new()
	streak.top_radius = 0.22
	streak.bottom_radius = 0.045
	streak.height = 14.0
	streak.radial_segments = 8
	_photoid.add_child(_pulse)
	var body := _mesh(_pulse, Vector3.ZERO, streak, paint)
	body.rotation.x = -PI * 0.5
	var hot_bead := SphereMesh.new()
	hot_bead.radius = 0.39
	hot_bead.height = 0.78
	_mesh(body, Vector3(0.0, 6.9, 0.0), hot_bead, paint)
	_build_ejecta()

func _build_ejecta() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	var shard := BoxMesh.new()
	shard.material = material
	_ejecta = MultiMeshInstance3D.new()
	_ejecta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ejecta.multimesh = MultiMesh.new()
	var instances := _ejecta.multimesh
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = shard
	instances.instance_count = EJECTA_COUNT
	instances.custom_aabb = AABB(CENTER - Vector3.ONE * 135.0, Vector3.ONE * 270.0)
	_photoid.add_child(_ejecta)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2829
	for i in EJECTA_COUNT:
		var drift := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		var direction := (STRIKE_AXIS.normalized() + drift * 1.20).normalized()
		_ejecta_velocity.append(direction * rng.randf_range(8.0, 35.0))
		instances.set_instance_color(i, Color("#f8994c").lerp(Color("#fff0c0"), rng.randf()))

func _build_foil() -> void:
	var axis := FOIL_AXIS.normalized()
	_front_surface = _surface(FoilFront)
	_front_surface.render_priority = -1
	var sheet := _quad(_foil, CENTER, FOIL_WIDTH, _front_surface)
	sheet.look_at(CENTER - axis)
	sheet.rotation.z += 0.18
	_foil.add_child(_classic_harbor)
	_foil.add_child(_wide_harbor)
	_build_classic_harbor()
	HarborStructure.new().build(CENTER, _mount_wide_part)
	set_wide_framing(_wide_framing)

func _build_classic_harbor() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 13.2
	ring.outer_radius = 15.4
	ring.rings = 72
	ring.ring_segments = 12
	var titanium := Vector3(0.50, 0.55, 0.60)
	var radiator := Vector3(0.26, 0.32, 0.37)
	var brass := Vector3(0.64, 0.44, 0.27)
	var hub := CENTER + Vector3(-5.0, 6.0, 2.0)
	var station_tilt := Vector3(0.59, 0.0, -0.30)
	_foil_mesh(ring, hub, titanium).rotation = station_tilt
	var mast := CylinderMesh.new()
	mast.top_radius = 2.4
	mast.bottom_radius = 3.1
	mast.height = 17.0
	mast.radial_segments = 12
	mast.rings = 10
	_foil_mesh(mast, hub, titanium).rotation = station_tilt
	var tilt := Basis.from_euler(station_tilt)
	for i in 8:
		var angle := float(i) * TAU / 8.0
		var arm := Basis(Vector3.UP, angle)
		var at := hub + tilt * (arm * Vector3(9.8, 0.0, 0.0))
		var spoke := _foil_box(at, Vector3(13.3, 1.1, 1.3), radiator)
		spoke.basis = tilt * arm
		var pod := _foil_box(hub + tilt * (arm * Vector3(16.6, 0.0, 0.0)), Vector3(5.2, 2.5, 3.2), brass)
		pod.basis = tilt * arm
		var bracket := _foil_box(hub + tilt * (arm * Vector3(16.9, 1.4, 0.0)), Vector3(3.4, 0.58, 2.6), titanium)
		bracket.basis = tilt * arm
	for i in 3:
		var dock := CENTER + Vector3(9.5 + i * 7.7, -9.0 + i * 1.9, 12.5 - i * 1.4)
		_foil_box(dock, Vector3(6.8, 3.2, 9.0), titanium).rotation.y = -0.32
		_foil_box(dock + Vector3(0.0, -0.48, 2.0), Vector3(11.2, 0.7, 5.5), radiator)
		for fin in 3:
			_foil_box(dock + Vector3((fin - 1) * 1.6, 1.65, 1.2), Vector3(0.32, 0.42, 5.9), radiator).rotation.y = -0.32
	var random := RandomNumberGenerator.new()
	random.seed = 1677
	for i in 19:
		var angle := float(i) * TAU / 19.0
		var at := CENTER + Vector3(cos(angle) * 39.0, sin(angle) * 20.0, random.randf_range(-21.0, 20.0))
		var length := random.randf_range(1.2, 4.0)
		_foil_box(at, Vector3(length * 0.39, 0.65, length), radiator if i % 3 != 0 else brass).rotation = Vector3(
			random.randf_range(-0.65, 0.65), angle, random.randf_range(-0.50, 0.50))

func _foil_box(at: Vector3, dimensions: Vector3, tint: Vector3) -> MeshInstance3D:
	var geometry := BoxMesh.new()
	geometry.size = dimensions
	geometry.subdivide_width = ceili(dimensions.x * 0.75)
	geometry.subdivide_height = ceili(dimensions.y * 0.75)
	geometry.subdivide_depth = ceili(dimensions.z * 0.75)
	return _foil_mesh(geometry, at, tint)

func _mount_wide_part(geometry: Mesh, at: Vector3, tint: Vector3, marker: float) -> MeshInstance3D:
	return _foil_mesh(geometry, at, tint, _wide_harbor, marker)

func _foil_mesh(geometry: Mesh, at: Vector3, tint: Vector3, parent: Node3D = null, marker := 0.0) -> MeshInstance3D:
	var wide_part := parent == _wide_harbor
	var key := "%s/%s/%s" % [wide_part, tint, marker]
	if not _projections.has(key):
		var material := _surface(FoilCollapse)
		material.set_shader_parameter("origin", CENTER)
		material.set_shader_parameter("axis", FOIL_AXIS.normalized())
		material.set_shader_parameter("tint", tint)
		material.set_shader_parameter("marker_emission", marker)
		if wide_part:
			material.set_shader_parameter("squeeze", 0.952)
			material.set_shader_parameter("projection_density", 0.65)
		_projections[key] = material
	var layer := _classic_harbor if parent == null else parent
	var body := _mesh(layer, at, geometry, _projections[key])
	body.extra_cull_margin = 56.0
	return body

func _sphere(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	return _mesh(parent, at, _sphere_geometry(radius), material)

func _sphere_geometry(radius: float) -> SphereMesh:
	var geometry := SphereMesh.new()
	geometry.radius = radius
	geometry.height = radius * 2.0
	geometry.radial_segments = 36
	geometry.rings = 20
	return geometry

func _quad(parent: Node3D, at: Vector3, width: float, material: Material) -> MeshInstance3D:
	var geometry := QuadMesh.new()
	geometry.size = Vector2.ONE * width
	return _mesh(parent, at, geometry, material)

func _mesh(parent: Node3D, at: Vector3, geometry: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = geometry
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = at
	return node

func _surface(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
