extends Node3D
## Zaphod Beeblebrox at 27 York Street: Walkthrough v2 (Sketch + Photo Synthesis)
## Coordinate system (matches exterior York Street & 27 York facade):
##   X: -5.80 (West / Bar / Left) .. +5.80 (East / Holodeck / DJ / Right) -> 11.60 m clear width
##   Z: +10.25 (South / York St interior wall) .. -16.25 (North / rear stage wall) -> 26.50 m deep
##   Y: 0.00 = sidewalk, vestibule, lobby, center walkway & dance floor
##      +0.54 = raised bar deck, Holodeck, step-up booths, DJ booth (3 x 0.18 m risers)
##      +0.18 = left dance-floor banquette riser
##      +0.91 = main stage (3 ft)
##      -1.44 = basement washroom corridor & washrooms
## Ceilings:
##   3.08 m continuous 2'x4' acoustic drop-tile ceiling across front & middle lounge (Z: +10.25..-4.40)
##   4.30 m dark open club ceiling over dance floor & stage (Z: -4.40..-16.25)

const Walker = preload("res://walker.gd")
const Views = preload("res://camera_poses_v2.gd")
const FloorPlan = preload("res://floor_plan_v2.gd")
const TableMover = preload("res://table_mover.gd")

const MAP_PATH := "res://maps/zaphods_27_york_starter.map"
const TEX_DIR := "res://assets/textures/starter/"
const U := 1.0 / 32.0

# Room bounds
const X_LEFT := -5.80
const X_RIGHT := 5.80
const Z_FRONT := 10.25
const Z_LOUNGE_END := -4.40
const Z_BACK := -16.25
const LOUNGE_CEIL_Y := 3.08
const CLUB_CEIL_Y := 4.30
const DECK_Y := 0.54
const STAGE_Y := 0.91

# Palette
const CYAN := Color(0.25, 0.95, 1.0)
const PINK := Color(1.0, 0.20, 0.75)
const AMBER := Color(1.0, 0.72, 0.38)
const WARM := Color(1.0, 0.78, 0.50)
const UV_MAGENTA := Color(0.84, 0.24, 1.0)
const UV_BLUE := Color(0.32, 0.42, 1.0)
const RED := Color(1.0, 0.16, 0.12)
const DEEP_RED := Color(0.95, 0.03, 0.02)
const STAIR_WARM := Color(1.0, 0.72, 0.36)
const COOL_WHITE := Color(0.78, 0.94, 1.0)
const GREEN_NEON := Color(0.25, 1.0, 0.48)

var web_controls: JavaScriptObject
var persist_table_layout: bool = true
var player: CharacterBody3D
var location: Label
var hud_panel: ColorRect
var help_label: Label
var floor_plan: Node2D
var hud_visible := true
var textures := {}
var materials := {}
var groups := {}

func _ready() -> void:
	setup_environment()
	build_exterior_facade_from_map()
	add_facade_details()
	add_street()
	build_shell_and_ceilings()
	build_vestibule_wc_and_coat_check()
	build_raised_bar_zone()
	build_holodeck_and_right_booths()
	build_center_columns()
	build_left_dancefloor_benches()
	build_angled_dj_booth_and_east_wall()
	build_dancefloor_pillars_and_stage()
	add_lighting()
	make_walker()
	make_hud()
	var mover := TableMover.new()
	mover.name = "TableMover"
	mover.persist_layout = persist_table_layout
	add_child(mover)
	if OS.has_feature("web"):
		web_controls = JavaScriptBridge.create_callback(_web_input)
		await RenderingServer.frame_post_draw
		var browser: JavaScriptObject = JavaScriptBridge.get_interface("window")
		if browser != null and browser.zaphodsReady != null:
			browser.zaphodsReady(web_controls)

## Handles touch joystick, look swipes, and view jumps forwarded from web/club.js in browser builds.
func _web_input(args: Array) -> void:
	match args[0]:
		"jump":
			if args[1] == "entrance":
				player.reset_walk()
			else:
				apply_pose(str(args[1]))
		"move":
			player.touch_direction = Vector2(float(args[1]), float(args[2])).limit_length()
		"look":
			player.rotate_y(-float(args[1]))
			player.camera.rotation.x = clampf(player.camera.rotation.x - float(args[2]), -1.35, 1.35)
		"touch":
			get_node("HUD").hide()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# ---------- helpers (compatible with york.gd & frontages.gd) ----------

func map_to_godot(p: Vector3) -> Vector3:
	return Vector3(p.x * U, p.z * U, -p.y * U)

func group_node(gname: String) -> Node3D:
	if groups.has(gname):
		return groups[gname]
	var g := Node3D.new()
	g.name = gname
	add_child(g)
	groups[gname] = g
	return g

func texture(tname: String) -> Texture2D:
	if not textures.has(tname):
		textures[tname] = load(TEX_DIR + tname + ".png")
	return textures[tname]

func tex_material(tname: String, tile_m: float, emission := Color.BLACK, energy := 0.0) -> StandardMaterial3D:
	var id := "%s|%.3f|%s|%.2f" % [tname, tile_m, str(emission), energy]
	if materials.has(id):
		return materials[id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(tname)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.88
	if tile_m > 0.0:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / tile_m
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	materials[id] = m
	return m

func flat_material(color: Color, energy := 0.0, unshaded := false) -> StandardMaterial3D:
	var id := "flat|%s|%.2f|%s" % [color.to_html(), energy, str(unshaded)]
	if materials.has(id):
		return materials[id]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.78
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materials[id] = m
	return m

## Procedural woven ribbed heather blue-grey tweed upholstery fabric (matches classic Zaphod's couches).
func couch_fabric_material() -> StandardMaterial3D:
	var id := "procedural_couch_woven_rib_tweed"
	if materials.has(id):
		return materials[id]
	var sz := 128
	var alb_img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var nrm_img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var heights := PackedFloat32Array()
	heights.resize(sz * sz)

	# 16 vertical corded ribs across 128 px (8 px per rib) + fine diagonal herringbone/tweed yarn weave.
	for py in range(sz):
		for px in range(sz):
			var rib_phase := float(px % 8) / 8.0 * TAU
			var rib := 0.5 + 0.5 * cos(rib_phase - PI) # 0 in valley, 1 at crest
			var rib_ridge := pow(rib, 0.72)
			# Herringbone / diagonal woven tweed micro-pattern flipping every rib
			var rib_idx := int(px / 8)
			var diag := ((px + py) if (rib_idx % 2 == 0) else (px - py + sz * 4)) % 4
			var weave := 1.0 if (diag == 0 or diag == 1) else 0.0
			# Deterministic salt-and-pepper tweed yarn fleck hash
			var h := float(((px * 73856093) ^ (py * 19349663) ^ ((px >> 1) * 83492791)) & 255) / 255.0
			var fleck := 1.0 if (h > 0.74 and weave > 0.5) else (0.35 if weave > 0.5 else 0.0)
			var grain := (h - 0.5) * 0.09
			var height_val := clampf(rib_ridge * 0.72 + weave * 0.16 + fleck * 0.12, 0.0, 1.0)
			heights[py * sz + px] = height_val

			# Dusty slate blue-grey base with dark charcoal valleys & light heather silver-blue tweed flecks
			var base_r := lerpf(0.13, 0.34, rib_ridge) + fleck * 0.22 + grain
			var base_g := lerpf(0.15, 0.37, rib_ridge) + fleck * 0.23 + grain
			var base_b := lerpf(0.20, 0.46, rib_ridge) + fleck * 0.26 + grain
			# Slight dark horizontal weft micro-thread every 2 px
			if py % 2 == 1:
				base_r *= 0.90
				base_g *= 0.90
				base_b *= 0.92
			alb_img.set_pixel(px, py, Color(clampf(base_r, 0.0, 1.0), clampf(base_g, 0.0, 1.0), clampf(base_b, 0.0, 1.0), 1.0))

	# Convert height field to tangent-space normal map for realistic cloth sheen under club lighting.
	for py in range(sz):
		var ym := (py - 1 + sz) % sz
		var yp := (py + 1) % sz
		for px in range(sz):
			var xm := (px - 1 + sz) % sz
			var xp := (px + 1) % sz
			var dx := (heights[py * sz + xp] - heights[py * sz + xm]) * 2.2
			var dy := (heights[yp * sz + px] - heights[ym * sz + px]) * 1.6
			var n := Vector3(-dx, -dy, 1.0).normalized()
			nrm_img.set_pixel(px, py, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))

	alb_img.generate_mipmaps()
	nrm_img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(alb_img)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(nrm_img)
	m.normal_scale = 0.85
	m.roughness = 0.92
	m.metallic = 0.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 0.34
	materials[id] = m
	return m

func add_box(parent: Node, center: Vector3, size: Vector3, mat: Material, solid := true, node_name := "") -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	var holder: Node3D
	if solid:
		var body := StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)
		body.add_child(visual)
		holder = body
	else:
		holder = visual
	if node_name != "":
		holder.name = node_name
	parent.add_child(holder)
	holder.position = center
	return holder

func box_bounds(parent: Node, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, solid := true, node_name := "") -> Node3D:
	var c := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var s := Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	return add_box(parent, c, s, mat, solid, node_name)

func register_movable_table(table_root: Node3D, label: String) -> Node3D:
	table_root.add_to_group("movable_table")
	table_root.set_meta("table_label", label)
	for child in table_root.find_children("*", "StaticBody3D", true, false):
		child.set_meta("movable_table_root", table_root)
	return table_root

const TABLE_CATALOG := [
	{"kind": "stadium_fin", "name": "Stadium Drink Table (Black w/ Fin)", "desc": "1.48 × 0.44 m · high-top w/ divider fin"},
	{"kind": "stadium_plain", "name": "Stadium Drink Table (Dark Grey)", "desc": "1.15 × 0.48 m · twin-leg drink table"},
	{"kind": "round_cocktail", "name": "Round Cocktail Table (Wood)", "desc": "0.68 m dia · single pedestal"},
	{"kind": "square_hightop", "name": "Square Bar High-Top (Wood Rim)", "desc": "0.62 × 0.62 m · bar elbow / bulge style"},
	{"kind": "booth_rounded", "name": "Booth Rounded Table (Wood)", "desc": "0.90 × 1.15 m · right-side booth table"},
	{"kind": "holodeck_long", "name": "Holodeck Long Table (Wood)", "desc": "0.92 × 1.50 m · large rounded table"},
	{"kind": "holodeck_curved", "name": "Holodeck Curved Table (Black w/ Cans)", "desc": "Signature kidney-rounded black table"},
]

## Spawn any table preset dynamically (used by TableMover create menu & layout loader).
func spawn_table_by_kind(kind: String, pos: Vector3, yaw_deg := 0.0, custom_name := "", custom_label := "") -> Node3D:
	var parent := group_node("SpawnedTables")
	var wood_rim := flat_material(Color(0.58, 0.36, 0.18))
	var tbl_top := flat_material(Color(0.08, 0.07, 0.08))
	var tbl_wood := flat_material(Color(0.42, 0.25, 0.14))
	var tbl_dark := flat_material(Color(0.07, 0.06, 0.08))
	tbl_dark.roughness = 0.25
	var leg_mat := flat_material(Color(0.20, 0.20, 0.24))
	var stadium_leg := flat_material(Color(0.08, 0.08, 0.10))
	var stadium_top := flat_material(Color(0.06, 0.06, 0.07))
	stadium_top.roughness = 0.28

	var node_name := custom_name if custom_name != "" else ("CustomTable_%s_%d" % [kind, Time.get_ticks_usec() % 1000000])
	var holder: Node3D = null
	var default_lbl := "Custom Table"

	match kind:
		"stadium_fin":
			default_lbl = "Stadium Table (Fin)"
			holder = add_stadium_drink_table(parent, pos, 1.48, 0.44, 0.96, yaw_deg, stadium_top, stadium_leg, true, node_name, custom_label if custom_label != "" else default_lbl)
		"stadium_plain":
			default_lbl = "Stadium Table"
			holder = add_stadium_drink_table(parent, pos, 1.15, 0.48, 0.92, yaw_deg, flat_material(Color(0.14, 0.13, 0.15)), stadium_leg, false, node_name, custom_label if custom_label != "" else default_lbl)
		"round_cocktail":
			default_lbl = "Round Cocktail Table"
			holder = Node3D.new()
			holder.name = node_name
			holder.position = pos
			holder.rotation.y = deg_to_rad(yaw_deg)
			parent.add_child(holder)
			add_cyl(holder, Vector3(0.0, 0.37, 0.0), 0.04, 0.74, flat_material(Color(0.18, 0.18, 0.20)), true)
			add_cyl(holder, Vector3(0.0, 0.75, 0.0), 0.34, 0.04, flat_material(Color(0.24, 0.15, 0.11)), true)
			register_movable_table(holder, custom_label if custom_label != "" else default_lbl)
		"square_hightop":
			default_lbl = "Square High-Top"
			holder = Node3D.new()
			holder.name = node_name
			holder.position = pos
			holder.rotation.y = deg_to_rad(yaw_deg)
			parent.add_child(holder)
			add_cyl(holder, Vector3(0.0, 0.48, 0.0), 0.04, 0.96, flat_material(Color(0.12, 0.12, 0.14)), true, "Pedestal")
			add_box(holder, Vector3(0.0, 0.98, 0.0), Vector3(0.62, 0.045, 0.62), wood_rim, true, "Rim")
			deco(holder, Vector3(0.0, 0.99, 0.0), Vector3(0.54, 0.035, 0.54), tbl_top, "Top")
			register_movable_table(holder, custom_label if custom_label != "" else default_lbl)
		"booth_rounded":
			default_lbl = "Booth Rounded Table"
			holder = add_rounded_table(parent, pos, 0.90, 1.15, tbl_wood, leg_mat, node_name, custom_label if custom_label != "" else default_lbl)
			holder.rotation.y = deg_to_rad(yaw_deg)
		"holodeck_long":
			default_lbl = "Holodeck Long Table"
			holder = add_rounded_table(parent, pos, 0.92, 1.50, tbl_wood, leg_mat, node_name, custom_label if custom_label != "" else default_lbl)
			holder.rotation.y = deg_to_rad(yaw_deg)
		"holodeck_curved":
			default_lbl = "Holodeck Curved Table"
			holder = Node3D.new()
			holder.name = node_name
			holder.position = pos
			holder.rotation.y = deg_to_rad(yaw_deg)
			parent.add_child(holder)
			add_cyl(holder, Vector3(0.0, 0.37, 0.0), 0.05, 0.74, leg_mat, true)
			add_box(holder, Vector3(-0.09, 0.75, 0.0), Vector3(0.92, 0.045, 0.72), tbl_dark, true, "Rect")
			add_cyl(holder, Vector3(0.37, 0.75, 0.0), 0.36, 0.045, tbl_dark, true, "Lobe")
			var can_white := flat_material(Color(0.86, 0.86, 0.90))
			var can_blue := flat_material(Color(0.20, 0.36, 0.82))
			for cp: Vector3 in [Vector3(-0.27, 0.84, -0.06), Vector3(-0.09, 0.84, 0.10), Vector3(0.27, 0.84, -0.04), Vector3(0.43, 0.84, 0.06)]:
				add_cyl(holder, cp, 0.032, 0.13, can_white)
				add_cyl(holder, cp + Vector3(0, 0.02, 0), 0.033, 0.045, can_blue)
			register_movable_table(holder, custom_label if custom_label != "" else default_lbl)
		_:
			return null

	if holder != null:
		holder.set_meta("table_kind", kind)
		holder.set_meta("is_spawned", true)
	return holder

func deco(parent: Node, center: Vector3, size: Vector3, mat: Material, node_name := "") -> Node3D:
	return add_box(parent, center, size, mat, false, node_name)

## Extrude a convex 2D XZ polygon from y0 to y1 with outward normals and exact convex collision.
func add_prism(parent: Node, pts_xz: Array, y0: float, y1: float, mat: Material, solid := true, node_name := "") -> Node3D:
	var n := pts_xz.size()
	var area := 0.0
	for i in range(n):
		var a: Vector2 = pts_xz[i]
		var b: Vector2 = pts_xz[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	# Godot SurfaceTool uses CW front-face winding: when viewed from +Y onto (X right, Z south),
	# signed area = sum(a.x*b.y - b.x*a.y) > 0 is CW -> top cap faces +Y and side walls face outward!
	var poly: Array[Vector2] = []
	if area < 0.0:
		for i in range(n - 1, -1, -1):
			poly.append(pts_xz[i])
	else:
		for i in range(n):
			poly.append(pts_xz[i])

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Top cap (+Y normal, CW from above)
	for i in range(1, n - 1):
		var v0 := Vector3(poly[0].x, y1, poly[0].y)
		var v1 := Vector3(poly[i].x, y1, poly[i].y)
		var v2 := Vector3(poly[i + 1].x, y1, poly[i + 1].y)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(v0.x, v0.z))
		st.add_vertex(v0)
		st.set_uv(Vector2(v1.x, v1.z))
		st.add_vertex(v1)
		st.set_uv(Vector2(v2.x, v2.z))
		st.add_vertex(v2)
	# Side walls (outward normal for CW polygon in XZ)
	for i in range(n):
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		var edge := p1 - p0
		var norm := Vector3(edge.y, 0.0, -edge.x).normalized()
		var t0 := Vector3(p0.x, y1, p0.y)
		var t1 := Vector3(p1.x, y1, p1.y)
		var b0 := Vector3(p0.x, y0, p0.y)
		var b1 := Vector3(p1.x, y0, p1.y)
		st.set_normal(norm)
		st.set_uv(Vector2(0, 1)); st.add_vertex(t0)
		st.set_uv(Vector2(1, 0)); st.add_vertex(b1)
		st.set_uv(Vector2(0, 0)); st.add_vertex(b0)
		st.set_normal(norm)
		st.set_uv(Vector2(0, 1)); st.add_vertex(t0)
		st.set_uv(Vector2(1, 1)); st.add_vertex(t1)
		st.set_uv(Vector2(1, 0)); st.add_vertex(b1)
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	var holder: Node3D = mi
	if solid:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		var cpts := PackedVector3Array()
		for p in poly:
			cpts.append(Vector3(p.x, y0, p.y))
			cpts.append(Vector3(p.x, y1, p.y))
		shape.points = cpts
		col.shape = shape
		body.add_child(col)
		body.add_child(mi)
		holder = body
	if node_name != "":
		holder.name = node_name
	parent.add_child(holder)
	return holder

func add_cyl(parent: Node, pos: Vector3, radius: float, height: float, mat: Material, solid := false, node_name := "") -> Node3D:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 20
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = mat
	var holder: Node3D = mi
	if solid:
		var body := StaticBody3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = radius
		cs.height = height
		var col := CollisionShape3D.new()
		col.shape = cs
		body.add_child(col)
		body.add_child(mi)
		holder = body
	if node_name != "":
		holder.name = node_name
	parent.add_child(holder)
	holder.position = pos
	return holder

func lamp(parent: Node, p: Vector3, c: Color, distance: float, strength: float, node_name := "") -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = strength
	l.omni_range = distance
	l.omni_attenuation = 1.25
	if node_name != "":
		l.name = node_name
	parent.add_child(l)
	l.position = p
	return l

func label3d(parent: Node, text: String, p: Vector3, px: float, tint: Color, vertical := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = px
	l.modulate = tint
	l.outline_size = 6
	l.outline_modulate = Color(0.05, 0.05, 0.05)
	l.shaded = false
	parent.add_child(l)
	l.position = p
	if vertical:
		l.rotation.z = PI / 2.0
	return l

func ramp(parent: Node, x0: float, x1: float, z_low: float, z_high: float, y_low: float, y_high: float, node_name: String) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	var shape := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	var bottom := minf(y_low, y_high) - 0.6
	for x in [x0, x1]:
		pts.append(Vector3(x, y_low, z_low))
		pts.append(Vector3(x, y_high, z_high))
		pts.append(Vector3(x, bottom, z_low))
		pts.append(Vector3(x, bottom, z_high))
	shape.points = pts
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)

func ramp_x(parent: Node, x_a: float, x_b: float, z0: float, z1: float, y_a: float, y_b: float, node_name: String) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	var shape := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	var bottom := minf(y_a, y_b) - 0.6
	for z in [z0, z1]:
		pts.append(Vector3(x_a, y_a, z))
		pts.append(Vector3(x_b, y_b, z))
		pts.append(Vector3(x_a, bottom, z))
		pts.append(Vector3(x_b, bottom, z))
	shape.points = pts
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)

## Visual + walkable stairs along Z from (z_base, y_base) to (z_top, y_top).
func add_stairs_z(parent: Node, x0: float, x1: float, z_base: float, z_top: float, y_base: float, y_top: float, steps_n: int, node_name: String, glow_color := STAIR_WARM) -> void:
	var tread_mat := flat_material(Color(0.18, 0.14, 0.16))
	var nosing_mat := flat_material(glow_color, 1.55)
	var dy := (y_top - y_base) / float(steps_n)
	for i in range(steps_n):
		var za := lerpf(z_base, z_top, float(i) / float(steps_n))
		var zb := lerpf(z_base, z_top, float(i + 1) / float(steps_n))
		var yt := y_base + dy * float(i + 1)
		var yb := minf(y_base, y_top) - 0.05
		box_bounds(parent, x0, x1, yb, yt, minf(za, zb), maxf(za, zb), tread_mat, false, "%s_tread_%d" % [node_name, i])
		var lip_z := za if z_base < z_top else za - 0.032
		if z_base > z_top:
			lip_z = za - 0.032
		box_bounds(parent, x0 + 0.01, x1 - 0.01, yt - 0.008, yt + 0.008, lip_z, lip_z + 0.032, nosing_mat, false, "%s_glow_%d" % [node_name, i])
	ramp(parent, x0, x1, z_base, z_top, y_base, y_top, node_name + "_Ramp")

