extends SceneTree
## Renders the saved camera poses in camera_poses.gd to PNG files.
## Usage (needs a display; use xvfb-run on a headless machine):
##   godot --path . --script res://capture.gd -- --out /absolute/or/relative/dir [--pose sidewalk]
## The Compatibility renderer comes from project.godot (gl_compatibility).

const Poses = preload("res://camera_poses.gd")
const WARMUP_FRAMES := 4

func _initialize() -> void:
	call_deferred("run")

func user_args() -> Dictionary:
	var args := OS.get_cmdline_user_args()
	var parsed := {"out": "screenshots", "pose": ""}
	var i := 0
	while i < args.size():
		if args[i] == "--out" and i + 1 < args.size():
			parsed.out = args[i + 1]
			i += 1
		elif args[i] == "--pose" and i + 1 < args.size():
			parsed.pose = args[i + 1]
			i += 1
		i += 1
	return parsed

func run() -> void:
	var opts := user_args()
	var names: Array = Poses.names()
	if opts.pose != "":
		if not Poses.POSES.has(opts.pose):
			push_error("Unknown pose '%s'. Known poses: %s" % [opts.pose, ", ".join(names)])
			quit(2)
			return
		names = [opts.pose]
	if DisplayServer.get_name() == "headless":
		push_error("Screenshot capture needs a rendering display; run without --headless (e.g. under xvfb-run).")
		quit(2)
		return
	var out_dir: String = opts.out
	if not out_dir.is_absolute_path():
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	var mk := DirAccess.make_dir_recursive_absolute(out_dir)
	if mk != OK:
		push_error("Cannot create output directory %s (error %d)" % [out_dir, mk])
		quit(2)
		return

	var world := preload("res://trial.tscn").instantiate()
	root.add_child(world)
	var p = world.player
	p.test_mode = true
	p.set_physics_process(false)
	var method := str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	print("Godot ", Engine.get_version_info().string, " | renderer: ", method, " | driver: ", RenderingServer.get_current_rendering_driver_name())

	var failed := false
	for pose_name in names:
		var pose: Dictionary = Poses.POSES[pose_name]
		p.position = pose.feet
		p.velocity = Vector3.ZERO
		p.rotation = Vector3(0.0, deg_to_rad(pose.yaw_deg), 0.0)
		p.camera.rotation = Vector3(deg_to_rad(pose.pitch_deg), 0.0, 0.0)
		p.camera.fov = pose.get("fov", Poses.FOV)
		p.camera.current = true
		for i in range(WARMUP_FRAMES):
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path: String = out_dir.path_join(pose.file)
		var err := image.save_png(path)
		if err != OK:
			push_error("FAIL: could not save %s (error %d)" % [path, err])
			failed = true
			continue
		print("SAVED: %s -> %s (%dx%d) eye=%s yaw=%.1f pitch=%.1f" % [pose_name, path, image.get_width(), image.get_height(), str(p.camera.global_position), pose.yaw_deg, pose.pitch_deg])
	quit(1 if failed else 0)
