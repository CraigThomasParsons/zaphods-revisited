extends SceneTree
# Record the same route with either connection. Keyframes are feet x, y, z and heading.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := preload("res://trial.tscn").instantiate()
	root.add_child(scene)
	var p = scene.player
	p.set_physics_process(false)
	p.camera.rotation.x=deg_to_rad(-9)
	var path := [[-2.5,0,12,0],[-2.5,0,9.57,57],[-4.51,0,9.57,87],[-4.51,0,9.57,0],[-4.8,0,7.3,18]]
	if scene.shared:
		path.append_array([[-4.8,0,6.775,0],[-4.8,.375,5.65,0],[-4.8,.375,4.98,0],[-4.8,.375,4.98,-90],[3,.375,4.98,-90],[3,.375,4.98,-165]])
	else:
		path.append_array([[-4.8,0,5.5,0],[-4.8,.375,4.375,0],[-4.8,.375,4.375,-88],[-4.8,.375,4.375,-180],[-4.8,0,5.5,-170],[-4.8,0,6.4,-90],[0,0,6.4,-35],[0,0,3.8,-67],[3,0,3.8,-145],[3,0,4.525,-180],[3,.375,5.65,-180]])
	path.append_array([[3,.375,7.35,-130],[4.3,.375,8,-65],[4.3,.375,8,21],[3,.375,5.68,25]])
	if scene.shared:
		path.append_array([[3,.375,5,69],[0,.375,5,37],[0,.375,4.375,0],[0,0,3.25,0]])
	else:
		path.append_array([[3,0,4.525,35],[3,0,3.75,65],[0,0,3.75,0]])
	path.append_array([[0,0,-5,0],[0,0,-5,-85],[0,0,-5,-166]])
	var folder: String = "res://../dist/tour" + scene.version
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var frame := 0
	for i in range(1,path.size()):
		var a = path[i-1]
		var b = path[i]
		var start := Vector3(a[0],a[1],a[2])
		var end := Vector3(b[0],b[1],b[2])
		var count := ceili(15*maxf(start.distance_to(end)/2.25,absf(b[3]-a[3])/82))
		for j in count:
			var t := float(j)/count
			p.position=start.lerp(end,t)
			p.rotation.y=deg_to_rad(lerpf(a[3],b[3],smoothstep(0,1,t)))
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(folder+"/%04d.jpg"%frame,.93)!=OK:
				quit(1)
				return
			frame+=1
	print("Frames ",frame)
	quit()
