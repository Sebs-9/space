extends RefCounted

signal midpoint
signal arrived

const DURATION := 3.45
const LONG_CROSSING := 4.85
const ENTRY_RANGE := 66.0
const ENTRY_LANE := 18.0
const LOCKOUT := 2.0

var active := false
var duration := DURATION
var progress := 0.0
var cooldown := 0.0

func eligible(local_position: Vector3) -> bool:
	return (
		not active and cooldown <= 0.0
		and local_position.z >= -2.0 and local_position.z <= ENTRY_RANGE
		and Vector2(local_position.x, local_position.y).length() < ENTRY_LANE
	)

func begin(local_position: Vector3, extended := false) -> bool:
	if not eligible(local_position):
		return false
	# Lock the clock until arrival, even if F8 changes the view in the tunnel.
	duration = LONG_CROSSING if extended else DURATION
	progress = 0.0
	active = true
	return true

func advance(delta: float) -> void:
	if not active:
		cooldown = maxf(0.0, cooldown - delta)
		return
	var previous := progress
	progress = minf(1.0, progress + delta / duration)
	if previous < 0.52 and progress >= 0.52:
		midpoint.emit()
	if progress >= 1.0:
		active = false
		cooldown = LOCKOUT
		arrived.emit()
