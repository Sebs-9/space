extends SceneTree

const WARM_UP := 36
const SAMPLES := 180

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run the benchmark with a visible rendering window.")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var scene := preload("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	scene.set_physics_process(false)
	scene._showcase = true
	for i in 4:
		await process_frame
	print("Adapter: ", RenderingServer.get_video_adapter_name(), " | viewport: ", root.get_texture().get_size())
	print("setting,rock_triangles,median_frame_ms,p95_frame_ms,last_draw_calls")
	for mode in 3:
		scene.set_asteroid_mode(mode)
		await _measure(scene.fields[0].MODE_NAMES[mode], scene.fields[0].submitted_triangles)
	scene.set_asteroid_mode(0)
	for steps in scene.QUALITY:
		scene._sky.set_shader_parameter("ray_steps", steps)
		await _measure("VOLUME %d" % steps, scene.fields[0].submitted_triangles)
	quit()

func _measure(label: String, triangles: int) -> void:
	for i in WARM_UP:
		await process_frame
	var samples := PackedFloat64Array()
	var previous := Time.get_ticks_usec()
	for i in SAMPLES:
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append((now - previous) / 1000.0)
		previous = now
	samples.sort()
	var p50 := (samples[int(SAMPLES * 0.5) - 1] + samples[int(SAMPLES * 0.5)]) * 0.5
	var p95 := samples[ceili(SAMPLES * 0.95) - 1]
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("%s,%d,%.3f,%.3f,%d" % [label, triangles, p50, p95, calls])
