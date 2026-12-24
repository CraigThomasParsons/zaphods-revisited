extends Node2D
## F2 shows the dimensioned comparison of the 1:1 human-scale club layout.
const Site = preload("res://site_dimensions.gd")
const ORIGIN := Vector2(180, 64)
const SCALE := 15.0
var venue: Node3D

func _ready() -> void:
	visible = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F2:
		visible = not visible
		if visible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif visible:
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

## Map Godot world (x, z) onto plan coordinates: entrance Z=+10.25 at bottom, rear wall Z=-18.75 at top.
func point(x: float, z: float) -> Vector2:
	var depth_from_back := z - (-18.75)
	return ORIGIN + Vector2((x + Site.ROOM_WIDTH / 2.0) * SCALE, depth_from_back * SCALE)

func rect_world(x0: float, x1: float, z_rear: float, z_front: float, color: Color) -> void:
	var tl := point(x0, z_rear)
	var br := point(x1, z_front)
	draw_rect(Rect2(tl, br - tl), color)

func caption(p: Vector2, words: String, size: int = 18, color: Color = Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color("#101724"))
	caption(Vector2(30, 32), "27 YORK | TRIAL FLOOR PLAN", 24)
	# Full 14.0 x 29.0 m interior shell.
	rect_world(-7.0, 7.0, -18.75, 10.25, Color("#283d51"))
	# 5 m grid ticks from entrance.
	for d in range(0, 30, 5):
		var z := 10.25 - float(d)
		var y := point(0, z).y
		draw_line(Vector2(150, y), Vector2(400, y), Color(0.8, 0.9, 1, 0.12))
		caption(Vector2(100, y + 5), str(d) + " m", 14)
	# Raised bar (left), L-wrap & left dance-floor benches, right booths, DJ booth, restrooms, stage.
	rect_world(-7.0, -4.25, -4.625, 4.375, Color("#af8057"))
	rect_world(-7.0, -5.125, -13.0, -4.625, Color("#759278"))
	rect_world(4.5, 7.0, -4.625, 4.125, Color("#759278"))
	rect_world(4.625, 7.0, -9.875, -6.125, Color("#c19b64"))
	rect_world(-7,-5,8.9,10.2,Color("#d3566b"))
	rect_world(-3.375, 3.375, -18.75, -13.875, Color("#59688f"))

	rect_world(2,7,5.65,10.25,Color("#965baf"))
	rect_world(-7,-5.68,6.9,8.85,Color("#a29b86"))
	rect_world(-3.93,1,8.15,8.75,Color("#a29b86"))
	var gold := Color("#ffcb80")
	if venue.get("shared"):
		rect_world(-6.5,4,4.375,5.65,Color("#965baf"))
		rect_world(-5.48,-3.72,5.65,6.775,gold)
		rect_world(-1.1,1.1,3.25,4.375,gold)
	else:
		rect_world(-6.5,-4.25,4.375,5.5,gold)
		rect_world(2.2,3.95,4.525,5.65,gold)
	rect_world(-5.31,-4.25,-5.75,-4.625,gold)
	caption(Vector2(203,528),"YORK STREET",16)
	caption(Vector2(445,100),"B   /   Shared landing" if venue.get("shared") else "A   /   Separate stairs",24,gold)
	caption(Vector2(445,150),"Purple   •   Holodeck and proposed connection")
	caption(Vector2(445,188),"Gold   •   Stair runs     /     Red   •   WC stairwell")
	caption(Vector2(445,226),"Brown   •   Bar     /     Green   •   Seating")
	caption(Vector2(445,264),"Ochre   •   DJ booth     /     Blue   •   Stage")
	caption(Vector2(445,325),"14 × 29 m trial shell     /     0.375 m trial rise")
	caption(Vector2(445,370),"1   Entry       2   Turn       3   Bar end")
	caption(Vector2(445,406),"4   Holodeck       5   Reverse       6   DJ")
	caption(Vector2(445,480),"F2 to close, then click to look",18,Color("#72eeed"))
	if is_instance_valid(venue.player):
		draw_circle(point(venue.player.position.x, venue.player.position.z), 4.5, Color("#72eeed"))
