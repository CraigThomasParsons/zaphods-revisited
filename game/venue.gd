extends Node3D
## Classic (pre-Chapter-2) Zaphod's at 27 York, rebuilt from the TrenchBroom starter map.
## Geometry comes from res://maps/zaphods_27_york_starter.map (Valve 220, 32 units = 1 m).
## Map -> Godot: Godot X = map X, Godot Y = map Z (up), Godot Z = -map Y.
## Interior clear footprint: 14.0 m wide (X: -7.0..+7.0) x 29.0 m deep (Z: +10.25..-18.75),
## 4.25 m ceiling, trial values pending survey.
## Brushes keep their TrenchBroom group, filed under Confirmed / Inferred / Placeholder.

const Walker = preload("res://walker.gd")
const MAP_PATH := "res://maps/zaphods_27_york_starter.map"
const TEX_DIR := "res://assets/textures/starter/"
const U := 1.0 / 32.0

const CYAN := Color(0.25, 0.95, 1.0)
const PINK := Color(1.0, 0.2, 0.75)
const AMBER := Color(1.0, 0.72, 0.38)
const WARM := Color(1.0, 0.78, 0.5)
const UV_MAGENTA := Color(0.85, 0.25, 1.0)
const RED := Color(1.0, 0.18, 0.12)
const DEEP_RED := Color(0.95, 0.03, 0.02)
const STAIR_WARM := Color(1.0, 0.7, 0.36)
const COOL_WHITE := Color(0.76, 0.93, 1.0)

var player: CharacterBody3D
var location: Label
var groups := {}
var textures := {}
var materials := {}
var brush_count := 0

func _ready() -> void:
	setup_environment()
	build_from_map()
	add_facade_details()
	add_interior_details()
	add_lighting()
	make_walker()
	make_hud()

# ---------- helpers ----------

func map_to_godot(p: Vector3) -> Vector3:
	return Vector3(p.x * U, p.z * U, -p.y * U)

func group_node(group: String) -> Node3D:
	if groups.has(group):
		return groups[group]
	var bucket_name := "Confirmed"
	if group.begins_with("inferred"):
		bucket_name = "Inferred"
	elif group.begins_with("placeholder"):
		bucket_name = "Placeholder"
	var bucket := get_node_or_null(bucket_name) as Node3D
	if bucket == null:
		bucket = Node3D.new()
		bucket.name = bucket_name
		add_child(bucket)
	var g := Node3D.new()
	g.name = group
	bucket.add_child(g)
	groups[group] = g
	return g

func texture(name: String) -> Texture2D:
	if not textures.has(name):
		textures[name] = load(TEX_DIR + name + ".png")
	return textures[name]