## Visual + walkable stairs along X from (x_base, y_base) to (x_top, y_top).
func add_stairs_x(parent: Node, z0: float, z1: float, x_base: float, x_top: float, y_base: float, y_top: float, steps_n: int, node_name: String, glow_color := STAIR_WARM) -> void:
	var tread_mat := flat_material(Color(0.18, 0.14, 0.16))
	var nosing_mat := flat_material(glow_color, 1.55)
	var dy := (y_top - y_base) / float(steps_n)
	for i in range(steps_n):
		var xa := lerpf(x_base, x_top, float(i) / float(steps_n))
		var xb := lerpf(x_base, x_top, float(i + 1) / float(steps_n))
		var yt := y_base + dy * float(i + 1)
		var yb := minf(y_base, y_top) - 0.05
		box_bounds(parent, minf(xa, xb), maxf(xa, xb), yb, yt, z0, z1, tread_mat, false, "%s_tread_%d" % [node_name, i])
		var lip_x := xa if x_base < x_top else xa - 0.032
		box_bounds(parent, lip_x, lip_x + 0.032, yt - 0.008, yt + 0.008, z0 + 0.01, z1 - 0.01, nosing_mat, false, "%s_glow_%d" % [node_name, i])
	ramp_x(parent, x_base, x_top, z0, z1, y_base, y_top, node_name + "_Ramp")

## Waist-high dark wood pony wall + black vertical spindles + flat top drink rail.
func add_spindle_drink_rail(parent: Node, p0: Vector2, p1: Vector2, base_y: float, pony_h := 0.54, rail_h := 0.98, solid := true, node_name := "DrinkRail") -> void:
	var diff := p1 - p0
	var length := diff.length()
	if length < 0.05:
		return
	var mid := (p0 + p1) * 0.5
	var yaw := -atan2(diff.y, diff.x) # local +X along p0->p1
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(mid.x, base_y, mid.y)
	holder.rotation.y = yaw
	parent.add_child(holder)

	var wood_dark := flat_material(Color(0.08, 0.06, 0.07))
	wood_dark.roughness = 0.42
	var rail_top_mat := flat_material(Color(0.06, 0.05, 0.06))
	rail_top_mat.roughness = 0.28
	var spindle_mat := flat_material(Color(0.11, 0.11, 0.13))
	spindle_mat.metallic = 0.45
	spindle_mat.roughness = 0.38

	# Solid pony wall base + collision barrier up to rail height
	add_box(holder, Vector3(0.0, pony_h * 0.5, 0.0), Vector3(length, pony_h, 0.14), wood_dark, false)
	add_box(holder, Vector3(0.0, pony_h + 0.02, 0.0), Vector3(length + 0.04, 0.04, 0.18), rail_top_mat, false)
	# Wide flat drink cap rail (classic Zaphod's 483871466 rail)
	add_box(holder, Vector3(0.0, rail_h, 0.0), Vector3(length + 0.06, 0.06, 0.24), rail_top_mat, false)
	# Vertical black spindles between pony wall and top rail
	var spindle_h := rail_h - pony_h - 0.04
	var count := maxi(2, int(round(length / 0.36)) + 1)
	for i in range(count):
		var lx := lerpf(-length * 0.5 + 0.05, length * 0.5 - 0.05, float(i) / float(count - 1))
		var post_w := 0.055 if (i == 0 or i == count - 1) else 0.032
		add_box(holder, Vector3(lx, pony_h + 0.02 + spindle_h * 0.5, 0.0), Vector3(post_w, spindle_h, post_w), spindle_mat, false)
	if solid:
		var body := StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(length, rail_h + 0.05, 0.22)
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = Vector3(0.0, (rail_h + 0.05) * 0.5, 0.0)
		body.add_child(col)
		holder.add_child(body)

# ---------- environment ----------

func setup_environment() -> void:
	var world := WorldEnvironment.new()
	world.name = "NightEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.02, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.58)
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.95
	world.environment = env
	add_child(world)

# ---------- exterior 27 York facade (imported cleanly from starter map) ----------

func build_exterior_facade_from_map() -> void:
	var text := FileAccess.get_file_as_string(MAP_PATH)
	if text.is_empty():
		push_error("Could not read " + MAP_PATH)
		return
	var group := "worldspawn"
	var in_brush := false
	var pts: Array[Vector3] = []
	var face_tex: Array[String] = []
	var depth := 0
	var count := 0
	var facade_parent := group_node("ExteriorFacade")
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("//") or line.is_empty():
			continue
		if line.begins_with("\"_tb_name\""):
			group = line.split("\"")[3]
			continue
		if line == "{":
			depth += 1
			if depth == 2:
				in_brush = true
				pts.clear()
				face_tex.clear()
			continue
		if line == "}":
			if in_brush and group == "confirmed_27_york_facade":
				var lo := pts[0]
				var hi := pts[0]
				for p in pts:
					lo = lo.min(p)
					hi = hi.max(p)
				var a := map_to_godot(Vector3(lo.x, hi.y, lo.z))
				var b := map_to_godot(Vector3(hi.x, lo.y, hi.z))
				var center := (a + b) * 0.5
				var size := (b - a).abs()
				var tex := face_tex[0]
				var is_sign := "zaphod_sign" in face_tex
				var tile := 1.6 if tex == "red_brick" else 1.0
				var node := add_box(facade_parent, center, size, tex_material(tex, tile), true, "facade_%d" % count)
				count += 1
				if is_sign:
					node.name = "SignBox"
					add_sign_face(facade_parent, center, size)
			in_brush = false
			depth -= 1
			if depth == 0:
				group = "worldspawn"
			continue
		if in_brush and line.begins_with("("):
			var parts := line.split(" ", false)
			for i in range(3):
				var o := 1 + i * 5
				pts.append(Vector3(float(parts[o]), float(parts[o + 1]), float(parts[o + 2])))
			face_tex.append(parts[15])
	# Exterior sidewalk apron under alcove up to curb
	box_bounds(facade_parent, -6.0, 6.0, -0.5, 0.0, Z_FRONT, 16.0, tex_material("concrete_sidewalk", 2.0), true, "AlcoveSidewalk")

