extends "res://venue.gd"

var shared := "--shared" in OS.get_cmdline_user_args()
var version := "B" if shared else "A"
const Views = preload("res://camera_poses.gd")

func add_brush(group: String, pts: Array[Vector3], textures_in: Array[String], faces: Array) -> void:
	if group in ["inferred_front_seating_and_risers","placeholder_restrooms_classic"]:
		return
	if group == "worldspawn" and textures_in[0] == "dancefloor_dark" and brush_count == 0:
		brush_count += 1
		return
	if shared and group == "confirmed_bar_stairs_both_ends" and pts[0].y < 0:
		return
	super.add_brush(group, pts, textures_in, faces)

func vec(v: Array) -> Vector3:
	return Vector3(v[0],v[1],v[2])

func add_interior_details() -> void:
	super.add_interior_details()
	group_node("placeholder_restrooms_classic").free()
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://" + version + ".json"))
	var g := group_node("inferred_review")
	for row in data.boxes:
		var a := vec(row[1])
		var b := vec(row[2])
		var mat := flat_material(Color(row[3]), 1.1 if row[0]=="Glow" else 0.0)
		if row[0]=="Ground":
			mat = tex_material("dancefloor_dark",1.0)
		if row[0]=="Vinyl":
			mat = tex_material("booth_vinyl",1.0)
		add_box(g,(a+b)/2,b-a,mat,row[4],row[0])
	for r in data.ramps:
		ramp(g,r[0],r[1],r[2],r[3],0,.375,"Steps")
	ramp_x(g,-5,-7,8.9,10.2,0,-1.19,"BasementRun")
	lamp(g,Vector3(-3.4,2.45,9.53),WARM,4.2,2.2)
	lamp(g,Vector3(-5.8,0.5,9.5),CYAN,2.6,1.3)
	lamp(g,Vector3(4.8,2.7,7.5),AMBER,5.8,2.3)
	lamp(g,Vector3(2.2,2.4,9),PINK,3.6,1.2)
	label3d(g,"COAT CHECK",Vector3(-6.8,2.33,7.8),.002,AMBER).rotation.y=PI/2
	label3d(g,"TICKETS",Vector3(-3.6,.78,8.93),.0014,WARM)
	label3d(g,"ATM",Vector3(-2.52,1.49,8.66),.0013,CYAN)
	label3d(g,"WC  ↓",Vector3(-5.12,1.42,10.14),.002,CYAN).rotation.y=PI
	if shared:
		var stairs := group_node("confirmed_bar_stairs_both_ends")
		stairs.get_node("RampEntranceEndStairs").free()
		for n in stairs.get_node("BarStairNosingAccents").get_children():
			if n.position.z>0:
				n.free()

func _process(delta: float) -> void:
	super._process(delta)
	var p := player.position
	if p.x > 16 and p.x < 26 and p.z < 12:
		location.text = "YORK STREET"
	elif p.z>5.65 and p.z<10.25:
		location.text = "HOLODECK" if p.x>=2 else ("WC STAIRS" if p.y<-.05 else "VESTIBULE  /  COAT CHECK")
	elif shared and p.z>=4.375 and p.z<=5.65 and p.x<4 and p.x>=-6.5:
		location.text="SHARED LANDING"
	location.text = "TRIAL " + version + "   /   " + location.text

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var i: int = e.physical_keycode - KEY_1
		if e.physical_keycode == KEY_0:
			i = 9
		elif e.physical_keycode >= KEY_F3 and e.physical_keycode <= KEY_F7:
			i = 10 + e.physical_keycode - KEY_F3
		if i>=0 and i<15:
			var view: Dictionary = Views.POSES[Views.names()[i+2]]
			player.position=view.feet
			player.velocity=Vector3.ZERO
			player.rotation.y=deg_to_rad(view.yaw_deg)
			player.camera.rotation.x=deg_to_rad(view.pitch_deg)
