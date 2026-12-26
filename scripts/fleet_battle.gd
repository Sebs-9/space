extends "res://scripts/effects.gd"

signal sound_cue(cue: int, point: Vector3, strength: float)

const Cue := preload("res://scripts/battle_audio.gd").Cue
const Rail := preload("res://shaders/rail_trace.gdshader")
const Shell := preload("res://shaders/impact_shell.gdshader")
const Flare := preload("res://shaders/strike_flare.gdshader")
const Shards := preload("res://shaders/hot_fragments.gdshader")
const SIDE := [Color("#6fdcff"), Color("#ff7842")]
const SPEED := [228.0, 185.0]
const QUAD := [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]

var _strip: ArrayMesh
var _ammo: Array[ShaderMaterial] = []
var _shield := SphereMesh.new()
var _billboard := QuadMesh.new()
var _debris: ArrayMesh

func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for uv: Vector2 in QUAD:
		surface.set_uv(uv)
		surface.add_vertex(Vector3(uv.x - 0.5, 0, uv.y))
	_strip = surface.commit()
	_shield.height = 2.0
	_shield.radius = 1.0
	_shield.radial_segments = 48
	_shield.rings = 24
	_billboard.size = Vector2.ONE
	_debris = _make_shards()
	for tint: Color in SIDE:
		_ammo.append(_tinted(Rail, tint))

# Use live hardpoints for every shot, including the response after the first hit.
func exchange(rival: Node3D, escort: Node3D, index: int) -> void:
	var lead := rival if index % 3 != 2 else escort
	var reply := escort if lead == rival else rival
	var sequence := Node.new()
	add_child(sequence)
	var clock := sequence.create_tween()
	clock.tween_callback(shoot.bind(lead, reply, lead == rival, -1, false))
	if index % 3 != 1:
		clock.tween_interval(0.145)
		clock.tween_callback(shoot.bind(lead, reply, lead == rival, 1, true, index % 4 == 0))
	clock.tween_interval(0.30 + 0.085 * (index % 3))
	clock.tween_callback(shoot.bind(reply, lead, reply == rival, 1, false))
	if index % 4 != 2:
		clock.tween_interval(0.18)
		clock.tween_callback(shoot.bind(reply, lead, reply == rival, -1, true, index % 4 == 3))
	clock.tween_callback(sequence.queue_free)

func shoot(source: Node3D, hull: Node3D, hostile: bool, side: int, miss: bool, flyby := false) -> void:
	var size: float = source.SIZE[source.kind]
	var muzzle := source.to_global(Vector3(0.68 * side, 0.48, -4.1) * size)
	var velocity: Vector3 = -hull.basis.z * hull.speed
	var radii := _radii(hull)
	if miss:
		# Secondary shots carry on through the formation rather than vanishing at a ship.
		var aim := hull.to_global(Vector3(side * (radii.x + 3.2), radii.y + 1.8, 0.0))
		var camera := get_viewport().get_camera_3d()
		if hostile and flyby and camera != null:
			aim = camera.to_global(Vector3(5.7 * side, 2.6, -4.0))
		trace(muzzle, aim + muzzle.direction_to(aim) * 58.0, hostile, false)
		return
	var local := (hull.to_local(muzzle) / radii).normalized()
	local = (local + Vector3(0.33 * side, 0.92, 0.0)).normalized()
	trace(muzzle, hull.to_global(local * radii), hostile, true, velocity, hull)

func _radii(hull: Node3D) -> Vector3:
	var size: float = hull.SIZE[hull.kind]
	var width: float = [3.66, 2.39, 4.45][hull.kind]
	return Vector3(width, 1.66, 7.8 if hull.kind == 2 else 5.87) * size

func trace(source: Vector3, target: Vector3, hostile: bool, burst: bool = true, target_velocity := Vector3.ZERO, hull: Node3D = null) -> void:
	if source.is_equal_approx(target):
		return
	var team := int(hostile)
	var duration := clampf(source.distance_to(target) / SPEED[team], 0.085, 1.32)
	var local := hull.to_local(target) if is_instance_valid(hull) else Vector3.ZERO
	var ray := _make_mesh(_strip, _ammo[team], source)
	ray.extra_cull_margin = 2.0
	var tip := _flare(ray, SIDE[team], 3.2, 0.82)
	var axis := source.direction_to(target)
	ray.look_at(target, _up(axis))
	ray.scale.z = 0.01
	fired.emit(source, hostile)
	sound_cue.emit(Cue.SALVO if hostile else Cue.RAIL, source, 1.0 if burst else 0.63)
	_flash_at(source, SIDE[team], 6.2, 0.14, false)
	if not burst:
		_pass_by(ray, source, target, duration)
	var flight := ray.create_tween()
	flight.tween_method(func(phase: float) -> void:
		var destination := target
		if is_instance_valid(hull):
			destination = hull.to_global(local) + target_velocity * (duration * (1.0 - phase))
		var dir := source.direction_to(destination)
		var head := source.lerp(destination, phase)
		if not dir.is_zero_approx():
			ray.look_at_from_position(head, head + dir, _up(dir))
		ray.scale.z = clampf(source.distance_to(head), 0.01, 29.0 if hostile else 23.0)
	, 0.0, 1.0, duration)
	flight.tween_callback(func() -> void:
		tip.hide()
		if burst:
			_contact(ray.global_position, -ray.global_basis.z.normalized(), hostile, hull, local, target_velocity)
	)
	flight.tween_property(ray, "scale:z", 0.01, 0.072)
	flight.tween_callback(ray.queue_free)

