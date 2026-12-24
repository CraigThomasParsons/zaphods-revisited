extends Node3D
## City of Ottawa context, see ../NOTICES.md.
const OFFSET := 1.82 # North walk spans Z=12..16 in the playable map.

func barrier(center: Vector3, size: Vector3) -> void:
	var solid := StaticBody3D.new()
	add_child(solid)
	solid.position = center
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	solid.add_child(collider)

## Basement washroom wing under the neighbouring building (see venue_v2.gd build_basement_washrooms).
const BASEMENT_WING := AABB(Vector3(-15.4, -1.9, 0.2), Vector3(9.6, 2.9, 6.6))

## Drop the flat bottom faces of a building mass so they do not show as a ceiling slab in the basement below.
func strip_underside(mi: MeshInstance3D) -> void:
	var src := mi.mesh as ArrayMesh
	if src == null:
		return
	var floor_y := mi.get_aabb().position.y + 0.30
	var out := ArrayMesh.new()
	for si in range(src.get_surface_count()):
		var mdt := MeshDataTool.new()
		if mdt.create_from_surface(src, si) != OK:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in range(mdt.get_face_count()):
			var low := 0
			for k in range(3):
				if mdt.get_vertex(mdt.get_face_vertex(f, k)).y <= floor_y:
					low += 1
			if low == 3:
				continue
			for k in range(3):
				var v := mdt.get_face_vertex(f, k)
				st.set_normal(mdt.get_vertex_normal(v))
				st.set_uv(mdt.get_vertex_uv(v))
				st.add_vertex(mdt.get_vertex(v))
		st.set_material(src.surface_get_material(si))
		out = st.commit(out)
	mi.mesh = out

func _ready() -> void:
	var venue := get_parent()
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file("res://assets/york.glb", state)
	if error != OK:
		push_error("Unable to load York Street: " + error_string(error))
		return
	var scene := document.generate_scene(state) as Node3D
	add_child(scene)
	scene.position.z += OFFSET
	for item in scene.find_children("*","MeshInstance3D",true,false):
		var mesh := item as MeshInstance3D
		if mesh.name.begins_with("Context base"):
			# Ground filler (top at Y=-0.31) would slice through the basement washrooms (floor Y=-1.44): sink it below them.
			mesh.position.y -= 1.70
		# Align illustrative lamps with party walls so they clear the shop signs.
		if mesh.name.begins_with("Post") or mesh.name.begins_with("Lantern") or mesh.name.begins_with("Cap"):
			if is_equal_approx(mesh.position.x,1.0):
				mesh.position.x = 5.95
			elif is_equal_approx(mesh.position.x,12.0):
				mesh.position.x = 7.55
			elif is_equal_approx(mesh.position.x,45.0):
				mesh.position.x = 43.0
		var p := mesh.global_position
		if mesh.name.begins_with("DXF") and (mesh.global_transform * mesh.get_aabb()).intersects(BASEMENT_WING):
			strip_underside(mesh)
		if mesh.name.begins_with("DXF"):
			var bounds := mesh.global_transform * mesh.get_aabb()
			if bounds.intersects(AABB(Vector3(-55,-1,10.5),Vector3(110,5,40))):
				mesh.create_trimesh_collision()
				var shape := mesh.get_child(0).get_child(0).shape as ConcavePolygonShape3D
				shape.backface_collision = true
		elif mesh.name.begins_with("Post"):
			barrier(p,Vector3(.12,3.36,.12))
		elif mesh.name.begins_with("Lantern"):
			venue.lamp(self,p-Vector3.UP*.3,Color("#ffca91"),7,3.8)
	# Smooth the two 14 cm curbs for the walking capsule.
	barrier(Vector3(0,-.15,14),Vector3(112,.30,4))
	barrier(Vector3(0,-.29,31.41),Vector3(112,.30,30.82))
	barrier(Vector3(0,-.15,48.82),Vector3(112,.30,4))
	venue.ramp(self,-56,56,16.4,16, -.14,0,"NorthCurb")
	venue.ramp(self,-56,56,46.42,46.82, -.14,0,"SouthCurb")
	for side in [-1,1]:
		barrier(Vector3(side*55,1,31),Vector3(.1,4,40))
	add_child(preload("res://frontages.gd").new())
	for south in [false,true]:
		var row := preload("res://shops.gd").new()
		row.south = south
		if south:
			row.rotation.y = PI
			row.position.z = 50.5
		else:
			row.position.z = 13.1
		add_child(row)
	barrier(Vector3(0,1,50.6),Vector3(112,4,.1))
