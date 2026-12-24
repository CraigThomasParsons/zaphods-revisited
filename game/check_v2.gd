extends SceneTree
## Combined York Street exterior + v2 interior + movable table verification for Zaphod's Revisited.

var failures: Array[String] = []
var scene: Node3D
var walker: CharacterBody3D

func _initialize() -> void:
	call_deferred("_run")

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  PASS: " + msg)
	else:
		print("  FAIL: " + msg)
		failures.append(msg)

func check_location(expected: String) -> void:
	# Let the HUD process the final physics position before reading the label.
	await process_frame
	await process_frame
	var actual: String = scene.location.text.get_slice("/", 1).strip_edges()
	check(actual == expected, "HUD expected %s at %s, got %s" % [expected, walker.position, actual])

func teleport(pos: Vector3) -> void:
	walker.position = pos
	walker.velocity = Vector3.ZERO
	walker.rotation.y = 0.0
	for _i in range(6):
		await physics_frame

func walk_toward(target_xz: Vector2, max_steps := 420, tol := 0.35) -> void:
	walker.test_mode = true
	for _i in range(max_steps):
		var cur := Vector2(walker.position.x, walker.position.z)
		var delta := target_xz - cur
		if delta.length() <= tol:
			break
		var dir := delta.normalized()
		walker.rotation.y = 0.0
		walker.test_direction = Vector2(dir.x, dir.y)
		await physics_frame
	walker.test_direction = Vector2.ZERO
	walker.test_mode = false
	for _j in range(5):
		await physics_frame

