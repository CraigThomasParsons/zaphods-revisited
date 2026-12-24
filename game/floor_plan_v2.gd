extends Node2D
## Live interactive 2D floor plan overlay for Zaphod's Walkthrough v2 (toggle with F2).

const ORIGIN := Vector2(228.0, 56.0) # extra left margin to show washrooms extending west under neighboring building!
const SCALE := 21.0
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
	elif visible and (event is InputEventMouseButton or event is InputEventMouseMotion):
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

## Map world (x, z) to 2D canvas: stage Z=-16.25 at top, York St Z=+10.25 at bottom.
func pt(x: float, z: float) -> Vector2:
	return ORIGIN + Vector2((x + 5.80) * SCALE, (z + 16.25) * SCALE)

func rect_w(x0: float, x1: float, z_top: float, z_bot: float, col: Color) -> void:
	var tl := pt(x0, z_top)
	var br := pt(x1, z_bot)
	draw_rect(Rect2(tl, br - tl), col)

func caption(p: Vector2, words: String, size: int = 16, col: Color = Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.06, 0.08, 0.13, 1.0))
	caption(Vector2(36, 34), "27 YORK ST  •  ZAPHOD BEEBLEBROX V2 FLOOR PLAN  (11.6 × 26.5 m)", 22, Color("#82ead9"))

	# Neighboring building basement washroom wing (extending WEST under BareFax!)
	rect_w(-15.10, -8.65, 4.52, 6.55, Color("#24395e"))
	rect_w(-11.90, -8.82, 0.40, 4.40, Color("#2b5866"))
	rect_w(-15.10, -12.02, 0.40, 4.40, Color("#5e2a50"))
	draw_line(pt(-10.25, 4.46), pt(-9.35, 4.46), Color("#68ff96"), 3.0)
	draw_line(pt(-14.00, 4.46), pt(-13.10, 4.46), Color("#ff7bc4"), 3.0)
	rect_w(-8.65, -5.80, 5.10, 6.55, Color("#c2485c"))

	# Full interior shell
	rect_w(-5.80, 5.80, -16.25, 10.25, Color("#1f2e3f"))
	# Drop-ceiling lounge zone tint (Z: -4.40 .. +10.25)
	rect_w(-5.80, 5.80, -4.40, 10.25, Color("#273549"))

	# Stage (rear)
	rect_w(-3.40, 3.40, -16.25, -11.85, Color("#4c5d88"))
	rect_w(-4.15, -3.42, -12.85, -11.55, Color("#f2c179"))
	rect_w(3.42, 4.15, -12.85, -11.55, Color("#f2c179"))

	# Left dance-floor benches & L-wrap
	rect_w(-5.80, -4.20, -11.20, -4.40, Color("#5b7c6b"))

	# Angled DJ booth polygon + small NE corner steps right beside East Exit Door
	var dj_poly := PackedVector2Array([
		pt(2.25, -4.55),
		pt(5.80, -4.55),
		pt(5.80, -9.12),
		pt(2.25, -7.25),
	])
	draw_colored_polygon(dj_poly, Color("#b98f52"))
	# Small single-person NE corner DJ entry stairs (right beside East Exit Door!)
	rect_w(5.02, 5.76, -9.70, -8.92, Color("#6fe8f5"))
	# East Exit Door marker
	draw_line(pt(5.80, -10.00), pt(5.80, -11.05), Color("#ff3b30"), 4.0)

	# Creeping-Out Raised Bar Deck (faceted polygon matching default.jpg & 483871466!)
	var bar_poly := PackedVector2Array([
		pt(-5.80, 4.70),
		pt(-2.05, 4.70),
		pt(-2.05, 3.10),
		pt(-0.68, 1.55),
		pt(-0.68, -1.85),
		pt(-2.08, -3.45),
		pt(-5.80, -3.45),
	])
	draw_colored_polygon(bar_poly, Color("#8b5a3c"))
	rect_w(-4.22, -3.55, -2.55, 3.55, Color("#502e20"))
	# Bar stairs (south & north)
	rect_w(-3.40, -2.08, 4.70, 5.65, Color("#f7be6d"))
	rect_w(-3.45, -2.08, -4.40, -3.45, Color("#f7be6d"))

	# Holodeck (front-right raised) + 3 Step-Up Booths (mid-right raised)
	rect_w(1.35, 5.80, 1.50, 7.55, Color("#82488e"))
	rect_w(1.75, 5.80, -4.40, 1.50, Color("#56767a"))
	# Holodeck & Booth stairs
	rect_w(2.05, 4.15, 7.55, 8.50, Color("#f7be6d"))
	rect_w(0.55, 1.35, 2.85, 3.95, Color("#f7be6d"))
	rect_w(0.85, 1.75, -4.35, -3.40, Color("#f7be6d"))

	# Enclosed front-left Coat Check room w/ pass-through window (facing north lobby)
	var coat_poly := PackedVector2Array([
		pt(-5.80, 6.75),
		pt(-2.85, 6.75),
		pt(-2.85, 8.15),
		pt(-3.65, 8.15),
		pt(-3.65, 9.45),
		pt(-5.80, 9.45),
	])
	draw_colored_polygon(coat_poly, Color("#d45a1e"))
	draw_line(pt(-4.38, 6.75), pt(-3.40, 6.75), Color("#ffd27d"), 3.5)

	# Vestibule partition, ATM & Tickets
	rect_w(-3.55, -2.85, 8.22, 8.95, Color("#9b6f50"))
	rect_w(0.68, 1.15, 8.95, 9.55, Color("#3eb8cc"))
	draw_line(pt(-3.55, 8.12), pt(-1.65, 8.12), Color.WHITE, 2.5)
	draw_line(pt(0.35, 8.12), pt(1.25, 8.12), Color.WHITE, 2.5)

	# Drop-ceiling boundary line at Z = -4.40
	draw_line(pt(-5.80, -4.40), pt(5.80, -4.40), Color("#6fa8ff"), 2.0)

	# Structural columns: 2 square lounge columns on outer rim of bar bulge + 2 round red-banded dance-floor pillars
	for cz in [1.48, -1.78]:
		rect_w(-1.02, -0.66, cz - 0.18, cz + 0.18, Color("#0f1016"))
	for pp in [Vector2(-0.65, -7.85), Vector2(-2.35, -10.85)]:
		draw_circle(pt(pp.x, pp.y), 7.5, Color("#df2a26"))
		draw_circle(pt(pp.x, pp.y), 4.2, Color("#111218"))

	# Zone labels on plan
	caption(pt(-1.3, -13.8), "STAGE", 14)
	caption(pt(-1.8, -6.5), "DANCE FLOOR", 13, Color("#c7d8ff"))
	caption(pt(3.4, -6.0), "DJ", 15, Color("#fff2cc"))
	caption(pt(6.0, -10.3), "EXIT", 11, Color("#ff6b63"))
	caption(pt(6.0, -9.1), "DJ door", 11, Color("#6fe8f5"))
	caption(pt(-5.4, -7.8), "BENCHES", 11)
	caption(pt(-5.2, 0.8), "BAR", 15)
	caption(pt(2.6, 4.8), "HOLO", 15)
	caption(pt(2.8, -1.2), "3 BOOTHS", 12)
	caption(pt(-5.1, 7.6), "COAT", 12)
	caption(pt(-8.4, 6.0), "← WC↓", 11, Color("#ffe3ea"))
	caption(pt(-11.3, 2.6), "MEN", 11, Color("#68ff96"))
	caption(pt(-14.9, 2.6), "WOMEN", 11, Color("#ff7bc4"))
	caption(pt(0.1, 9.5), "ATM", 11, Color("#8ef6ff"))
	caption(pt(-2.5, 11.2), "↑  YORK STREET ENTRANCE", 14, Color("#ffcf84"))

	# Legend & camera shortcuts on right side
	var lx := 560.0
	caption(Vector2(lx, 96), "V2 LAYOUT HIGHLIGHTS (UPDATED)", 19, Color("#ffcf84"))
	caption(Vector2(lx, 130), "• 11.6 × 26.5 m interior matching 27 York frontage")
	caption(Vector2(lx, 158), "• WC stairs descend WEST; M then F doors on the right")
	caption(Vector2(lx, 186), "• Raised bar deck creeps out toward center (photo-calibrated)")
	caption(Vector2(lx, 214), "• Square black columns sit on outer rim of bar bulge")
	caption(Vector2(lx, 242), "• Small single-person DJ corner door right beside Exit door")
	caption(Vector2(lx, 270), "• Full-width 2'×4' acoustic drop ceiling over front/mid lounge")
	caption(Vector2(lx, 298), "• Raised Holodeck (+0.54 m) + 3 Step-Up Booth bays")
	caption(Vector2(lx, 326), "• 2 round red-banded pillars, porthole screen, striped stage")

	caption(Vector2(lx, 376), "VIEW SHORTCUTS (PRESS KEY)", 18, Color("#82ead9"))
	var labels := [
		"1  Lobby, Coat Check & WC     6  DJ Corner & Exit",
		"2  Holodeck (Raised Right)    7  York Street Approach",
		"3  Raised Bar Deck            8  27 York Arrival",
		"4  Stage Looking Back         9  Across York Street",
		"5  Dance Floor & Stage        0  York Street Block",
		"F3–F7  Neighbouring Shops     T  Tables Menu",
	]
	for i in range(labels.size()):
		caption(Vector2(lx, 408 + i * 28), labels[i], 15, Color("#e2eaf4"))

	caption(Vector2(lx, 585), "Press F2 to close plan, then click to look", 17, Color("#72eeed"))

	# Live player position dot + facing direction arrow
	if venue and is_instance_valid(venue.player):
		var p: Vector3 = venue.player.position
		var pp := pt(p.x, p.z)
		var fwd: Vector3 = -venue.player.transform.basis.z
		var tip := pp + Vector2(fwd.x, fwd.z).normalized() * 16.0
		draw_line(pp, tip, Color("#72eeed"), 3.0)
		draw_circle(pp, 5.5, Color("#72eeed"))
