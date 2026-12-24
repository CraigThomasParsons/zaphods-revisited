extends "res://smoke.gd"

var walker
func walk(x: float, z: float, level: float, title: String) -> void:
	for i in 1000:
		var diff := Vector2(x-walker.position.x,z-walker.position.z)
		if diff.length()<.06:
			break
		walker.test_direction=diff.normalized()
		await ticks(1)
	walker.test_direction=Vector2.ZERO
	await ticks(8)
	check(walker.is_on_floor() and walker.position.distance_to(Vector3(x,level,z))<.105,title + " " + str(walker.position))

func run() -> void:
	var world := preload("res://trial.tscn").instantiate()
	root.add_child(world)
	await process_frame
	walker=world.player
	walker.test_mode=true
	await ticks(10)
	check(world.has_node("YorkStreet"),"York Street present")
	check(world.has_node("YorkStreet/YorkNorth") and world.has_node("YorkStreet/YorkSouth"),"both storefront rows loaded")
	await walk(-53,14,0,"north sidewalk toward Sussex")
	await walk(-2.5,14,0,"north sidewalk past the Brig")
	await walk(49,14,0,"walk to Market Square end")
	await walk(-2.5,14,0,"return along York")
	await walk(-2.5,9.6,0,"entry")
	await walk(-2.5,14,0,"exit onto sidewalk")
	await walk(-2.5,48,0,"cross street and climb south curb")
	await walk(53,48,0,"south sidewalk toward William")
	await walk(0,48,0,"past the Lafayette")
	await walk(-53,48,0,"south sidewalk toward Sussex")
	await walk(-2.5,48,0,"return past E18hteen")
	await walk(-2.5,21.5,-.14,"road")
	await walk(-2.5,9.6,0,"north curb and re-entry")
	await walk(-5.6,9.6,-.32,"WC down")
	await walk(-6.42,9.6,-.8,"bottom")
	await walk(-3,9.6,0,"WC up")
	await walk(-4.55,9.6,0,"return")
	await walk(-4.48,9.35,0,"ticket desk")
	await walk(-4.56,8.12,0,"inner doorway")
	await walk(-4.8,7.4,0,"coat check")
	await walk(-4.8,2,.375,"bar stairs")
	await walk(-4.8,-6.25,0,"down to floor")
	await walk(-4.8,2,.375,"back to bar")
	if world.shared:
		await walk(-4.8,5,.375,"landing")
		await walk(3,5,.375,"across")
	else:
		await walk(-4.8,6.35,0,"down")
		await walk(0,6.35,0,"hall")
		await walk(0,3.8,0,"turn")
		await walk(3,3.8,0,"approach")
	await walk(3,7.7,.375,"Holodeck")
	walker.test_direction=Vector2.LEFT
	await ticks(30)
	check(walker.position.x>2.32 and walker.position.x<2.6,"rail blocks walker")
	await walk(3,7.7,.375,"back from rail")
	if world.shared:
		await walk(3,5,.375,"bridge")
		await walk(0,5,.375,"centre")
	else:
		await walk(3,3.8,0,"down")
		await walk(0,3.8,0,"centre")
	await walk(0,-6,0,"dance floor")
	for target in [[-5.4,6.55],[-6.07,5.8]]:
		place(walker,Vector3(5.76,.03,-5.51))
		await ticks(6)
		walker.test_direction=Vector2.RIGHT if target[0]>-6 else Vector2.UP
		await ticks(40)
		check(walker.position.x<6.65 if target[0]>-6 else walker.position.z > -6,"closed door or gate blocks passage " +str(walker.position))
	for v in world.Views.POSES.values():
		place(walker,v.feet)
		await ticks(12)
		check(walker.is_on_floor() and walker.position.distance_to(v.feet)<.07,v.file+" stable")
	quit(1 if failed else 0)