func _run() -> void:
	scene = load("res://main_v2.tscn").instantiate()
	scene.persist_table_layout = false
	root.add_child(scene)
	for _i in range(8):
		await physics_frame
	walker = scene.player
	check(walker != null, "Walker spawned")

	# Exterior York Street checks
	print("[Route 0] York Street Exterior & Neighbouring Storefronts")
	check(scene.has_node("YorkStreet"), "YorkStreet node present")
	check(scene.has_node("YorkStreet/YorkNorth") and scene.has_node("YorkStreet/YorkSouth"), "Both storefront rows loaded")
	await teleport(Vector3(-2.50, 0.03, 14.20))
	await walk_toward(Vector2(20.0, 14.20), 600)
	check(walker.position.x > 18.0 and absf(walker.position.y) < 0.20, "Walked east along York north sidewalk (pos=%s)" % str(walker.position))
	await teleport(Vector3(-2.50, 0.03, 14.20))
	await walk_toward(Vector2(-2.50, 48.0), 800)
	check(walker.position.z > 46.5 and absf(walker.position.y) < 0.20, "Crossed York Street and climbed south curb (pos=%s)" % str(walker.position))

	# Interior Route 1: York St -> Patron door -> Vestibule -> Lobby
	print("[Route 1] York Street -> Vestibule -> Central Lobby")
	await teleport(Vector3(-2.50, 0.03, 13.50))
	await walk_toward(Vector2(-2.50, 9.20))
	check(walker.position.z < 9.70, "Entered vestibule through 27 York patron door (z=%.2f)" % walker.position.z)
	await walk_toward(Vector2(-0.65, 9.20))
	await walk_toward(Vector2(-0.65, 6.40))
	check(walker.position.z < 6.90 and absf(walker.position.y) < 0.15, "Passed through inner double doors into central lobby (pos=%s)" % str(walker.position))

	# Interior Route 2: West-descending washroom stairs under neighboring building
	print("[Route 2] Central Lobby -> West WC Stairs Under Neighboring Building")
	await walk_toward(Vector2(-4.80, 5.82))
	await walk_toward(Vector2(-9.50, 5.82))
	check(walker.position.x < -8.80 and walker.position.y < -1.30, "Descended WEST washroom stairs under neighboring building (pos=%s)" % str(walker.position))
	# Both washroom doors are on the RIGHT-hand (north) wall of the basement corridor: M first, then F
	await walk_toward(Vector2(-9.80, 5.30))
	await walk_toward(Vector2(-9.80, 4.05))
	var door_m: Node3D = scene.find_child("WCDoorM", true, false)
	check(door_m != null and door_m.rotation.y > 0.5, "Men's door (green M) swings open on approach (rot=%.2f)" % (door_m.rotation.y if door_m else 0.0))
	await walk_toward(Vector2(-9.80, 2.10))
	await check_location("MEN'S WASHROOM")
	check(walker.position.z < 3.0 and walker.position.x > -11.90 and walker.position.x < -8.82 and walker.position.y < -1.30, "Entered men's washroom through the first right-hand door (pos=%s)" % str(walker.position))
	await walk_toward(Vector2(-9.80, 5.30))
	await walk_toward(Vector2(-13.55, 5.30))
	await check_location("BASEMENT WASHROOM CORRIDOR")
	await walk_toward(Vector2(-13.55, 2.60))
	await check_location("WOMEN'S WASHROOM")
	check(walker.position.z < 3.2 and walker.position.x > -15.10 and walker.position.x < -12.02 and walker.position.y < -1.30, "Entered women's washroom through the second right-hand door (pos=%s)" % str(walker.position))
	await walk_toward(Vector2(-13.55, 5.40))
	await walk_toward(Vector2(-9.50, 5.82))
	await walk_toward(Vector2(-4.80, 5.82))
	check(walker.position.x > -5.50 and absf(walker.position.y) < 0.15, "Ascended back up to main lobby (pos=%s)" % str(walker.position))

	# Interior Route 3: Bar stairs -> Creeping-out bar bulge -> Dance floor
	print("[Route 3] Central Lobby -> Bar Stairs -> Bar Bulge -> Dance Floor")
	await walk_toward(Vector2(-2.72, 6.00))
	await walk_toward(Vector2(-2.72, 3.80))
	check(walker.position.y >= 0.48, "Walked up entrance bar stairs (y=%.2f)" % walker.position.y)
	await walk_toward(Vector2(-2.45, 1.30))
	await walk_toward(Vector2(-1.25, 1.30))
	check(walker.position.x > -1.70 and walker.position.y >= 0.48, "Walked out onto bar deck bulge (pos=%s)" % str(walker.position))
	await walk_toward(Vector2(-2.50, 1.30))
	await walk_toward(Vector2(-2.65, -2.60))
	await walk_toward(Vector2(-2.65, -5.20))
	check(walker.position.z < -4.70 and absf(walker.position.y) < 0.15, "Descended dance-floor bar stairs (pos=%s)" % str(walker.position))

	# Interior Route 4: Holodeck -> Booths -> Dance Floor -> NE Corner Small DJ Door
	print("[Route 4] Holodeck -> Step-Up Booths -> NE Corner DJ Door")
	await teleport(Vector3(3.10, 0.03, 9.00))
	await walk_toward(Vector2(3.10, 6.80))
	check(walker.position.y >= 0.48, "Walked up Holodeck south stairs (y=%.2f)" % walker.position.y)
	await walk_toward(Vector2(2.35, 3.80))
	await walk_toward(Vector2(2.35, -3.80))
	check(walker.position.z < -3.30 and walker.position.y >= 0.48, "Walked through Holodeck and all 3 booth bays (pos=%s)" % str(walker.position))
	await walk_toward(Vector2(0.40, -3.85))
	await walk_toward(Vector2(0.40, -10.20))
	await walk_toward(Vector2(5.38, -10.20))
	await walk_toward(Vector2(5.38, -8.35))
	await walk_toward(Vector2(4.20, -6.40))
	check(walker.position.x > 3.50 and walker.position.z > -7.20 and walker.position.y >= 0.48, "Entered Angled DJ Booth via NE corner door (pos=%s)" % str(walker.position))

	# Interior Route 5: Center aisle + Main stage
	print("[Route 5] Center Walkway -> Stage Stairs -> Main Stage")
	await teleport(Vector3(0.35, 0.03, 6.20))
	await walk_toward(Vector2(0.35, -5.50))
	check(walker.position.z < -5.00 and absf(walker.position.y) < 0.15, "Walked straight down center aisle past bar bulge (pos=%s)" % str(walker.position))
	await teleport(Vector3(3.78, 0.03, -10.80))
	await walk_toward(Vector2(3.78, -13.20))
	await walk_toward(Vector2(0.0, -13.20))
	check(walker.position.y >= 0.85 and absf(walker.position.x) < 0.8, "Walked up stage stairs onto center stage (pos=%s)" % str(walker.position))

	# Route 6: Movable tables check
	print("[Route 6] Movable Tables Registry & Grab/Cancel")
	var mover: Node = scene.find_child("TableMover", true, false)
	check(mover != null, "TableMover attached")
	var tdict: Dictionary = mover.get("tables")
	check(tdict.size() == 14, "All 14 tables registered as movable (count=%d)" % tdict.size())
	check(tdict.values().all(func(info: Dictionary) -> bool:
		return info.node.position.is_equal_approx(info.default_pos) and is_equal_approx(info.node.rotation.y, info.default_yaw)
	), "Route checks use the original table positions and rotations")
	var sample_t: Node3D = tdict["BarDanceEdgeStadiumTableA"].node
	var orig_pos := sample_t.position
	mover.call("grab", sample_t)
	sample_t.position = orig_pos + Vector3(0.5, 0.0, 0.0)
	mover.call("cancel_grab")
	check(sample_t.position.is_equal_approx(orig_pos), "Grab + cancel restored table position cleanly")

	if failures.is_empty():
		print("ALL PUBLIC ZAPHODS V2 CHECKS PASSED!")
		quit(0)
	else:
		print("FAILURES (%d): %s" % [failures.size(), str(failures)])
		quit(1)