func tex_material(name: String, tile_m: float, emission := Color.BLACK, energy := 0.0) -> StandardMaterial3D:
	var id := "%s|%.3f|%s|%.2f" % [name, tile_m, str(emission), energy]
	if materials.has(id):
		return materials[id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(name)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.9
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
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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

## Decorative box in Godot coordinates (no collision).
func deco(parent: Node, center: Vector3, size: Vector3, mat: Material, node_name := "") -> Node3D:
	return add_box(parent, center, size, mat, false, node_name)

func lamp(parent: Node, p: Vector3, c: Color, distance: float, strength: float, node_name := "") -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = strength
	l.omni_range = distance
	l.omni_attenuation = 1.2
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

# ---------- environment ----------

func setup_environment() -> void:
	var world := WorldEnvironment.new()
	world.name = "NightEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.02, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.45, 0.62)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.95
	world.environment = env
	add_child(world)

# ---------- map import ----------

func build_from_map() -> void:
	var text := FileAccess.get_file_as_string(MAP_PATH)
	if text.is_empty():
		push_error("Could not read " + MAP_PATH)
		return
	var group := "worldspawn"
	var in_brush := false
	var pts: Array[Vector3] = []
	var face_tex: Array[String] = []
	var face_pts: Array = []
	var depth := 0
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
				face_pts.clear()
			continue
		if line == "}":
			if in_brush:
				add_brush(group, pts, face_tex, face_pts)
				in_brush = false
			depth -= 1
			if depth == 0:
				group = "worldspawn"
			continue
		if in_brush and line.begins_with("("):
			var parts := line.split(" ", false)
			var fp: Array[Vector3] = []
			for i in range(3):
				var o := 1 + i * 5
				var p := Vector3(float(parts[o]), float(parts[o + 1]), float(parts[o + 2]))
				pts.append(p)
				fp.append(p)
			face_pts.append(fp)
			face_tex.append(parts[15])
	print("MAP: built %d brushes in %d groups from %s" % [brush_count, groups.size(), MAP_PATH])

func add_brush(group: String, pts: Array[Vector3], face_tex: Array[String], _face_pts: Array) -> void:
	if group == "worldspawn" and face_tex[0] == "concrete_sidewalk" and pts[0].y < 0:
		return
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
	var is_sign := false
	for i in range(face_tex.size()):
		if face_tex[i] == "zaphod_sign":
			is_sign = true
	var parent := group_node(group)
	var tile := 1.0
	if tex == "red_brick":
		tile = 1.6
	elif tex == "concrete_sidewalk":
		tile = 2.0
	var solid := true
	# Stair treads and riser nosing strips stay visual; smooth ramp colliders carry the player.
	if group == "confirmed_bar_stairs_both_ends" and tex == "stage_wood":
		solid = false
	elif group == "confirmed_left_dancefloor_benches" and tex == "metal_nosing":
		solid = false
	var node := add_box(parent, center, size, tex_material(tex, tile), solid, "brush_%d" % brush_count)
	brush_count += 1
	if is_sign:
		node.name = "SignBox"
		add_sign_face(parent, center, size)
	# Thin inferred risers at the entrance: add low step ramps so they are walkable.
	if group == "inferred_front_seating_and_risers" and hi.z <= 8.5 and lo.z == 0.0 and size.y < 0.3:
		add_edge_ramps(parent, a, b)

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
	m.emission = Color(1.0, 0.82, 0.55)
	m.emission_energy_multiplier = 0.25
	m.roughness = 0.6
	mi.material_override = m
	parent.add_child(mi)
	# QuadMesh faces +Z, which is toward York Street.
	mi.position = center + Vector3(0, 0, size.z * 0.5 + 0.01)

## Short ramps on the street-facing and room-facing edges of a low riser.
func add_edge_ramps(parent: Node, a: Vector3, b: Vector3) -> void:
	var x0 := minf(a.x, b.x) + 0.02
	var x1 := maxf(a.x, b.x) - 0.02
	var z_street := maxf(a.z, b.z)
	var z_room := minf(a.z, b.z)
	var top := maxf(a.y, b.y)
	var n := parent.get_child_count()
	ramp(parent, x0, x1, z_street + 0.45, z_street, 0.0, top, "RiserRampStreet_%d" % n)
	ramp(parent, x0, x1, z_room - 0.45, z_room, 0.0, top, "RiserRampRoom_%d" % n)

# ---------- ramps ----------

func ramp(parent: Node, x0: float, x1: float, z_low: float, z_high: float, y_low: float, y_high: float, node_name: String) -> void:
	# Invisible walkable slope from (z_low, y_low) to (z_high, y_high), spanning x0..x1.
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

## Invisible walkable slope along X from (x_a) to (x_b), spanning z0..z1; y_a/y_b are heights at x_a/x_b.
func ramp_x(parent: Node, x_a: float, x_b: float, z0: float, z1: float, y_a: float, y_b: float, node_name: String) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	var shape := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	var bottom := minf(y_a,y_b) - 0.5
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

# ---------- facade details (Confirmed) ----------

func add_facade_details() -> void:
	var f := group_node("confirmed_27_york_facade")
	var olive := tex_material("olive_trim", 1.0)
	var brick := tex_material("red_brick", 1.6)

	# Vertical "27" address on the left outer olive column (street face at map y=-404 -> z=12.625).
	label3d(f, "2\n7", Vector3(-5.625, 2.55, 12.64), 0.006, Color(0.95, 0.9, 0.75))

	# Left patron alcove: slatted wooden soffit under the fascia + warm recessed pot lights.
	var soffit := Node3D.new()
	soffit.name = "AlcoveSlattedSoffit"
	f.add_child(soffit)
	var slat_wood := flat_material(Color(0.36, 0.22, 0.12))
	var z := 12.05
	while z > 10.55:
		deco(soffit, Vector3(-3.18, 3.33, z), Vector3(4.55, 0.06, 0.09), slat_wood)
		z -= 0.22
	deco(soffit, Vector3(-3.18, 3.37, 11.3), Vector3(4.6, 0.02, 1.7), slat_wood)
	var pot := flat_material(Color(1.0, 0.85, 0.6), 3.0)
	for p in [Vector3(-4.4, 3.3, 11.7), Vector3(-3.2, 3.3, 11.7), Vector3(-2.0, 3.3, 11.7), Vector3(-3.2, 3.3, 10.9)]:
		var d := CylinderMesh.new()
		d.top_radius = 0.09
		d.bottom_radius = 0.09
		d.height = 0.03
		var mi := MeshInstance3D.new()
		mi.mesh = d
		mi.material_override = pot
		soffit.add_child(mi)
		mi.position = p

	# Storefront window in the alcove back wall (street face at map y=-336 -> z=10.50).
	var win := Node3D.new()
	win.name = "AlcoveStorefrontWindow"
	f.add_child(win)
	var glass := flat_material(Color(0.08, 0.07, 0.12))
	glass.metallic = 0.3
	glass.roughness = 0.15
	deco(win, Vector3(-4.25, 1.5, 10.51), Vector3(1.5, 1.8, 0.03), glass)
	var frame := olive
	deco(win, Vector3(-4.25, 2.43, 10.52), Vector3(1.62, 0.07, 0.05), frame)
	deco(win, Vector3(-4.25, 0.57, 10.52), Vector3(1.62, 0.07, 0.05), frame)
	deco(win, Vector3(-5.03, 1.5, 10.52), Vector3(0.07, 1.9, 0.05), frame)
	deco(win, Vector3(-3.47, 1.5, 10.52), Vector3(0.07, 1.9, 0.05), frame)
	var neon_pink := flat_material(PINK, 3.0, true)
	deco(win, Vector3(-4.25, 2.1, 10.53), Vector3(0.9, 0.035, 0.02), neon_pink)
	deco(win, Vector3(-4.6, 1.6, 10.53), Vector3(0.035, 0.5, 0.02), flat_material(CYAN, 2.5, true))

	# Entrance doorway surround (1:1 human scale: 2.19 m high x 1.50 m wide, map x -104..-56).
	var door := Node3D.new()
	door.name = "PatronEntranceDoorway"
	f.add_child(door)
	deco(door, Vector3(-3.28, 1.094, 10.52), Vector3(0.08, 2.188, 0.12), olive)
	deco(door, Vector3(-1.72, 1.094, 10.52), Vector3(0.08, 2.188, 0.12), olive)
	deco(door, Vector3(-2.5, 2.228, 10.52), Vector3(1.64, 0.08, 0.12), olive)

	# Right recessed service bay: louvered vent grille + exterior floodlight above the olive double doors.
	var bay := Node3D.new()
	bay.name = "ServiceBayDetails"
	f.add_child(bay)
	var vent := Node3D.new()
	vent.name = "LouveredVentGrille"
	bay.add_child(vent)
	var metal := tex_material("metal_nosing", 0.5)
	deco(vent, Vector3(2.2, 2.75, 10.51), Vector3(1.1, 0.7, 0.04), flat_material(Color(0.12, 0.12, 0.13)))
	var vy := 2.46
	while vy < 3.08:
		deco(vent, Vector3(2.2, vy, 10.54), Vector3(1.04, 0.035, 0.04), metal)
		vy += 0.1
	var flood := Node3D.new()
	flood.name = "ExteriorFloodlight"
	bay.add_child(flood)
	deco(flood, Vector3(4.3, 3.15, 10.56), Vector3(0.28, 0.18, 0.16), flat_material(Color(0.1, 0.1, 0.1)))
	deco(flood, Vector3(4.3, 3.1, 10.65), Vector3(0.22, 0.12, 0.02), flat_material(Color(1.0, 0.9, 0.7), 3.0))
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.86, 0.66)
	spot.light_energy = 6.0
	spot.spot_range = 6.0
	spot.spot_angle = 45.0
	flood.add_child(spot)
	spot.position = Vector3(4.3, 3.05, 10.69)
	spot.rotation.x = deg_to_rad(-55.0)

	# Gas meter dial detail on the central brick pier.
	deco(f, Vector3(0.656, 0.95, 12.0), Vector3(0.2, 0.2, 0.02), flat_material(Color(0.75, 0.75, 0.7)))

	# Two full-width neon tubes right above the sign: cyan on top over pink underneath.
	var neon := Node3D.new()
	neon.name = "CorniceNeonCyanOverPink"
	f.add_child(neon)
	neon_tube(neon, "NeonTubeCyan", 4.66, CYAN)
	neon_tube(neon, "NeonTubePink", 4.56, PINK)

	add_street()

