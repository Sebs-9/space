extends SceneTree

# Run with --script res://tools/cinematic.gd. Pass -- --frames-dir=/absolute/path
# to save native PNG frames, -- --raw-file=/absolute/path for RGB24,
# or -- --stills=/absolute/path for shot contact sheets.
const Phenomena = preload("res://scripts/phenomena.gd")
const Flight = preload("res://scripts/main.gd")
const CinematicGrade = preload("res://scripts/cinematic_grade.gd")
const FPS := 30
const LENGTH := 33.0
const RESOLUTION := Vector2i(2560, 1080)
const SHOT_STARTS := [0.0, 4.6, 9.2, 11.7, 15.8, 20.0, 27.4]
const STILLS := [2.2, 7.1, 10.5, 13.8, 18.8, 24.8, 29.8]

var _viewport := SubViewport.new()
var _scene: Flight
var _camera: Camera3D
var _grade := CinematicGrade.new()
var _title := Label.new()
var _shot := -1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The cinematic requires a display-capable renderer.")
		quit(1)
		return
	var frame_dir := ""
	var still_dir := ""
	var raw_path := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--frames-dir="):
			frame_dir = argument.trim_prefix("--frames-dir=")
		elif argument.begins_with("--raw-file="):
			raw_path = argument.trim_prefix("--raw-file=")
		elif argument.begins_with("--stills="):
			still_dir = argument.trim_prefix("--stills=")
	if frame_dir.is_empty() and still_dir.is_empty() and raw_path.is_empty():
		Engine.max_fps = FPS
	var directory := frame_dir if still_dir.is_empty() else still_dir
	if not directory.is_empty() and DirAccess.make_dir_recursive_absolute(directory) != OK:
		push_error("Cannot create capture directory: " + directory)
		quit(1)
		return

	var raw: FileAccess
	if not raw_path.is_empty():
		raw = FileAccess.open(raw_path, FileAccess.WRITE)
		if raw == null:
			push_error("Cannot open raw capture: " + raw_path)
			quit(1)
			return

	_viewport.size = RESOLUTION
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	var monitor := TextureRect.new()
	monitor.texture = _viewport.get_texture()
	monitor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	monitor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(monitor)
	monitor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene = preload("res://main.tscn").instantiate()
	_viewport.add_child(_scene)
	_scene.set_process(false)
	_scene.set_physics_process(false)
	_scene.set_process_unhandled_input(false)
	_scene._hud.hide()
	_scene._observer.hide()
	_camera = _scene._camera
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_build_post()

	if not still_dir.is_empty():
		for index in STILLS.size():
			_set_frame(STILLS[index])
			await process_frame
			RenderingServer.force_draw(false, 1.0 / FPS)
			if not _save(still_dir.path_join("shot-%02d.png" % (index + 1))):
				return
	else:
		for frame in roundi(LENGTH * FPS):
			_set_frame(float(frame) / FPS)
			await process_frame
			if raw != null or not frame_dir.is_empty():
				RenderingServer.force_draw(false, 1.0 / FPS)
			if raw != null:
				var image := _viewport.get_texture().get_image()
				if image == null or image.get_size() != RESOLUTION:
					push_error("Invalid cinematic capture at frame " + str(frame))
					quit(1)
					return
				image.convert(Image.FORMAT_RGB8)
				if not raw.store_buffer(image.get_data()):
					push_error("Unable to write frame " + str(frame))
					quit(1)
					return
			elif not frame_dir.is_empty() and not _save(frame_dir.path_join("frame-%05d.png" % frame)):
				return
			if (raw != null or not frame_dir.is_empty()) and frame % FPS == 0:
				print("Cinematic time: ", frame / float(FPS), " s")
	if raw != null:
		raw.close()
	quit()

func _save(path: String) -> bool:
	var image := _viewport.get_texture().get_image()
	if image == null or image.get_size() != RESOLUTION or image.save_png(path) != OK:
		push_error("Capture failed: " + path)
		quit(1)
		return false
	return true

func _build_post() -> void:
	_grade.layer = 20
	_viewport.add_child(_grade)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 52)
	_title.add_theme_color_override("font_color", Color("#e1edf8"))
	_title.add_theme_color_override("font_outline_color", Color("#162a3a"))
	_title.add_theme_constant_override("outline_size", 4)
	_grade.add_child(_title)
	_title.position = Vector2(0, 905)
	_title.size.x = RESOLUTION.x

