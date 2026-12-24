extends SceneTree
## Render the 5 showcase screenshots for public-zaphods/screenshots/ from main_v2.tscn.

const Views = preload("res://camera_poses_v2.gd")
const TARGETS := ["bar_end", "holodeck", "bar_to_floor", "dance_floor", "barefax"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: Node = load("res://main_v2.tscn").instantiate()
	scene.persist_table_layout = false
	root.add_child(scene)
	for _i in range(6):
		await process_frame
	var gallery := "--gallery" in OS.get_cmdline_user_args()
	if gallery:
		for layer in scene.find_children("*", "CanvasLayer", true, false):
			layer.hide()
	for key in TARGETS:
		scene.call("apply_pose", key)
		for _j in range(4):
			await process_frame
		var img := root.get_texture().get_image()
		var out_path: String = ProjectSettings.globalize_path("res://../screenshots/" + Views.POSES[key].file)
		var err: Error
		if gallery:
			out_path = out_path.get_base_dir().path_join(key + ".webp")
			err = img.save_webp(out_path, true, 0.88)
		else:
			err = img.save_png(out_path)
		if err != OK:
			quit(1)
			return
		print("SAVED: " + out_path)
	quit(0)