func add_street() -> void:
	var street := preload("res://york.gd").new()
	street.name = "YorkStreet"
	add_child(street)

func neon_tube(parent: Node, node_name: String, y: float, color: Color) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = 0.06
	tube.bottom_radius = 0.06
	tube.height = 11.0
	tube.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = tube
	mi.material_override = flat_material(color, 1.6, true)
	parent.add_child(mi)
	mi.rotation.z = PI / 2.0
	mi.position = Vector3(0, y, 13.0)
	for x in [-5.2, -2.6, 0.0, 2.6, 5.2]:
		deco(parent, Vector3(x, y, 12.95), Vector3(0.04, 0.04, 0.08), flat_material(Color(0.1, 0.1, 0.1)))

# ---------- interior details ----------

func add_interior_details() -> void:
	var stairs := group_node("confirmed_bar_stairs_both_ends")
	# Entrance-end bar stairs: map X -208..-136 (Godot -6.50..-4.25), map Y -176..-140 (Godot Z +5.50..+4.375).
	ramp(stairs, -6.50, -4.25, 5.50, 4.375, 0.0, 0.375, "RampEntranceEndStairs")
	# Dance-floor-end bar stairs (beside L-wrap bench): map X -170..-136 (Godot -5.3125..-4.25), map Y +148..+184 (Godot Z -4.625..-5.75).
	ramp(stairs, -5.3125, -4.25, -5.75, -4.625, 0.0, 0.375, "RampDanceFloorEndStairs")
	add_stair_accents(stairs)

	# Dark ceiling over the full 14.0 x 29.0 m room at Y=4.25 m (136 u).
	var shell := group_node("worldspawn")
	add_box(shell, Vector3(0.0, 4.35, -4.25), Vector3(14.5, 0.2, 30.2), flat_material(Color(0.055, 0.05, 0.065)), true, "InteriorCeiling")

	add_bar_details()
	add_left_bench_details()
	add_right_booth_details()
	add_dj_booth_details()
	add_stage_and_pillar_details()

	# Classic restroom: double vanity basins + mirror (placeholder, front-right corner).
	var rr := group_node("placeholder_restrooms_classic")
	deco(rr, Vector3(5.56, 0.90, 9.81), Vector3(2.1, 0.04, 0.56), flat_material(Color(0.85, 0.85, 0.82)), "DoubleVanityTop")
	for x in [5.12, 6.00]:
		deco(rr, Vector3(x, 0.93, 9.81), Vector3(0.42, 0.04, 0.32), flat_material(Color(0.95, 0.95, 0.95)))
	deco(rr, Vector3(5.56, 1.70, 10.22), Vector3(2.1, 0.95, 0.03), flat_material(Color(0.55, 0.6, 0.65)))

## Warm emissive nosing strips on each bar stair tread and a warm accent line on each handrail.
func add_stair_accents(stairs: Node) -> void:
	var accents := Node3D.new()
	accents.name = "BarStairNosingAccents"
	stairs.add_child(accents)
	var nose := flat_material(STAIR_WARM, 1.8)
	var rail := flat_material(STAIR_WARM, 1.2)
	# Entrance-end staircase (X: -6.50..-4.25 -> mid -5.375, width 2.20, steps face +Z).
	for e in [[5.50, 0.125], [5.125, 0.25], [4.75, 0.375]]:
		deco(accents, Vector3(-5.375, e[1] + 0.006, e[0] - 0.02), Vector3(2.20, 0.012, 0.045), nose)
		deco(accents, Vector3(-5.375, e[1] - 0.03, e[0] + 0.004), Vector3(2.20, 0.025, 0.008), nose)
	# Dance-floor-end staircase (X: -5.3125..-4.25 -> mid -4.781, width 1.02, steps face -Z).
	for e in [[-5.75, 0.125], [-5.375, 0.25], [-5.00, 0.375]]:
		deco(accents, Vector3(-4.781, e[1] + 0.006, e[0] + 0.02), Vector3(1.02, 0.012, 0.045), nose)
		deco(accents, Vector3(-4.781, e[1] - 0.03, e[0] - 0.004), Vector3(1.02, 0.025, 0.008), nose)
	# Handrail accent lines on the room-facing (+X) side of each rail (X = -4.115).
	deco(accents, Vector3(-4.115, 1.125, 4.9375), Vector3(0.012, 0.05, 1.125), rail, "BarStairRailAccentEntranceEnd")
	deco(accents, Vector3(-4.115, 1.125, -5.1875), Vector3(0.012, 0.05, 1.125), rail, "BarStairRailAccentDanceFloorEnd")