func _pass_by(ray: Node3D, source: Vector3, target: Vector3, duration: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var closest := Geometry3D.get_closest_point_to_segment(camera.global_position, source, target)
	if closest.distance_to(camera.global_position) > 17.0:
		return
	var eta := duration * source.distance_to(closest) / source.distance_to(target)
	var audio := ray.create_tween()
	audio.tween_interval(maxf(0.0, eta - 0.117))
	audio.tween_callback(func() -> void: sound_cue.emit(Cue.PASS, closest, 0.66))

func _contact(point: Vector3, direction: Vector3, hostile: bool, hull: Node3D, local: Vector3, velocity: Vector3) -> void:
	impacted.emit(point, hostile)
	sound_cue.emit(Cue.FIELD if hostile else Cue.ARMOR, point, 1.0)
	var blast := _flash_at(point, SIDE[int(hostile)], 10.5, 0.64, true)
	var normal := -direction
	if is_instance_valid(hull):
		var radii := _radii(hull)
		var strike := (local / radii).normalized()
		normal = (hull.basis * (strike / radii)).normalized()
		var paint := _tinted(Shell, SIDE[int(not hostile)])
		paint.set_shader_parameter("strike", strike)
		var shield := _make_mesh(_shield, paint, hull.global_position)
		shield.basis = hull.basis.scaled_local(radii)
		var ripple := shield.create_tween()
		ripple.tween_method(func(age: float) -> void:
			if is_instance_valid(hull):
				shield.global_transform = Transform3D(hull.basis.scaled_local(radii), hull.global_position)
				if is_instance_valid(blast):
					blast.global_position = hull.to_global(local)
			paint.set_shader_parameter("age", age)
		, 0.0, 1.0, 0.61)
		ripple.tween_callback(shield.queue_free)
	var paint := ShaderMaterial.new()
	paint.shader = Shards
	paint.set_shader_parameter("drift", velocity)
	var shrapnel := _make_mesh(_debris, paint, point)
	shrapnel.look_at(point + normal, _up(normal))
	shrapnel.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	shrapnel.extra_cull_margin = 65.0
	var cooling := shrapnel.create_tween()
	cooling.tween_method(func(age: float) -> void: paint.set_shader_parameter("age", age), 0.0, 1.0, 0.88)
	cooling.tween_callback(shrapnel.queue_free)

func _flare(parent: Node3D, tint: Color, size: float, power: float) -> MeshInstance3D:
	var paint := _tinted(Flare, tint)
	paint.set_shader_parameter("power", power)
	var flash_mesh := MeshInstance3D.new()
	flash_mesh.mesh = _billboard
	flash_mesh.material_override = paint
	flash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flash_mesh)
	flash_mesh.scale = Vector3.ONE * size
	return flash_mesh

func _flash_at(point: Vector3, tint: Color, size: float, duration: float, burst: bool) -> Node3D:
	var anchor := Node3D.new()
	add_child(anchor)
	anchor.global_position = point
	var flame := _flare(anchor, tint, size, 1.32)
	var paint := flame.material_override as ShaderMaterial
	paint.set_shader_parameter("detonation", burst)
	var light := OmniLight3D.new()
	light.light_color = tint.lerp(Color.WHITE, 0.32)
	light.omni_range = size * 1.22
	light.light_energy = 6.8 if burst else 3.4
	light.light_cull_mask = 1
	anchor.add_child(light)
	var fade := anchor.create_tween()
	fade.tween_property(light, "light_energy", 0.0, duration * 0.64).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	fade.parallel().tween_method(func(age: float) -> void:
		paint.set_shader_parameter("age", age)
		flame.scale = Vector3.ONE * size * (0.72 + sqrt(age) * 0.67)
	, 0.0, 1.0, duration)
	fade.tween_callback(anchor.queue_free)
	return anchor

func _make_shards() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 748
	for i in 67:
		var velocity := Vector3(rng.randfn(), rng.randfn(), -rng.randf_range(0.05, 1.28)).normalized()
		velocity *= rng.randf_range(7.0, 34.0)
		var attributes := Color(rng.randf(), rng.randf(), rng.randf())
		for uv: Vector2 in QUAD:
			surface.set_color(attributes)
			surface.set_uv(uv)
			surface.add_vertex(velocity)
	return surface.commit()