func _set_frame(time: float) -> void:
	var index := 0
	for i in range(1, SHOT_STARTS.size()):
		if time < SHOT_STARTS[i]:
			break
		index = i
	if index != _shot:
		_shot = index
		_begin_shot()
	var elapsed := time - float(SHOT_STARTS[_shot])
	_scene.player.visual_bank(sin(time * 1.11) * 0.094, 0.1, false)
	_scene.gate_waves.advance(1.0 / FPS)
	match _shot:
		0:
			_scene.player.position = Vector3(-0.5, 0.0, 27.0 - elapsed * 4.2)
			var nose := _scene.player.position + Vector3(0, 0.2, -2.1)
			_pose(nose + Vector3(9.7 - elapsed * 0.43, -2.5 + elapsed * 0.54, -10 + elapsed * 0.35), nose, 32.0)
		1:
			_scene.player.position = Vector3(-5.0 + elapsed * 0.8, -2.2, -69.0 - elapsed * 12.0)
			_scene._place_wing()
			var wing_view: Vector3 = _scene.player.position + Vector3(5.6, 1.9, 16.7)
			var gate := Vector3(0, 0, -162.0)
			_pose(wing_view, _scene.player.position.lerp(gate, 0.28), 56.0)
			_scene._gate_materials[0].set_shader_parameter("charge", 0.2 + elapsed * 0.16)
		2:
			_scene._tunnel.set_shader_parameter("sector", 0.0)
			_scene._tunnel.set_shader_parameter("progress", clampf(elapsed / 2.5, 0.14, 0.84))
		3:
			_scene.phenomena.elapsed = minf(elapsed * 1.34, 5.35)
			_scene.phenomena.advance(0.0)
			var star_origin := Phenomena.CENTER
			_pose(star_origin + Vector3(16.0 - elapsed * 5.0, 9.0 - elapsed, 101.0 + elapsed * 8.0),
				star_origin + Vector3(5.0, 2.0, 0.0), 29.0)
		4:
			_scene.phenomena.elapsed = 1.7 + elapsed * 1.54
			_scene.phenomena.advance(0.0)
			_pose(Phenomena.CENTER + Vector3(24 + elapsed * 16.0, 28 - elapsed * 10.3, 145 - elapsed * 4.0),
				Phenomena.CENTER + Vector3(0, 0, 0), 39.5)
		5:
			var center := Phenomena.HOLE
			var push := smoothstep(0.0, 6.9, elapsed)
			var offset := Vector3(95.0 - push * 151.0, 33.0 - push * 15.0, 235.0 - push * 95.0)
			_pose(center + offset, center + Vector3(-8.0 * (1.0 - push), 0, 0), 29.0 + push * 9.0)
		6:
			_scene.player.position = Vector3(2.0 - elapsed * 0.36, -1.8, -32.0 - elapsed * 12.5)
			_scene._place_wing()
			var destination := _scene.player.position.lerp(Vector3(0, 0, -162.0), 0.34)
			_pose(_scene.player.position + Vector3(-19.0 + elapsed * 2.0, 9.0 - elapsed * 0.95, 20.0),
				destination, 49.0)
	_scene.phenomena.update_view(_camera, _scene.sector, false)
	_scene.fields[_scene.sector].update_view(_camera.global_position)
	_grade.material.set_shader_parameter("grain_time", time * FPS)
	_grade.material.set_shader_parameter("exposure", 0.90 if _shot == 5 else (1.04 if _shot == 0 else 0.97))
	var fade := smoothstep(0.0, 0.8, time) * (1.0 - smoothstep(31.55, LENGTH, time))
	if _shot == 5:
		fade *= lerpf(0.18, 1.0, smoothstep(0.0, 0.65, elapsed))
	_grade.material.set_shader_parameter("visibility", fade)
	_title.text = "THE CALDERA ACCORD" if _shot == 0 else "EVACUATION COMPLETE"
	_title.visible = _shot == 0 or _shot == 6
	_title.modulate.a = smoothstep(0.83, 1.38, time) * (1.0 - smoothstep(3.6, 4.5, time)) if _shot == 0 		else smoothstep(29.4, 30.3, time) * (1.0 - smoothstep(32.3, LENGTH, time))

func _begin_shot() -> void:
	_scene.sector = 1 if _shot in [3, 4, 5] else 0
	_scene._apply_sector()
	_scene._sky.set_shader_parameter("ray_steps", 36)
	_scene.set_cinematic_lighting(false)
	for escort in _scene._escort:
		escort.visible = _shot == 1 or _shot == 6
	for opponent in _scene._opposition:
		opponent.hide()
	_scene.player.visible = _shot in [0, 1, 6]
	_scene._overlay.visible = _shot == 2
	_scene._key_light.light_energy = 1.26 if _shot in [0, 6] else 1.12
	_scene._rim_light.light_energy = 1.21 if _shot in [0, 6] else 0.81
	var view := Phenomena.View.FLIGHT
	match _shot:
		3:
			view = Phenomena.View.PHOTOID
		4:
			view = Phenomena.View.FOIL
		5:
			view = Phenomena.View.BLACK_HOLE
	_scene.phenomena.start(view)
	if _shot == 2:
		_pose(Vector3(0, 0, -135), Vector3(0, 0, -162), 51.0)

func _pose(position: Vector3, target: Vector3, lens_angle: float) -> void:
	_camera.position = position
	_camera.look_at(target)
	_camera.fov = lens_angle