## Raised bar (left): polished wood counter top, flat cap rail on waist-high divider pony wall,
## bright cool-white backlit bar/bottle glow, warm wood overhead soffit with 45-deg chamfered
## corner angling toward the dance floor, and swagged warm-white mini string lights.
func add_bar_details() -> void:
	var bar := group_node("confirmed_raised_bar_left")
	var dark_wood := flat_material(Color(0.09, 0.055, 0.04))
	dark_wood.roughness = 0.32
	# Main bar counter top: map X -186..-168 (-5.8125..-5.25), map Y -112..+120 (Z +3.50..-3.75), top Y=1.45.
	deco(bar, Vector3(-5.531, 1.45, -0.125), Vector3(0.62, 0.035, 7.30), dark_wood, "BarCounterTop")
	deco(bar, Vector3(-5.23, 1.18, -0.125), Vector3(0.015, 0.03, 7.15), flat_material(STAIR_WARM, 1.0), "BarCounterEdgeGlow")

	# Dark polished flat cap rails on top of the waist-high pony wall dividers (~5-6" wide).
	deco(bar, Vector3(-4.3125, 1.445, -0.1875), Vector3(0.18, 0.035, 8.88), dark_wood, "BarDividerCapRailRoom")
	deco(bar, Vector3(-6.156, 1.445, -4.5625), Vector3(1.70, 0.035, 0.18), dark_wood, "BarDividerCapRailStage")

	# Bright cool-white backlit bar/bottle glow behind the bartenders (map X -216 -> Godot -6.75).
	var backbar := Node3D.new()
	backbar.name = "BackbarBottleGlow"
	bar.add_child(backbar)
	var backlight_mat := flat_material(COOL_WHITE, 1.75)
	deco(backbar, Vector3(-6.73, 2.22, -0.125), Vector3(0.025, 1.48, 6.35), backlight_mat, "BackbarCoolGlowPanel")
	var shelf_wood := flat_material(Color(0.12, 0.08, 0.06))
	var bottle_colors := [Color(0.12, 0.25, 0.14), Color(0.32, 0.18, 0.08), Color(0.18, 0.22, 0.28), Color(0.28, 0.10, 0.12)]
	var bottle_mats := []
	for col in bottle_colors:
		var bm := flat_material(col)
		bm.roughness = 0.2
		bottle_mats.append(bm)
	for sy in [1.65, 2.08, 2.50]:
		deco(backbar, Vector3(-6.64, sy, -0.125), Vector3(0.22, 0.03, 6.35), shelf_wood)
		var bz := 2.85
		var bi := 0
		while bz > -3.10:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.032
			cyl.bottom_radius = 0.038
			cyl.height = 0.24 + 0.04 * float(bi % 3)
			var bmi := MeshInstance3D.new()
			bmi.mesh = cyl
			bmi.material_override = bottle_mats[bi % bottle_mats.size()]
			backbar.add_child(bmi)
			bmi.position = Vector3(-6.61, sy + cyl.height * 0.5 + 0.015, bz)
			bz -= 0.18
			bi += 1

	# Warm medium/dark wood overhead fascia (~14-16" ceiling drop) with seamless 45-degree
	# chamfered corner angling toward the dance floor, plus dense swagged warm-white string lights.
	var soffit := Node3D.new()
	soffit.name = "BarOverheadSoffit"
	bar.add_child(soffit)
	var wood := flat_material(Color(0.32, 0.19, 0.10))
	wood.roughness = 0.62
	var soffit_top := flat_material(Color(0.14, 0.09, 0.06))
	# Ceiling drop bulk (flush behind fascia edges: X=-7.0..-4.24 for Z=+4.375..-3.35, and -7.0..-5.45 for -3.35..-4.60).
	deco(soffit, Vector3(-5.62, 3.85, 0.5125), Vector3(2.76, 0.80, 7.725), soffit_top, "BarSoffitPanelMain")
	deco(soffit, Vector3(-6.225, 3.85, -3.975), Vector3(1.55, 0.80, 1.25), soffit_top, "BarSoffitPanelCorner")
	# Matching 45-deg triangular upper infill behind the chamfer fascia (rotated +45 deg around Y).
	var upper_chamfer := deco(soffit, Vector3(-5.05, 3.85, -3.75), Vector3(0.66, 0.80, 1.72), soffit_top, "BarSoffitUpperChamfer")
	upper_chamfer.rotation.y = deg_to_rad(45.0)
	# Room-facing wood fascia (X = -4.20, Z: +4.375 .. -3.35, 0.40 m tall drop: Y 3.05..3.45).
	deco(soffit, Vector3(-4.20, 3.25, 0.5125), Vector3(0.08, 0.40, 7.725), wood, "BarSoffitFascia")
	# Entrance-end wood fascia (Z = +4.375, X: -7.00 .. -4.20).
	deco(soffit, Vector3(-5.60, 3.25, 4.375), Vector3(2.80, 0.40, 0.08), wood, "BarSoffitFasciaEntrance")
	# 45-degree chamfered corner fascia seamlessly connecting (-4.20, -3.35) to (-5.45, -4.60).
	var chamfer := deco(soffit, Vector3(-4.825, 3.25, -3.975), Vector3(0.08, 0.40, 1.82), wood, "BarSoffitChamfer45")
	chamfer.rotation.y = deg_to_rad(45.0)
	# Stage-facing wood fascia return from chamfer end (-5.45, -4.60) back to left wall (-7.00, -4.60).
	deco(soffit, Vector3(-6.225, 3.25, -4.60), Vector3(1.55, 0.40, 0.08), wood, "BarSoffitFasciaStage")

	# Dense warm-white mini string lights draped in scalloped swags along all three visible fascia edges.
	var bulb_mat := flat_material(Color(1.0, 0.88, 0.62), 3.4, true)
	var bulb_idx := 0
	var segments := [
		[Vector3(-4.15, 3.03, 4.28), Vector3(-4.15, 3.03, -3.35), 32, 4.0],
		[Vector3(-4.17, 3.03, -3.38), Vector3(-5.42, 3.03, -4.57), 8, 1.0],
		[Vector3(-5.45, 3.03, -4.63), Vector3(-6.90, 3.03, -4.63), 7, 1.0],
	]
	for seg in segments:
		var p0: Vector3 = seg[0]
		var p1: Vector3 = seg[1]
		var count: int = seg[2]
		var swags: float = seg[3]
		for i in range(count):
			var t := float(i) / float(max(1, count - 1))
			var pos := p0.lerp(p1, t)
			pos.y -= 0.10 * absf(sin(t * PI * swags))
			var bm := SphereMesh.new()
			bm.radius = 0.026
			bm.height = 0.052
			var mi := MeshInstance3D.new()
			mi.name = "BarStringLight_%d" % bulb_idx
			mi.mesh = bm
			mi.material_override = bulb_mat
			soffit.add_child(mi)
			mi.position = pos
			bulb_idx += 1

