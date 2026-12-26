extends SceneTree

const Fourier = preload("res://scripts/fourier.gd")
const BeaconScan = preload("res://scripts/beacon_scan.gd")
const Transit = preload("res://scripts/transit.gd")
const Phenomena = preload("res://scripts/phenomena.gd")
const GameplayMusic = preload("res://scripts/gameplay_music.gd")
const Story = preload("res://scripts/story.gd")
const Guidance = preload("res://scripts/flight_guidance.gd")
const Craft = preload("res://scripts/craft.gd")

var _failures := 0
var _crossings := 0
var _arrivals := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var values := PackedVector2Array([Vector2(1, 0), Vector2(0, 0), Vector2(-1, 0), Vector2(0, 0)])
	var original := values.duplicate()
	Fourier.transform(values)
	_expect(values[1].is_equal_approx(Vector2(2, 0)) and values[3].is_equal_approx(Vector2(2, 0)),
		"Radix-2 FFT locates the cosine bins")
	Fourier.transform(values, true)
	for i in values.size():
		_expect(values[i].is_equal_approx(original[i]), "IFFT restores the input")
	var grid := PackedVector2Array()
	grid.resize(16)
	grid[1] = Vector2(8, 0)
	grid[3] = Vector2(8, 0)
	var height := Fourier.inverse_square(grid, 4)
	for i in height.size():
		_expect(height[i].is_equal_approx(Vector2(cos(TAU * (i % 4) / 4.0), 0)),
			"Conjugate spatial modes invert into a real cosine")
	var scanner := BeaconScan.new()
	scanner.select(0)
	scanner.advance(7.0)
	_expect(not scanner.confirmed, "Single frequency reflection is rejected")
	scanner.select(2)
	scanner.advance(7.0)
	_expect(not scanner.confirmed, "Inspection buoy is rejected")
	scanner.select(1)
	scanner.advance(2.0)
	_expect(not scanner.confirmed, "One spectrum window is insufficient")
	scanner.advance(0.5)
	_expect(scanner.confirmed and scanner.spectrum[12] > 0.1 and scanner.spectrum[22] > 0.07,
		"Two windows confirm the nursery ship at 6 and 11 Hz")

	var clock := Transit.new()
	_expect(not clock.begin(Vector3(0, 0, 75)), "Out-of-range entry must be rejected")
	_expect(not clock.begin(Vector3(20, 0, 38)), "Off-axis entry must be rejected")
	_expect(not clock.begin(Vector3(0, 0, -4)), "Entry from the back must be rejected")
	clock.midpoint.connect(func() -> void: _crossings += 1)
	clock.arrived.connect(func() -> void: _arrivals += 1)
	_expect(clock.begin(Vector3(0, 0, 38)), "Aligned ship may enter")
	_expect(not clock.begin(Vector3(0, 0, 38)), "Transit must be exclusive")
	clock.advance(Transit.DURATION + 1.0)
	_expect(_crossings == 1 and _arrivals == 1, "A large time step emits both events exactly once")
	_expect(not clock.eligible(Vector3(0, 0, 38)), "Arrival cooldown prevents immediate return")
	clock.advance(Transit.LOCKOUT)
	_expect(clock.eligible(Vector3(0, 0, 38)), "Arrival cooldown expires")
	_expect(clock.begin(Vector3(0, 0, 38), true), "Extended crossing starts")
	clock.advance(Transit.DURATION)
	_expect(clock.active and _crossings == 2 and _arrivals == 1, "Extended crossing holds through the old exit time")
	clock.advance(Transit.LONG_CROSSING - Transit.DURATION + 0.001)
	_expect(not clock.active and _arrivals == 2, "Extended crossing arrives once")
	_check_guidance()
	_check_story()

	var scene := preload("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	_expect(scene.sector == 0 and not scene.request_jump(), "New runs start outside the departure gate")
	_expect(is_zero_approx(scene._gate_camera_weight()), "Open flight starts with the usual chase camera")
	_expect(scene._visual_version == 5 and scene._observer.visible, "V5 starts with four ships")
	_expect(scene._camera.position.distance_to(scene.player.position) < 16.0, "Departure opens at the stern quarter")
	_expect(scene.player._fleet_hull.visible and not scene.player._hull.visible, "Only the new hull is drawn")
	_expect(scene.player._jets.size() == 2 and scene.player._jets[0].visible, "V5 has two engine plumes")
	var idle_length: float = scene.player._jets[0].scale.z
	scene.player.visual_bank(0, 0.0, true)
	_expect(scene.player._jets[0].scale.z > idle_length, "Boost extends the exhaust")
	scene.player.visual_bank(0, 0.0, false)
	_expect(scene._music.active_track() == GameplayMusic.Track.SOUNDINGS, "V5 starts with Soundings")
	var zoom := InputEventMouseButton.new()
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	scene._unhandled_input(zoom)
	for i in 30:
		scene._update_camera(1.0 / 60.0)
	_expect(is_zero_approx(scene._reveal), "Pilot zoom cancels the opening move")
	scene._camera_distance = scene.CHASE_DISTANCE
	_check_handoff(scene)
	_press(KEY_F8)
	_expect(await _wait_for(func() -> bool:
		return scene._visual_version == 1 and not scene._observer.visible and is_equal_approx(scene._camera.fov, 58.0)
	, 12), "F8 restores the V1 chase view and formation")
	_expect(scene.player._classic_armor[0].visible and not scene.player._wide_armor[0].visible,
		"V1 restores the original armor")
	_expect(scene.player._hull.visible and not scene.player._fleet_hull.visible, "V1 hides the new hull")
	_press(KEY_F8)
	_expect(await _wait_for(func() -> bool: return scene._visual_version == 2 and scene._observer.visible, 12),
		"F8 returns to V2 without reloading")
	_expect(scene._music.active_track() == GameplayMusic.Track.VOYAGE, "Departure starts with the voyage track")
	_press(KEY_F6)
	_expect(await _wait_for(func() -> bool: return not scene._music.enabled, 12), "F6 mutes the score")
	_press(KEY_F7)
	_press(KEY_F7)
	_expect(await _wait_for(func() -> bool: return scene._music.selection == 2 and not scene._music.enabled, 12),
		"F7 changes the music selection while muted")
	for i in GameplayMusic.TITLES.size() - 1:
		_press(KEY_F7)
	_press(KEY_F6)
	_expect(await _wait_for(func() -> bool: return scene._music.selection == 0 and scene._music.enabled, 12),
		"F7 returns to automatic selection and F6 restores music")
	_expect(scene._cinematic_lighting and scene._game_grade.visible, "Gameplay starts with the film look")
	_expect(scene._transit_layer.layer < scene._game_grade.layer and scene._game_grade.layer < scene._hud.layer,
		"Film grading includes the transit image and leaves the flight HUD readable")
	_expect(scene._hud._container.is_visible_in_tree() and not scene._hud._spectrum.is_visible_in_tree(),
		"Flight starts with the HUD visible and the spectrum hidden")
	_press(KEY_H)
	_expect(await _wait_for(func() -> bool: return not scene._hud._container.is_visible_in_tree(), 12),
		"H hides the flight HUD")
	_expect(await _wait_for(func() -> bool: return scene._captions._panel.is_visible_in_tree(), 30),
		"The story remains readable with the HUD off")
	_press(KEY_N)
	_expect(await _wait_for(func() -> bool: return not scene._captions.visible, 12),
		"N hides story captions independently")
	_press(KEY_N)
	_expect(await _wait_for(func() -> bool: return scene._captions.visible and scene._showcase, 12),
		"N restores only the story")
	_press(KEY_H)
	_expect(await _wait_for(func() -> bool: return scene._hud._container.is_visible_in_tree(), 12),
		"H restores the flight HUD")
	_press(KEY_F5)
	_expect(await _wait_for(func() -> bool: return not scene._game_grade.visible, 12),
		"F5 switches to standard lighting")
	_press(KEY_F5)
	_expect(await _wait_for(func() -> bool: return scene._game_grade.visible, 12),
		"F5 restores cinematic lighting")
	var field: Node3D = scene.fields[0]
	var lod_triangles: int = field.submitted_triangles
	var lod_total: int = field.bands.x + field.bands.y + field.bands.z
	_expect(lod_total == field.total, "Every asteroid is assigned exactly one distance level")
	_expect(field.bands.x > 0 and field.bands.y > 0 and field.bands.z > 0, "All three detail levels are populated")
	_expect(field._lod_meshes.size() == field.SHAPE_COUNT * field.TRIANGLES.size(),
		"Each asteroid shape has a mesh for every distance level")
	for i in field._lod_meshes.size():
		var band: int = i % field.TRIANGLES.size()
		var mesh: ArrayMesh = field._lod_meshes[i]
		var expected: int = field.TRIANGLES[band]
		_expect(mesh.surface_get_array_len(0) == expected * 3, "LOD mesh triangle count must match telemetry")
	_press(KEY_F2)
	_expect(await _wait_for(func() -> bool: return field.mode == 1 and field.submitted_triangles == field.total * field.TRIANGLES[0], 12),
		"F2 switches to instanced high detail")
	var high_triangles: int = field.submitted_triangles
	_expect(lod_triangles < high_triangles, "LOD reduces submitted geometry")
	_press(KEY_F2)
	_expect(await _wait_for(func() -> bool: return field.mode == 2 and field._individual.get_child_count() == field.total, 12),
		"F2 switches to individual draws")
	_press(KEY_F2)
	_press(KEY_F3)
	_expect(await _wait_for(func() -> bool: return field.mode == 0 and scene._sky.get_shader_parameter("ray_steps") == 36, 12),
		"F2 restores LOD and F3 switches sampling quality")

	_press(KEY_1)
	_expect(await _wait_for(func() -> bool: return scene.phenomena.mode == Phenomena.View.PHOTOID, 12),
		"Photoid rehearsal can start from the departure sector")
	_expect(await _wait_for(func() -> bool: return not scene._captions._panel.visible, 3),
		"Rehearsals suppress the flight narrative on the next display update")
	_press(KEY_2)
	_expect(await _wait_for(func() -> bool: return scene.phenomena.mode == Phenomena.View.FOIL and scene.phenomena.frontier() < 0.0, 12),
		"Foil rehearsal resets the wavefront")
	_press(KEY_3)
	_expect(await _wait_for(func() -> bool: return scene.phenomena.mode == Phenomena.View.BLACK_HOLE, 12),
		"Black hole observation opens")
	_press(KEY_BACKSPACE)
	_expect(await _wait_for(func() -> bool: return scene.phenomena.mode == Phenomena.View.FLIGHT, 12),
		"Observation returns to the original flight")

	_press(KEY_G)
	var reached := await _wait_for(func() -> bool: return scene.transit.eligible(scene.gate_relative()), 540)
	_expect(reached, "Departure autopilot reaches the gate corridor")
	if reached:
		_expect(is_equal_approx(scene._gate_camera_weight(), 1.0), "Aligned flight reaches the gate camera")
		_expect(await _wait_for(func() -> bool: return scene._cockpit.visible and not scene._observer.visible, 12),
			"The aligned V2 entrance is shown from within the observer ship")
		_press(KEY_F8)
		_expect(await _wait_for(func() -> bool:
			return scene._visual_version == 3 and scene._deck.visible and not scene._cockpit.visible
		, 12), "V3 switches to the flight deck at the same eye point")
		_press(KEY_F8)
		_expect(await _wait_for(func() -> bool:
			return scene._visual_version == 4 and scene._deck.visible and scene._deck._display.version == 4
		, 12), "V4 keeps the bridge and updates its version")
		_expect(not scene.player._jets[0].visible, "V4 disables V5 plumes")
		_press(KEY_F8)
		_expect(await _wait_for(func() -> bool:
			return scene._visual_version == 5 and scene._deck.visible and scene._deck._display.version == 5
		, 12), "V5 preserves the observation seat")
		_expect(scene.player._jets.size() == 2 and scene.player._jets[0].visible, "Switching reuses the jets")
		_expect(absf(scene._deck._display.distance - scene.gate_relative().length()) < 2.0,
			"The bridge reports live distance to the gate")
		_expect(await _wait_for(func() -> bool:
			return scene._camera.position.distance_to(scene._observer.to_global(scene.OBSERVER_EYE)) < 0.01
		, 12), "The camera tracks the moving observer eye without chase lag")
		_press(KEY_E)
		_expect(await _wait_for(func() -> bool: return scene.transit.progress > 0.29, 100)
			and scene._deck.visible, "Entry holds the cabin until the tunnel covers the view")
		_expect(scene.player.speed > 0.0, "The cockpit reports acceleration during the crossing")
		_expect(not scene._captions._panel.visible, "The crossing leaves the image clear")
		_expect(await _wait_for(func() -> bool: return scene.transit.active and scene.sector == 1, 225),
			"Sector swaps behind the transit overlay")
		_expect(is_equal_approx(scene.transit.duration, Transit.LONG_CROSSING), "Outbound flight uses the long tunnel")
		var exit_z: float = scene.player.position.z
		_expect(await _wait_for(func() -> bool: return scene.player.position.z < exit_z - 1.0 and scene.transit.active, 100),
			"The convoy moves before the tunnel clears")
		_expect(await _wait_for(func() -> bool: return not scene.transit.active, 225), "First crossing completes")
		_expect(scene.sector == 1 and scene.player.position.z < 90.0, "Arrival places ship ahead of the return gate")
		_expect(not scene._cockpit.visible and not scene._deck.visible, "Both interiors clear after crossing")
		_expect(is_equal_approx(scene._reveal, 1.0) and not scene._manual_camera,
			"Crossing resets the camera move for the new sector")
		_expect(scene._effects.get_child_count() == 0, "V5 arrival does not play the legacy impact ring")
		_expect(await _wait_for(func() -> bool: return scene._music.active_track() == GameplayMusic.Track.REDSHIFT, 12),
			"The automatic score follows the fleet confrontation")
		_expect(await _wait_for(func() -> bool: return scene._skirmish_index > 0, 180), "Arrival activates the fleet encounter")
		_press(KEY_C)
		_expect(await _wait_for(func() -> bool: return scene._tactical and is_zero_approx(scene._reveal), 12),
			"Tactical view cancels the battle move")
		_press(KEY_C)
		_expect(await _wait_for(func() -> bool: return not scene._tactical and is_zero_approx(scene._reveal), 12),
			"Returning to chase does not restart the battle move")
		var contacts: Array[bool] = []
		scene._battle.impacted.connect(func(_point: Vector3, hostile: bool) -> void: contacts.append(hostile))
		_expect(await _wait_for(func() -> bool: return contacts.size() >= 2, 100) and contacts[0] and not contacts[1],
			"The opening exchange lands an incoming shot followed by a reply")
		_expect(not scene.transmit_corridor(), "The relay requires a calibrated route")
		_expect(await _wait_for(func() -> bool: return scene.chapter == scene.Chapter.PHOTOID and scene.phenomena.mode == Phenomena.View.PHOTOID, 420),
			"Approaching the disputed beacon starts the photoid strike")
		var position_during_scene: Vector3 = scene.player.position
		_expect(scene._battle.get_child_count() == 0, "The photoid cut clears combat effects")
		_expect(scene._music.active_track() == GameplayMusic.Track.PARALLAX, "The strike starts Parallax")
		_expect(is_equal_approx(scene.phenomena.playback_rate, 0.75), "Slower photoid clock")
		_expect(await _wait_for(func() -> bool: return scene.chapter == scene.Chapter.FOIL and scene.phenomena.frontier() > 4.0, 570),
			"Photoid is followed by an expanding foil front")
		_expect(scene.player.position.is_equal_approx(position_during_scene), "Cinematics leave the flight position intact")
		var close_distance: float = scene._camera.position.distance_to(Phenomena.CENTER)
		_press(KEY_F8)
		_expect(await _wait_for(func() -> bool:
			return scene.phenomena._classic_harbor.visible and not scene.phenomena._wide_harbor.visible
		, 12), "F8 switches to the original harbor during collapse")
		_expect(is_equal_approx(scene.phenomena.playback_rate, 0.82), "F8 preserves the ongoing foil clock")
		_press(KEY_F8)
		_expect(await _wait_for(func() -> bool:
			return scene.phenomena._wide_harbor.visible and scene.phenomena.mode == Phenomena.View.FOIL \
				and scene._camera.position.distance_to(Phenomena.CENTER) > 2.3 * close_distance
		, 420), "V2 pulls back to reveal the full harbor without restarting the sequence")
		_expect(await _wait_for(func() -> bool: return scene.chapter == scene.Chapter.FIND_ROUTE, 550),
			"Foil hands off to black hole observation")
		_expect(await _wait_for(func() -> bool: return scene._music.active_track() == GameplayMusic.Track.ANOMALY, 12),
			"The automatic score follows the black-hole observation")
		_expect(await _wait_for(func() -> bool: return scene._hud._spectrum.is_visible_in_tree(), 12),
			"Route observation displays the spectrum in the flight HUD")
		_expect(not scene.transmit_corridor(), "The lens must first be resolved")
		_press(KEY_RIGHT)
		_expect(await _wait_for(func() -> bool: return scene.scan.confirmed, 200), "Observation confirms the nursery ship")
		_expect(await _wait_for(func() -> bool: return scene._story.cue == Story.IDENTIFIED, 20),
			"Identification opens the nursery ship response")
		var direct_peak: float = scene.quarantine.peak
		_expect(not scene.quarantine.clear() and not scene.transmit_corridor(), "The polluted route blocks transmission")
		_press(KEY_BRACKETRIGHT)
		_expect(await _wait_for(func() -> bool: return scene.quarantine.layer == scene.quarantine.FLIGHT_LAYER + 1, 12),
			"Bracket key moves the visible slice")
		_expect(not scene.quarantine.clear(), "Scrolling the slice does not change the actual flight level")
		_press(KEY_UP)
		_expect(await _wait_for(func() -> bool: return scene.quarantine.clear(), 12),
			"The detour avoids the concentration threshold")
		print("Scan peaks: ", scan_peaks(scene.scan.spectrum), " | direct: ", direct_peak, " | detour: ", scene.quarantine.peak)
		_press(KEY_F)
		_expect(await _wait_for(func() -> bool:
			return scene.chapter == scene.Chapter.ACCORD and scene.phenomena.mode == Phenomena.View.FLIGHT
		, 10), "Route transmission starts the armistice")
		scene.set_visual_version(4)
		_expect(await _wait_for(func() -> bool: return scene._music.active_track() == GameplayMusic.Track.MOORINGS, 12),
			"The V4 armistice introduces the return theme")
		_press(KEY_G)
		var returned_to_gate := await _wait_for(func() -> bool: return scene.transit.eligible(scene.gate_relative()), 780)
		_expect(returned_to_gate, "Autopilot realigns with the return gate")
		if returned_to_gate:
			_press(KEY_E)
			_expect(await _wait_for(func() -> bool: return not scene.transit.active and scene.sector == 0 and scene.chapter == scene.Chapter.RETURNED, 245),
				"Return route reaches the original sector")

	print("Asteroids per sector: ", field.total, " | departure LOD triangles: ", lod_triangles,
		" | all-high triangles: ", high_triangles, " | failures: ", _failures)
	quit(0 if _failures == 0 else 1)

func _check_guidance() -> void:
	var ship := Craft.new()
	root.add_child(ship)
	ship.build(0, false)
	var gate := Node3D.new()
	root.add_child(gate)
	var dt := 1.0 / 60.0
	for start: Vector3 in [Vector3(0, 0, -223), Vector3(743, -276, 314), Vector3(0, 424, 41), Vector3(6, 0, 42)]:
		var pilot := Guidance.new()
		gate.basis = Basis(Vector3.UP, PI if start.y > 0 else 0.0)
		ship.position = gate.to_global(start)
		ship.basis = Basis.from_euler(Vector3(1.51, -2.9, 2.6))
		ship.speed = 58.0
		var peak := 0.0
		for frame in 2040:
			var before := ship.basis.get_rotation_quaternion()
			pilot.guide(ship, gate, false, dt)
			peak = maxf(peak, before.angle_to(ship.basis.get_rotation_quaternion()))
		var local := gate.to_local(ship.position)
		_expect(Transit.new().eligible(local) and is_zero_approx(ship.speed)
			and ship.basis.z.dot(gate.basis.z) > 0.999 and peak < deg_to_rad(2.1),
			"Autopilot turns smoothly and holds facing the gate from %s" % start)
	ship.free()
	gate.free()

func _check_handoff(scene: Node3D) -> void:
	var ship: Craft = scene.player
	var spawn := ship.position
	var g := InputEventKey.new()
	g.physical_keycode = KEY_G
	g.pressed = true
	for i in 4:
		scene._unhandled_input(g)
	_expect(not scene._aid, "Repeated G presses return control to the pilot")
	# Hold in the old partial-cockpit band and jitter across the handoff.
	ship.position = scene.gates[0].to_global(Vector3(0, 0, 82))
	scene._place_wing()
	var overlap := false
	for i in 60:
		scene._update_camera(1.0 / 60.0)
		overlap = overlap or (scene._observer.visible and scene._deck.visible)
	_expect(not overlap and scene._deck.visible and is_equal_approx(scene._gate_mix, 1.0),
		"Stopping on approach finishes the cockpit transition without showing the outer hull")
	for i in 30:
		ship.position.z = scene.gates[0].position.z + (87 if i % 2 == 0 else 84)
		scene._update_camera(1.0 / 60.0)
	_expect(is_equal_approx(scene._gate_mix, 1.0), "Minor course corrections do not reopen the exterior")
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	drag.relative = Vector2(-100, 0)
	for i in 100:
		scene._unhandled_input(drag)
	drag.relative = Vector2(10, 0)
	scene._unhandled_input(drag)
	_expect(is_zero_approx(scene._camera_yaw) and is_equal_approx(scene._head_look.x, 0.34),
		"Long cabin drags reverse immediately without changing exterior orbit")
	ship.position = spawn
	scene._place_wing()
	scene._camera_snap = true
	scene._update_camera(0.0)

func _check_story() -> void:
	var story := Story.new()
	story.select(Story.Chapter.DEPARTURE, 1.5, false, true)
	_expect(story.cue == Story.LOG, "Demo starts with the escort log")
	story.select(Story.Chapter.DEPARTURE, 1.5, false, false)
	_expect(story.cue == Story.QUICK_CALL, "Manual flight delivers the clue before early entry")
	story.select(Story.Chapter.PHOTOID, Phenomena.PHOTOID_HIT, false, true)
	_expect(story.cue.is_empty(), "Photoid impact is unobstructed")
	story.select(Story.Chapter.FIND_ROUTE, 25.0, false, false)
	_expect(story.cue.is_empty(), "Waiting cannot identify the ship")
	story.select(Story.Chapter.FIND_ROUTE, 26.0, true, false)
	story.select(Story.Chapter.FIND_ROUTE, 26.5, true, false)
	_expect(story.cue == Story.IDENTIFIED, "A late scan uses the actual confirmation time")
	story.select(Story.Chapter.FIND_ROUTE, 27.0, false, false)
	_expect(story.cue.is_empty(), "Changing scan target clears the previous response")
	story.select(Story.Chapter.RETURNED, 5.5, true, true)
	_expect(story.cue == Story.ANSWER, "Return resolves the opening call")

func scan_peaks(bins: PackedFloat32Array) -> String:
	return "6 Hz %.4f, 11 Hz %.4f" % [bins[12], bins[22]]

func _wait_for(condition: Callable, frames: int) -> bool:
	for i in frames:
		await physics_frame
		if condition.call():
			return true
	return false

func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)

func _expect(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
		push_error(description)
