extends RefCounted

const Craft := preload("res://scripts/craft.gd")
const BEACON := Vector3(0, 0, -33)
const HOLD_DISTANCE := 41.0
const JOIN_DISTANCE := 122.0
const BRAKING := 26.0
const TURN_RATE := 1.55
const LEVEL_RATE := 1.25

var joining := false

func guide(ship: Craft, gate: Node3D, contact: bool, delta: float, lane_speed := 51.0) -> void:
	if contact:
		_approach(ship, BEACON - ship.global_position, delta)
		return

	# Work in the entrance frame, including at the oppositely oriented return gate.
	var local := gate.to_local(ship.global_position)
	var lateral := Vector2(local.x, local.y).length()
	if lateral > 9.0 or local.z < 22.0:
		joining = true
	elif lateral < 3.0 and local.z >= 94.0:
		joining = false
	if joining:
		var entry := Vector3(0, 0, JOIN_DISTANCE)
		# When coming from behind, clear the disk before crossing its plane.
		if local.z < 0.0:
			var radial := Vector3(local.x, local.y, 0.0)
			var outward := radial.normalized() if lateral > 0.1 else Vector3.RIGHT
			entry = outward * 55.0 + Vector3.BACK * 8.0
		_approach(ship, gate.global_basis * (entry - local), delta)
	elif local.z <= HOLD_DISTANCE + 1.0:
		# Never chase a point behind the bow once inside the holding lane.
		_steer(ship, -gate.global_basis.z, 0.0, delta)
	else:
		var offset := Vector3(-local.x, -local.y, HOLD_DISTANCE - local.z)
		# Gradually drop cross-track correction near the stop to keep the nose on axis.
		var correction := smoothstep(0.0, 22.0, -offset.z)
		offset.x *= correction
		offset.y *= correction
		_approach(ship, gate.global_basis * offset, delta, lane_speed)

func _approach(ship: Craft, offset: Vector3, delta: float, limit := 51.0) -> void:
	var distance := offset.length()
	var braking_limit := sqrt(2.0 * BRAKING * maxf(distance - 1.0, 0.0))
	var cruise := minf(limit, minf(braking_limit, distance * 0.85))
	_steer(ship, offset.normalized(), cruise, delta)

func _steer(ship: Craft, course: Vector3, cruise: float, delta: float) -> void:
	# Transport the ship's up vector through the turn. Picking a new global
	# reference axis near vertical made the craft roll abruptly at the poles.
	var forward := -ship.basis.z
	var axis := forward.cross(course)
	var angle := forward.angle_to(course)
	if angle > 0.00001:
		if axis.length_squared() < 0.0000001:
			axis = ship.basis.y
		ship.basis = Basis(axis.normalized(), minf(angle, TURN_RATE * delta)) * ship.basis
	forward = -ship.basis.z
	var level := Vector3.UP.slide(forward)
	if level.length_squared() > 0.04:
		var roll := ship.basis.y.signed_angle_to(level.normalized(), forward)
		ship.basis = Basis(forward, clampf(roll, -LEVEL_RATE * delta, LEVEL_RATE * delta)) * ship.basis
	ship.basis = ship.basis.orthonormalized()
	var alignment := smoothstep(0.60, 0.98, forward.dot(course))
	ship.speed = move_toward(ship.speed, cruise * alignment, BRAKING * delta)
	ship.position -= ship.basis.z * ship.speed * delta
	ship.visual_bank(0.0, delta, false)