## Left dance-floor benches + L-wrap corner: 1-step riser ramp, segmented bolster roll & seams,
## continuous row of 7 dark-framed original procedural art pieces with cool-white/cyan top-mounted
## picture lights, matte dark upper wall with warm orange/red/magenta nebula wash, and stage-left strip.
func add_left_bench_details() -> void:
	var b := group_node("confirmed_left_dancefloor_benches")
	# Walkable low ramp onto the 0.1875 m (7.4") left bench riser along the dance floor.
	ramp_x(b, -5.125, -4.62, -6.00, -13.00, 0.1875, 0.0, "LeftBenchPlatformRamp")

	var glow := flat_material(STAIR_WARM, 1.2)
	var vinyl_dark := flat_material(Color(0.11, 0.09, 0.12))
	vinyl_dark.roughness = 0.55
	var seam_mat := flat_material(Color(0.05, 0.04, 0.06))

	# Horizontal top bolster roll along left-wall banquette (Z: -5.25..-12.81, backrest top Y=1.125).
	var roll_wall := CylinderMesh.new()
	roll_wall.top_radius = 0.068
	roll_wall.bottom_radius = 0.068
	roll_wall.height = 7.56
	var rw_mi := MeshInstance3D.new()
	rw_mi.name = "LeftBenchBolsterWall"
	rw_mi.mesh = roll_wall
	rw_mi.material_override = vinyl_dark
	rw_mi.rotation.x = PI / 2.0
	rw_mi.position = Vector3(-6.86, 1.135, -9.03)
	b.add_child(rw_mi)

	# Horizontal top bolster roll along L-wrap return banquette (X: -6.81..-5.375, Z: -4.75).
	var roll_l := CylinderMesh.new()
	roll_l.top_radius = 0.068
	roll_l.bottom_radius = 0.068
	roll_l.height = 1.44
	var rl_mi := MeshInstance3D.new()
	rl_mi.name = "LeftBenchBolsterLWrap"
	rl_mi.mesh = roll_l
	rl_mi.material_override = vinyl_dark
	rl_mi.rotation.z = PI / 2.0
	rl_mi.position = Vector3(-6.09, 1.135, -4.75)
	b.add_child(rl_mi)

	# Vertical segmented bay seams every ~0.72 m (~28") along the left-wall backrest.
	var sz := -5.65
	var bi := 0
	while sz > -12.6:
		deco(b, Vector3(-6.805, 0.87, sz), Vector3(0.015, 0.48, 0.02), seam_mat, "LeftBenchBaySeam_%d" % bi)
		sz -= 0.72
		bi += 1

	# Subtle warm under-seat glow along left-wall benches and L-wrap return.
	for zc in [-6.19, -8.12, -10.06, -11.94]:
		deco(b, Vector3(-6.365, 0.30, zc), Vector3(0.015, 0.025, 1.75), glow)
	deco(b, Vector3(-6.09, 0.30, -5.26), Vector3(1.40, 0.025, 0.015), glow, "LeftBenchUnderglowLReturn")

	# Continuous row of 7 square dark-framed original procedural art pieces (~27" = 0.68 m square,
	# ~6" = 0.16 m gaps) directly above the backrest, each with a bright cool-white/cyan picture light.
	var art := Node3D.new()
	art.name = "LeftBenchFramedArt"
	b.add_child(art)
	var frame_mat := flat_material(Color(0.08, 0.06, 0.05))
	var hood_mat := flat_material(Color(0.14, 0.14, 0.16))
	var pic_light_mat := flat_material(COOL_WHITE, 3.6, true)
	# Original geometric/abstract palettes (no third-party photos or logos).
	var bg_cols := [
		Color(0.14, 0.12, 0.18), Color(0.18, 0.12, 0.12), Color(0.10, 0.16, 0.20),
		Color(0.16, 0.14, 0.10), Color(0.12, 0.12, 0.16), Color(0.18, 0.10, 0.16),
		Color(0.12, 0.17, 0.15),
	]
	var accent_cols := [
		Color(0.75, 0.32, 0.24), Color(0.28, 0.62, 0.72), Color(0.82, 0.56, 0.22),
		Color(0.68, 0.28, 0.62), Color(0.32, 0.74, 0.58), Color(0.84, 0.38, 0.32),
		Color(0.45, 0.52, 0.85),
	]
	var art_zs := [-6.25, -7.10, -7.95, -8.80, -9.65, -10.50, -11.35]
	for idx in range(art_zs.size()):
		var az: float = art_zs[idx]
		# Dark square outer frame (0.68 m x 0.68 m, bottom at 1.24 m right above 1.14 m bolster).
		deco(art, Vector3(-6.975, 1.58, az), Vector3(0.04, 0.68, 0.68), frame_mat, "ArtFrame_%d" % idx)
		deco(art, Vector3(-6.95, 1.58, az), Vector3(0.02, 0.58, 0.58), flat_material(bg_cols[idx]), "ArtCanvas_%d" % idx)
		# Abstract procedural motif inside each canvas.
		deco(art, Vector3(-6.938, 1.62, az - 0.08 + 0.04 * float(idx % 3)), Vector3(0.01, 0.26, 0.22), flat_material(accent_cols[idx]))
		deco(art, Vector3(-6.938, 1.46, az + 0.10), Vector3(0.01, 0.14, 0.28), flat_material(accent_cols[(idx + 3) % accent_cols.size()]))
		# Bright cool-white/cyan top-mounted picture light (~5.5" = 0.14 m wide) centered over the frame.
		deco(art, Vector3(-6.91, 1.97, az), Vector3(0.11, 0.045, 0.16), hood_mat, "PictureLightHood_%d" % idx)
		deco(art, Vector3(-6.89, 1.94, az), Vector3(0.07, 0.03, 0.14), pic_light_mat, "PictureLight_%d" % idx)

	# Matte dark upper wall with original procedural soft warm orange/red/magenta nebula wash
	# generated purely in code (no third-party images or logos).
	var nebula := Node3D.new()
	nebula.name = "LeftUpperWallNebulaWash"
	b.add_child(nebula)
	var neb_w := 192
	var neb_h := 48
	var neb_img := Image.create(neb_w, neb_h, false, Image.FORMAT_RGBA8)
	for py in range(neb_h):
		var v := float(py) / float(neb_h - 1) # 0 top, 1 bottom
		for px in range(neb_w):
			var u := float(px) / float(neb_w - 1)
			# Soft undulating nebula cloud profile across the dark matte upper wall.
			var ridge := 0.56 - 0.14 * sin(u * PI) - 0.06 * sin(u * PI * 3.2 + 0.6)
			var dy := (v - ridge) / 0.24
			var env_x := sin(u * PI)
			var g_core := exp(-dy * dy) * pow(env_x, 0.55)
			var g_hi := exp(-pow((v - (ridge - 0.16)) / 0.18, 2.0)) * pow(env_x, 0.7)
			var g_low := exp(-pow((v - (ridge + 0.18)) / 0.22, 2.0)) * pow(env_x, 0.5)
			var r := clampf(0.05 + 0.88 * g_core + 0.55 * g_hi + 0.72 * g_low, 0.0, 1.0)
			var g := clampf(0.04 + 0.34 * g_core + 0.08 * g_hi + 0.12 * g_low, 0.0, 1.0)
			var bl := clampf(0.06 + 0.07 * g_core + 0.38 * g_hi + 0.05 * g_low, 0.0, 1.0)
			neb_img.set_pixel(px, py, Color(r, g, bl, 1.0))
	var neb_tex := ImageTexture.create_from_image(neb_img)
	var neb_mat := StandardMaterial3D.new()
	neb_mat.albedo_texture = neb_tex
	neb_mat.emission_enabled = true
	neb_mat.emission_texture = neb_tex
	neb_mat.emission_energy_multiplier = 0.85
	neb_mat.roughness = 0.95
	var neb_quad := QuadMesh.new()
	neb_quad.size = Vector2(6.8, 1.75)
	var neb_mi := MeshInstance3D.new()
	neb_mi.name = "NebulaMuralWash"
	neb_mi.mesh = neb_quad
	neb_mi.material_override = neb_mat
	neb_mi.rotation.y = PI / 2.0
	neb_mi.position = Vector3(-6.985, 2.86, -8.85)
	nebula.add_child(neb_mi)

	# Narrow vertical stage-left trim/accent column where benches meet the stage (original, no logos).
	deco(b, Vector3(-6.74, 1.85, -13.125), Vector3(0.02, 2.8, 0.18), flat_material(Color(0.16, 0.22, 0.28), 0.35), "StageLeftVerticalStrip")

