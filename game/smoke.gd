extends SceneTree

func check_later() -> void:
	pass

func _initialize() -> void:
	call_deferred("run")

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

var failed := false
func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		push_error("FAIL: " + message)
		failed = true

func mesh_of(c: Node) -> MeshInstance3D:
	if c is MeshInstance3D:
		return c
	for ch in c.get_children():
		if ch is MeshInstance3D:
			return ch
	return null

func place(p, pos: Vector3, yaw_deg := 0.0) -> void:
	p.position = pos
	p.rotation = Vector3(0, deg_to_rad(yaw_deg), 0)
	p.velocity = Vector3.ZERO
	p.test_direction = Vector2.ZERO

func run() -> void:
	var world := preload("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var p = world.player
	p.test_mode = true
	check(p.camera.current, "first-person camera is active")
	check(absf(p.camera.position.y - 1.65) < 0.02 and p.camera.fov >= 58.0 and p.camera.fov <= 68.0, "camera eye height (~1.65 m) and natural vertical FOV: eye=%.2f m fov=%.1f deg" % [p.camera.position.y, p.camera.fov])
	check(world.brush_count >= 90, "starter map brushes imported: %d" % world.brush_count)
	for path in ["Confirmed/confirmed_27_york_facade", "Confirmed/confirmed_stage_22x16x3ft", "Confirmed/confirmed_raised_bar_left", "Confirmed/confirmed_bar_stairs_both_ends", "Confirmed/confirmed_stepup_booths_and_tables", "Confirmed/confirmed_structural_pillars", "Inferred/inferred_front_seating_and_risers", "Inferred/inferred_side_loadout_corridor", "Placeholder/placeholder_restrooms_classic", "Placeholder/placeholder_dj_booth", "Confirmed/confirmed_left_dancefloor_benches"]:
		check(world.has_node(path), "scene group present: " + path)

	var names := []
	for n in world.find_children("*", "", true, false):
		names.append(str(n.name).to_lower())
	var banned := names.filter(func(s): return s.contains("ramp_2016") or s.contains("wheelchair") or s.contains("merch"))
	check(banned.is_empty(), "no April 2016 front ramp or merch table nodes")

	var sign_face = world.find_child("ZaphodSignFace", true, false)
	check(sign_face != null, "ZAPHOD BEEBLEBROX sign face exists")
	var cyan = world.find_child("NeonTubeCyan", true, false)
	var pink = world.find_child("NeonTubePink", true, false)
	check(cyan != null and pink != null and cyan.position.y > pink.position.y, "cyan neon tube sits above the pink neon tube")

	var bar = world.get_node_or_null("Confirmed/confirmed_raised_bar_left")
	var booths = world.get_node_or_null("Confirmed/confirmed_stepup_booths_and_tables")
	var bar_x := 0.0
	var bar_brushes := 0
	var booth_x := 0.0
	var booth_brushes := 0
	if bar:
		for c in bar.get_children():
			if str(c.name).begins_with("brush_"):
				bar_x += c.position.x
				bar_brushes += 1
		bar_x /= max(1, bar_brushes)
	if booths:
		for c in booths.get_children():
			if str(c.name).begins_with("brush_"):
				booth_x += c.position.x
				booth_brushes += 1
		booth_x /= max(1, booth_brushes)
	check(bar_x < 0.0 and booth_x > 0.0, "raised bar is on the left (-X %.2f) and booths on the right (+X %.2f) walking in" % [bar_x, booth_x])

	await ticks(12)
	check(p.is_on_floor() and absf(p.position.y) < 0.06 and p.position.z > 12.0, "spawn rests on the York Street sidewalk: " + str(p.position))

	# --- 1:1 Human-Scale Proportions Audit ---
	var bar_edge := -INF
	var bar_depth := 0.0
	var bar_counter_depth := 0.0
	if bar:
		for c in bar.get_children():
			if not str(c.name).begins_with("brush_"):
				continue
			var mi := mesh_of(c)
			if mi == null or not (mi.mesh is BoxMesh):
				continue
			var sz: Vector3 = (mi.mesh as BoxMesh).size
			var cx: float = c.position.x
			# Raised bar platform slab (0.375 m high, ~2.75 m deep).
			if sz.y < 0.45 and sz.x > 1.5 and sz.z > 6.0:
				bar_edge = maxf(bar_edge, cx + sz.x * 0.5)
				bar_depth = sz.x
			# Bar counter run (~0.56 m deep, ~1.06 m tall above platform).
			if sz.z > 6.0 and sz.y > 0.9 and sz.x >= 0.4 and sz.x <= 0.8:
				bar_counter_depth = sz.x
	if bar_edge == -INF:
		bar_edge = INF
	check(bar_depth >= 2.2 and bar_depth <= 2.85 and bar_edge <= -4.2, "raised bar is human-scale (~6-9 ft deep) hugging the widened left wall: depth=%.2f m, edge X=%.2f" % [bar_depth, bar_edge])
	check(bar_counter_depth >= 0.45 and bar_counter_depth <= 0.75, "bar counter is realistic club depth: %.2f m" % bar_counter_depth)

	var booth_edge := INF
	var booth_depth := 0.0
	if booths:
		for c in booths.get_children():
			if not str(c.name).begins_with("brush_"):
				continue
			var m2 := mesh_of(c)
			if m2 != null and m2.mesh is BoxMesh:
				var sz2: Vector3 = (m2.mesh as BoxMesh).size
				if sz2.y < 0.45 and sz2.x > 1.5 and sz2.z > 6.0:
					booth_edge = minf(booth_edge, c.position.x - sz2.x * 0.5)
					booth_depth = sz2.x
	var open_width := booth_edge - bar_edge
	check(booth_depth >= 2.3, "right step-up booths are full human scale: %.2f m deep" % booth_depth)
	check(open_width >= 8.5, "main floor between bar and right booths is wide club scale: %.2f m" % open_width)

	var pillars = world.get_node_or_null("Confirmed/confirmed_structural_pillars")
	var centre_pillars := 0
	if pillars:
		for c in pillars.get_children():
			if absf(c.position.x) < 3.5:
				centre_pillars += 1
	check(pillars != null and centre_pillars == 0, "structural pillars sit cleanly outside the center dance floor (%d in center)" % centre_pillars)

	var benches = world.get_node_or_null("Confirmed/confirmed_left_dancefloor_benches")
	var bench_ok := benches != null and benches.get_child_count() >= 20
	if benches:
		for c in benches.get_children():
			if c is Node3D and str(c.name).begins_with("brush_") and (c.position.x > -4.8 or c.position.z > -4.5 or c.position.z < -13.5):
				bench_ok = false
	check(bench_ok, "left dance-floor benches & L-wrap span the widened dance-floor wall (%d children)" % (benches.get_child_count() if benches else 0))

	var art_frames := world.find_children("ArtFrame_*", "", true, false).size()
	var picture_lights := world.find_children("PictureLight_*", "", true, false).size()
	var string_lights := world.find_children("BarStringLight_*", "", true, false).size()
	check(art_frames >= 6 and picture_lights >= 6, "continuous framed art row with cool-white/cyan picture lights (%d frames, %d lights)" % [art_frames, picture_lights])
	check(world.find_child("BarSoffitFascia", true, false) != null and world.find_child("BarSoffitChamfer45", true, false) != null and string_lights >= 35, "45-deg chamfered wood bar soffit with swagged string lights (%d bulbs)" % string_lights)
	check(world.find_child("LeftUpperWallNebulaWash", true, false) != null and world.find_child("BackbarCoolGlowPanel", true, false) != null, "left nebula upper-wall wash and cool-white backlit bar glow present")

	var dj = world.get_node_or_null("Placeholder/placeholder_dj_booth")
	var dj_parts := dj.get_child_count() if dj else 0
	var dj_right := dj_parts >= 16
	if dj:
		for c in dj.get_children():
			if str(c.name).begins_with("brush_") and c.position.x < 4.5:
				dj_right = false
	check(dj_right, "DJ booth built as full-scale multi-part booth on the right, overlooking dance floor (%d children)" % dj_parts)
	check(world.find_child("DJBoothSign", true, false) != null and world.find_child("DJMixerGlow", true, false) != null, "DJ booth has decks/mixer glow and DJ sign")

	# Walk straight in from the sidewalk through the 1:1 patron doorway into the front room.
	p.test_direction = Vector2(0, -1)
	var inside := false
	for i in range(200):
		await ticks(1)
		if p.position.z < 7.4 and p.position.z > 6.6:
			inside = true
			break
	p.test_direction = Vector2.ZERO
	check(inside and p.position.x < -1.5, "walk in from sidewalk through the left patron doorway: " + str(p.position))

	# Up the entrance-end bar stairs onto the raised bar platform.
	place(p, Vector3(-4.80, 0.03, 6.4))
	await ticks(5)
	p.test_direction = Vector2(0, -1)
	var reached_bar := false
	for i in range(150):
		await ticks(1)
		if p.position.y > 0.33 and p.position.x < -4.2 and p.position.z < 4.2 and p.position.z > -4.5:
			reached_bar = true
			break
	check(reached_bar, "walk up entrance-end stairs onto the raised bar: " + str(p.position))
	p.test_direction = Vector2.ZERO

	# Walk along the bar patron walkway (between counter X=-5.25 and divider X=-4.375) to the dance-floor end,
	# then descend the dance-floor-end stairs beside the L-wrap bench.
	place(p, Vector3(-4.81, 0.40, 2.0))
	await ticks(5)
	p.test_direction = Vector2(0, -1)
	var descended := false
	for i in range(300):
		await ticks(1)
		if p.position.z < -5.85 and p.is_on_floor() and p.position.y < 0.15:
			descended = true
			break
	check(descended, "walk full bar patron aisle and descend dance-floor-end stairs to the dance floor: " + str(p.position))
	p.test_direction = Vector2.ZERO

	# Climb the dance-floor-end stairs back up onto the raised bar.
	place(p, Vector3(-4.80, 0.03, -6.2))
	await ticks(5)
	p.test_direction = Vector2(0, 1)
	var climbed := false
	for i in range(160):
		await ticks(1)
		if p.position.y > 0.33 and p.position.z > -4.6 and p.is_on_floor():
			climbed = true
			break
	check(climbed, "climb dance-floor-end stairs up to the raised bar: " + str(p.position))
	p.test_direction = Vector2.ZERO

	# Walk across the deep open dance floor until the rear stage front (Z = -13.875) stops the player.
	place(p, Vector3(0.0, 0.03, -6.0))
	await ticks(5)
	p.test_direction = Vector2(0, -1)
	await ticks(180)
	check(p.position.z < -13.1 and p.position.z > -13.9 and p.is_on_floor(), "walk across deep dance floor to the stage front: " + str(p.position))
	p.test_direction = Vector2.ZERO

	# Walk across the wide open main floor from the bar divider edge (X=-4.25) to the right booth edge (X=+4.50).
	place(p, Vector3(-3.8, 0.03, -1.0))
	await ticks(5)
	p.test_direction = Vector2(1, 0)
	await ticks(160)
	check(p.position.x > 3.8 and p.position.x < 4.55 and p.is_on_floor(), "walk across wide open floor from bar divider to right booth edge: " + str(p.position))
	p.test_direction = Vector2.ZERO

	# Walk from the open dance floor onto the left bench 1-step riser (Y=0.1875) until the bench/table stops the player.
	place(p, Vector3(-3.8, 0.03, -8.5))
	await ticks(5)
	p.test_direction = Vector2(-1, 0)
	await ticks(90)
	check(p.position.x < -5.1 and p.position.x > -6.5 and p.position.y > 0.14 and p.is_on_floor(), "left dance-floor bench riser reached and solid along left wall: " + str(p.position))
	p.test_direction = Vector2.ZERO

	# Walk from the open dance floor toward the DJ booth; its enclosure stops the player.
	place(p, Vector3(2.5, 0.03, -8.0))
	await ticks(5)
	p.test_direction = Vector2(1, 0)
	await ticks(80)
	check(p.position.x > 4.0 and p.position.x < 4.65 and p.is_on_floor(), "DJ booth reachable and solid on the right of the dance floor: " + str(p.position))
	p.test_direction = Vector2.ZERO

	# Central brick pier is solid beside the doorway.
	place(p, Vector3(0.0, 0.03, 13.0))
	await ticks(3)
	p.test_direction = Vector2(0, -1)
	await ticks(60)
	check(p.position.z > 12.4, "central brick pier stops walking beside the doorway: " + str(p.position))
	p.test_direction = Vector2.ZERO

	# Return outside through the doorway.
	place(p, Vector3(-2.5, 0.03, 8.0), 180.0)
	await ticks(3)
	p.test_direction = Vector2(0, -1)
	await ticks(150)
	check(p.position.z > 12.2, "walk back out through the doorway to York Street: " + str(p.position))

	p.reset_walk()
	p.test_direction = Vector2.ZERO
	await ticks(12)
	check(p.position.distance_to(Vector3(-2.5, 0.0, 14.0)) < 0.08, "reset returns to the sidewalk spawn: " + str(p.position))

	var poses = load("res://camera_poses.gd")
	check(poses.POSES.has("sidewalk") and poses.POSES.has("dance_floor"), "saved review camera poses sidewalk and dance_floor exist")
	for pose_name in ["sidewalk", "dance_floor"]:
		var pose: Dictionary = poses.POSES[pose_name]
		place(p, pose.feet + Vector3(0, 0.05, 0))
		await ticks(20)
		check(p.is_on_floor() and absf(p.position.y - pose.feet.y) < 0.06, pose_name + " pose stands on the floor: " + str(p.position))
	quit(1 if failed else 0)