func add_sign_face(parent: Node, center: Vector3, size: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(size.x, size.y)
	var mi := MeshInstance3D.new()
	mi.name = "ZaphodSignFace"
	mi.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture("zaphod_sign")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.emission_enabled = true
	m.emission_texture = texture("zaphod_sign")
	m.emission = Color(1.0, 0.84, 0.58)
	m.emission_energy_multiplier = 0.28
	m.roughness = 0.55
	mi.material_override = m
	parent.add_child(mi)
	mi.position = center + Vector3(0, 0, size.z * 0.5 + 0.01)

func add_facade_details() -> void:
	var f := group_node("ExteriorFacade")
	var olive := tex_material("olive_trim", 1.0)
	label3d(f, "2\n7", Vector3(-5.625, 2.55, 12.64), 0.006, Color(0.95, 0.9, 0.75))

	# Slatted wooden alcove soffit + pot lights
	var slat_wood := flat_material(Color(0.36, 0.22, 0.12))
	var z := 12.05
	while z > 10.55:
		deco(f, Vector3(-3.18, 3.33, z), Vector3(4.55, 0.06, 0.09), slat_wood)
		z -= 0.22
	deco(f, Vector3(-3.18, 3.37, 11.3), Vector3(4.6, 0.02, 1.7), slat_wood)
	var pot := flat_material(Color(1.0, 0.85, 0.6), 3.0)
	for p in [Vector3(-4.4, 3.3, 11.7), Vector3(-3.2, 3.3, 11.7), Vector3(-2.0, 3.3, 11.7), Vector3(-3.2, 3.3, 10.9)]:
		add_cyl(f, p, 0.09, 0.03, pot, false)

	# Alcove storefront window + Heineken-style green/pink neon nod
	var glass := flat_material(Color(0.08, 0.07, 0.12))
	glass.metallic = 0.3
	glass.roughness = 0.15
	deco(f, Vector3(-4.35, 1.5, 10.51), Vector3(1.5, 1.8, 0.03), glass)
	deco(f, Vector3(-4.35, 2.43, 10.52), Vector3(1.62, 0.07, 0.05), olive)
	deco(f, Vector3(-4.35, 0.57, 10.52), Vector3(1.62, 0.07, 0.05), olive)
	deco(f, Vector3(-5.13, 1.5, 10.52), Vector3(0.07, 1.9, 0.05), olive)
	deco(f, Vector3(-3.57, 1.5, 10.52), Vector3(0.07, 1.9, 0.05), olive)
	deco(f, Vector3(-4.35, 2.05, 10.54), Vector3(0.85, 0.04, 0.02), flat_material(GREEN_NEON, 2.8, true))
	deco(f, Vector3(-4.35, 1.90, 10.54), Vector3(0.75, 0.03, 0.02), flat_material(RED, 2.2, true))

	# Patron entrance doorway surround
	deco(f, Vector3(-3.28, 1.094, 10.52), Vector3(0.08, 2.188, 0.12), olive)
	deco(f, Vector3(-1.72, 1.094, 10.52), Vector3(0.08, 2.188, 0.12), olive)
	deco(f, Vector3(-2.5, 2.228, 10.52), Vector3(1.64, 0.08, 0.12), olive)

	# Right service bay vent grille & floodlight
	var metal := tex_material("metal_nosing", 0.5)
	deco(f, Vector3(2.2, 2.75, 10.51), Vector3(1.1, 0.7, 0.04), flat_material(Color(0.12, 0.12, 0.13)))
	var vy := 2.46
	while vy < 3.08:
		deco(f, Vector3(2.2, vy, 10.54), Vector3(1.04, 0.035, 0.04), metal)
		vy += 0.1
	deco(f, Vector3(4.3, 3.15, 10.56), Vector3(0.28, 0.18, 0.16), flat_material(Color(0.1, 0.1, 0.1)))
	deco(f, Vector3(4.3, 3.1, 10.65), Vector3(0.22, 0.12, 0.02), flat_material(Color(1.0, 0.9, 0.7), 3.0))

	# Full-width cornice neon tubes: cyan over pink
	for item in [[4.66, CYAN, "NeonTubeCyan"], [4.56, PINK, "NeonTubePink"]]:
		var tube := CylinderMesh.new()
		tube.top_radius = 0.055
		tube.bottom_radius = 0.055
		tube.height = 11.0
		tube.radial_segments = 10
		var mi := MeshInstance3D.new()
		mi.name = item[2]
		mi.mesh = tube
		mi.material_override = flat_material(item[1], 1.65, true)
		mi.rotation.z = PI / 2.0
		mi.position = Vector3(0.0, item[0], 13.0)
		f.add_child(mi)

func add_street() -> void:
	if ResourceLoader.exists("res://york.gd"):
		var street := preload("res://york.gd").new()
		street.name = "YorkStreet"
		add_child(street)

# ---------- interior shell & dual ceilings ----------

func make_drop_ceiling_material() -> StandardMaterial3D:
	# Procedural 2'x4' acoustic ceiling tile texture with dark T-bar grid
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py in range(h):
		for px in range(w):
			var edge := (px < 4 or px >= w - 3 or py < 4 or py >= h - 3)
			if edge:
				img.set_pixel(px, py, Color(0.18, 0.16, 0.19))
			else:
				var speck := ((px * 37 + py * 91) % 19) * 0.004
				img.set_pixel(px, py, Color(0.72 - speck, 0.67 - speck, 0.66 - speck))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.92
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(1.0 / 1.22, 1.0, 1.0 / 0.61) # 4 ft x 2 ft acoustic tiles!
	return m

func build_shell_and_ceilings() -> void:
	var s := group_node("InteriorShell")
	var floor_mat := tex_material("dancefloor_dark", 1.2)
	var wall_dark := flat_material(Color(0.11, 0.095, 0.13))
	wall_dark.roughness = 0.88
	var ceil_dark := flat_material(Color(0.045, 0.042, 0.058))

	# Full continuous main ground slab (WC stairwell descends WEST under the neighboring building!)
	box_bounds(s, X_LEFT, X_RIGHT, -0.50, 0.0, Z_BACK, Z_FRONT, floor_mat, true, "MainFloorSlab")

	# Perimeter walls (11.60 m clear width; West wall opens at Z:+5.10..+6.55 for stairs down under neighboring building!)
	box_bounds(s, -6.05, X_LEFT, 0.0, CLUB_CEIL_Y, Z_BACK, 5.10, wall_dark, true, "WestWallNorth")
	box_bounds(s, -6.05, X_LEFT, 0.0, CLUB_CEIL_Y, 6.55, Z_FRONT + 0.25, wall_dark, true, "WestWallSouth")
	box_bounds(s, -6.05, X_LEFT, 2.35, CLUB_CEIL_Y, 5.10, 6.55, wall_dark, true, "WestWallWCLintel")
	box_bounds(s, X_RIGHT, 6.05, 0.0, CLUB_CEIL_Y, Z_BACK, Z_FRONT + 0.25, wall_dark, true, "EastWall")
	box_bounds(s, -6.05, 6.05, 0.0, CLUB_CEIL_Y, Z_BACK - 0.25, Z_BACK, wall_dark, true, "NorthRearWall")
	# Front interior wall fills meeting the facade cheeks
	box_bounds(s, -6.00, -5.48, 0.0, CLUB_CEIL_Y, Z_FRONT, Z_FRONT + 0.26, wall_dark, true, "FrontCheekWest")
	box_bounds(s, 5.48, 6.00, 0.0, CLUB_CEIL_Y, Z_FRONT, Z_FRONT + 0.26, wall_dark, true, "FrontCheekEast")
	# Front wall upper seal above facade (Y 3.35..4.30)
	box_bounds(s, -6.00, 6.00, 3.35, CLUB_CEIL_Y, Z_FRONT, Z_FRONT + 0.26, wall_dark, true, "FrontUpperWall")

	# Full-width 2'x4' acoustic drop-tile ceiling over front & middle lounge (Z: +10.25 .. -4.40)
	var tile_mat := make_drop_ceiling_material()
	box_bounds(s, X_LEFT, X_RIGHT, LOUNGE_CEIL_Y, LOUNGE_CEIL_Y + 0.10, Z_LOUNGE_END, Z_FRONT, tile_mat, true, "LoungeDropCeiling")

	# Recessed round pot lights & HVAC vents across the drop ceiling (matches default.jpg & 483871466)
	var pot_rim := flat_material(Color(0.08, 0.08, 0.09))
	var pot_warm := flat_material(Color(1.0, 0.85, 0.65), 2.4, true)
	var pot_pink := flat_material(Color(1.0, 0.48, 0.86), 2.2, true)
	var vent_mat := flat_material(Color(0.32, 0.30, 0.34))
	for pz: float in [9.0, 6.8, 4.4, 2.0, -0.4, -2.8]:
		for px: float in [-3.8, -0.4, 2.6, 4.7]:
			if px < -3.0 and pz < 4.5 and pz > -3.5:
				continue # inside bar soffit area
			add_cyl(s, Vector3(px, LOUNGE_CEIL_Y - 0.008, pz), 0.11, 0.018, pot_rim)
			var is_pink: bool = (px > 1.5 and pz < 5.0 and pz > -1.0)
			add_cyl(s, Vector3(px, LOUNGE_CEIL_Y - 0.014, pz), 0.075, 0.012, pot_pink if is_pink else pot_warm)
	for vp in [Vector3(1.8, LOUNGE_CEIL_Y - 0.015, 3.8), Vector3(3.4, LOUNGE_CEIL_Y - 0.015, -1.4), Vector3(-0.6, LOUNGE_CEIL_Y - 0.015, 1.0)]:
		deco(s, vp, Vector3(0.56, 0.03, 0.56), vent_mat, "CeilingHVACVent")
		deco(s, vp - Vector3(0, 0.012, 0), Vector3(0.42, 0.015, 0.42), pot_rim)

	# Ceiling step-up bulkhead & blue/UV backlit slatted transom at Z = -4.40 (matches a2rw1nrbg69i1 & hki1malbg69i1)
	box_bounds(s, X_LEFT, X_RIGHT, LOUNGE_CEIL_Y, CLUB_CEIL_Y, Z_LOUNGE_END - 0.14, Z_LOUNGE_END + 0.02, flat_material(Color(0.06, 0.06, 0.08)), true, "CeilingTransitionBeam")
	var transom_glow := flat_material(Color(0.18, 0.32, 0.92), 1.4, true)
	deco(s, Vector3(0.0, 3.62, Z_LOUNGE_END - 0.155), Vector3(9.8, 0.88, 0.02), transom_glow, "TransomBlueGlow")
	var mullion := flat_material(Color(0.05, 0.05, 0.07))
	for i in range(19):
		var mx := lerpf(-4.8, 4.8, float(i) / 18.0)
		deco(s, Vector3(mx, 3.62, Z_LOUNGE_END - 0.17), Vector3(0.04, 0.92, 0.03), mullion)
	deco(s, Vector3(0.0, 3.62, Z_LOUNGE_END - 0.17), Vector3(9.8, 0.04, 0.03), mullion)

	# High dark club ceiling over Dance Floor & Stage (Z: -4.40 .. -16.25)
	box_bounds(s, X_LEFT, X_RIGHT, CLUB_CEIL_Y, CLUB_CEIL_Y + 0.20, Z_BACK, Z_LOUNGE_END, ceil_dark, true, "ClubHighCeiling")

# ---------- Zone 1: Vestibule, ATM, Tickets, WC Basement Stairs & Angled Coat Check ----------

func build_vestibule_wc_and_coat_check() -> void:
	var g := group_node("EntranceLobby")
	var wall_mat := flat_material(Color(0.16, 0.13, 0.18))
	var trim_dark := flat_material(Color(0.08, 0.07, 0.09))
	var wood_counter := flat_material(Color(0.32, 0.19, 0.12))
	wood_counter.roughness = 0.48

	# --- Entrance Vestibule (X: -3.55 .. +1.25, Z: +8.15 .. +10.25) ---
	# Left & right side partitions of vestibule
	box_bounds(g, -3.65, -3.55, 0.0, LOUNGE_CEIL_Y, 8.15, Z_FRONT, wall_mat, true, "VestibuleWallWest")
	box_bounds(g, 1.15, 1.25, 0.0, LOUNGE_CEIL_Y, 8.15, Z_FRONT, wall_mat, true, "VestibuleWallEast")
	# Inner vestibule partition at Z = +8.15 with wide double doorway opening (X: -1.65 .. +0.35)
	box_bounds(g, -3.65, -1.65, 0.0, LOUNGE_CEIL_Y, 8.05, 8.18, wall_mat, true, "VestibulePartitionLeft")
	box_bounds(g, 0.35, 1.25, 0.0, LOUNGE_CEIL_Y, 8.05, 8.18, wall_mat, true, "VestibulePartitionRight")
	box_bounds(g, -1.65, 0.35, 2.25, LOUNGE_CEIL_Y, 8.05, 8.18, wall_mat, true, "VestibuleDoorLintel")
	# Propped-open double inner doors (visual, swung open into lobby at +-85 deg so path is clear)
	var door_wood := flat_material(Color(0.20, 0.17, 0.15))
	var glass_pane := flat_material(Color(0.12, 0.15, 0.22))
	glass_pane.roughness = 0.18
	for side in [-1, 1]:
		var dx := -1.60 if side < 0 else 0.30
		deco(g, Vector3(dx, 1.12, 7.62), Vector3(0.07, 2.20, 0.94), door_wood, "InnerDoorLeaf_%d" % side)
		deco(g, Vector3(dx, 1.48, 7.62), Vector3(0.085, 1.05, 0.62), glass_pane)

	# ATM on the right wall of the vestibule (matches sketch + Johnny Vegas 02:16!)
	box_bounds(g, 0.68, 1.15, 0.0, 1.62, 8.95, 9.55, flat_material(Color(0.18, 0.19, 0.24)), true, "ATMBody")
	deco(g, Vector3(0.67, 1.26, 9.25), Vector3(0.02, 0.34, 0.40), flat_material(CYAN, 1.4, true), "ATMScreen")
	deco(g, Vector3(0.67, 0.96, 9.25), Vector3(0.04, 0.12, 0.34), flat_material(Color(0.32, 0.34, 0.38)), "ATMKeypad")
	var atm_lbl := label3d(g, "ATM", Vector3(0.65, 1.54, 9.25), 0.0014, CYAN)
	atm_lbl.rotation.y = -PI / 2.0

	# Ticket / Cover Desk on the left side of vestibule
	box_bounds(g, -3.55, -2.85, 0.0, 1.04, 8.22, 8.95, wood_counter, true, "TicketDesk")
	deco(g, Vector3(-3.20, 1.06, 8.58), Vector3(0.74, 0.04, 0.78), trim_dark)
	label3d(g, "TICKETS", Vector3(-3.20, 0.78, 8.97), 0.0012, WARM)

	# Framed gig posters along vestibule walls (matches Johnny Vegas 02:13-02:15)
	var poster_cols := [Color(0.72, 0.45, 0.24), Color(0.38, 0.42, 0.68), Color(0.65, 0.22, 0.34), Color(0.30, 0.56, 0.50)]
	for i in range(4):
		var px := -3.35 + i * 0.42
		deco(g, Vector3(px, 1.62, 8.20), Vector3(0.34, 0.50, 0.03), trim_dark)
		deco(g, Vector3(px, 1.62, 8.22), Vector3(0.28, 0.44, 0.015), flat_material(poster_cols[i % 4]))
	for i in range(3):
		var pz := 8.55 + i * 0.52
		deco(g, Vector3(-3.53, 1.66, pz), Vector3(0.03, 0.54, 0.40), trim_dark)
		deco(g, Vector3(-3.51, 1.66, pz), Vector3(0.015, 0.48, 0.34), flat_material(poster_cols[(i + 1) % 4]))

	# --- WC Basement Stairway Going WEST Under the Neighboring Building (BareFax / 25 York) ---
	# Opens through West wall at Z: +5.10..+6.55 and descends westward from X=-5.80 to X=-8.65 (Y: 0.00 -> -1.44)!
	var wc_wall := flat_material(Color(0.13, 0.14, 0.19))
	var wc_blue := flat_material(Color(0.10, 0.22, 0.52))
	var wc_floor := flat_material(Color(0.18, 0.17, 0.20))
	# Stairwell side walls & tunnel ceiling (X: -8.65..-5.80, Z: +5.10..+6.55)
	box_bounds(g, -8.70, X_LEFT, -1.70, 2.55, 4.98, 5.10, wc_wall, true, "WCWestTunnelNorthWall")
	box_bounds(g, -8.70, X_LEFT, -1.70, 2.55, 6.55, 6.67, wc_wall, true, "WCWestTunnelSouthWall")
	box_bounds(g, -8.70, X_LEFT, 2.35, 2.55, 4.98, 6.67, wc_wall, true, "WCWestTunnelCeiling")
	# Vertical header wall sealing the drop from tunnel ceiling (Y=2.55) to basement hall ceiling (Y=0.85)
	box_bounds(g, -8.72, -8.58, 0.85, 2.55, 4.98, 6.67, wc_wall, true, "WCWestTunnelDropHeader")
	# 8 illuminated steps descending WEST (-X) under neighboring building
	add_stairs_x(g, 5.12, 6.53, X_LEFT, -8.65, 0.0, -1.44, 8, "WCWestBasementStairs", CYAN)
	# Handrails along north & south walls of descending stairwell
	for rz: float in [5.16, 6.49]:
		var wc_rail := deco(g, Vector3(-7.22, 0.22, rz), Vector3(3.05, 0.05, 0.05), flat_material(Color(0.55, 0.72, 0.80)))
		wc_rail.rotation.z = deg_to_rad(26.8)
	# Corridor, M + F doors on the right-hand wall, and both washroom interiors.
	build_basement_washrooms(g, wc_wall, wc_blue, wc_floor)
	# Overhead WC doorway frame & glowing sign facing east into the club hallway
	deco(g, Vector3(X_LEFT + 0.04, 1.18, 5.08), Vector3(0.08, 2.36, 0.08), trim_dark)
	deco(g, Vector3(X_LEFT + 0.04, 1.18, 6.57), Vector3(0.08, 2.36, 0.08), trim_dark)
	deco(g, Vector3(X_LEFT + 0.04, 2.38, 5.825), Vector3(0.08, 0.08, 1.56), trim_dark)
	var wc_sign := label3d(g, "WASHROOMS  ↓", Vector3(X_LEFT + 0.07, 2.60, 5.825), 0.0020, CYAN)
	wc_sign.rotation.y = PI / 2.0

	# --- Enclosed Coat Check Room w/ Pass-Through Window & Vivid Orange Interior (X: -5.80..-2.85, Z: +6.75..+9.45) ---
	# Matches Craig's photo: dark enclosed little room beside WC stairs, closed staff door on left,
	# black-framed pass-through window with glossy black counter sill, vivid glowing orange interior walls,
	# offset back corner, and upper/lower chrome racks packed with shiny wire coat hangers!
	var cc_ext_wall := flat_material(Color(0.24, 0.25, 0.29))
	cc_ext_wall.roughness = 0.86
	var cc_orange := flat_material(Color(0.96, 0.35, 0.04))
	cc_orange.roughness = 0.84
	cc_orange.emission_enabled = true
	cc_orange.emission = Color(0.94, 0.30, 0.03)
	cc_orange.emission_energy_multiplier = 0.22
	var cc_black := flat_material(Color(0.05, 0.05, 0.06))
	cc_black.roughness = 0.24
	var cc_chrome := flat_material(Color(0.86, 0.88, 0.92))
	cc_chrome.metallic = 0.88
	cc_chrome.roughness = 0.16

	# Exterior walls of Coat Check room (north lobby wall Z=6.75..6.89 with window cutout X=-4.38..-3.40, Y=1.04..2.14)
	box_bounds(g, X_LEFT, -4.38, 0.0, LOUNGE_CEIL_Y, 6.75, 6.89, cc_ext_wall, true, "CoatCheckNorthWallLeft")
	box_bounds(g, -3.40, -2.85, 0.0, LOUNGE_CEIL_Y, 6.75, 6.89, cc_ext_wall, true, "CoatCheckNorthWallRight")
	box_bounds(g, -4.38, -3.40, 0.0, 1.04, 6.75, 6.89, cc_ext_wall, true, "CoatCheckWindowLowerWall")
	box_bounds(g, -4.38, -3.40, 2.14, LOUNGE_CEIL_Y, 6.75, 6.89, cc_ext_wall, true, "CoatCheckWindowHeaderWall")
	# Invisible barrier inside the open window cutout so player can look in closely without climbing through
	box_bounds(g, -4.38, -3.40, 1.04, 2.14, 6.78, 6.88, cc_black, true, "CoatCheckWindowBlocker").visible = false
	# East exterior return wall sealing right side of room (X=-2.96..-2.85, Z=6.89..8.18)
	box_bounds(g, -2.96, -2.85, 0.0, LOUNGE_CEIL_Y, 6.89, 8.18, cc_ext_wall, true, "CoatCheckEastWall")
	# Back enclosure behind east half (meets VestibulePartitionLeft at Z=8.05) + deep back wall behind west half (Z=9.40)
	box_bounds(g, -3.65, -2.85, 0.0, LOUNGE_CEIL_Y, 8.05, 8.18, cc_ext_wall, true, "CoatCheckSouthWallEast")
	box_bounds(g, X_LEFT, -3.55, 0.0, LOUNGE_CEIL_Y, 9.35, 9.48, cc_ext_wall, true, "CoatCheckSouthWallDeep")

	# Closed dark staff door right next to the window (left side of north wall, X=-5.62..-4.80)
	deco(g, Vector3(-5.21, 1.06, 6.74), Vector3(0.82, 2.12, 0.04), flat_material(Color(0.08, 0.08, 0.10)), "CoatCheckStaffDoor")
	deco(g, Vector3(-5.64, 1.07, 6.73), Vector3(0.06, 2.16, 0.05), cc_black)
	deco(g, Vector3(-4.78, 1.07, 6.73), Vector3(0.06, 2.16, 0.05), cc_black)
	deco(g, Vector3(-5.21, 2.15, 6.73), Vector3(0.92, 0.06, 0.05), cc_black)
	add_cyl(g, Vector3(-4.90, 0.98, 6.70), 0.025, 0.04, flat_material(Color(0.76, 0.68, 0.42))).rotation.x = PI / 2.0

	# Crisp black rectangular window frame molding around the 0.98 x 1.10 m pass-through window
	deco(g, Vector3(-4.405, 1.59, 6.80), Vector3(0.055, 1.16, 0.18), cc_black, "CoatCheckWinFrameL")
	deco(g, Vector3(-3.375, 1.59, 6.80), Vector3(0.055, 1.16, 0.18), cc_black, "CoatCheckWinFrameR")
	deco(g, Vector3(-3.89, 2.165, 6.80), Vector3(1.085, 0.055, 0.18), cc_black, "CoatCheckWinFrameTop")
	# Glossy black rounded counter sill protruding slightly into the lobby (Y=1.01..1.05, Z=6.55..6.96)
	deco(g, Vector3(-3.89, 1.03, 6.76), Vector3(1.14, 0.045, 0.40), cc_black, "CoatCheckSillTop")
	var sill_nose := add_cyl(g, Vector3(-3.89, 1.03, 6.56), 0.022, 1.14, cc_black)
	sill_nose.rotation.z = PI / 2.0
	# Subtle generic clear tip jar on the sill corner (original prop, no third-party images/text)
	var jar_mat := flat_material(Color(0.75, 0.84, 0.90))
	jar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jar_mat.albedo_color = Color(0.78, 0.88, 0.94, 0.42)
	jar_mat.roughness = 0.12
	add_cyl(g, Vector3(-3.55, 1.13, 6.66), 0.058, 0.16, jar_mat, false, "CoatCheckTipJar")
	add_cyl(g, Vector3(-3.55, 1.15, 6.66), 0.059, 0.032, flat_material(Color(0.24, 0.72, 0.36)))
	deco(g, Vector3(-3.55, 1.09, 6.66), Vector3(0.06, 0.05, 0.04), flat_material(Color(0.72, 0.78, 0.68)))
	# Clean "COAT CHECK" sign above window facing north into lobby (-Z)
	var coat_lbl := label3d(g, "COAT CHECK", Vector3(-3.89, 2.38, 6.73), 0.0017, AMBER)
	coat_lbl.rotation.y = PI

	# Vivid Tangerine-Orange Interior Room Lining (clearly visible through the window!)
	deco(g, Vector3(-5.09, 1.42, 6.905), Vector3(1.40, 2.84, 0.02), cc_orange)
	deco(g, Vector3(-3.18, 1.42, 6.905), Vector3(0.42, 2.84, 0.02), cc_orange)
	deco(g, Vector3(-3.89, 0.52, 6.905), Vector3(1.00, 1.04, 0.02), cc_orange)
	deco(g, Vector3(-3.89, 2.48, 6.905), Vector3(1.00, 0.70, 0.02), cc_orange)
	# Interior east wall, south-east wall, offset vestibule corner wall, deep back wall, west wall & orange ceiling
	deco(g, Vector3(-2.98, 1.42, 7.47), Vector3(0.02, 2.84, 1.16), cc_orange, "CoatCheckIntEast")
	deco(g, Vector3(-3.31, 1.42, 8.03), Vector3(0.68, 2.84, 0.02), cc_orange, "CoatCheckIntSouthEast")
	deco(g, Vector3(-3.67, 1.42, 8.70), Vector3(0.02, 2.84, 1.34), cc_orange, "CoatCheckIntOffsetCorner")
	deco(g, Vector3(-4.72, 1.42, 9.33), Vector3(2.12, 2.84, 0.02), cc_orange, "CoatCheckIntBack")
	deco(g, Vector3(X_LEFT + 0.02, 1.42, 8.12), Vector3(0.02, 2.84, 2.44), cc_orange, "CoatCheckIntWest")
	deco(g, Vector3(-4.38, 2.74, 8.10), Vector3(2.84, 0.04, 2.48), cc_orange, "CoatCheckIntCeiling")

	# Two tiers of chrome coat-hanger racks + rows of gleaming wire hangers inside the orange room!
	# Upper chrome rods (right near top of window Y = 2.02, matching photo!)
	for rz: float in [7.28, 7.82]:
		var x_end := -3.04 if rz < 7.5 else -3.72
		var rod_len := x_end - (-5.45)
		var rod := add_cyl(g, Vector3((-5.45 + x_end) * 0.5, 2.04, rz), 0.015, rod_len, cc_chrome)
		rod.rotation.z = PI / 2.0
		var hx := -5.25
		var hi := 0
		while hx < x_end - 0.08:
			# Gleaming wire hanger (hook + angled shoulders + crossbar)
			var h_node := Node3D.new()
			h_node.position = Vector3(hx, 2.02, rz)
			h_node.rotation.y = deg_to_rad(-18.0 + float((hi * 17) % 36))
			g.add_child(h_node)
			deco(h_node, Vector3(0.0, -0.02, 0.0), Vector3(0.006, 0.05, 0.006), cc_chrome)
			var arm_l := deco(h_node, Vector3(0.0, -0.075, -0.085), Vector3(0.005, 0.005, 0.19), cc_chrome)
			arm_l.rotation.x = deg_to_rad(-28.0)
			var arm_r := deco(h_node, Vector3(0.0, -0.075, 0.085), Vector3(0.005, 0.005, 0.19), cc_chrome)
			arm_r.rotation.x = deg_to_rad(28.0)
			deco(h_node, Vector3(0.0, -0.115, 0.0), Vector3(0.005, 0.005, 0.34), cc_chrome)
			hx += 0.11
			hi += 1
	# Lower chrome rack & wire hangers (Y = 1.32, Z = 7.88, visible in lower-right background of photo!)
	var low_rod := add_cyl(g, Vector3(-4.58, 1.32, 7.88), 0.014, 1.72, cc_chrome)
	low_rod.rotation.z = PI / 2.0
	var lhx := -5.30
	while lhx < -3.76:
		var lh := Node3D.new()
		lh.position = Vector3(lhx, 1.30, 7.88)
		lh.rotation.y = deg_to_rad(14.0)
		g.add_child(lh)
		var la := deco(lh, Vector3(0.0, -0.07, -0.08), Vector3(0.005, 0.005, 0.18), cc_chrome)
		la.rotation.x = deg_to_rad(-28.0)
		var lb := deco(lh, Vector3(0.0, -0.07, 0.08), Vector3(0.005, 0.005, 0.18), cc_chrome)
		lb.rotation.x = deg_to_rad(28.0)
		deco(lh, Vector3(0.0, -0.11, 0.0), Vector3(0.005, 0.005, 0.32), cc_chrome)
		lhx += 0.13
	# A few hanging coats tucked on the far-west rack side (leaving the center orange room open & bright)
	var coat_cols := [Color(0.14, 0.14, 0.18), Color(0.28, 0.14, 0.16), Color(0.15, 0.22, 0.28), Color(0.22, 0.19, 0.15)]
	for ci in range(5):
		deco(g, Vector3(-5.38 + ci * 0.14, 1.56, 7.82), Vector3(0.10, 0.78 - 0.05 * float(ci % 3), 0.34), flat_material(coat_cols[ci % 4]))

	# --- Front-Right Interior Wall Lining (hides exterior service-door back face behind Holodeck) ---
	box_bounds(g, 1.25, X_RIGHT, 0.0, LOUNGE_CEIL_Y, Z_FRONT - 0.10, Z_FRONT, wall_mat, true, "FrontEastInteriorWall")
	for i in range(4):
		var px := 1.95 + i * 0.88
		deco(g, Vector3(px, 1.65, Z_FRONT - 0.12), Vector3(0.56, 0.78, 0.03), trim_dark)
		deco(g, Vector3(px, 1.65, Z_FRONT - 0.14), Vector3(0.48, 0.70, 0.015), flat_material(poster_cols[(i + 2) % 4]))

# ---------- Basement Washrooms: corridor with M then F doors on the right-hand (north) wall ----------
# Walking down the WC stairs you face WEST. Both washroom doors sit on the RIGHT (north) wall of the
# basement corridor: the Men's (big green M, matches video 6D0f6tAPLW8) comes first, the Women's second.
# Men's interior follows the 2011 clip: blue corridor walls, pale glossy tile with a pale-blue diamond band,
# light-grey double vanity + wide mirror + wall dispenser on the right, wall-hung urinals with exposed chrome
# flush valves on the rear wall and right-hand return, posters above them, dark stall partitions on the left,
# and light square floor tile with dark grout. No photos of the Women's exist: its layout is Placeholder.
const WC_FL: float = -1.44 # basement finished floor
const WC_CL: float = 0.85 # basement ceiling underside
const WC_ROOM_Z0: float = 0.40 # rear (north) wall face of both washrooms
const WC_ROOM_Z1: float = 4.40 # corridor wall (washroom side)
const WC_MENS_X0: float = -11.90 # men's west face (shared partition)
const WC_MENS_X1: float = -8.82 # men's east face
const WC_WOMENS_X0: float = -15.10 # women's west face
const WC_WOMENS_X1: float = -12.02 # women's east face (shared partition)
const WC_DOOR_M: Vector2 = Vector2(-10.25, -9.35) # men's door opening (x0, x1) in the corridor wall
const WC_DOOR_F: Vector2 = Vector2(-14.00, -13.10) # women's door opening (x0, x1)

## Creates or returns a cached washroom material with explicit roughness, metallic, and emission settings.
func wc_mat(color: Color, rough: float = 0.35, metal: float = 0.0, energy: float = 0.0) -> StandardMaterial3D:
	var cache_id: String = "wc|%s|%.2f|%.2f|%.2f" % [color.to_html(), rough, metal, energy]
	if materials.has(cache_id):
		return materials[cache_id] as StandardMaterial3D
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	material.metallic = metal
	if energy > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = energy
	materials[cache_id] = material
	return material

## Procedural square tile (optionally 2-colour checker) with grout lines, world-triplanar so it tiles on any box.
func wc_tile_material(tile_col: Color, grout_col: Color, tile_m: float, checker_col: Color = Color(0, 0, 0, 0), rough: float = 0.28) -> StandardMaterial3D:
	var cache_id: String = "wctile|%s|%s|%.3f|%s|%.2f" % [tile_col.to_html(), grout_col.to_html(), tile_m, checker_col.to_html(), rough]
	if materials.has(cache_id):
		return materials[cache_id] as StandardMaterial3D
	var is_checker: bool = checker_col.a > 0.0
	var tex_size: int = 32
	var scale_divisor: float = tile_m
	if is_checker:
		tex_size = 64
		scale_divisor = tile_m * 2.0
	var tile_image: Image = Image.create(tex_size, tex_size, false, Image.FORMAT_RGB8)
	for py: int in range(tex_size):
		for px: int in range(tex_size):
			var pixel_color: Color = tile_col
			if is_checker and ((px >> 5) + (py >> 5)) % 2 == 1:
				pixel_color = checker_col
			if px % 32 == 0 or py % 32 == 0:
				pixel_color = grout_col
			tile_image.set_pixel(px, py, pixel_color)
	tile_image.generate_mipmaps()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(tile_image)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.roughness = rough
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / scale_divisor
	materials[cache_id] = material
	return material

## Row of small tilted-square tiles between two thin stripes (the decorative band in the washrooms).
func wc_diamond_band(parent: Node, along_x: bool, face: float, a0: float, a1: float, y: float, inward: float, mat: Material, stripe_mat: Material) -> void:
	var lo: float = minf(a0, a1)
	var length: float = absf(a1 - a0)
	var mid: float = lo + length * 0.5
	for dy: float in [-0.085, 0.085]:
		if along_x:
			deco(parent, Vector3(mid, y + dy, face + inward * 0.006), Vector3(length, 0.018, 0.006), stripe_mat)
		else:
			deco(parent, Vector3(face + inward * 0.006, y + dy, mid), Vector3(0.006, 0.018, length), stripe_mat)
	var count: int = int(floor(length / 0.13))
	var start: float = mid - float(count - 1) * 0.065
	for i: int in range(count):
		var a: float = start + float(i) * 0.13
		if along_x:
			var diamond_x: MeshInstance3D = deco(parent, Vector3(a, y, face + inward * 0.007), Vector3(0.085, 0.085, 0.006), mat)
			diamond_x.rotation.z = PI / 4.0
		else:
			var diamond_z: MeshInstance3D = deco(parent, Vector3(face + inward * 0.007, y, a), Vector3(0.006, 0.085, 0.085), mat)
			diamond_z.rotation.x = PI / 4.0

## Wall-hung urinal with exposed chrome flush valve. Local +Z points into the room.
func wc_add_urinal(parent: Node, base: Vector3, yaw: float) -> void:
	var urinal_root: Node3D = Node3D.new()
	urinal_root.name = "Urinal"
	urinal_root.position = base
	urinal_root.rotation.y = yaw
	parent.add_child(urinal_root)
	var porcelain: StandardMaterial3D = wc_mat(Color(0.95, 0.96, 0.97), 0.12)
	var chrome: StandardMaterial3D = wc_mat(Color(0.86, 0.88, 0.91), 0.12, 0.9)
	add_box(urinal_root, Vector3(0.0, 0.80, 0.11), Vector3(0.36, 0.56, 0.22), porcelain, true)
	var bowl: MeshInstance3D = add_cyl(urinal_root, Vector3(0.0, 0.74, 0.21), 0.18, 0.44, porcelain)
	bowl.scale = Vector3(1.0, 1.0, 0.75)
	deco(urinal_root, Vector3(0.0, 0.66, 0.30), Vector3(0.24, 0.22, 0.04), wc_mat(Color(0.78, 0.81, 0.84), 0.2))
	add_cyl(urinal_root, Vector3(0.0, 1.25, 0.05), 0.016, 0.34, chrome)
	var valve: MeshInstance3D = add_cyl(urinal_root, Vector3(0.0, 1.30, 0.08), 0.036, 0.12, chrome)
	valve.rotation.x = PI / 2.0
	deco(urinal_root, Vector3(0.07, 1.30, 0.12), Vector3(0.11, 0.016, 0.016), chrome)
	add_cyl(urinal_root, Vector3(0.0, 0.29, 0.05), 0.022, 0.46, chrome)

## Floor-mounted toilet fixture. Local +Z points into the stall.
func wc_add_toilet(parent: Node, base: Vector3, yaw: float) -> void:
	var toilet_root: Node3D = Node3D.new()
	toilet_root.name = "Toilet"
	toilet_root.position = base
	toilet_root.rotation.y = yaw
	parent.add_child(toilet_root)
	var porcelain: StandardMaterial3D = wc_mat(Color(0.95, 0.96, 0.97), 0.12)
	var chrome: StandardMaterial3D = wc_mat(Color(0.86, 0.88, 0.91), 0.12, 0.9)
	add_box(toilet_root, Vector3(0.0, 0.62, 0.10), Vector3(0.44, 0.38, 0.18), porcelain, true)
	add_cyl(toilet_root, Vector3(0.0, 0.18, 0.38), 0.12, 0.36, porcelain, true)
	var bowl: MeshInstance3D = add_cyl(toilet_root, Vector3(0.0, 0.37, 0.40), 0.19, 0.06, porcelain)
	bowl.scale = Vector3(1.0, 1.0, 1.3)
	var seat: MeshInstance3D = add_cyl(toilet_root, Vector3(0.0, 0.41, 0.40), 0.19, 0.025, wc_mat(Color(0.08, 0.08, 0.09), 0.3))
	seat.scale = Vector3(1.0, 1.0, 1.3)
	deco(toilet_root, Vector3(0.16, 0.76, 0.20), Vector3(0.07, 0.016, 0.016), chrome)

## Black washroom door that swings inward (-Z) when the player approaches and closes behind them.
func wc_add_auto_door(parent: Node, hinge_pos: Vector3, width: float, height: float, letter: String, tint: Color, node_name: String) -> Node3D:
	var hinge: Node3D = Node3D.new()
	hinge.name = node_name
	hinge.position = hinge_pos
	parent.add_child(hinge)
	var chrome: StandardMaterial3D = wc_mat(Color(0.86, 0.88, 0.91), 0.14, 0.9)
	deco(hinge, Vector3(width * 0.5, height * 0.5, 0.0), Vector3(width, height, 0.045), wc_mat(Color(0.05, 0.05, 0.06), 0.45), node_name + "Leaf")
	# Vertical chrome push plate and kick plate on the corridor side.
	deco(hinge, Vector3(width - 0.11, height * 0.52, 0.026), Vector3(0.09, 0.64, 0.006), chrome, node_name + "PushPlate")
	deco(hinge, Vector3(width * 0.5, 0.12, 0.026), Vector3(width - 0.06, 0.20, 0.004), chrome)
	# Chrome pull handle on the interior washroom side.
	deco(hinge, Vector3(width - 0.11, height * 0.50, -0.06), Vector3(0.025, 0.36, 0.025), chrome)
	var door_letter: Label3D = label3d(hinge, letter, Vector3(width * 0.42, height * 0.64, 0.03), 0.0064, tint)
	door_letter.double_sided = false
	var trigger_area: Area3D = Area3D.new()
	trigger_area.name = node_name + "Trigger"
	var trigger_shape: BoxShape3D = BoxShape3D.new()
	trigger_shape.size = Vector3(width + 0.40, 2.0, 2.0)
	var trigger_collider: CollisionShape3D = CollisionShape3D.new()
	trigger_collider.shape = trigger_shape
	trigger_area.add_child(trigger_collider)
	parent.add_child(trigger_area)
	trigger_area.position = hinge_pos + Vector3(width * 0.5, 1.0, 0.0)
	trigger_area.body_entered.connect(func(body: Node3D) -> void:
		if body is CharacterBody3D:
			wc_swing_door(hinge, true))
	trigger_area.body_exited.connect(func(body: Node3D) -> void:
		if body is CharacterBody3D:
			wc_swing_door(hinge, false))
	return hinge

## Tweens a washroom door hinge open (+92 deg into the room) or closed (0 deg).
func wc_swing_door(hinge: Node3D, should_open: bool) -> void:
	if hinge.has_meta("tween"):
		var previous_tween: Tween = hinge.get_meta("tween") as Tween
		if previous_tween != null and previous_tween.is_valid():
			previous_tween.kill()
	var target_angle_rad: float = 0.0
	if should_open:
		# Positive rotation around Y swings the +X leaf north (-Z) into the washroom.
		target_angle_rad = deg_to_rad(92.0)
	var swing_tween: Tween = hinge.create_tween()
	swing_tween.tween_property(hinge, "rotation:y", target_angle_rad, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	hinge.set_meta("tween", swing_tween)

## Framed original abstract placeholder poster mounted flush against a washroom or corridor wall.
func wc_poster(parent: Node, center: Vector3, width: float, height: float, normal_axis: String, base_color: Color) -> void:
	var frame_mat: StandardMaterial3D = wc_mat(Color(0.06, 0.06, 0.07), 0.4)
	var art_mat: StandardMaterial3D = wc_mat(base_color, 0.6)
	var accent_mat: StandardMaterial3D = wc_mat(base_color.lightened(0.45), 0.6)
	var wall_normal: Vector3 = Vector3(0.0, 0.0, 1.0)
	match normal_axis:
		"z-":
			wall_normal = Vector3(0.0, 0.0, -1.0)
		"x+":
			wall_normal = Vector3(1.0, 0.0, 0.0)
		"x-":
			wall_normal = Vector3(-1.0, 0.0, 0.0)
	var is_along_x: bool = absf(wall_normal.z) > 0.5
	var frame_size: Vector3 = Vector3(0.02, height, width)
	var art_size: Vector3 = Vector3(0.01, height - 0.05, width - 0.05)
	var stripe_size: Vector3 = Vector3(0.01, 0.05, width - 0.12)
	if is_along_x:
		frame_size = Vector3(width, height, 0.02)
		art_size = Vector3(width - 0.05, height - 0.05, 0.01)
		stripe_size = Vector3(width - 0.12, 0.05, 0.01)
	deco(parent, center + wall_normal * 0.01, frame_size, frame_mat)
	deco(parent, center + wall_normal * 0.022, art_size, art_mat)
	deco(parent, center + wall_normal * 0.03 + Vector3(0.0, height * 0.18, 0.0), stripe_size, accent_mat)

## Builds the west basement washroom corridor, auto-opening M and F doors on the right wall,
## and full walkable Men's (Confirmed from 2011 video) and Women's (Placeholder) washrooms.
func build_basement_washrooms(g: Node3D, wc_wall: Material, wc_blue: Material, wc_floor: Material) -> void:
	var fl: float = WC_FL
	var cl: float = WC_CL
	var door_top: float = fl + 2.10
	var ceil_mat: StandardMaterial3D = wc_mat(Color(0.78, 0.79, 0.80), 0.8)
	var chrome: StandardMaterial3D = wc_mat(Color(0.86, 0.88, 0.91), 0.12, 0.9)
	var porcelain: StandardMaterial3D = wc_mat(Color(0.95, 0.96, 0.97), 0.12)
	var basin_inner: StandardMaterial3D = wc_mat(Color(0.86, 0.88, 0.90), 0.1)
	var mirror_mat: StandardMaterial3D = wc_mat(Color(0.70, 0.76, 0.80), 0.04, 0.95)
	var men_tile: StandardMaterial3D = wc_tile_material(Color(0.86, 0.89, 0.90), Color(0.70, 0.74, 0.76), 0.15)
	var men_floor: StandardMaterial3D = wc_tile_material(Color(0.84, 0.83, 0.79), Color(0.22, 0.22, 0.24), 0.30, Color(0, 0, 0, 0), 0.4)
	var women_tile: StandardMaterial3D = wc_tile_material(Color(0.94, 0.90, 0.90), Color(0.80, 0.73, 0.75), 0.15)
	var women_floor: StandardMaterial3D = wc_tile_material(Color(0.88, 0.86, 0.84), Color(0.36, 0.34, 0.36), 0.30, Color(0.12, 0.11, 0.13), 0.35)

	# Corridor (X: -15.10..-8.70, Z: +4.52..+6.55) continuing west from the foot of the stairs.
	box_bounds(g, -15.22, -8.60, -1.80, fl, WC_ROOM_Z1, 6.70, wc_floor, true, "WCCorridorFloor")
	box_bounds(g, -15.22, -8.60, cl, cl + 0.20, WC_ROOM_Z1, 6.70, wc_wall, true, "WCCorridorCeiling")
	box_bounds(g, -15.22, -8.58, fl - 0.06, cl, 6.55, 6.67, wc_blue, true, "WCCorridorSouthWall")
	box_bounds(g, -15.34, WC_WOMENS_X0, fl - 0.06, cl, 0.28, 6.67, wc_blue, true, "WCWingWestWall")
	box_bounds(g, -8.70, -8.58, -1.50, 0.95, 4.40, 5.10, wc_wall, true, "WCBasementEastReturnN")
	# Right-hand (north) corridor wall with the two door openings: Men's first, then Women's.
	var seg_x: Array = [[WC_DOOR_M.y, -8.70], [WC_DOOR_F.y, WC_DOOR_M.x], [WC_WOMENS_X0, WC_DOOR_F.x]]
	for i: int in range(seg_x.size()):
		box_bounds(g, seg_x[i][0], seg_x[i][1], fl - 0.06, cl, WC_ROOM_Z1, 4.52, wc_blue, true, "WCCorridorNorthWall_%d" % i)
	for door_span: Vector2 in [WC_DOOR_M, WC_DOOR_F]:
		box_bounds(g, door_span.x, door_span.y, door_top, cl, WC_ROOM_Z1, 4.52, wc_blue, true, "WCDoorLintel")
		var trim: StandardMaterial3D = wc_mat(Color(0.05, 0.05, 0.06), 0.4)
		deco(g, Vector3(door_span.x - 0.03, (fl + door_top) * 0.5, 4.53), Vector3(0.06, door_top - fl, 0.03), trim)
		deco(g, Vector3(door_span.y + 0.03, (fl + door_top) * 0.5, 4.53), Vector3(0.06, door_top - fl, 0.03), trim)
		deco(g, Vector3((door_span.x + door_span.y) * 0.5, door_top + 0.03, 4.53), Vector3(door_span.y - door_span.x + 0.12, 0.06, 0.03), trim)
	# Dark baseboards, neutral wall posters, and cool blue corridor fixtures.
	var base_mat: StandardMaterial3D = wc_mat(Color(0.05, 0.06, 0.09), 0.5)
	deco(g, Vector3(-11.90, fl + 0.06, 6.54), Vector3(6.40, 0.12, 0.02), base_mat)
	wc_poster(g, Vector3(-11.2, fl + 1.45, 6.55), 0.55, 0.75, "z-", Color(0.85, 0.55, 0.20))
	wc_poster(g, Vector3(-12.4, fl + 1.45, 6.55), 0.55, 0.75, "z-", Color(0.25, 0.60, 0.55))
	wc_poster(g, Vector3(-15.10, fl + 1.45, 5.55), 0.60, 0.80, "x+", Color(0.55, 0.30, 0.70))
	for lx: float in [-9.9, -13.4]:
		deco(g, Vector3(lx, cl - 0.012, 5.55), Vector3(0.9, 0.02, 0.22), wc_mat(Color(0.55, 0.75, 1.0), 0.4, 0.0, 2.2))
	lamp(g, Vector3(-9.9, cl - 0.30, 5.55), Color(0.40, 0.58, 1.0), 4.6, 1.9, "WCCorridorLightEast")
	lamp(g, Vector3(-13.4, cl - 0.30, 5.55), Color(0.40, 0.58, 1.0), 4.6, 1.7, "WCCorridorLightWest")

	# Shared structural shell for both washrooms (Z: +0.40..+4.40).
	box_bounds(g, WC_MENS_X0 - 0.06, -8.70, -1.80, fl, 0.28, WC_ROOM_Z1, men_floor, true, "MensWashroomFloor")
	box_bounds(g, -15.22, WC_MENS_X0 - 0.06, -1.80, fl, 0.28, WC_ROOM_Z1, women_floor, true, "WomensWashroomFloor")
	box_bounds(g, -15.22, -8.70, cl, cl + 0.20, 0.28, WC_ROOM_Z1, ceil_mat, true, "WashroomsCeiling")
	box_bounds(g, WC_MENS_X1, -8.70, fl - 0.06, cl, 0.28, WC_ROOM_Z1, men_tile, true, "MensEastWall")
	box_bounds(g, WC_MENS_X0 - 0.06, -8.70, fl - 0.06, cl, 0.28, WC_ROOM_Z0, men_tile, true, "MensRearWall")
	box_bounds(g, -15.22, WC_MENS_X0 - 0.06, fl - 0.06, cl, 0.28, WC_ROOM_Z0, women_tile, true, "WomensRearWall")
	box_bounds(g, WC_WOMENS_X1, WC_MENS_X0, fl - 0.06, cl, WC_ROOM_Z0, WC_ROOM_Z1, men_tile, true, "WashroomPartition")
	deco(g, Vector3(WC_WOMENS_X1 - 0.006, (fl + cl) * 0.5, 2.40), Vector3(0.012, cl - fl, 4.0), women_tile)
	deco(g, Vector3(WC_WOMENS_X0 + 0.006, (fl + cl) * 0.5, 2.40), Vector3(0.012, cl - fl, 4.0), women_tile)
	var linings: Array = [
		[WC_DOOR_M.y, WC_MENS_X1, fl, cl, men_tile], [WC_MENS_X0, WC_DOOR_M.x, fl, cl, men_tile], [WC_DOOR_M.x, WC_DOOR_M.y, door_top, cl, men_tile],
		[WC_DOOR_F.y, WC_WOMENS_X1, fl, cl, women_tile], [WC_WOMENS_X0, WC_DOOR_F.x, fl, cl, women_tile], [WC_DOOR_F.x, WC_DOOR_F.y, door_top, cl, women_tile],
	]
	for lining in linings:
		deco(g, Vector3((lining[0] + lining[1]) * 0.5, (lining[2] + lining[3]) * 0.5, WC_ROOM_Z1 - 0.006), Vector3(absf(lining[1] - lining[0]), lining[3] - lining[2], 0.012), lining[4])

	# Auto-opening doors: Men's (green M) first, Women's (pink F) second, both on the right-hand wall.
	wc_add_auto_door(g, Vector3(WC_DOOR_M.x, fl, 4.46), WC_DOOR_M.y - WC_DOOR_M.x - 0.02, 2.06, "M", GREEN_NEON, "WCDoorM")
	wc_add_auto_door(g, Vector3(WC_DOOR_F.x, fl, 4.46), WC_DOOR_F.y - WC_DOOR_F.x - 0.02, 2.06, "F", PINK, "WCDoorF")

	build_mens_washroom(g, fl, cl, chrome, porcelain, basin_inner, mirror_mat)
	build_womens_washroom(g, fl, cl, chrome, porcelain, basin_inner, mirror_mat)

## Builds the Men's basement washroom interior (Confirmed against 2011 clip 6D0f6tAPLW8).
func build_mens_washroom(g: Node3D, fl: float, cl: float, chrome: Material, porcelain: Material, basin_inner: Material, mirror_mat: Material) -> void:
	var mens_root: Node3D = Node3D.new()
	mens_root.name = "MensWashroom"
	g.add_child(mens_root)
	# Pale-blue diamond band around the upper wall perimeter.
	var band: StandardMaterial3D = wc_mat(Color(0.52, 0.72, 0.90), 0.25)
	var stripe: StandardMaterial3D = wc_mat(Color(0.62, 0.80, 0.93), 0.25)
	var band_y: float = fl + 2.00
	wc_diamond_band(mens_root, true, WC_ROOM_Z0, WC_MENS_X0, WC_MENS_X1, band_y, 1.0, band, stripe)
	wc_diamond_band(mens_root, false, WC_MENS_X1, WC_ROOM_Z0, WC_ROOM_Z1, band_y, -1.0, band, stripe)
	wc_diamond_band(mens_root, false, WC_MENS_X0, WC_ROOM_Z0, WC_ROOM_Z1, band_y, 1.0, band, stripe)
	wc_diamond_band(mens_root, true, WC_ROOM_Z1, WC_MENS_X0, WC_DOOR_M.x - 0.08, band_y, -1.0, band, stripe)
	wc_diamond_band(mens_root, true, WC_ROOM_Z1, WC_DOOR_M.y + 0.08, WC_MENS_X1, band_y, -1.0, band, stripe)

	# Dark stall partitions along the left (west) wall, two stalls facing east.
	var part: StandardMaterial3D = wc_mat(Color(0.10, 0.10, 0.12), 0.4)
	var stall_front_x: float = -10.45
	var p0: float = fl + 0.15
	var p1: float = fl + 1.95
	box_bounds(mens_root, WC_MENS_X0, stall_front_x, p0, p1, 1.335, 1.365, part, true, "MensStallDivider")
	box_bounds(mens_root, WC_MENS_X0, stall_front_x, p0, p1, 2.285, 2.315, part, true, "MensStallEnd")
	for pil: Vector2 in [Vector2(WC_ROOM_Z0, 0.50), Vector2(1.28, 1.42), Vector2(2.22, 2.315)]:
		box_bounds(mens_root, stall_front_x - 0.02, stall_front_x + 0.02, fl, p1, pil.x, pil.y, part, true, "MensStallPilaster")
	var rail: MeshInstance3D = add_cyl(mens_root, Vector3(stall_front_x, p1 + 0.02, (WC_ROOM_Z0 + 2.315) * 0.5), 0.015, 2.315 - WC_ROOM_Z0, chrome)
	rail.rotation.x = PI / 2.0
	var door_1: Node3D = Node3D.new()
	door_1.position = Vector3(stall_front_x, p0, 0.50)
	mens_root.add_child(door_1)
	add_box(door_1, Vector3(0.0, (p1 - p0) * 0.5, 0.39), Vector3(0.03, p1 - p0, 0.78), part, true, "MensStallDoor1")
	deco(door_1, Vector3(0.02, (p1 - p0) * 0.5, 0.70), Vector3(0.01, 0.04, 0.06), wc_mat(Color(0.9, 0.15, 0.1), 0.4, 0.0, 1.2))
	var door_2: Node3D = Node3D.new()
	door_2.position = Vector3(stall_front_x, p0, 1.42)
	door_2.rotation.y = deg_to_rad(-40.0)
	mens_root.add_child(door_2)
	deco(door_2, Vector3(0.0, (p1 - p0) * 0.5, 0.40), Vector3(0.03, p1 - p0, 0.80), part, "MensStallDoor2")
	for tz: float in [0.875, 1.825]:
		wc_add_toilet(mens_root, Vector3(WC_MENS_X0, fl, tz), PI / 2.0)
		var roll: MeshInstance3D = add_cyl(mens_root, Vector3(-11.40, fl + 0.70, tz + 0.43), 0.06, 0.10, porcelain)
		roll.rotation.x = PI / 2.0

	# Wall-hung urinals (two on the rear wall, one on the east return) with posters above each.
	var urinal_spots: Array = [
		[Vector3(-9.45, fl, WC_ROOM_Z0), 0.0],
		[Vector3(-10.05, fl, WC_ROOM_Z0), 0.0],
		[Vector3(WC_MENS_X1, fl, 1.25), -PI / 2.0],
	]
	for spot in urinal_spots:
		wc_add_urinal(mens_root, spot[0], spot[1])
	box_bounds(mens_root, -9.77, -9.73, fl + 0.50, fl + 1.45, WC_ROOM_Z0, 0.86, part, true, "UrinalScreen")
	wc_poster(mens_root, Vector3(-9.45, fl + 1.68, WC_ROOM_Z0), 0.40, 0.32, "z+", Color(0.20, 0.45, 0.75))
	wc_poster(mens_root, Vector3(-10.05, fl + 1.68, WC_ROOM_Z0), 0.40, 0.32, "z+", Color(0.80, 0.30, 0.25))
	wc_poster(mens_root, Vector3(WC_MENS_X1, fl + 1.68, 1.25), 0.40, 0.32, "x-", Color(0.85, 0.70, 0.20))

	# Light grey-blue double vanity on the right (east) wall with inset white basins, mirror, and dispenser.
	var counter: StandardMaterial3D = wc_mat(Color(0.64, 0.70, 0.76), 0.3)
	box_bounds(mens_root, -9.40, WC_MENS_X1, fl + 0.80, fl + 0.86, 2.65, 4.20, counter, true, "MensVanity")
	box_bounds(mens_root, -9.42, -9.36, fl + 0.62, fl + 0.86, 2.65, 4.20, counter, false, "MensVanityApron")
	box_bounds(mens_root, -9.00, WC_MENS_X1, fl + 0.86, fl + 0.98, 2.65, 4.20, counter, false, "MensVanityBacksplash")
	for bz: float in [3.05, 3.80]:
		var basin: MeshInstance3D = add_cyl(mens_root, Vector3(-9.16, fl + 0.866, bz), 0.20, 0.012, porcelain)
		basin.scale = Vector3(0.8, 1.0, 1.0)
		var inner: MeshInstance3D = add_cyl(mens_root, Vector3(-9.16, fl + 0.868, bz), 0.15, 0.012, basin_inner)
		inner.scale = Vector3(0.8, 1.0, 1.0)
		add_cyl(mens_root, Vector3(-9.16, fl + 0.872, bz), 0.02, 0.006, chrome)
		add_cyl(mens_root, Vector3(-8.94, fl + 0.94, bz), 0.016, 0.14, chrome)
		deco(mens_root, Vector3(-9.00, fl + 1.00, bz), Vector3(0.12, 0.018, 0.018), chrome)
	deco(mens_root, Vector3(WC_MENS_X1 - 0.008, fl + 1.42, 3.42), Vector3(0.012, 0.84, 1.50), mirror_mat, "MensMirror")
	box_bounds(mens_root, WC_MENS_X1 - 0.12, WC_MENS_X1, fl + 1.12, fl + 1.46, 2.28, 2.56, wc_mat(Color(0.80, 0.82, 0.85), 0.3), false, "MensTowelDispenser")
	deco(mens_root, Vector3(WC_MENS_X1 - 0.125, fl + 1.15, 2.42), Vector3(0.01, 0.02, 0.20), wc_mat(Color(0.1, 0.1, 0.1)))
	add_cyl(mens_root, Vector3(-9.06, fl + 0.32, 2.40), 0.16, 0.64, wc_mat(Color(0.30, 0.31, 0.33), 0.35, 0.6), true, "MensBin")
	add_cyl(mens_root, Vector3(-10.1, fl + 0.002, 1.6), 0.07, 0.004, chrome)

	# Cool fluorescent ceiling panels and room lights.
	for lz: float in [1.4, 3.3]:
		deco(mens_root, Vector3(-10.35, cl - 0.012, lz), Vector3(1.20, 0.02, 0.30), wc_mat(Color(0.92, 0.96, 1.0), 0.4, 0.0, 2.4))
	lamp(mens_root, Vector3(-10.3, cl - 0.35, 1.5), Color(0.90, 0.95, 1.0), 4.6, 1.7, "MensWashroomLightRear")
	lamp(mens_root, Vector3(-9.9, cl - 0.35, 3.4), Color(1.0, 0.93, 0.82), 4.0, 1.3, "MensWashroomLightVanity")

## Builds the Women's basement washroom interior (Placeholder: no period photos available).
func build_womens_washroom(g: Node3D, fl: float, cl: float, chrome: Material, porcelain: Material, basin_inner: Material, mirror_mat: Material) -> void:
	var womens_root: Node3D = Node3D.new()
	womens_root.name = "WomensWashroom"
	g.add_child(womens_root)
	var band: StandardMaterial3D = wc_mat(Color(0.82, 0.36, 0.62), 0.25)
	var stripe: StandardMaterial3D = wc_mat(Color(0.70, 0.30, 0.55), 0.25)
	var band_y: float = fl + 2.06
	wc_diamond_band(womens_root, true, WC_ROOM_Z0, WC_WOMENS_X0, WC_WOMENS_X1, band_y, 1.0, band, stripe)
	wc_diamond_band(womens_root, false, WC_WOMENS_X1 - 0.012, WC_ROOM_Z0, WC_ROOM_Z1, band_y, -1.0, band, stripe)
	wc_diamond_band(womens_root, false, WC_WOMENS_X0 + 0.012, WC_ROOM_Z0, WC_ROOM_Z1, band_y, 1.0, band, stripe)
	wc_diamond_band(womens_root, true, WC_ROOM_Z1, WC_WOMENS_X0, WC_DOOR_F.x - 0.08, band_y, -1.0, band, stripe)
	wc_diamond_band(womens_root, true, WC_ROOM_Z1, WC_DOOR_F.y + 0.08, WC_WOMENS_X1, band_y, -1.0, band, stripe)

	# Three plum stalls along the rear wall with doors facing south toward the entrance.
	var part: StandardMaterial3D = wc_mat(Color(0.32, 0.10, 0.26), 0.35)
	var stall_front_z: float = 1.95
	var p0: float = fl + 0.15
	var p1: float = fl + 1.95
	for dx: float in [-14.15, -13.20]:
		box_bounds(womens_root, dx - 0.015, dx + 0.015, p0, p1, WC_ROOM_Z0, stall_front_z, part, true, "WomensStallDivider")
	box_bounds(womens_root, -12.265, -12.235, p0, p1, WC_ROOM_Z0, stall_front_z, part, true, "WomensStallEnd")
	for pil: Vector2 in [Vector2(WC_WOMENS_X0, -15.00), Vector2(-14.22, -14.08), Vector2(-13.27, -13.13), Vector2(-12.32, -12.235)]:
		box_bounds(womens_root, pil.x, pil.y, fl, p1, stall_front_z - 0.02, stall_front_z + 0.02, part, true, "WomensStallPilaster")
	var rail: MeshInstance3D = add_cyl(womens_root, Vector3((WC_WOMENS_X0 - 12.235) * 0.5, p1 + 0.02, stall_front_z), 0.015, -12.235 - WC_WOMENS_X0, chrome)
	rail.rotation.z = PI / 2.0
	var stall_doors: Array = [[-15.00, 0.78, 0.0], [-14.08, 0.81, 50.0], [-13.13, 0.81, 0.0]]
	var indicator_red: StandardMaterial3D = wc_mat(Color(0.9, 0.15, 0.1), 0.4, 0.0, 1.2)
	var indicator_green: StandardMaterial3D = wc_mat(Color(0.2, 0.85, 0.3), 0.4, 0.0, 1.2)
	for i: int in range(stall_doors.size()):
		var door_spec: Array = stall_doors[i]
		var hinge: Node3D = Node3D.new()
		hinge.position = Vector3(door_spec[0], p0, stall_front_z)
		hinge.rotation.y = deg_to_rad(door_spec[2])
		womens_root.add_child(hinge)
		var is_closed: bool = door_spec[2] == 0.0
		var indicator_mat: StandardMaterial3D = indicator_green
		if is_closed:
			indicator_mat = indicator_red
		add_box(hinge, Vector3(door_spec[1] * 0.5, (p1 - p0) * 0.5, 0.0), Vector3(door_spec[1], p1 - p0, 0.03), part, is_closed, "WomensStallDoor%d" % (i + 1))
		deco(hinge, Vector3(door_spec[1] - 0.08, (p1 - p0) * 0.5, 0.02), Vector3(0.06, 0.04, 0.01), indicator_mat)
		var cx: float = -14.625 + float(i) * 0.95
		wc_add_toilet(womens_root, Vector3(cx, fl, WC_ROOM_Z0), 0.0)
		box_bounds(womens_root, cx + 0.30, cx + 0.42, fl, fl + 0.34, WC_ROOM_Z0, WC_ROOM_Z0 + 0.22, wc_mat(Color(0.85, 0.80, 0.82), 0.4), false, "SanitaryBin")
		var roll: MeshInstance3D = add_cyl(womens_root, Vector3(cx - 0.36, fl + 0.70, 0.75), 0.06, 0.10, porcelain)
		roll.rotation.z = PI / 2.0

	# Glossy black three-basin vanity on the right (east) wall with warm vanity bulbs.
	var counter: StandardMaterial3D = wc_mat(Color(0.06, 0.06, 0.07), 0.12)
	box_bounds(womens_root, -12.62, WC_WOMENS_X1, fl + 0.80, fl + 0.86, 2.35, 4.25, counter, true, "WomensVanity")
	box_bounds(womens_root, -12.64, -12.58, fl + 0.60, fl + 0.86, 2.35, 4.25, counter, false, "WomensVanityApron")
	for bz: float in [2.75, 3.30, 3.85]:
		var basin: MeshInstance3D = add_cyl(womens_root, Vector3(-12.34, fl + 0.866, bz), 0.19, 0.012, porcelain)
		basin.scale = Vector3(0.8, 1.0, 1.0)
		var inner: MeshInstance3D = add_cyl(womens_root, Vector3(-12.34, fl + 0.868, bz), 0.145, 0.012, basin_inner)
		inner.scale = Vector3(0.8, 1.0, 1.0)
		add_cyl(womens_root, Vector3(-12.13, fl + 0.94, bz), 0.016, 0.14, chrome)
		deco(womens_root, Vector3(-12.19, fl + 1.00, bz), Vector3(0.12, 0.018, 0.018), chrome)
	deco(womens_root, Vector3(WC_WOMENS_X1 - 0.02, fl + 1.42, 3.30), Vector3(0.012, 0.80, 1.80), mirror_mat, "WomensMirror")
	var bulb_mat: StandardMaterial3D = wc_mat(Color(1.0, 0.86, 0.62), 0.3, 0.0, 3.0)
	var bulb_z: float = 2.45
	while bulb_z <= 4.16:
		var bulb_mesh: MeshInstance3D = add_cyl(womens_root, Vector3(WC_WOMENS_X1 - 0.05, fl + 1.88, bulb_z), 0.035, 0.06, bulb_mat)
		bulb_mesh.rotation.z = PI / 2.0
		bulb_z += 0.2125
	lamp(womens_root, Vector3(-12.40, fl + 1.80, 3.30), Color(1.0, 0.80, 0.58), 2.6, 0.9, "WomensVanityBulbGlow")

	# Left (west) wall: full-length mirror, chrome hand dryer, waste bin, and poster by the door.
	deco(womens_root, Vector3(WC_WOMENS_X0 + 0.022, fl + 1.05, 3.55), Vector3(0.02, 1.58, 0.63), wc_mat(Color(0.06, 0.06, 0.07), 0.4))
	deco(womens_root, Vector3(WC_WOMENS_X0 + 0.034, fl + 1.05, 3.55), Vector3(0.008, 1.50, 0.55), mirror_mat, "WomensFullLengthMirror")
	box_bounds(womens_root, WC_WOMENS_X0 + 0.012, WC_WOMENS_X0 + 0.20, fl + 1.02, fl + 1.28, 2.32, 2.60, chrome, false, "WomensHandDryer")
	add_cyl(womens_root, Vector3(-14.80, fl + 0.30, 4.12), 0.15, 0.60, wc_mat(Color(0.30, 0.31, 0.33), 0.35, 0.6), true, "WomensBin")
	wc_poster(womens_root, Vector3(-14.55, fl + 1.50, WC_ROOM_Z1 - 0.012), 0.50, 0.66, "z-", Color(0.80, 0.40, 0.55))

	# Warm ceiling light panels.
	for lz: float in [2.2, 3.6]:
		deco(womens_root, Vector3(-13.6, cl - 0.012, lz), Vector3(1.20, 0.02, 0.30), wc_mat(Color(1.0, 0.92, 0.90), 0.4, 0.0, 2.2))
	lamp(womens_root, Vector3(-13.6, cl - 0.35, 1.9), Color(1.0, 0.86, 0.88), 4.6, 1.6, "WomensWashroomLightStalls")
	lamp(womens_root, Vector3(-13.2, cl - 0.35, 3.6), Color(1.0, 0.84, 0.74), 4.0, 1.3, "WomensWashroomLightVanity")

# ---------- Zone 2: Raised Bar Deck (Left), Curved Bar, Mill St Chalkboard, Soffit & Drink Rail ----------

func build_raised_bar_zone() -> void:
	var b := group_node("RaisedBarZone")
	var deck_mat := flat_material(Color(0.17, 0.12, 0.14))
	var bar_front_mat := tex_material("bar_front", 1.0)
	var dark_wood := flat_material(Color(0.09, 0.055, 0.045))
	dark_wood.roughness = 0.30

	# Raised Bar Platform (calibrated from default.jpg, 483871466, 484505325, 484627332):
	# 1) Main bar strip along West wall (X: -5.80..-2.05, Z: -3.45..+4.70)
	box_bounds(b, X_LEFT, -2.05, 0.0, DECK_Y, -3.45, 4.70, deck_mat, true, "BarRaisedDeckMain")
	# 2) Outward creeping center bulge (angles out +1.37 m from X=-2.05 to X=-0.68, then returns 45 deg at north end!)
	var bulge_poly := [
		Vector2(-2.05, 3.10),
		Vector2(-0.68, 1.55),
		Vector2(-0.68, -1.85),
		Vector2(-2.05, -3.40),
	]
	add_prism(b, bulge_poly, 0.0, DECK_Y, deck_mat, true, "BarRaisedDeckBulge")

	# Entrance-End Bar Stairs (Z: +5.65 -> +4.70, X: -3.40..-2.08, 3 crisp illuminated steps)
	add_stairs_z(b, -3.40, -2.08, 5.65, 4.70, 0.0, DECK_Y, 3, "BarEntranceStairs", STAIR_WARM)
	# Sleek black angled metal handrails flanking entrance stairs (matches 484627332 & default.jpg)
	var rail_metal := flat_material(Color(0.14, 0.14, 0.17))
	rail_metal.metallic = 0.5
	for rx: float in [-3.40, -2.08]:
		deco(b, Vector3(rx, 0.51, 5.62), Vector3(0.05, 1.02, 0.05), rail_metal)
		var sloped_rail := deco(b, Vector3(rx, 1.26, 5.15), Vector3(0.05, 0.05, 1.12), rail_metal)
		sloped_rail.rotation.x = deg_to_rad(28.5)

	# Dance-Floor-End Bar Stairs (Z: -4.40 -> -3.45, X: -3.45..-2.08, descending to dance floor)
	add_stairs_z(b, -3.45, -2.08, -4.40, -3.45, 0.0, DECK_Y, 3, "BarDanceFloorStairs", STAIR_WARM)

	# South Bar End Wall behind the entrance stairs (X: -5.80..-3.42, Z: +4.70) with Mill St. Brewery Chalkboard!
	box_bounds(b, X_LEFT, -3.42, 0.0, LOUNGE_CEIL_Y, 4.62, 4.78, flat_material(Color(0.09, 0.08, 0.11)), true, "BarSouthWall")
	deco(b, Vector3(-4.58, 2.08, 4.80), Vector3(1.85, 0.92, 0.05), flat_material(Color(0.12, 0.09, 0.10)), "MillStFrame")
	deco(b, Vector3(-4.58, 2.08, 4.83), Vector3(1.72, 0.80, 0.02), flat_material(Color(0.06, 0.06, 0.09)), "MillStBoard")
	label3d(b, "Mill St.", Vector3(-4.58, 2.28, 4.86), 0.0026, Color(0.95, 0.42, 0.72))
	label3d(g_or_b(b), "BREWERY  •  ON TAP", Vector3(-4.58, 1.92, 4.86), 0.0012, Color(0.88, 0.86, 0.92))

	# Main Bar Counter (X: -4.25..-3.55, Z: +3.55..-2.55) with curved south return + north service nook
	box_bounds(b, -4.22, -3.55, DECK_Y, DECK_Y + 1.05, -2.55, 3.55, bar_front_mat, true, "BarMainBody")
	deco(b, Vector3(-3.88, DECK_Y + 1.07, 0.50), Vector3(0.76, 0.045, 6.18), dark_wood, "BarMainCounterTop")
	deco(b, Vector3(-3.52, DECK_Y + 0.84, 0.50), Vector3(0.02, 0.03, 6.05), flat_material(UV_MAGENTA, 1.15), "BarUnderlipGlow")
	# Curved/rounded south bar return (Z: +3.55..+4.15)
	add_cyl(b, Vector3(-4.20, DECK_Y + 0.525, 3.55), 0.65, 1.05, bar_front_mat, true, "BarSouthCurveBody")
	add_cyl(b, Vector3(-4.20, DECK_Y + 1.07, 3.55), 0.70, 0.045, dark_wood, false, "BarSouthCurveTop")
	# North bar end: curved chrome tubular service rail + POS register + white-painted brick nook (matches bar-from-floor photo!)
	var chrome_mat := flat_material(Color(0.68, 0.72, 0.78))
	chrome_mat.metallic = 0.80
	chrome_mat.roughness = 0.22
	deco(b, Vector3(-3.88, DECK_Y + 1.24, -2.56), Vector3(0.045, 0.34, 0.045), chrome_mat)
	deco(b, Vector3(-3.56, DECK_Y + 1.24, -2.56), Vector3(0.045, 0.34, 0.045), chrome_mat)
	deco(b, Vector3(-3.72, DECK_Y + 1.40, -2.56), Vector3(0.36, 0.045, 0.045), chrome_mat, "BarNorthChromeArchRail")
	# White-painted brick back-of-bar nook at north end behind bartender well (visible right behind the chrome rail in photo!)
	var white_brick := tex_material("red_brick", 1.2).duplicate()
	white_brick.albedo_color = Color(0.86, 0.85, 0.88)
	deco(b, Vector3(X_LEFT + 0.04, DECK_Y + 1.15, -2.92), Vector3(0.06, 2.30, 1.05), white_brick, "BarNorthWhiteBrickNook")
	box_bounds(b, X_LEFT, -4.35, DECK_Y, DECK_Y + 0.96, -3.15, -2.65, flat_material(Color(0.14, 0.13, 0.16)), true, "BarNorthBackStation")
	# POS terminal at north end of bar
	deco(b, Vector3(-4.45, DECK_Y + 1.12, -2.85), Vector3(0.26, 0.22, 0.20), flat_material(Color(0.12, 0.12, 0.15)))
	deco(b, Vector3(-4.31, DECK_Y + 1.14, -2.85), Vector3(0.02, 0.16, 0.16), flat_material(WARM, 1.4, true), "BarNorthPOSScreen")

	# Tapered chrome-pedestal bar stools along front of bar (matches bar-from-floor photo!)
	var stool_seat := flat_material(Color(0.14, 0.12, 0.16))
	var stool_leg := chrome_mat
	for sz: float in [3.15, 2.35, 1.55, 0.75, -0.05, -0.85, -1.65, -2.28]:
		var ped := CylinderMesh.new()
		ped.top_radius = 0.095
		ped.bottom_radius = 0.042
		ped.height = 0.70
		var pmi := MeshInstance3D.new()
		pmi.mesh = ped
		pmi.material_override = stool_leg
		pmi.position = Vector3(-3.18, DECK_Y + 0.35, sz)
		b.add_child(pmi)
		add_cyl(b, Vector3(-3.18, DECK_Y + 0.22, sz), 0.17, 0.02, stool_leg)
		add_cyl(b, Vector3(-3.18, DECK_Y + 0.73, sz), 0.18, 0.06, stool_seat)

	# Multiple distinct tall draft tap towers & bar POS monitor along counter (matches bar-from-floor photo!)
	for tx_info in [[1.55, Color(0.28, 0.56, 0.88)], [0.65, Color(0.16, 0.62, 0.28)], [-0.25, Color(0.84, 0.68, 0.28)], [-1.15, Color(0.75, 0.78, 0.84)], [-1.90, Color(0.32, 0.52, 0.90)]]:
		var tz_tap: float = tx_info[0]
		var tcol: Color = tx_info[1]
		add_cyl(b, Vector3(-3.84, DECK_Y + 1.28, tz_tap), 0.055, 0.40, chrome_mat)
		add_cyl(b, Vector3(-3.80, DECK_Y + 1.52, tz_tap), 0.028, 0.18, flat_material(tcol, 0.6))
	# Mid-bar glowing POS display
	deco(b, Vector3(-3.88, DECK_Y + 1.22, 0.15), Vector3(0.16, 0.22, 0.28), flat_material(Color(0.08, 0.08, 0.10)))
	deco(b, Vector3(-3.97, DECK_Y + 1.24, 0.15), Vector3(0.015, 0.16, 0.22), flat_material(Color(0.55, 0.45, 1.0), 1.4, true))

	# Backbar: backlit liquor shelves + UV purple horizontal tube + beer chalkboards + green neon sign + bar TV!
	var back_x := X_LEFT + 0.24
	deco(b, Vector3(back_x, DECK_Y + 1.32, 0.65), Vector3(0.03, 0.98, 5.65), flat_material(COOL_WHITE, 1.25), "BackbarCoolGlow")
	# Vivid purple horizontal fluorescent bar tube behind bottles (matches bar-from-floor photo!)
	deco(b, Vector3(back_x + 0.06, DECK_Y + 1.42, 0.65), Vector3(0.03, 0.045, 5.45), flat_material(UV_MAGENTA, 3.0, true), "BackbarPurpleTube")
	var shelf_wood := flat_material(Color(0.12, 0.08, 0.06))
	var bcols := [Color(0.14, 0.32, 0.16), Color(0.38, 0.20, 0.08), Color(0.16, 0.24, 0.36), Color(0.36, 0.10, 0.14)]
	for sy in [DECK_Y + 0.96, DECK_Y + 1.34]:
		deco(b, Vector3(back_x + 0.11, sy, 0.65), Vector3(0.24, 0.03, 5.65), shelf_wood)
		var bz := 3.25
		var bi := 0
		while bz > -2.05:
			var bh := 0.22 + 0.04 * float(bi % 3)
			add_cyl(b, Vector3(back_x + 0.13, sy + bh * 0.5 + 0.015, bz), 0.034, bh, flat_material(bcols[bi % 4]))
			bz -= 0.19
			bi += 1
	# Chalkboard beer menu boards above bottles + glowing green neon beer sign + upper-left bar TV!
	deco(b, Vector3(back_x + 0.03, DECK_Y + 1.88, -0.35), Vector3(0.03, 0.46, 2.35), flat_material(Color(0.06, 0.07, 0.08)), "BarBeerChalkboard")
	var menu_lbl := label3d(b, "$5 PBR  •  BUD  •  BLUE  •  COORS", Vector3(back_x + 0.06, DECK_Y + 1.90, -0.35), 0.0011, Color(0.55, 0.95, 0.68))
	menu_lbl.rotation.y = PI / 2.0
	# Small glowing green neon beer sign at north end of backbar
	deco(b, Vector3(back_x + 0.06, DECK_Y + 1.76, -1.78), Vector3(0.03, 0.16, 0.34), flat_material(GREEN_NEON, 3.2, true), "BarGreenNeonSign")
	# Small mounted TV screen on upper south-mid backbar
	deco(b, Vector3(back_x + 0.08, DECK_Y + 1.94, 1.55), Vector3(0.08, 0.34, 0.56), flat_material(Color(0.05, 0.05, 0.06)))
	deco(b, Vector3(back_x + 0.13, DECK_Y + 1.94, 1.55), Vector3(0.015, 0.28, 0.48), flat_material(Color(0.86, 0.88, 0.78), 1.3, true), "BarTVScreen")
	# Glass-block daylight accent band at south end of backbar (tvy022ybg69i1)
	deco(b, Vector3(back_x + 0.02, DECK_Y + 1.48, 3.92), Vector3(0.05, 1.25, 0.72), flat_material(Color(0.68, 0.80, 0.92), 0.9), "BackbarGlassBlocks")
	for gi in range(5):
		deco(b, Vector3(back_x + 0.05, DECK_Y + 0.98 + gi * 0.24, 3.92), Vector3(0.02, 0.025, 0.74), dark_wood)

	# Bar Overhead Smoked Wood & Glass-Panelled Soffit + Colored Blue/Green Downlights (matches 483871466 & bar-from-floor photo!)
	var soffit_wood := flat_material(Color(0.16, 0.11, 0.10))
	soffit_wood.roughness = 0.42
	var soffit_strip := flat_material(Color(0.32, 0.26, 0.30))
	soffit_strip.metallic = 0.45
	var sy_mid := 2.82
	var sy_h := 0.52 # drops from 3.08 down to 2.56
	# Main room-facing soffit fascia (X = -3.15, Z: +4.65 .. -2.15)
	deco(b, Vector3(-3.15, sy_mid, 1.25), Vector3(0.10, sy_h, 6.80), soffit_wood, "BarSoffitFasciaMain")
	# Vertical slatted wood/mirror trim + upper translucent blue/grey glass band (matches bar-from-floor photo!)
	for si in range(22):
		var sz := 4.45 - si * 0.31
		deco(b, Vector3(-3.09, sy_mid, sz), Vector3(0.02, sy_h - 0.06, 0.025), soffit_strip)
		if si % 2 == 0:
			deco(b, Vector3(-3.095, sy_mid - 0.04, sz - 0.14), Vector3(0.015, 0.22, 0.22), flat_material(Color(0.24, 0.28, 0.42), 0.28))
	# 45-deg chamfered north soffit corner connecting (-3.15, -2.15) to (-4.45, -3.45)
	var soffit_chamfer := deco(b, Vector3(-3.80, sy_mid, -2.80), Vector3(0.10, sy_h, 1.86), soffit_wood, "BarSoffitChamfer45")
	soffit_chamfer.rotation.y = deg_to_rad(45.0)
	deco(b, Vector3(-5.12, sy_mid, -3.45), Vector3(1.35, sy_h, 0.10), soffit_wood, "BarSoffitNorthReturn")
	deco(b, Vector3(-4.48, 2.94, 1.25), Vector3(2.60, 0.26, 6.80), dark_wood)

	# Colored recessed downlights under the bar soffit (BLUE, GREEN, BLUE, directly visible in bar-from-floor photo!)
	var soffit_dl_cols := [Color(0.22, 0.45, 1.0), Color(0.45, 1.0, 0.35), Color(0.22, 0.45, 1.0), Color(1.0, 0.85, 0.60)]
	for di in range(4):
		var dz := 2.60 - di * 1.65
		add_cyl(b, Vector3(-3.65, 2.55, dz), 0.085, 0.02, flat_material(soffit_dl_cols[di], 3.4, true))
	# Warm downlight over the north white-brick service nook
	add_cyl(b, Vector3(-4.85, 2.55, -2.95), 0.08, 0.02, flat_material(WARM, 3.2, true))

	# Swagged warm-white & purple-blue mini string lights along bar soffit
	var bulb_warm := flat_material(Color(1.0, 0.88, 0.62), 3.2, true)
	var bulb_purp := flat_material(Color(0.75, 0.55, 1.0), 3.0, true)
	var segs := [
		[Vector3(-3.09, 2.55, 4.55), Vector3(-3.09, 2.55, -2.15), 28, 4.0],
		[Vector3(-3.11, 2.55, -2.18), Vector3(-4.42, 2.55, -3.42), 8, 1.0],
		[Vector3(-4.45, 2.55, -3.48), Vector3(-5.72, 2.55, -3.48), 6, 1.0],
	]
	for seg in segs:
		var p0: Vector3 = seg[0]
		var p1: Vector3 = seg[1]
		var n: int = seg[2]
		var sw: float = seg[3]
		for i in range(n):
			var t := float(i) / float(maxi(1, n - 1))
			var pos := p0.lerp(p1, t)
			pos.y -= 0.08 * absf(sin(t * PI * sw))
			var sm := SphereMesh.new()
			sm.radius = 0.024
			sm.height = 0.048
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.material_override = bulb_purp if (i % 3 == 0) else bulb_warm
			mi.position = pos
			b.add_child(mi)

	# Faceted Spindle Drink Rail following the creeping-out bar deck contour (483871466 / 484505325 / 484627332!)
	add_spindle_drink_rail(b, Vector2(-2.08, 4.68), Vector2(-2.08, 3.10), DECK_Y, 0.54, 0.98, true, "BarDrinkRailSouth")
	add_spindle_drink_rail(b, Vector2(-2.08, 3.10), Vector2(-0.71, 1.55), DECK_Y, 0.54, 0.98, true, "BarDrinkRailBendOut")
	add_spindle_drink_rail(b, Vector2(-0.71, 1.55), Vector2(-0.71, -1.85), DECK_Y, 0.54, 0.98, true, "BarDrinkRailBulge")
	add_spindle_drink_rail(b, Vector2(-0.71, -1.85), Vector2(-2.08, -3.42), DECK_Y, 0.54, 0.98, true, "BarDrinkRailBendIn")
	# North-end bar return rail beside dance-floor stairs (X: -5.80..-3.48, Z: -3.45)
	add_spindle_drink_rail(b, Vector2(X_LEFT + 0.05, -3.45), Vector2(-3.48, -3.45), DECK_Y, 0.54, 0.98, true, "BarNorthDrinkRail")

	# Iconic small square wood-rimmed high-top table tucked into the outside elbow of the bar rail bend (matches 483871466 / 484505325 / 484627332!)
	var wood_rim := flat_material(Color(0.58, 0.36, 0.18))
	var tbl_top := flat_material(Color(0.08, 0.07, 0.08))
	var elbow_tbl := Node3D.new()
	elbow_tbl.name = "ElbowTable"
	elbow_tbl.position = Vector3(-1.36, 0.0, 3.16)
	b.add_child(elbow_tbl)
	add_cyl(elbow_tbl, Vector3(0.0, 0.48, 0.0), 0.04, 0.96, flat_material(Color(0.12, 0.12, 0.14)), true, "Pedestal")
	add_box(elbow_tbl, Vector3(0.0, 0.98, 0.0), Vector3(0.62, 0.045, 0.62), wood_rim, true, "Rim")
	deco(elbow_tbl, Vector3(0.0, 0.99, 0.0), Vector3(0.54, 0.035, 0.54), tbl_top, "Top")
	register_movable_table(elbow_tbl, "Bar Elbow Table")

	# Stadium/pill-shaped drink tables: Table A sits right in front of the L-shaped couch (per Craig's correction!)
	var stadium_top := flat_material(Color(0.06, 0.06, 0.07))
	stadium_top.roughness = 0.28
	var stadium_leg := flat_material(Color(0.08, 0.08, 0.10))
	add_stadium_drink_table(b, Vector3(-4.15, 0.0, -4.835), 1.48, 0.44, 0.96, -3.0, stadium_top, stadium_leg, true, "BarDanceEdgeStadiumTableA", "L-Couch Stadium Table")
	add_stadium_drink_table(b, Vector3(-2.55, 0.0, -5.65), 1.15, 0.48, 0.92, 12.0, flat_material(Color(0.14, 0.13, 0.15)), stadium_leg, false, "BarDanceEdgeStadiumTableB", "North Bar Stadium Table")

	# Two small pub tables + bar stools up inside the widened raised bar bulge ("tables / seats" in sketch, clear of X=-3.0..-2.2 walkway!)
	var bulge_zs := [0.55, -0.95]
	for bti in range(bulge_zs.size()):
		var btz: float = bulge_zs[bti]
		var btbl := Node3D.new()
		btbl.name = "BarBulgeTable_%d" % bti
		btbl.position = Vector3(-1.45, DECK_Y, btz)
		b.add_child(btbl)
		add_cyl(btbl, Vector3(0.0, 0.46, 0.0), 0.04, 0.92, stool_leg, true)
		add_box(btbl, Vector3(0.0, 0.94, 0.0), Vector3(0.56, 0.04, 0.56), wood_rim, true)
		deco(btbl, Vector3(0.0, 0.95, 0.0), Vector3(0.48, 0.03, 0.48), tbl_top)
		register_movable_table(btbl, "Bar Bulge Table %d" % (bti + 1))
		for ox: float in [-0.42, 0.42]:
			add_cyl(b, Vector3(-1.45 + ox, DECK_Y + 0.34, btz), 0.03, 0.68, stool_leg)
			add_cyl(b, Vector3(-1.45 + ox, DECK_Y + 0.70, btz), 0.16, 0.055, stool_seat)

func g_or_b(node: Node) -> Node:
	return node

# ---------- Zone 3 & 4: Holodeck ("Holo") + 3 Tiered Step-Up Booth Bays (Right Side) ----------

func build_holodeck_and_right_booths() -> void:
	var h := group_node("HolodeckAndBooths")
	var deck_mat := flat_material(Color(0.19, 0.13, 0.17))
	var vinyl_mat := couch_fabric_material()
	var vinyl_bolster := vinyl_mat
	var plinth_mat := flat_material(Color(0.08, 0.07, 0.09))
	var tbl_dark := flat_material(Color(0.07, 0.06, 0.08))
	tbl_dark.roughness = 0.25
	var tbl_wood := flat_material(Color(0.42, 0.25, 0.14))
	var leg_mat := flat_material(Color(0.20, 0.20, 0.24))
	var div_wood := flat_material(Color(0.10, 0.08, 0.11))

	# --- HOLODECK ("Holo" in sketch: X: +1.35..+5.80, Z: +1.50..+7.55, Y = +0.54) ---
	box_bounds(h, 1.35, X_RIGHT, 0.0, DECK_Y, 1.50, 7.55, deck_mat, true, "HolodeckPlatform")

	# South Entrance Stairs into Holodeck from Lobby (Z: +8.50 -> +7.55, X: +2.05..+4.15)
	add_stairs_z(h, 2.05, 4.15, 8.50, 7.55, 0.0, DECK_Y, 3, "HolodeckSouthStairs", STAIR_WARM)
	# Front glass/railing divider flanking the Holodeck stairs (matches sketch below "Holo"!)
	add_spindle_drink_rail(h, Vector2(1.40, 7.52), Vector2(2.02, 7.52), DECK_Y, 0.45, 0.96, true, "HolodeckSouthRailL")
	add_spindle_drink_rail(h, Vector2(4.20, 7.52), Vector2(X_RIGHT - 0.05, 7.52), DECK_Y, 0.45, 0.96, true, "HolodeckSouthRailR")
	# Glass divider panel on the south-right rail (matches "glass divider" scribbled on sketch!)
	var glass_div := flat_material(Color(0.35, 0.52, 0.62))
	glass_div.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_div.albedo_color = Color(0.45, 0.68, 0.80, 0.28)
	glass_div.roughness = 0.12
	deco(h, Vector3(4.95, DECK_Y + 0.72, 7.52), Vector3(1.45, 0.44, 0.025), glass_div, "HolodeckGlassDivider")

	# West Drink Rail overlooking the lobby & Bar (gap at Z: +2.85..+3.95 for Holodeck west stairs opposite the narrower south bar!)
	add_spindle_drink_rail(h, Vector2(1.40, 7.50), Vector2(1.40, 3.98), DECK_Y, 0.54, 0.98, true, "HolodeckWestRailS")
	add_spindle_drink_rail(h, Vector2(1.40, 2.82), Vector2(1.40, 1.52), DECK_Y, 0.54, 0.98, true, "HolodeckWestRailN")

	# Continuous Striped Blue-Grey Banquette along the East Wall inside Holodeck (matches squiggly wall line + 1000011931!)
	add_banquette_run(h, X_RIGHT, 1.75, 7.30, DECK_Y, vinyl_mat, vinyl_bolster, "HolodeckEastBanquette")

	# Two long rounded-corner tables along the Holodeck banquette
	for tz: float in [6.25, 4.35]:
		add_rounded_table(h, Vector3(4.32, DECK_Y, tz), 0.92, 1.50, tbl_wood, leg_mat, "HolodeckTable_%d" % int(tz))
		# Chairs on west side of tables (clear of the X=+1.55..+2.85 walkway!)
		for cz: float in [tz - 0.42, tz + 0.42]:
			add_chair(h, Vector3(3.52, DECK_Y, cz), PI * 0.5, div_wood)

	# Signature Curved/Kidney-Rounded Black Table & Corner Banquette at N side of Holodeck
	# (Directly matches default.jpg foreground + angled seating cluster at top of "Holo" in sketch,
	# while keeping the X=+1.55..+2.80 raised walkway completely open into the 3 booth bays!)
	box_bounds(h, 3.05, 4.25, DECK_Y, DECK_Y + 0.18, 2.82, 3.28, plinth_mat, true, "HolodeckNookBenchBase")
	box_bounds(h, 3.05, 4.25, DECK_Y + 0.18, DECK_Y + 0.44, 2.75, 3.28, vinyl_mat, true, "HolodeckNookBenchSeat")
	var nook_front := add_cyl(h, Vector3(3.65, DECK_Y + 0.33, 2.75), 0.11, 1.20, vinyl_mat)
	nook_front.rotation.z = PI / 2.0
	var nook_back := deco(h, Vector3(3.65, DECK_Y + 0.68, 3.16), Vector3(1.20, 0.56, 0.22), vinyl_mat, "HolodeckNookBenchBack")
	nook_back.rotation.x = deg_to_rad(9.0)
	box_bounds(h, 3.05, 4.25, DECK_Y + 0.44, DECK_Y + 0.96, 3.10, 3.30, vinyl_mat, true, "HolodeckNookBenchBackCol").visible = false
	var nook_roll := add_cyl(h, Vector3(3.65, DECK_Y + 0.95, 3.20), 0.095, 1.20, vinyl_bolster)
	nook_roll.rotation.z = PI / 2.0
	# Curved black table (box + rounded cylinder lobe) with subtle PBR-style can props (movable as one unit!)
	var curved_tbl := Node3D.new()
	curved_tbl.name = "HolodeckCurvedTable"
	curved_tbl.position = Vector3(3.65, DECK_Y, 2.18)
	h.add_child(curved_tbl)
	add_cyl(curved_tbl, Vector3(0.0, 0.37, 0.0), 0.05, 0.74, leg_mat, true)
	add_box(curved_tbl, Vector3(-0.09, 0.75, 0.0), Vector3(0.92, 0.045, 0.72), tbl_dark, true, "Rect")
	add_cyl(curved_tbl, Vector3(0.37, 0.75, 0.0), 0.36, 0.045, tbl_dark, true, "Lobe")
	var can_white := flat_material(Color(0.86, 0.86, 0.90))
	var can_blue := flat_material(Color(0.20, 0.36, 0.82))
	for cp: Vector3 in [Vector3(-0.27, 0.84, -0.06), Vector3(-0.09, 0.84, 0.10), Vector3(0.27, 0.84, -0.04), Vector3(0.43, 0.84, 0.06)]:
		add_cyl(curved_tbl, cp, 0.032, 0.13, can_white)
		add_cyl(curved_tbl, cp + Vector3(0, 0.02, 0), 0.033, 0.045, can_blue)
	register_movable_table(curved_tbl, "Holodeck Curved Table")

	# --- THREE TIERED STEP-UP BOOTH BAYS (Mid-Right: X: +1.75..+5.80, Z: +1.50..-4.40, Y = +0.54) ---
	# Continuous platform connecting north from Holodeck along the east wall
	box_bounds(h, 1.75, X_RIGHT, 0.0, DECK_Y, Z_LOUNGE_END, 1.50, deck_mat, true, "RightBoothsPlatform")
	# West-facing stairs descending from the Booth/Holodeck transition down to the Center Walkway
	# 1) Holodeck west stairs (Z: +2.85..+3.95, X: +0.55..+1.35, sits opposite the narrower south bar section so the bulge center aisle stays unobstructed!)
	add_stairs_x(h, 2.85, 3.95, 0.55, 1.35, 0.0, DECK_Y, 3, "HolodeckWestStairs", STAIR_WARM)
	# 2) North booth stairs near dance floor (Z: -3.40..-4.35, X: +0.85..+1.75)
	add_stairs_x(h, -4.35, -3.40, 0.85, 1.75, 0.0, DECK_Y, 3, "BoothNorthWestStairs", STAIR_WARM)
	# Drink rail along the middle of the 3 booth bays overlooking center walkway (Z: +1.45..-3.38)
	add_spindle_drink_rail(h, Vector2(1.80, 1.45), Vector2(1.80, -3.38), DECK_Y, 0.54, 0.98, true, "BoothsWestDrinkRail")

	# Continuous east-wall banquette across all 3 booth bays + metallic trim strip & gig posters (1000011931.jpg!)
	add_banquette_run(h, X_RIGHT, -4.25, 1.35, DECK_Y, vinyl_mat, vinyl_bolster, "RightBoothsBanquette")
	var trim_metal := flat_material(Color(0.45, 0.48, 0.54))
	trim_metal.metallic = 0.55
	deco(h, Vector3(X_RIGHT - 0.025, DECK_Y + 1.12, -1.45), Vector3(0.03, 0.12, 5.70), trim_metal)

	# Three distinct booth bays separated by waist-high dark partitions (matches sketch!)
	var bay_centers := [0.45, -1.45, -3.35]
	for bi in range(3):
		var bz: float = bay_centers[bi]
		add_rounded_table(h, Vector3(4.25, DECK_Y, bz), 0.90, 1.15, tbl_wood, leg_mat, "BoothTable_%d" % bi)
		# Small opposing upholstered bench on west side of each booth table (clear of the X=+1.85..+3.25 raised walkway!)
		box_bounds(h, 3.16, 3.51, DECK_Y, DECK_Y + 0.18, bz - 0.42, bz + 0.42, plinth_mat, true, "BoothOpposingBase_%d" % bi)
		box_bounds(h, 3.12, 3.55, DECK_Y + 0.18, DECK_Y + 0.44, bz - 0.45, bz + 0.45, vinyl_mat, true, "BoothOpposingSeat_%d" % bi)
		if bi < 2:
			var div_z := bz - 0.95
			box_bounds(h, 3.15, X_RIGHT, DECK_Y, DECK_Y + 0.94, div_z - 0.06, div_z + 0.06, div_wood, true, "BoothDivider_%d" % bi)
			deco(h, Vector3(4.48, DECK_Y + 0.96, div_z), Vector3(2.68, 0.04, 0.16), tbl_dark)

	# Gig posters & wall-top warm/magenta string lights along the entire East wall (1000011931.jpg!)
	var pcols := [Color(0.75, 0.62, 0.34), Color(0.66, 0.26, 0.36), Color(0.32, 0.52, 0.72), Color(0.78, 0.74, 0.68)]
	for i in range(11):
		var pz := 6.80 - i * 1.05
		deco(h, Vector3(X_RIGHT - 0.02, DECK_Y + 1.56, pz), Vector3(0.02, 0.62, 0.46), flat_material(pcols[i % 4]))
		var sm := SphereMesh.new()
		sm.radius = 0.022
		sm.height = 0.044
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = flat_material(PINK if i % 2 == 0 else WARM, 2.8, true)
		mi.position = Vector3(X_RIGHT - 0.06, LOUNGE_CEIL_Y - 0.14, pz)
		h.add_child(mi)

func add_banquette_run(parent: Node, wall_x: float, z0: float, z1: float, base_y: float, vinyl_mat: Material, bolster_mat: Material, node_name: String) -> void:
	var length := absf(z1 - z0)
	var mid_z := (z0 + z1) * 0.5
	var plinth_mat := flat_material(Color(0.08, 0.07, 0.09))
	# Recessed dark kick-base + plush woven seat cushion with rounded front bullnose
	box_bounds(parent, wall_x - 0.58, wall_x, base_y, base_y + 0.18, z0, z1, plinth_mat, true, node_name + "_Base")
	box_bounds(parent, wall_x - 0.58, wall_x, base_y + 0.18, base_y + 0.44, z0, z1, vinyl_mat, true, node_name + "_Seat")
	var front_roll := add_cyl(parent, Vector3(wall_x - 0.58, base_y + 0.31, mid_z), 0.13, length, vinyl_mat)
	front_roll.rotation.x = PI / 2.0
	# Slightly reclined plush backrest cushion + matching rounded woven top crest
	var back_vis := deco(parent, Vector3(wall_x - 0.15, base_y + 0.68, mid_z), Vector3(0.22, 0.56, length), vinyl_mat, node_name + "_BackVisual")
	back_vis.rotation.z = deg_to_rad(-9.0)
	var back_col := box_bounds(parent, wall_x - 0.24, wall_x, base_y + 0.44, base_y + 0.98, z0, z1, vinyl_mat, true, node_name + "_Back")
	back_col.visible = false
	var roll := add_cyl(parent, Vector3(wall_x - 0.11, base_y + 0.95, mid_z), 0.095, length, bolster_mat)
	roll.rotation.x = PI / 2.0

func add_rounded_table(parent: Node, base_pos: Vector3, width_x: float, depth_z: float, top_mat: Material, leg_mat: Material, node_name: String, label := "") -> Node3D:
	# Authentic stadium / pill-shaped rounded-end table (matches bar-overlooking-floor & default.jpg photos!)
	var h := 0.74
	var r := minf(width_x, depth_z) * 0.5
	var straight := maxf(0.05, maxf(width_x, depth_z) - 2.0 * r)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = base_pos
	parent.add_child(holder)
	if depth_z >= width_x:
		for lz: float in [-straight * 0.38, straight * 0.38]:
			add_cyl(holder, Vector3(0.0, h * 0.5, lz), 0.036, h, leg_mat, true)
		box_bounds(holder, -r, r, h - 0.03, h + 0.02, -straight * 0.5, straight * 0.5, top_mat, true)
		add_cyl(holder, Vector3(0.0, h - 0.005, -straight * 0.5), r, 0.05, top_mat, true)
		add_cyl(holder, Vector3(0.0, h - 0.005, straight * 0.5), r, 0.05, top_mat, true)
	else:
		for lx: float in [-straight * 0.38, straight * 0.38]:
			add_cyl(holder, Vector3(lx, h * 0.5, 0.0), 0.036, h, leg_mat, true)
		box_bounds(holder, -straight * 0.5, straight * 0.5, h - 0.03, h + 0.02, -r, r, top_mat, true)
		add_cyl(holder, Vector3(-straight * 0.5, h - 0.005, 0.0), r, 0.05, top_mat, true)
		add_cyl(holder, Vector3(straight * 0.5, h - 0.005, 0.0), r, 0.05, top_mat, true)
	return register_movable_table(holder, label if label != "" else node_name.replace("_", " "))

## Long narrow capsule/pill-shaped drink table with 2 slender black legs (matches foreground table overlooking dance floor!).
func add_stadium_drink_table(parent: Node, base_pos: Vector3, length: float, width: float, height: float, yaw_deg: float, top_mat: Material, leg_mat: Material, with_fin: bool, node_name: String, label := "") -> Node3D:
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = base_pos
	holder.rotation.y = deg_to_rad(yaw_deg)
	parent.add_child(holder)
	var r := width * 0.5
	var straight := maxf(0.10, length - 2.0 * r)
	for lx: float in [-straight * 0.36, straight * 0.36]:
		add_cyl(holder, Vector3(lx, height * 0.5, 0.0), 0.035, height, leg_mat, true)
		deco(holder, Vector3(lx, 0.02, 0.0), Vector3(0.18, 0.03, 0.32), leg_mat)
	box_bounds(holder, -straight * 0.5, straight * 0.5, height - 0.025, height + 0.025, -r, r, top_mat, true)
	add_cyl(holder, Vector3(-straight * 0.5, height, 0.0), r, 0.05, top_mat, true)
	add_cyl(holder, Vector3(straight * 0.5, height, 0.0), r, 0.05, top_mat, true)
	if with_fin:
		deco(holder, Vector3(0.0, height + 0.09, -r + 0.03), Vector3(straight * 0.85, 0.14, 0.03), top_mat)
	return register_movable_table(holder, label if label != "" else node_name)

func add_chair(parent: Node, pos: Vector3, yaw: float, mat: Material) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = yaw
	parent.add_child(ch)
	deco(ch, Vector3(0, 0.44, 0), Vector3(0.40, 0.04, 0.40), mat)
	deco(ch, Vector3(0, 0.66, -0.18), Vector3(0.38, 0.42, 0.04), mat)
	for lx in [-0.16, 0.16]:
		for lz in [-0.16, 0.16]:
			deco(ch, Vector3(lx, 0.22, lz), Vector3(0.035, 0.44, 0.035), mat)

# ---------- Structural Square Black Columns in the Lounge (default.jpg & 1000011931.jpg) ----------

func build_center_columns() -> void:
	var c := group_node("LoungeColumns")
	var col_mat := flat_material(Color(0.06, 0.055, 0.075))
	col_mat.roughness = 0.65
	var poster_a := flat_material(Color(0.76, 0.28, 0.26))
	var poster_b := flat_material(Color(0.28, 0.42, 0.78))
	var light_c := flat_material(Color(0.28, 0.92, 1.0), 2.8, true)
	var light_r := flat_material(Color(1.0, 0.35, 0.45), 2.8, true)

	# Structural columns standing RIGHT ON THE OUTER RIM of the crept-out bar bulge (matches default.jpg & 1000011931.jpg!)
	for idx in range(2):
		var cz: float = [1.48, -1.78][idx]
		box_bounds(c, -1.02, -0.66, 0.0, LOUNGE_CEIL_Y, cz - 0.18, cz + 0.18, col_mat, true, "SquareLoungeColumn_%d" % idx)
		# Layered posters on faces
		deco(c, Vector3(-0.65, 1.65, cz), Vector3(0.015, 0.48, 0.28), poster_a if idx == 0 else poster_b)
		deco(c, Vector3(-0.84, 1.80, cz + 0.19), Vector3(0.28, 0.44, 0.015), poster_b if idx == 0 else poster_a)
		for k in range(8):
			var ly := 1.15 + k * 0.22
			var ang := float(k) * 1.2
			var sm := SphereMesh.new()
			sm.radius = 0.018
			sm.height = 0.036
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.material_override = light_c if k % 2 == 0 else light_r
			mi.position = Vector3(-0.84 + cos(ang) * 0.21, ly, cz + sin(ang) * 0.21)
			c.add_child(mi)

# ---------- Zone 5A: Left Dance-Floor L-Wrap Bench, Art Row & Nebula Mural ----------

func build_left_dancefloor_benches() -> void:
	var b := group_node("LeftDanceFloorBenches")
	var riser_h := 0.18
	var riser_mat := flat_material(Color(0.14, 0.11, 0.15))
	var couch_mat := couch_fabric_material()
	var plinth_mat := flat_material(Color(0.08, 0.07, 0.09))
	var glow := flat_material(STAIR_WARM, 1.25)

	# Low 1-step riser along west dance-floor wall (Z: -4.40..-11.20) + L-corner extension
	# tucked right up against the raised bar north wall (Z = -3.45) and to the right of the bar stairs (X = -3.47)!
	box_bounds(b, X_LEFT, -4.20, 0.0, riser_h, -11.20, Z_LOUNGE_END, riser_mat, true, "LeftBenchRiser")
	box_bounds(b, X_LEFT, -3.47, 0.0, riser_h, Z_LOUNGE_END, -3.45, riser_mat, true, "LeftBenchCornerRiser")
	ramp_x(b, -4.20, -3.72, -11.20, Z_LOUNGE_END, riser_h, 0.0, "LeftBenchRiserRamp")
	deco(b, Vector3(-4.19, riser_h - 0.01, -7.80), Vector3(0.025, 0.022, 6.80), glow, "LeftBenchRiserNosing")
	deco(b, Vector3(-3.835, riser_h - 0.01, -4.39), Vector3(0.73, 0.022, 0.025), glow, "LeftBenchCornerRiserNosing")

	# L-Couch: back sits FLUSH against the north wall of the raised bar area (Z = -3.52)
	# and extends cleanly to the right side of the dance-floor bar stairs (X = -3.48)!
	# Recessed dark base + plush woven seat cushion + seamless rounded bullnose & rounded outer end beside stairs
	box_bounds(b, X_LEFT, -3.85, riser_h, riser_h + 0.18, -4.16, -3.52, plinth_mat, true, "LWrapBase")
	box_bounds(b, X_LEFT, -3.85, riser_h + 0.18, riser_h + 0.44, -4.16, -3.52, couch_mat, true, "LWrapSeat")
	var l_front_roll := add_cyl(b, Vector3(-4.825, riser_h + 0.31, -4.16), 0.13, 1.95, couch_mat)
	l_front_roll.rotation.z = PI / 2.0
	# Seamless rounded plush outer end tucked right beside the stairs (center X=-3.85, Z=-3.905, r=0.385 -> front=-4.29, east=-3.465)
	add_cyl(b, Vector3(-3.85, riser_h + 0.09, -3.89), 0.34, 0.18, plinth_mat, true, "LWrapRoundedBase")
	add_cyl(b, Vector3(-3.85, riser_h + 0.31, -3.905), 0.385, 0.26, couch_mat, true, "LWrapRoundedEnd")
	# Slightly reclined plush L-couch backrest flush against raised bar wall (Z = -3.52) + matching woven top shoulder roll
	var l_back_vis := deco(b, Vector3(-4.65, riser_h + 0.68, -3.66), Vector3(2.30, 0.56, 0.22), couch_mat, "LWrapBackVisual")
	l_back_vis.rotation.x = deg_to_rad(9.0)
	var l_back_col := box_bounds(b, X_LEFT, -3.50, riser_h + 0.44, riser_h + 0.96, -3.76, -3.52, couch_mat, true, "LWrapBack")
	l_back_col.visible = false
	var roll_l := add_cyl(b, Vector3(-4.65, riser_h + 0.95, -3.61), 0.095, 2.30, couch_mat)
	roll_l.rotation.z = PI / 2.0

	# Continuous woven plush banquette along west wall seamlessly joining the L-couch corner (Z: -4.16..-11.10)
	box_bounds(b, X_LEFT, -5.22, riser_h, riser_h + 0.18, -11.10, -4.16, plinth_mat, true, "LeftWallBenchBase")
	box_bounds(b, X_LEFT, -5.22, riser_h + 0.18, riser_h + 0.44, -11.10, -4.16, couch_mat, true, "LeftWallBenchSeat")
	var wall_front_roll := add_cyl(b, Vector3(-5.22, riser_h + 0.31, -7.63), 0.13, 6.94, couch_mat)
	wall_front_roll.rotation.x = PI / 2.0
	var wall_back_vis := deco(b, Vector3(X_LEFT + 0.15, riser_h + 0.68, -7.40), Vector3(0.22, 0.56, 7.40), couch_mat, "LeftWallBenchBackVisual")
	wall_back_vis.rotation.z = deg_to_rad(9.0)
	var wall_back_col := box_bounds(b, X_LEFT, -5.56, riser_h + 0.44, riser_h + 0.96, -11.10, -3.70, couch_mat, true, "LeftWallBenchBack")
	wall_back_col.visible = false
	var roll_w := add_cyl(b, Vector3(X_LEFT + 0.11, riser_h + 0.95, -7.40), 0.095, 7.40, couch_mat)
	roll_w.rotation.x = PI / 2.0
	deco(b, Vector3(-5.21, riser_h + 0.12, -7.63), Vector3(0.015, 0.025, 6.75), glow)

	# Small round cocktail tables along the left banquette (movable!)
	var tbl_mat := flat_material(Color(0.24, 0.15, 0.11))
	var leg_mat := flat_material(Color(0.18, 0.18, 0.20))
	var left_tzs := [-6.10, -7.85, -9.60]
	for lti in range(left_tzs.size()):
		var tz: float = left_tzs[lti]
		var ltbl := Node3D.new()
		ltbl.name = "LeftBenchTable_%d" % lti
		ltbl.position = Vector3(-4.62, riser_h, tz)
		b.add_child(ltbl)
		add_cyl(ltbl, Vector3(0.0, 0.37, 0.0), 0.04, 0.74, leg_mat, true)
		add_cyl(ltbl, Vector3(0.0, 0.75, 0.0), 0.34, 0.04, tbl_mat, true)
		register_movable_table(ltbl, "Left Bench Table %d" % (lti + 1))

	# Continuous row of 7 dark-framed procedural art pieces + cool-white top picture lights (kaSyb0XwjnA!)
	var frame_mat := flat_material(Color(0.08, 0.06, 0.05))
	var hood_mat := flat_material(Color(0.14, 0.14, 0.16))
	var pic_light := flat_material(COOL_WHITE, 3.6, true)
	var bg_cols := [Color(0.14, 0.12, 0.18), Color(0.18, 0.12, 0.12), Color(0.10, 0.16, 0.20), Color(0.16, 0.14, 0.10), Color(0.12, 0.12, 0.16), Color(0.18, 0.10, 0.16), Color(0.12, 0.17, 0.15)]
	var acc_cols := [Color(0.75, 0.32, 0.24), Color(0.28, 0.62, 0.72), Color(0.82, 0.56, 0.22), Color(0.68, 0.28, 0.62), Color(0.32, 0.74, 0.58), Color(0.84, 0.38, 0.32), Color(0.45, 0.52, 0.85)]
	for idx in range(7):
		var az := -5.55 - idx * 0.82
		deco(b, Vector3(X_LEFT + 0.025, 1.60, az), Vector3(0.04, 0.66, 0.66), frame_mat)
		deco(b, Vector3(X_LEFT + 0.048, 1.60, az), Vector3(0.02, 0.56, 0.56), flat_material(bg_cols[idx]))
		deco(b, Vector3(X_LEFT + 0.060, 1.64, az - 0.06), Vector3(0.01, 0.24, 0.22), flat_material(acc_cols[idx]))
		deco(b, Vector3(X_LEFT + 0.060, 1.48, az + 0.08), Vector3(0.01, 0.14, 0.26), flat_material(acc_cols[(idx + 3) % 7]))
		deco(b, Vector3(X_LEFT + 0.09, 1.98, az), Vector3(0.11, 0.045, 0.16), hood_mat)
		deco(b, Vector3(X_LEFT + 0.11, 1.95, az), Vector3(0.07, 0.028, 0.14), pic_light)

	# Procedural orange/red/magenta nebula mural wash on the upper west wall (kaSyb0XwjnA & h59eoK2Tgak)
	var neb_w := 192
	var neb_h := 48
	var neb_img := Image.create(neb_w, neb_h, false, Image.FORMAT_RGBA8)
	for py in range(neb_h):
		var v := float(py) / float(neb_h - 1)
		for px in range(neb_w):
			var u := float(px) / float(neb_w - 1)
			var ridge := 0.56 - 0.14 * sin(u * PI) - 0.06 * sin(u * PI * 3.2 + 0.6)
			var dy := (v - ridge) / 0.24
			var env_x := sin(u * PI)
			var g_core := exp(-dy * dy) * pow(env_x, 0.55)
			var g_hi := exp(-pow((v - (ridge - 0.16)) / 0.18, 2.0)) * pow(env_x, 0.7)
			var g_low := exp(-pow((v - (ridge + 0.18)) / 0.22, 2.0)) * pow(env_x, 0.5)
			var r := clampf(0.05 + 0.90 * g_core + 0.56 * g_hi + 0.72 * g_low, 0.0, 1.0)
			var gr := clampf(0.04 + 0.34 * g_core + 0.08 * g_hi + 0.12 * g_low, 0.0, 1.0)
			var bl := clampf(0.06 + 0.08 * g_core + 0.40 * g_hi + 0.05 * g_low, 0.0, 1.0)
			neb_img.set_pixel(px, py, Color(r, gr, bl, 1.0))
	var neb_tex := ImageTexture.create_from_image(neb_img)
	var neb_mat := StandardMaterial3D.new()
	neb_mat.albedo_texture = neb_tex
	neb_mat.emission_enabled = true
	neb_mat.emission_texture = neb_tex
	neb_mat.emission_energy_multiplier = 0.85
	neb_mat.roughness = 0.95
	var neb_quad := QuadMesh.new()
	neb_quad.size = Vector2(6.2, 1.75)
	var neb_mi := MeshInstance3D.new()
	neb_mi.name = "LeftNebulaMural"
	neb_mi.mesh = neb_quad
	neb_mi.material_override = neb_mat
	neb_mi.rotation.y = PI / 2.0
	neb_mi.position = Vector3(X_LEFT + 0.02, 2.90, -8.10)
	b.add_child(neb_mi)

	# Horizontal UV/blue-purple fluorescent tube running along upper west wall above left benches (matches bar-from-floor photo & kaSyb0XwjnA!)
	deco(b, Vector3(X_LEFT + 0.06, 3.84, -7.80), Vector3(0.05, 0.05, 6.40), flat_material(Color(0.42, 0.32, 1.0), 3.4, true), "LeftWallUpperUVTube")

	# Stage-left circular porthole projection screen & speaker stack alcove (matches 1000011932.jpg & top-left box in sketch!)
	var port_mat := flat_material(Color(0.28, 0.34, 0.40), 0.72)
	var port_disc := add_cyl(b, Vector3(X_LEFT + 0.04, 1.72, -12.35), 0.76, 0.04, port_mat, false, "StageLeftPortholeScreen")
	port_disc.rotation.z = PI / 2.0
	var port_ring := add_cyl(b, Vector3(X_LEFT + 0.02, 1.72, -12.35), 0.82, 0.03, flat_material(Color(0.04, 0.04, 0.05)))
	port_ring.rotation.z = PI / 2.0
	deco(b, Vector3(X_LEFT + 0.07, 1.68, -12.15), Vector3(0.02, 0.45, 0.32), flat_material(Color(0.75, 0.25, 0.22), 0.8))
	deco(b, Vector3(X_LEFT + 0.07, 1.82, -12.55), Vector3(0.02, 0.25, 0.42), flat_material(Color(0.25, 0.72, 0.45), 0.7))
	# Stage-left PA speaker stack tucked by the stage
	box_bounds(b, -5.65, -4.45, 0.0, 2.15, -14.20, -13.15, flat_material(Color(0.06, 0.06, 0.07)), true, "StageLeftPAStack")

# ---------- Zone 5B: Angled / Chamfered DJ Booth ("DJ" in sketch) & East Exit Wall ----------

func build_angled_dj_booth_and_east_wall() -> void:
	var dj := group_node("AngledDJBooth")
	var floor_mat := flat_material(Color(0.18, 0.14, 0.16))
	var panel_wood := tex_material("bar_front", 0.9)
	var trim_dark := flat_material(Color(0.08, 0.07, 0.09))
	var rack_mat := flat_material(Color(0.14, 0.14, 0.18))

	# Exact flush angled DJ Booth floor (Y = +0.54, strictly flush inside the chamfered walls!)
	var dj_poly := [
		Vector2(2.25, -4.55),
		Vector2(X_RIGHT, -4.55),
		Vector2(X_RIGHT, -9.12),
		Vector2(2.25, -7.25),
	]
	add_prism(dj, dj_poly, 0.0, DECK_Y, floor_mat, true, "DJFloorPolygon")

	# Solid South wall separating DJ booth from Booth Bay 3 (DJ enters from the small NE corner door beside the Exit door!)
	box_bounds(dj, 2.20, X_RIGHT, DECK_Y, DECK_Y + 1.12, -4.70, -4.54, panel_wood, true, "DJSouthSolidWall")
	deco(dj, Vector3(4.00, DECK_Y + 1.14, -4.62), Vector3(3.64, 0.05, 0.22), trim_dark)

	# West enclosure wall facing the dance floor (X = +2.25, Z: -4.55..-7.25)
	box_bounds(dj, 2.18, 2.34, 0.0, DECK_Y + 1.12, -7.25, -4.55, panel_wood, true, "DJWestWall")
	deco(dj, Vector3(2.26, DECK_Y + 1.14, -5.90), Vector3(0.24, 0.05, 2.74), trim_dark)
	deco(dj, Vector3(2.17, DECK_Y + 1.13, -5.90), Vector3(0.025, 0.03, 2.66), flat_material(STAIR_WARM, 1.5))

	# Signature ANGLED / CHAMFERED stage-facing enclosure wall stopping 0.80 m short of the East wall
	# to leave the small single-person corner DJ door right beside (to the right of) the East Exit Door!
	var p_a := Vector2(2.25, -7.25)
	var p_b := Vector2(4.96, -8.68)
	var diff := p_b - p_a
	var ang_len := diff.length()
	var ang_mid := (p_a + p_b) * 0.5
	var ang_yaw := -atan2(diff.y, diff.x)
	var angled_wall := add_box(dj, Vector3(ang_mid.x, (DECK_Y + 1.12) * 0.5, ang_mid.y), Vector3(ang_len, DECK_Y + 1.12, 0.18), panel_wood, true, "DJAngledFrontWall")
	angled_wall.rotation.y = ang_yaw
	var angled_cap := deco(dj, Vector3(ang_mid.x, DECK_Y + 1.14, ang_mid.y), Vector3(ang_len + 0.08, 0.05, 0.26), trim_dark)
	angled_cap.rotation.y = ang_yaw
	var angled_glow := deco(dj, Vector3(ang_mid.x - 0.06, DECK_Y + 1.13, ang_mid.y - 0.09), Vector3(ang_len, 0.03, 0.025), flat_material(CYAN, 1.6))
	angled_glow.rotation.y = ang_yaw

	# Small single-person DJ corner doorway & 3 compact steps right at the NE corner beside the Exit Door!
	# Doorway clear width: X: +5.00..+5.76 (~0.76 m wide, snug single-person entry!), steps Z: -9.70 -> -8.92
	add_stairs_z(dj, 5.02, 5.76, -9.70, -8.92, 0.0, DECK_Y, 3, "DJCornerEntryStairs", CYAN)
	# Doorpost on west jamb + small wooden single-person gate swung open inward along the East wall
	deco(dj, Vector3(4.98, DECK_Y + 0.58, -8.72), Vector3(0.08, 1.16, 0.08), trim_dark, "DJDoorJamb")
	deco(dj, Vector3(5.72, DECK_Y + 0.54, -8.38), Vector3(0.06, 1.04, 0.68), flat_material(Color(0.28, 0.17, 0.11)), "DJSmallCornerDoorLeaf")
	deco(dj, Vector3(5.68, DECK_Y + 0.68, -8.12), Vector3(0.05, 0.12, 0.05), flat_material(AMBER, 0.6))

	# DJ Turntable Console inside along the west edge (leaves roomy DJ floor & clear NE entry!)
	box_bounds(dj, 2.38, 3.12, DECK_Y, DECK_Y + 0.96, -7.05, -5.00, trim_dark, true, "DJConsoleDesk")
	var platter_mat := flat_material(Color(0.04, 0.04, 0.05))
	var label_c := flat_material(CYAN, 1.8)
	for tz in [-5.50, -6.60]:
		add_cyl(dj, Vector3(2.74, DECK_Y + 0.98, tz), 0.21, 0.028, platter_mat)
		add_cyl(dj, Vector3(2.74, DECK_Y + 0.995, tz), 0.055, 0.028, label_c)
	deco(dj, Vector3(2.74, DECK_Y + 0.99, -6.05), Vector3(0.42, 0.02, 0.44), flat_material(Color(0.32, 1.0, 0.72), 2.1), "DJMixerGlow")
	# Dual back equipment shelves shifted slightly south so NE corner door entry stays wide open!
	for sz in [-5.35, -6.70]:
		box_bounds(dj, 5.22, X_RIGHT, DECK_Y + 0.95, DECK_Y + 1.65, sz - 0.42, sz + 0.42, rack_mat, true, "DJBackRack_%d" % int(-sz * 10))
		deco(dj, Vector3(5.20, DECK_Y + 1.38, sz), Vector3(0.02, 0.14, 0.66), flat_material(Color(0.25, 0.85, 1.0), 1.2))

	# Overhead DJ Booth Canopy & Glowing "DJ" Sign
	deco(dj, Vector3(4.00, 3.68, -6.55), Vector3(3.60, 0.12, 3.90), trim_dark, "DJCanopyRoof")
	for px in [2.30]:
		for pz in [-4.65, -7.20]:
			deco(dj, Vector3(px, 2.66, pz), Vector3(0.10, 2.04, 0.10), trim_dark)
	var dj_sign := label3d(dj, "DJ", Vector3(2.15, 3.74, -5.90), 0.011, CYAN)
	dj_sign.rotation.y = -PI / 2.0
	var dj_front_lbl := label3d(dj, "DJ BOOTH", Vector3(2.14, 1.08, -5.90), 0.0042, STAIR_WARM)
	dj_front_lbl.rotation.y = -PI / 2.0

	# --- East Side Fire Exit Door (Immediately left/stage-ward of the small DJ corner door: Z = -10.00..-11.05) ---
	deco(dj, Vector3(X_RIGHT - 0.04, 1.12, -10.52), Vector3(0.08, 2.24, 1.12), flat_material(Color(0.12, 0.13, 0.14)), "EastExitDoorFrame")
	deco(dj, Vector3(X_RIGHT - 0.06, 1.08, -10.52), Vector3(0.05, 2.12, 0.98), flat_material(Color(0.08, 0.09, 0.10)), "EastExitDoorLeaf")
	deco(dj, Vector3(X_RIGHT - 0.10, 1.02, -10.52), Vector3(0.04, 0.08, 0.72), flat_material(Color(0.55, 0.56, 0.60)), "ExitPanicBar")
	deco(dj, Vector3(X_RIGHT - 0.10, 2.48, -10.52), Vector3(0.10, 0.24, 0.44), flat_material(Color(0.12, 0.04, 0.04)))
	var exit_lbl := label3d(dj, "EXIT", Vector3(X_RIGHT - 0.16, 2.48, -10.52), 0.0022, RED)
	exit_lbl.rotation.y = -PI / 2.0

	# Stage-right blue-washed mural wall with recessed brick niche + iconic vertical "ZAPHOD BEEBLEBROX" sign & fire extinguisher!
	deco(dj, Vector3(X_RIGHT - 0.03, 1.55, -12.85), Vector3(0.04, 2.50, 2.20), flat_material(Color(0.12, 0.20, 0.34), 0.25), "StageRightBlueWall")
	deco(dj, Vector3(X_RIGHT - 0.06, 1.72, -12.95), Vector3(0.08, 0.72, 1.05), tex_material("red_brick", 1.2), "StageRightBrickNiche")
	var yr_lbl := label3d(dj, "1998...", Vector3(X_RIGHT - 0.08, 1.18, -12.95), 0.0018, Color(0.58, 0.80, 1.0))
	yr_lbl.rotation.y = -PI / 2.0

	# Iconic Tall Vertical "ZAPHOD BEEBLEBROX" Sign on the East Wall (matches bar-overlooking-dancefloor photo!)
	var vz := -11.45
	deco(dj, Vector3(X_RIGHT - 0.04, 1.92, vz + 0.18), Vector3(0.04, 2.05, 0.34), flat_material(Color(0.04, 0.04, 0.05)), "VertZaphodSignLeft")
	deco(dj, Vector3(X_RIGHT - 0.04, 1.92, vz - 0.14), Vector3(0.04, 2.05, 0.28), flat_material(Color(0.54, 0.64, 0.74)), "VertZaphodSignRight")
	var vz_l := label3d(dj, "Z\nA\nP\nH\nO\nD", Vector3(X_RIGHT - 0.075, 1.95, vz + 0.18), 0.0029, Color(0.92, 0.18, 0.14))
	vz_l.rotation.y = -PI / 2.0
	var vz_r := label3d(dj, "B\nE\nE\nB\nL\nE\nB\nR\nO\nX", Vector3(X_RIGHT - 0.075, 1.95, vz - 0.14), 0.0016, Color(0.95, 0.96, 0.98))
	vz_r.rotation.y = -PI / 2.0

	# Ceiling-hung black TV monitor & red fire extinguisher on stage-right east wall (matches photo!)
	var tv_mount := deco(dj, Vector3(4.55, 3.30, -11.65), Vector3(0.92, 0.56, 0.10), flat_material(Color(0.05, 0.05, 0.06)), "DanceFloorCeilingTV")
	tv_mount.rotation.y = deg_to_rad(-32.0)
	tv_mount.rotation.x = deg_to_rad(14.0)
	deco(dj, Vector3(4.55, 3.82, -11.65), Vector3(0.06, 0.92, 0.06), flat_material(Color(0.08, 0.08, 0.09)))
	add_cyl(dj, Vector3(X_RIGHT - 0.14, 1.32, -12.15), 0.075, 0.44, flat_material(Color(0.85, 0.10, 0.08)), false, "WallFireExtinguisher")

	# Stage-right square structural post at front-right corner of stage (matches photo!)
	box_bounds(dj, 3.22, 3.50, 0.0, CLUB_CEIL_Y, -11.92, -11.64, flat_material(Color(0.06, 0.06, 0.07)), true, "StageRightSquarePost")

# ---------- Zone 5C: Iconic Red-Banded Round Dance-Floor Pillars & Main Stage ----------

func build_dancefloor_pillars_and_stage() -> void:
	var st := group_node("PillarsAndStage")

	# --- TWO Iconic Round Black Poster-Wrapped Pillars with Red-Banded Circular Drink Ledges (1000011932.jpg!) ---
	var pillar_mat := flat_material(Color(0.055, 0.055, 0.065))
	var ledge_black := flat_material(Color(0.06, 0.06, 0.07))
	ledge_black.roughness = 0.35
	var ledge_red := flat_material(Color(0.86, 0.12, 0.10), 0.22)
	var poster_mat_1 := flat_material(Color(0.80, 0.58, 0.32), 0.12)
	var poster_mat_2 := flat_material(Color(0.45, 0.62, 0.82), 0.12)

	# Pillar 1: Prominent central dance-floor pillar (drawn right in front of DJ in sketch!)
	# Pillar 2: Stage-front pillar (recreates the foreground/midground pair in 1000011932.jpg!)
	var pillar_positions := [Vector2(-0.65, -7.85), Vector2(-2.35, -10.85)]
	for idx in range(pillar_positions.size()):
		var pp: Vector2 = pillar_positions[idx]
		add_cyl(st, Vector3(pp.x, CLUB_CEIL_Y * 0.5, pp.y), 0.20, CLUB_CEIL_Y, pillar_mat, true, "RoundDancePillar_%d" % idx)
		# Layered poster sleeve wraps around eye height
		add_cyl(st, Vector3(pp.x, 1.72, pp.y), 0.206, 0.56, poster_mat_1 if idx == 0 else poster_mat_2)
		add_cyl(st, Vector3(pp.x, 2.28, pp.y), 0.204, 0.36, poster_mat_2 if idx == 0 else poster_mat_1)
		# Circular drink ledge (0.84 m diameter) with bright red perimeter band!
		add_cyl(st, Vector3(pp.x, 1.06, pp.y), 0.42, 0.12, ledge_black, true, "PillarDrinkLedge_%d" % idx)
		add_cyl(st, Vector3(pp.x, 1.06, pp.y), 0.426, 0.062, ledge_red)

	# --- MAIN STAGE (6.80 m wide x 4.40 m deep x 0.91 m high: X: -3.40..+3.40, Z: -11.85..-16.25) ---
	var stage_deck := tex_material("stage_wood", 1.2)
	var stage_dark := flat_material(Color(0.08, 0.08, 0.10))
	box_bounds(st, -3.40, 3.40, 0.0, STAGE_Y, Z_BACK, -11.85, stage_deck, true, "MainStageDeck")
	# Front lip trim
	deco(st, Vector3(0.0, STAGE_Y - 0.02, -11.83), Vector3(6.82, 0.04, 0.05), flat_material(STAIR_WARM, 0.85), "StageLipTrim")

	# Walkable white-striped stage steps on BOTH front flanks (matches 1000011932.jpg!)
	add_stairs_z(st, -4.15, -3.42, -11.55, -12.85, 0.0, STAGE_Y, 5, "StageStairsLeft", Color(0.92, 0.92, 0.95))
	add_stairs_z(st, 3.42, 4.15, -11.55, -12.85, 0.0, STAGE_Y, 5, "StageStairsRight", Color(0.92, 0.92, 0.95))

	# Iconic Black-and-White Vertical Striped Stage Backdrop Curtains (literally visible in 1000011932.jpg!)
	var stripe_w := flat_material(Color(0.84, 0.84, 0.88))
	var stripe_b := flat_material(Color(0.04, 0.04, 0.05))
	for i in range(34):
		var sx := -3.30 + i * 0.20
		deco(st, Vector3(sx, STAGE_Y + 1.68, Z_BACK + 0.08), Vector3(0.10, 3.36, 0.04), stripe_w if i % 2 == 0 else stripe_b)
	# Angled stage-right striped wing curtain (matches right side of stage in 1000011932.jpg!)
	for i in range(14):
		var t := float(i) / 13.0
		var wx := lerpf(3.40, 4.60, t)
		var wz := lerpf(-16.10, -13.10, t)
		var sw := deco(st, Vector3(wx, STAGE_Y + 1.62, wz), Vector3(0.10, 3.24, 0.06), stripe_w if i % 2 == 0 else stripe_b)
		sw.rotation.y = deg_to_rad(-68.0)

	# Stage-right PA stack
	box_bounds(st, 4.35, 5.50, 0.0, 2.15, -14.20, -13.15, flat_material(Color(0.06, 0.06, 0.07)), true, "StageRightPAStack")

	# 4 Front Wedge Monitors along stage lip
	for mx in [-2.1, -0.7, 0.7, 2.1]:
		var wedge := deco(st, Vector3(mx, STAGE_Y + 0.13, -12.12), Vector3(0.54, 0.26, 0.36), stage_dark)
		wedge.rotation.x = deg_to_rad(24.0)

	# Iconic "ZAPHOD BEEBLEBROX" Stage Back-Wall Banner behind the drum kit (matches band-setup photo!)
	deco(st, Vector3(0.0, STAGE_Y + 1.88, Z_BACK + 0.14), Vector3(3.10, 0.92, 0.04), flat_material(Color(0.04, 0.04, 0.05)), "StageZaphodBannerBg")
	deco(st, Vector3(0.0, STAGE_Y + 1.88, Z_BACK + 0.13), Vector3(3.20, 1.00, 0.02), flat_material(Color(0.84, 0.66, 0.16), 0.35), "StageZaphodBannerBorder")
	label3d(st, "ZAPHOD", Vector3(0.0, STAGE_Y + 2.04, Z_BACK + 0.18), 0.0046, Color(0.98, 0.82, 0.22))
	label3d(st, "BEEBLEBROX", Vector3(0.0, STAGE_Y + 1.66, Z_BACK + 0.18), 0.0022, Color(0.95, 0.92, 0.82))

	# Orange amp stack on stage-left + guitar/bass amp cabs on stage-right (matches band-setup photo!)
	var orange_amp := flat_material(Color(0.88, 0.42, 0.10))
	var grille_tan := flat_material(Color(0.76, 0.66, 0.50))
	deco(st, Vector3(-2.68, STAGE_Y + 0.38, -13.65), Vector3(0.72, 0.74, 0.42), orange_amp, "OrangeAmpCab")
	deco(st, Vector3(-2.68, STAGE_Y + 0.38, -13.43), Vector3(0.62, 0.62, 0.02), grille_tan)
	deco(st, Vector3(-2.68, STAGE_Y + 0.90, -13.65), Vector3(0.66, 0.28, 0.34), orange_amp, "OrangeAmpHead")
	deco(st, Vector3(2.48, STAGE_Y + 0.48, -14.15), Vector3(0.68, 0.96, 0.44), flat_material(Color(0.10, 0.10, 0.12)), "StageRightAmpCab")
	deco(st, Vector3(2.48, STAGE_Y + 0.48, -13.92), Vector3(0.58, 0.82, 0.02), flat_material(Color(0.78, 0.78, 0.80)))

	# Minimalist Drum Kit + Vocal Mic Stand on Stage for human-scale reference
	var drum_shell := flat_material(Color(0.42, 0.14, 0.12))
	var drum_head := flat_material(Color(0.88, 0.86, 0.80))
	var chrome := flat_material(Color(0.75, 0.78, 0.82))
	chrome.metallic = 0.8
	chrome.roughness = 0.2
	var brass := flat_material(Color(0.84, 0.70, 0.28))
	brass.metallic = 0.85
	var kick := add_cyl(st, Vector3(0.0, STAGE_Y + 0.34, -14.55), 0.32, 0.44, drum_shell)
	kick.rotation.x = PI / 2.0
	var kick_face := add_cyl(st, Vector3(0.0, STAGE_Y + 0.34, -14.32), 0.30, 0.02, drum_head)
	kick_face.rotation.x = PI / 2.0
	add_cyl(st, Vector3(-0.46, STAGE_Y + 0.32, -14.42), 0.20, 0.46, drum_shell)
	add_cyl(st, Vector3(0.44, STAGE_Y + 0.56, -14.38), 0.18, 0.16, drum_shell)
	add_cyl(st, Vector3(-0.68, STAGE_Y + 0.65, -14.20), 0.015, 1.30, chrome)
	add_cyl(st, Vector3(-0.68, STAGE_Y + 1.30, -14.20), 0.24, 0.015, brass)
	add_cyl(st, Vector3(0.68, STAGE_Y + 0.70, -14.20), 0.015, 1.40, chrome)
	add_cyl(st, Vector3(0.68, STAGE_Y + 1.40, -14.20), 0.28, 0.015, brass)
	# Front center vocal mic stand
	add_cyl(st, Vector3(0.0, STAGE_Y + 0.02, -12.68), 0.16, 0.03, stage_dark)
	add_cyl(st, Vector3(0.0, STAGE_Y + 0.76, -12.68), 0.014, 1.48, chrome)

	# Overhead Stage Lighting Trusses & Par Cans
	var truss_mat := flat_material(Color(0.16, 0.16, 0.19))
	truss_mat.metallic = 0.6
	for tz in [-11.95, -14.85]:
		deco(st, Vector3(0.0, 3.74, tz), Vector3(7.4, 0.22, 0.22), truss_mat, "StageTruss_%d" % int(-tz))
		deco(st, Vector3(0.0, 3.62, tz), Vector3(7.2, 0.025, 0.14), flat_material(WARM, 0.9))
		for ci in range(6):
			var cx := lerpf(-2.8, 2.8, float(ci) / 5.0)
			var can := add_cyl(st, Vector3(cx, 3.52, tz + 0.08), 0.085, 0.22, stage_dark)
			can.rotation.x = deg_to_rad(-35.0)
			var lens := add_cyl(st, Vector3(cx, 3.44, tz + 0.15), 0.072, 0.02, flat_material([WARM, COOL_WHITE, PINK, CYAN][ci % 4], 3.2, true))
			lens.rotation.x = deg_to_rad(-35.0)

# ---------- Lighting ----------

func add_lighting() -> void:
	var lights := Node3D.new()
	lights.name = "ClubLighting"
	add_child(lights)

	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.light_color = Color(0.55, 0.62, 0.9)
	moon.light_energy = 0.25
	lights.add_child(moon)
	moon.rotation_degrees = Vector3(-50, 30, 0)

	# Exterior facade neon & alcove wash
	lamp(lights, Vector3(-3.0, 4.7, 13.6), CYAN, 6.0, 2.2)
	lamp(lights, Vector3(3.0, 4.7, 13.6), CYAN, 6.0, 2.2)
	lamp(lights, Vector3(-3.0, 4.4, 13.6), PINK, 6.0, 2.4)
	lamp(lights, Vector3(3.0, 4.4, 13.6), PINK, 6.0, 2.4)
	lamp(lights, Vector3(0.0, 3.6, 13.8), AMBER, 6.5, 1.6)
	lamp(lights, Vector3(-3.0, 3.0, 11.6), WARM, 4.5, 2.8)
	lamp(lights, Vector3(-3.6, 6.1, 13.1), DEEP_RED, 3.6, 1.5)
	lamp(lights, Vector3(0.0, 6.1, 13.1), DEEP_RED, 3.6, 1.5)
	lamp(lights, Vector3(3.6, 6.1, 13.1), DEEP_RED, 3.6, 1.5)

	# Zone 1: Vestibule, Lobby, Enclosed Orange Coat Check & WC Stairwell
	lamp(lights, Vector3(-1.4, 2.65, 9.20), WARM, 5.5, 2.6, "VestibuleLight")
	lamp(lights, Vector3(-0.6, 2.65, 6.75), Color(1.0, 0.68, 0.52), 6.2, 2.5, "CentralLobbyLight")
	lamp(lights, Vector3(-3.95, 2.50, 7.65), Color(1.0, 0.62, 0.24), 4.6, 4.2, "CoatCheckInteriorLight")
	lamp(lights, Vector3(-3.89, 1.75, 6.40), Color(1.0, 0.48, 0.14), 3.2, 1.5, "CoatCheckWindowSpill")
	lamp(lights, Vector3(-7.0, 1.05, 5.82), CYAN, 4.8, 1.8, "WCWestStairLight")

	# Zone 2: Raised Bar (cool backlit bottles + purple bar tube + colored soffit downlights + white-brick nook wash)
	lamp(lights, Vector3(-4.8, 2.10, 0.60), Color(0.75, 0.65, 1.0), 6.2, 3.2, "BarBacklight")
	lamp(lights, Vector3(-4.9, 2.25, -2.95), WARM, 3.2, 1.9, "BarNorthNookWarmLight")
	lamp(lights, Vector3(-3.2, 2.40, -0.60), Color(0.28, 0.65, 1.0), 4.8, 2.2, "BarSoffitBlueGlow")
	lamp(lights, Vector3(-2.6, 2.55, 2.40), Color(1.0, 0.72, 0.45), 6.5, 2.7, "BarDeckFront")
	lamp(lights, Vector3(-2.6, 2.55, -1.60), Color(0.75, 0.58, 1.0), 6.0, 2.4, "BarDeckRear")
	lamp(lights, Vector3(-4.2, 2.35, 5.15), Color(1.0, 0.58, 0.72), 4.5, 2.1, "MillStWash")
	lamp(lights, Vector3(-2.5, 1.45, 5.20), STAIR_WARM, 3.6, 1.8, "BarEntranceStairLight")
	lamp(lights, Vector3(-2.5, 1.45, -3.95), STAIR_WARM, 3.6, 1.8, "BarNorthStairLight")

	# Zone 3 & 4: Holodeck & Step-Up Booths (iconic pink/magenta/red ceiling wash from default.jpg!)
	lamp(lights, Vector3(3.6, 2.72, 5.40), Color(1.0, 0.46, 0.72), 7.0, 3.2, "HolodeckPinkWashA")
	lamp(lights, Vector3(2.8, 2.72, 2.40), Color(0.95, 0.36, 0.76), 7.2, 3.4, "HolodeckPinkWashB")
	lamp(lights, Vector3(3.8, 2.72, -0.50), Color(0.88, 0.44, 0.82), 6.8, 2.8, "BoothsWashA")
	lamp(lights, Vector3(3.8, 2.72, -3.00), Color(0.76, 0.40, 0.95), 6.5, 2.7, "BoothsWashB")

	# Zone 5: Dance Floor UV/Blue/Magenta Wash, Left Art/Nebula Wall, DJ Booth & Stage
	lamp(lights, Vector3(-0.2, 3.70, -6.50), UV_MAGENTA, 11.5, 4.2, "DanceFloorUVFront")
	lamp(lights, Vector3(-0.2, 3.70, -10.20), Color(0.46, 0.38, 1.0), 11.0, 3.8, "DanceFloorUVRear")
	lamp(lights, Vector3(-4.9, 2.00, -6.80), COOL_WHITE, 4.2, 2.1, "LeftArtLightA")
	lamp(lights, Vector3(-4.9, 2.00, -9.60), COOL_WHITE, 4.2, 2.1, "LeftArtLightB")
	lamp(lights, Vector3(-5.1, 2.95, -8.10), Color(1.0, 0.34, 0.16), 5.6, 3.2, "LeftNebulaGlow")
	lamp(lights, Vector3(3.6, 2.45, -6.30), WARM, 4.8, 2.4, "DJConsoleLight")
	lamp(lights, Vector3(3.2, 3.25, -6.50), Color(0.35, 0.62, 1.0), 6.2, 3.0, "DJBoothCanopyLight")
	lamp(lights, Vector3(5.2, 2.20, -10.15), RED, 3.2, 1.4, "EastExitRedGlow")
	lamp(lights, Vector3(4.9, 1.80, -12.35), Color(0.28, 0.56, 1.0), 4.2, 1.8, "StageRightBlueWash")

	# Stage lighting rig
	lamp(lights, Vector3(-1.8, 3.55, -13.90), Color(1.0, 0.86, 0.68), 8.5, 7.2, "StageWashL")
	lamp(lights, Vector3(1.8, 3.55, -13.90), Color(0.96, 0.52, 0.90), 8.5, 6.8, "StageWashR")
	stage_spot(lights, Vector3(-2.1, 3.60, -11.95), Vector3(-1.2, 0.91, -14.6), Color(1.0, 0.88, 0.72), "StageSpotL")
	stage_spot(lights, Vector3(2.1, 3.60, -11.95), Vector3(1.2, 0.91, -14.6), Color(0.95, 0.58, 0.95), "StageSpotR")
	stage_spot(lights, Vector3(0.0, 3.60, -14.85), Vector3(0.0, 0.91, -13.3), Color(0.85, 0.92, 1.0), "StageSpotC")

func stage_spot(parent: Node, from: Vector3, to: Vector3, c: Color, node_name: String) -> void:
	var s := SpotLight3D.new()
	s.name = node_name
	s.light_color = c
	s.light_energy = 15.0
	s.spot_range = 8.5
	s.spot_angle = 46.0
	s.spot_attenuation = 0.8
	parent.add_child(s)
	s.position = from
	s.look_at(to, Vector3.UP)

# ---------- Player, HUD & View Teleport ----------

func make_walker() -> void:
	var pawn := Walker.new()
	pawn.name = "Walker"
	pawn.position = Walker.SPAWN
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.74
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.87
	pawn.add_child(collider)
	var camera := Camera3D.new()
	camera.position.y = Views.EYE_HEIGHT
	camera.fov = Views.FOV
	camera.current = true
	pawn.add_child(camera)
	pawn.camera = camera
	add_child(pawn)
	player = pawn

func make_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	hud_panel = ColorRect.new()
	hud_panel.color = Color(0.035, 0.044, 0.084, 0.84)
	hud_panel.position = Vector2(18, 18)
	hud_panel.size = Vector2(1090, 74)
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud_panel)

	location = Label.new()
	location.position = Vector2(30, 24)
	location.add_theme_color_override("font_color", CYAN)
	location.add_theme_font_size_override("font_size", 21)
	location.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(location)

	help_label = Label.new()
	help_label.text = "Click look • WASD walk • E/R-Click move • T tables menu • Del delete • Wheel/Q/Z rotate • F2 plan • 1–6 inside • 7–0 street • F3–F7 shops"
	help_label.position = Vector2(30, 56)
	help_label.add_theme_font_size_override("font_size", 14)
	help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(help_label)

	var plan_layer := CanvasLayer.new()
	plan_layer.layer = 10
	add_child(plan_layer)
	var plan := FloorPlan.new()
	plan.name = "FloorPlanV2"
	plan.venue = self
	plan_layer.add_child(plan)
	floor_plan = plan

func apply_pose(pose_name: String) -> void:
	if not Views.POSES.has(pose_name):
		return
	var view: Dictionary = Views.POSES[pose_name]
	player.position = view.feet
	player.velocity = Vector3.ZERO
	player.rotation.y = deg_to_rad(view.yaw_deg)
	player.camera.rotation.x = deg_to_rad(view.pitch_deg)
	player.camera.fov = view.get("fov", Views.FOV)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_H:
			hud_visible = not hud_visible
			hud_panel.visible = hud_visible
			location.visible = hud_visible
			help_label.visible = hud_visible
			return
		var idx := -1
		if e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
			idx = e.physical_keycode - KEY_1
		elif e.physical_keycode == KEY_0:
			idx = 9
		elif e.physical_keycode >= KEY_F3 and e.physical_keycode <= KEY_F7:
			idx = 10 + (e.physical_keycode - KEY_F3)
		if idx >= 0 and idx < Views.KEYS.size():
			apply_pose(Views.KEYS[idx])

func _process(_delta: float) -> void:
	if player == null or location == null:
		return
	var p := player.position
	var zone := "YORK STREET"
	if p.x > 16.0 and p.x < 26.0 and p.z < 12.0:
		zone = "YORK STREET"
	elif p.z < 12.6 and p.z >= Z_FRONT and p.x > -6.5 and p.x < 6.5:
		zone = "27 YORK ST STOREFRONT"
	elif p.z < Z_FRONT and p.x > WC_WOMENS_X0 and p.x < 6.5:
		if p.x < X_LEFT:
			if p.z < WC_ROOM_Z1 and p.x > WC_MENS_X0 - 0.06:
				zone = "MEN'S WASHROOM"
			elif p.z < WC_ROOM_Z1:
				zone = "WOMEN'S WASHROOM"
			elif p.x < -8.65:
				zone = "BASEMENT WASHROOM CORRIDOR"
			else:
				zone = "WASHROOM STAIRS (UNDER NEIGHBORING BUILDING)"
		elif p.z > 8.10 and p.x > -3.65 and p.x < 1.25:
			zone = "ENTRANCE VESTIBULE  /  ATM  /  TICKETS"
		elif p.z > 5.40 and p.x <= 1.35:
			zone = "CENTRAL LOBBY  /  COAT CHECK"
		elif p.x < -0.62 and p.z <= 5.40 and p.z >= -4.40 and p.y > 0.25:
			zone = "RAISED BAR DECK (LEFT)"
		elif p.x >= 1.30 and p.z <= 7.60 and p.z >= 1.50 and p.y > 0.25:
			zone = "THE HOLODECK (RAISED RIGHT)"
		elif p.x >= 1.70 and p.z < 1.50 and p.z >= -4.40 and p.y > 0.25:
			zone = "STEP-UP BOOTH BAYS (RIGHT)"
		elif p.z >= -4.40:
			zone = "CENTER LOUNGE WALKWAY"
		elif p.z <= -11.80 and p.x > -3.50 and p.x < 3.50 and p.y > 0.55:
			zone = "MAIN STAGE"
		elif p.x > 2.10 and p.z < -4.55 and p.z > -9.15 and p.y > 0.25:
			zone = "ANGLED DJ BOOTH"
		elif p.x < -4.15 and p.z < -4.40 and p.z > -11.30:
			zone = "LEFT BENCHES  /  NEBULA ART WALL"
		else:
			zone = "DANCE FLOOR"
	# Display Zaphod's Revisited branding for the public release build.
	location.text = "ZAPHOD'S REVISITED   /   " + zone