## Right step-up booths: backrest bolster + metallic back trim strip, smooth end-access ramps,
## and beveled dark table edges.
func add_right_booth_details() -> void:
	var booths := group_node("confirmed_stepup_booths_and_tables")
	var vinyl_dark := flat_material(Color(0.11, 0.09, 0.12))
	vinyl_dark.roughness = 0.55
	var trim_metal := flat_material(Color(0.45, 0.47, 0.52))
	trim_metal.metallic = 0.6
	trim_metal.roughness = 0.35
	# Horizontal backrest bolster & metallic trim strip along right-wall banquette (Z: +3.875..-4.375).
	var roll := CylinderMesh.new()
	roll.top_radius = 0.065
	roll.bottom_radius = 0.065
	roll.height = 8.25
	var rmi := MeshInstance3D.new()
	rmi.name = "RightBoothBolster"
	rmi.mesh = roll
	rmi.material_override = vinyl_dark
	rmi.rotation.x = PI / 2.0
	rmi.position = Vector3(6.86, 1.32, -0.25)
	booths.add_child(rmi)
	deco(booths, Vector3(6.97, 1.48, -0.25), Vector3(0.025, 0.16, 8.25), trim_metal, "RightBoothMetalBackTrim")

	# Walkable access ramps at the entrance end and dance-floor end of the right booth platform.
	ramp(booths, 4.60, 6.30, 4.95, 4.125, 0.0, 0.375, "RightBoothRampEntranceEnd")
	ramp(booths, 4.60, 6.30, -5.45, -4.625, 0.0, 0.375, "RightBoothRampStageEnd")

## DJ booth (right side, stage-ward of the closed door & right booths): turntable platters,
## glowing mixer, shelf gear, canopy sign, and closed-door frame/handle.
func add_dj_booth_details() -> void:
	var dj := group_node("placeholder_dj_booth")
	var d := Node3D.new()
	d.name = "DJBoothDetails"
	dj.add_child(d)
	var platter := flat_material(Color(0.05, 0.05, 0.06))
	var label_c := flat_material(CYAN, 1.6)
	# Console: map X 164..186 (Godot 5.125..5.8125, center 5.47), top Z=49 -> Y=1.531;
	# Deck centers: map Y 229 (-7.156) and 283 (-8.844), mixer map Y 256 (-8.00).
	for z in [-7.156, -8.844]:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.21
		disc.bottom_radius = 0.21
		disc.height = 0.025
		var mi := MeshInstance3D.new()
		mi.mesh = disc
		mi.material_override = platter
		d.add_child(mi)
		mi.position = Vector3(5.47, 1.545, z)
		var dot := CylinderMesh.new()
		dot.top_radius = 0.055
		dot.bottom_radius = 0.055
		dot.height = 0.028
		var dm := MeshInstance3D.new()
		dm.mesh = dot
		dm.material_override = label_c
		d.add_child(dm)
		dm.position = Vector3(5.47, 1.548, z)
	# Mixer glow between the decks.
	deco(d, Vector3(5.47, 1.575, -8.00), Vector3(0.40, 0.014, 0.44), flat_material(Color(0.35, 1.0, 0.72), 2.2), "DJMixerGlow")
	# Rack gear on back shelf.
	deco(d, Vector3(6.75, 2.08, -7.30), Vector3(0.34, 0.30, 0.62), flat_material(Color(0.18, 0.18, 0.22)), "DJShelfGearA")
	deco(d, Vector3(6.75, 2.08, -8.70), Vector3(0.34, 0.30, 0.62), flat_material(Color(0.18, 0.18, 0.22)), "DJShelfGearB")
	# "DJ" sign on canopy front & front panel label facing dance floor.
	var sign := label3d(d, "DJ", Vector3(4.47, 3.78, -8.00), 0.011, CYAN)
	sign.name = "DJBoothSign"
	sign.rotation.y = -PI / 2.0
	var sign2 := label3d(d, "DJ BOOTH", Vector3(4.56, 1.06, -8.00), 0.0045, STAIR_WARM)
	sign2.name = "DJBoothFrontLabel"
	sign2.rotation.y = -PI / 2.0
	# Warm glow line along top of front wrap-around enclosure (Z=52 -> Y=1.625).
	deco(d, Vector3(4.61, 1.635, -8.00), Vector3(0.025, 0.03, 3.65), flat_material(STAIR_WARM, 1.5), "DJBoothFrontGlowLine")
	# Door frame & handle on the closed full-size door between right booths and DJ booth (map Y 158..188 -> Z -4.9375..-5.875).
	var trim := flat_material(Color(0.14, 0.15, 0.13))
	deco(d, Vector3(6.91, 1.06, -4.92), Vector3(0.06, 2.16, 0.06), trim)
	deco(d, Vector3(6.91, 1.06, -5.89), Vector3(0.06, 2.16, 0.06), trim)
	deco(d, Vector3(6.91, 2.14, -5.406), Vector3(0.06, 0.06, 1.02), trim)
	deco(d, Vector3(6.88, 1.02, -5.06), Vector3(0.04, 0.04, 0.10), flat_material(Color(0.75, 0.68, 0.45)), "RightClosedDoorHandle")

