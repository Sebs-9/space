extends Node3D

signal fired(point: Vector3, hostile: bool)
signal impacted(point: Vector3, hostile: bool)

const Trail := preload("res://shaders/energy_trail.gdshader")
const Impact := preload("res://shaders/shield_impact.gdshader")
const COLORS := [Color("#50c7ff"), Color("#ff6d43")]
const BOLT_SPEED := 280.0
const WAKE_LENGTH := 18.0

var _trail_mesh: ArrayMesh
var _trail_materials: Array[ShaderMaterial] = []
var _impact_materials: Array[ShaderMaterial] = []
var _impact_mesh := QuadMesh.new()
var _spark_mesh := BoxMesh.new()
var _spark_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
	_trail_mesh = _make_trail_mesh()
	_impact_mesh.size = Vector2.ONE * 7.0
	_spark_mesh.size = Vector3(0.065, 0.74, 0.065)
	for tint: Color in COLORS:
		_trail_materials.append(_tinted(Trail, tint))
		_impact_materials.append(_tinted(Impact, tint))
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = tint.lerp(Color.WHITE, 0.46)
		_spark_materials.append(paint)

func volley(source: Vector3, target: Vector3, hostile: bool, source_velocity: Vector3, target_velocity: Vector3, hull: Node3D) -> void:
	trace(source, target, hostile, true, target_velocity, hull)
	var interval := 0.11 if hostile else 0.16
	var line := source.direction_to(target)
	var offset := line.cross(_up(line)).normalized()
	var follow_up := Node.new()
	add_child(follow_up)
	var timing := follow_up.create_tween()
	timing.tween_interval(interval)
	timing.tween_callback(trace.bind(source + source_velocity * interval + offset * 1.6,
		target + target_velocity * interval - offset * 2.4, hostile, false, target_velocity))
	timing.tween_callback(follow_up.queue_free)

func trace(source: Vector3, target: Vector3, hostile: bool, burst: bool = true, target_velocity := Vector3.ZERO, hull: Node3D = null) -> void:
	var duration := clampf(source.distance_to(target) / BOLT_SPEED, 0.09, 0.50)
	var contact := target + target_velocity * duration
	var direction := source.direction_to(contact)
	if direction.is_zero_approx():
		return
	var ray := _make_mesh(_trail_mesh, _trail_materials[int(hostile)], source)
	ray.look_at(contact, _up(direction))
	ray.scale.z = 0.035
	fired.emit(source, hostile)
	_ring(source, direction, hostile, 0.36, 0.12)
	var surface_point := hull.to_local(target) if is_instance_valid(hull) else Vector3.ZERO
	var motion := ray.create_tween()
	motion.tween_method(func(phase: float) -> void:
		var aim := contact
		if is_instance_valid(hull):
			aim = hull.to_global(surface_point) + target_velocity * (duration * (1.0 - phase))
		var travel := source.lerp(aim, phase)
		var axis := source.direction_to(aim)
		if not axis.is_zero_approx():
			ray.look_at_from_position(travel, travel + axis, _up(axis))
		ray.scale.z = clampf(source.distance_to(travel) / WAKE_LENGTH, 0.035, 1.0)
	, 0.0, 1.0, duration)
	if burst:
		motion.tween_callback(func() -> void: _hit(ray.global_position, -ray.global_basis.z.normalized(), hostile))
	motion.tween_callback(ray.queue_free)

func flash(point: Vector3, hostile: bool, diameter: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var axis := camera.global_position.direction_to(point) if camera != null else Vector3.FORWARD
	_ring(point, axis, hostile, diameter / 7.0, 0.40)

func clear() -> void:
	for effect in get_children():
		effect.queue_free()

func _hit(point: Vector3, direction: Vector3, hostile: bool) -> void:
	impacted.emit(point, hostile)
	var ring := _ring(point, direction, hostile, 0.78, 0.38)
	var light := OmniLight3D.new()
	light.omni_range = 8.5
	light.light_energy = 2.15
	light.light_color = COLORS[int(hostile)]
	ring.add_child(light)
	light.position.z = 0.85
	light.create_tween().tween_property(light, "light_energy", 0.0, 0.15)

	var sparks := CPUParticles3D.new()
	sparks.mesh = _spark_mesh
	sparks.material_override = _spark_materials[int(hostile)]
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 18
	sparks.lifetime = 0.47
	sparks.explosiveness = 1.0
	sparks.direction = -direction
	sparks.spread = 62.0
	sparks.initial_velocity_min = 9.0
	sparks.initial_velocity_max = 26.0
	sparks.gravity = Vector3.ZERO
	sparks.particle_flag_align_y = true
	sparks.scale_amount_min = 0.45
	sparks.scale_amount_max = 1.25
	add_child(sparks)
	sparks.global_position = point
	sparks.finished.connect(sparks.queue_free)
	sparks.emitting = true

func _ring(point: Vector3, direction: Vector3, hostile: bool, size: float, duration: float) -> MeshInstance3D:
	var material := _impact_materials[int(hostile)].duplicate() as ShaderMaterial
	var ring := _make_mesh(_impact_mesh, material, point)
	ring.look_at(point - direction, _up(direction))
	ring.scale = Vector3.ONE * size
	var animation := ring.create_tween()
	animation.tween_method(func(age: float) -> void: material.set_shader_parameter("age", age), 0.0, 1.0, duration)
	animation.tween_callback(ring.queue_free)
	return ring

func _make_mesh(geometry: Mesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = geometry
	mesh.material_override = paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.global_position = at
	return mesh

func _make_trail_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		for uv: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
			surface.set_uv(uv)
			surface.add_vertex(axis * (uv.x - 0.5) * 1.66 + Vector3.BACK * uv.y * WAKE_LENGTH)
	return surface.commit()

func _tinted(shader: Shader, tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tint", tint)
	return material

func _up(direction: Vector3) -> Vector3:
	return Vector3.RIGHT if absf(direction.y) > 0.94 else Vector3.UP
