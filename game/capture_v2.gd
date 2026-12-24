extends SceneTree
## Render the showcase screenshots for public-zaphods/screenshots/ from main_v2.tscn.

const Views = preload("res://camera_poses_v2.gd")
const DEFAULT_TARGETS: Array[String] = ["bar_end", "holodeck", "bar_to_floor", "dance_floor", "barefax"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: Node = (load("res://main_v2.tscn") as PackedScene).instantiate()
	# Keep showcase captures independent of any user-saved layout.
	scene.set("persist_table_layout", false)
	root.add_child(scene)
	for _warmup: int in range(6):
		await process_frame

	var cli_args: PackedStringArray = OS.get_cmdline_user_args()
	var targets: Array[String] = []
	if cli_args.is_empty():
		targets = DEFAULT_TARGETS
	else:
		for arg: String in cli_args:
			targets.append(arg)

	for key: String in targets:
		if not Views.POSES.has(key):
			push_warning("capture_v2: unknown pose '%s'" % key)
			continue
		scene.call("apply_pose", key)
		for _frame: int in range(4):
			await process_frame
		var img: Image = root.get_texture().get_image()
		var pose_spec: Dictionary = Views.POSES[key] as Dictionary
		var out_path: String = ProjectSettings.globalize_path("res://../screenshots/" + str(pose_spec["file"]))
		img.save_png(out_path)
		print("SAVED: " + out_path)
	quit(0)