## Stage truss underglow, inferred front stage risers/monitors, and red-banded circular drink ledges
## on the two stage-flanking structural pillars.
func add_stage_and_pillar_details() -> void:
	var rig := group_node("confirmed_stage_lighting_rig")
	var truss_glow := flat_material(Color(1.0, 0.78, 0.5), 0.9)
	deco(rig, Vector3(0.0, 3.68, -13.125), Vector3(7.6, 0.025, 0.20), truss_glow, "StageTrussUnderglowFront")
	deco(rig, Vector3(0.0, 3.68, -16.375), Vector3(6.9, 0.025, 0.20), truss_glow, "StageTrussUnderglowRear")

	# Inferred front stage wedge monitors & low front lip trim.
	var stage_extra := group_node("inferred_front_seating_and_risers")
	var mon_mat := flat_material(Color(0.10, 0.10, 0.11))
	for mx in [-2.1, -0.7, 0.7, 2.1]:
		var wedge := deco(stage_extra, Vector3(mx, 1.04, -14.12), Vector3(0.54, 0.26, 0.36), mon_mat, "StageMonitor_%d" % int((mx + 3.0) * 10))
		wedge.rotation.x = deg_to_rad(25.0)
	deco(stage_extra, Vector3(0.0, 0.915, -13.86), Vector3(6.75, 0.025, 0.04), flat_material(STAIR_WARM, 0.9), "StageFrontEdgeTrim")

	# Iconic red-banded circular drink ledges (0.80 m diameter) on the two stage-flanking pillars.
	var pillars := group_node("confirmed_structural_pillars")
	var ledge_black := flat_material(Color(0.07, 0.07, 0.08))
	ledge_black.roughness = 0.4
	var ledge_red := flat_material(Color(0.82, 0.12, 0.10), 0.15)
	for px in [-4.6875, 4.6875]:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.40
		disc.bottom_radius = 0.40
		disc.height = 0.12
		var mi := MeshInstance3D.new()
		mi.name = "PillarDrinkLedge_%s" % ("L" if px < 0 else "R")
		mi.mesh = disc
		mi.material_override = ledge_black
		mi.position = Vector3(px, 1.06, -13.3125)
		pillars.add_child(mi)
		var band := CylinderMesh.new()
		band.top_radius = 0.405
		band.bottom_radius = 0.405
		band.height = 0.06
		var bmi := MeshInstance3D.new()
		bmi.mesh = band
		bmi.material_override = ledge_red
		bmi.position = Vector3(px, 1.06, -13.3125)
		pillars.add_child(bmi)

# ---------- lighting ----------

func add_lighting() -> void:
	var lights := Node3D.new()
	lights.name = "NightLighting"
	add_child(lights)

	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.light_color = Color(0.55, 0.62, 0.9)
	moon.light_energy = 0.25
	lights.add_child(moon)
	moon.rotation_degrees = Vector3(-50, 30, 0)

	# Exterior facade lighting.
	lamp(lights, Vector3(-3.2, 4.7, 13.6), CYAN, 6.0, 2.2, "NeonSpillCyanL")
	lamp(lights, Vector3(3.2, 4.7, 13.6), CYAN, 6.0, 2.2, "NeonSpillCyanR")
	lamp(lights, Vector3(-3.2, 4.4, 13.6), PINK, 6.0, 2.4, "NeonSpillPinkL")
	lamp(lights, Vector3(3.2, 4.4, 13.6), PINK, 6.0, 2.4, "NeonSpillPinkR")
	lamp(lights, Vector3(0, 4.6, 13.6), Color(0.7, 0.55, 1.0), 6.0, 1.6, "NeonSpillCenter")
	lamp(lights, Vector3(0, 3.6, 13.8), AMBER, 6.5, 1.6, "SignWash")
	lamp(lights, Vector3(-3.2, 3.0, 11.6), WARM, 4.5, 3.0, "AlcovePotLightA")
	lamp(lights, Vector3(-4.6, 3.0, 11.2), WARM, 3.5, 1.8, "AlcovePotLightB")
	lamp(lights, Vector3(-3.6, 6.1, 13.1), DEEP_RED, 3.6, 1.6, "UpstairsRedSpillL")
	lamp(lights, Vector3(0, 6.1, 13.1), DEEP_RED, 3.6, 1.6, "UpstairsRedSpill")
	lamp(lights, Vector3(3.6, 6.1, 13.1), DEEP_RED, 3.6, 1.6, "UpstairsRedSpillR")

	# Interior: cool-white backlit bar + warm soffit string-light wash.
	lamp(lights, Vector3(-6.1, 2.4, 0.0), COOL_WHITE, 6.5, 3.8, "BarBacklightCool")
	lamp(lights, Vector3(-4.4, 2.8, 2.2), Color(1.0, 0.80, 0.46), 6.5, 3.2, "BarStringLightGlowFront")
	lamp(lights, Vector3(-4.4, 2.8, -2.2), Color(1.0, 0.80, 0.46), 6.5, 3.2, "BarStringLightGlowRear")
	lamp(lights, Vector3(-5.2, 2.7, -4.3), Color(1.0, 0.80, 0.46), 5.0, 2.6, "BarChamferStringGlow")

	# Bar stair accent lights (both ends).
	lamp(lights, Vector3(-5.2, 1.45, 4.95), STAIR_WARM, 4.0, 2.5, "BarStairLightEntranceEnd")
	lamp(lights, Vector3(-4.75, 1.45, -5.20), STAIR_WARM, 4.0, 2.5, "BarStairLightDanceFloorEnd")

	# Main hall & wide open dance floor UV magenta ambience.
	lamp(lights, Vector3(0.0, 3.5, 5.5), Color(0.68, 0.35, 1.0), 10.5, 3.2, "FrontRoomUV")
	lamp(lights, Vector3(0.0, 3.6, -1.0), UV_MAGENTA, 12.0, 3.8, "MidRoomUV")
	lamp(lights, Vector3(0.0, 3.6, -9.0), UV_MAGENTA, 13.0, 4.2, "DanceFloorUV")

	# Left dance-floor benches: cool-white art row wash + warm orange/red nebula upper wash.
	lamp(lights, Vector3(-5.8, 2.0, -7.2), COOL_WHITE, 4.5, 2.2, "LeftBenchesArtLightA")
	lamp(lights, Vector3(-5.8, 2.0, -10.4), COOL_WHITE, 4.5, 2.2, "LeftBenchesArtLightB")
	lamp(lights, Vector3(-6.1, 2.95, -8.8), Color(1.0, 0.34, 0.16), 5.8, 3.4, "LeftBenchesNebulaGlow")

	# Right step-up booths.
	lamp(lights, Vector3(5.3, 2.9, 1.8), Color(1.0, 0.55, 0.78), 8.0, 3.0, "BoothsGlowFront")
	lamp(lights, Vector3(5.3, 2.9, -2.6), Color(1.0, 0.55, 0.78), 8.0, 3.0, "BoothsGlowRear")

	# DJ booth: warm console glow + purple/cyan booth light overlooking the dance floor.
	lamp(lights, Vector3(5.5, 2.3, -8.0), WARM, 5.0, 2.5, "DJBoothConsoleGlow")
	lamp(lights, Vector3(5.0, 3.4, -8.0), Color(0.55, 0.42, 1.0), 6.0, 3.4, "DJBoothGlow")
	lamp(lights, Vector3(4.3, 1.8, -8.0), CYAN, 3.5, 2.2, "DJBoothFrontSpill")

	# Rear stage: warm/magenta washes, truss spots, backlights, and footlights.
	lamp(lights, Vector3(-2.1, 3.5, -15.6), Color(1.0, 0.84, 0.62), 9.0, 8.5, "StageWashL")
	lamp(lights, Vector3(2.1, 3.5, -15.6), Color(1.0, 0.42, 0.85), 9.0, 7.5, "StageWashR")
	stage_spot(lights, Vector3(-2.2, 3.6, -13.15), Vector3(-1.6, 0.91, -16.4), Color(1.0, 0.86, 0.66), "StageTrussSpotL")
	stage_spot(lights, Vector3(2.2, 3.6, -13.15), Vector3(1.6, 0.91, -16.4), Color(0.95, 0.52, 0.92), "StageTrussSpotR")
	stage_spot(lights, Vector3(0.0, 3.6, -16.35), Vector3(0.0, 0.91, -15.0), Color(1.0, 0.80, 0.60), "StageTrussSpotC")
	lamp(lights, Vector3(-1.8, 2.5, -18.2), Color(0.52, 0.70, 1.0), 5.8, 3.2, "StageBacklightL")
	lamp(lights, Vector3(1.8, 2.5, -18.2), Color(1.0, 0.58, 0.34), 5.8, 3.2, "StageBacklightR")
	lamp(lights, Vector3(-1.6, 1.15, -13.7), WARM, 4.0, 1.5, "StageFootlightL")
	lamp(lights, Vector3(1.6, 1.15, -13.7), WARM, 4.0, 1.5, "StageFootlightR")

func stage_spot(parent: Node, from: Vector3, to: Vector3, c: Color, node_name: String) -> void:
	var s := SpotLight3D.new()
	s.name = node_name
	s.light_color = c
	s.light_energy = 16.0
	s.spot_range = 8.0
	s.spot_angle = 44.0
	s.spot_attenuation = 0.8
	parent.add_child(s)
	s.position = from
	s.look_at(to, Vector3.UP)

# ---------- player & HUD ----------

func make_walker() -> void:
	var pawn := Walker.new()
	pawn.name = "Walker"
	pawn.position = Walker.SPAWN
	var shape := CapsuleShape3D.new()
	shape.radius = 0.30
	shape.height = 1.76
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.88
	pawn.add_child(collider)
	var camera := Camera3D.new()
	camera.position.y = 1.65
	camera.fov = 62.0
	camera.current = true
	pawn.add_child(camera)
	pawn.camera = camera
	add_child(pawn)
	player = pawn

func make_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	var panel := ColorRect.new()
	panel.color = Color(0.035, 0.044, 0.084, 0.86)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(830, 77)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(panel)
	location = Label.new()
	location.position = Vector2(30, 26)
	location.add_theme_color_override("font_color", CYAN)
	location.add_theme_font_size_override("font_size", 21)
	location.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(location)
	var help := Label.new()
	help.text = "Click to look  •  WASD walk  •  Esc release  •  R reset  •  F2 scale plan  |  1–6 inside  •  7–0, F3–F7 street"
	help.position = Vector2(30, 58)
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(help)

	var plan_layer := CanvasLayer.new()
	plan_layer.layer = 10
	add_child(plan_layer)
	var plan := preload("res://site_plan.gd").new()
	plan.name = "PropertyScalePlan"
	plan.venue = self
	plan_layer.add_child(plan)

func _process(_delta: float) -> void:
	if player == null or location == null:
		return
	var p := player.position
	var name_here := "YORK STREET"
	if p.z < 12.0:
		name_here = "27 YORK ST STOREFRONT"
	if p.z < 10.25:
		name_here = "ENTRANCE"
		if p.x < -4.2 and p.z < 4.5 and p.z > -4.8 and p.y > 0.3:
			name_here = "RAISED BAR (LEFT)"
		elif p.z < -13.8:
			name_here = "STAGE"
		elif p.x < -5.0 and p.z < -4.6 and p.z > -13.1:
			name_here = "LEFT BENCHES"
		elif p.x > 4.4 and p.z < -6.0 and p.z > -10.0:
			name_here = "DJ BOOTH"
		elif p.z < -4.6:
			name_here = "DANCE FLOOR"
		if p.x > 4.4 and p.z > -4.7 and p.z < 4.2 and p.y > 0.3:
			name_here = "STEP-UP BOOTHS (RIGHT)"
	location.text = name_here
