extends Node3D
## York Street as seen from the south. Placement estimates in metres.
const INK = Color("#141622")
const NAVY = Color("#142d56")
const RED = Color("#ac2331")
const PAPER = Color("#fff5da")
const STONE = Color("#cabca6")
const GLASS = Color("#243445")
const GOLD = Color("#ffcd69")
const SLATE = Color("#454553")
var venue
var brick: Material
var finishes := {}

func _ready() -> void:
	name = "YorkFrontages"
	venue = get_parent().get_parent()
	brick = venue.tex_material("red_brick", 2.2)
	barefax()
	dominion()
	kiosk()
	lookout()

func panel(x: float, y: float, z: float, w: float, h: float, d: float, paint, glow := 0.0, solid := false) -> Node3D:
	var mat: Material
	if paint is Material:
		mat = paint
	else:
		var key := str(paint) + "/" + str(glow)
		if not finishes.has(key):
			finishes[key] = venue.flat_material(paint,glow,glow == 1.0)
		mat = finishes[key]
	return venue.add_box(self,Vector3(x,y,z),Vector3(w,h,d),mat,solid)

func lettering(words: String, x: float, y: float, z: float, w: float, h: float, tint: Color, italic := false) -> void:
	var label: Label3D = venue.label3d(self,words,Vector3(x,y,z),.01,tint)
	label.outline_size = 0
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = .75
	if italic:
		font.variation_transform = Transform2D(Vector2.RIGHT,Vector2(-.32,1),Vector2.ZERO)
	label.font = font
	var width := font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,96).x
	label.scale = Vector3(w/(width*.01),h/.70,1)

func window(x: float, y: float, z: float, w: float, h: float, frame: Color, pane := GLASS) -> void:
	panel(x,y,z,w+.16,h+.16,.14,frame)
	panel(x,y,z+.08,w,h,.05,pane,.16)
	panel(x,y,z+.12,.07,h,.05,frame)
	panel(x,y-.1,z+.12,w,.075,.05,frame)
	panel(x,y-h/2-.1,z+.1,w+.38,.14,.28,STONE)

func door(x: float, z: float, w: float, frame: Color) -> void:
	panel(x,1.39,z,w,2.78,.12,frame)
	panel(x,1.56,z+.08,w-.18,2.20,.06,GLASS,.12)
	panel(x,1.07,z+.13,w,.12,.06,frame)
	panel(x+w*.33,1.28,z+.18,.05,.43,.08,STONE)

func barefax() -> void:
	# One continuous four-dormer building over two ground-floor businesses.
	panel(-12,3.75,11.58,12,7.5,2.08,brick,0,true)
	panel(-6,8.61,10.6,24,2.22,4,brick)
	panel(-6,11.64,9.1,24,4,6.8,SLATE)
	panel(-6,9.66,12.63,24.2,.18,.35,INK)
	for i in 4:
		var x := -15.0+6*i
		window(x,6.65,12.66,2.05,2.16,INK)
		panel(x,11.3,12.65,3.42,3.06,.46,SLATE)
		window(x,11.36,12.93,2.21,2.14,INK)
		panel(x,12.62,12.71,1.76,1.76,.38,SLATE).rotation.z = PI/4
		for side in [-1,1]:
			panel(x+side*.98,13.04,12.96,2.52,.25,.86,INK).rotation.z = -side*.60
		if i >= 2:
			for k in 3:
				panel(x,6.04+k*.58,12.82,1.88,.035,.03,RED,1.4).rotation.z = .14 if i==2 else 0.
	panel(-6,8.72,12.85,23.64,1.76,.18,PAPER,1)
	lettering("BareFax",-12.81,8.75,12.96,8.1,1.00,NAVY,true)
	panel(-12.86,8.05,12.97,8.26,.07,.02,NAVY,1)
	panel(-1.57,9.13,12.96,9.2,.78,.04,NAVY,1)
	lettering("2  FLOORS OF",-1.57,9.13,13,8.18,.56,PAPER)
	lettering("ADULT ENTERTAINMENT",-1.31,8.29,13,13.16,.65,RED)
	# Small bilingual lunch boards below the upstairs windows.
	for x in [-13.1,1.36]:
		panel(x,5.22,12.91,7.9,.91,.12,PAPER,1)
		lettering("BareFax",x-2.73,5.25,13,2.07,.37,NAVY,true)
		panel(x-2.73,5,13,2.07,.032,.02,NAVY,1)
		lettering("BUFFET CHAUD OU FROID GRATUIT",x+1.11,5.47,13,5.33,.21,INK)
		lettering("LUN  AU  VEN",x-.54,5.08,13,1.84,.18,INK)
		lettering("11:30 A.M. TO 2:00 P.M.",x+2.13,5.2,13,3.04,.17,RED)
		lettering("4:30 P.M. TO 7:00 P.M.",x+2.13,4.96,13,3.04,.17,RED)
	panel(-12,2.26,12.7,11.8,4.52,.18,INK)
	door(-8.1,12.84,1.7,SLATE)
	door(-9.9,12.84,1.7,SLATE)
	lettering("BareFax",-14.3,3.63,12.87,5.3,.7,Color("#fe667c"),true)
	for x in [-17.7,-11.6,-6.3]:
		panel(x,1.65,12.81,.44,3.3,.28,brick)

func dominion() -> void:
	var pale: StandardMaterial3D = venue.tex_material("concrete_sidewalk",2.2).duplicate()
	pale.albedo_color = Color("#fff1cf")
	panel(11,6.23,8.06,10,12.46,10,pale,0,true)
	panel(11,12.43,13.12,10.1,.2,.35,STONE)
	for y in [6.5,10.12]:
		window(12.27,y,13.14,3.56,1.91,STONE)
		panel(12.27,y+1.1,13.2,4,.21,.27,STONE)
	panel(7.54,8.37,13.14,.71,6.28,.12,GLASS)
	for i in 22:
		panel(7.54,5.4+i*.28,13.22,.67,.022,.035,STONE)
	panel(11,1.94,13.15,9.88,3.88,.16,INK)
	door(7.5,13.25,1.34,SLATE)
	door(14.12,13.26,1.72,STONE)
	window(10.74,1.67,13.26,3.82,2.03,SLATE,Color("#462b29"))
	panel(8.14,3.65,13.36,4.22,.89,.13,GOLD,1)
	lettering("CLASSIXXX",8.14,3.65,13.45,3.73,.5,RED)
	panel(13.13,3.84,13.35,5.54,1.56,.15,INK)
	lettering("The",13.13,4.37,13.45,.87,.21,GOLD)
	lettering("D O M I N I O N",13.13,3.88,13.45,5.11,.49,Color("#ff574e"))
	lettering("T a v e r n",13.13,3.34,13.45,1.78,.23,GOLD)

func kiosk() -> void:
	panel(21,-.13,7.93,10,.26,8.2,STONE,0,true)
	panel(21,2,4,10,4,.2,INK,0,true)
	for i in 32:
		panel(16.16+i*.31,1.45,4.14,.28,2.9,.12,SLATE)
	panel(18.77,1.54,10.28,4.46,3.08,4.62,PAPER,.22,true)
	panel(18.77,3.18,10.28,4.8,.23,4.97,STONE)
	panel(18.67,1.61,12.68,2.96,1.28,.1,INK)
	panel(18.67,1.61,12.75,2.75,1.09,.06,Color("#386542"))
	panel(18.68,.97,12.8,3.25,.12,.45,STONE)
	panel(20.06,2.96,12.91,3.43,1.08,.12,PAPER,1)
	lettering("POUTINE • FRIES",20.06,3.29,13,2.86,.21,RED)
	lettering("HOT DOG • SAUSAGES",20.06,2.96,13,3.11,.21,RED)
	lettering("COLD DRINKS",20.06,2.63,13,2.52,.21,RED)
	for z in [5,7,9,11,12.5]:
		panel(22,.54,z,.12,1.08,.12,INK)
	panel(22,1.06,8.75,.13,.12,7.68,INK,0,true)
	var cone := CylinderMesh.new()
	cone.top_radius = .25
	cone.bottom_radius = .015
	cone.height = .71
	var scoop := SphereMesh.new()
	scoop.radius = .22
	scoop.height = .44
	for i in 4:
		var part := MeshInstance3D.new()
		part.mesh = cone if i == 0 else scoop
		part.material_override = venue.flat_material([GOLD,RED,PAPER,Color("#89c771")][i],.35)
		add_child(part)
		part.position = Vector3(17.56 + [0,-.14,.13,0][i], [2.91,3.31,3.32,3.56][i],13)

func lookout() -> void:
	var buff: StandardMaterial3D = brick.duplicate()
	buff.albedo_color = Color("#ffe1b0")
	buff.emission_enabled = true
	buff.emission = Color("#a97943")
	buff.emission_energy_multiplier = .24
	panel(32,7,7.86,12,14,9.94,buff,0,true)
	for i in 4:
		var x := 27.52+2.98*i
		window(x,10.89,12.9,1.5,2.7,INK)
		window(x,6.46,12.9,1.55,2.86,INK)
	panel(32,2.08,12.92,11.87,4.16,.17,INK)
	door(32,13.06,1.72,STONE)
	for side in [-1,1]:
		for offset in [1.94,3.91]:
			window(32+side*offset,1.86,13.01,1.77,2.29,SLATE,Color("#523c33"))
		panel(32+side*5.47,1.95,13.01,.52,3.9,.33,STONE)
	panel(32,4.31,13.26,12.08,.37,1.55,INK)
	panel(32,8.29,13.3,12.22,.32,1.61,STONE)
	for x in [26.3,29.64,34.36,37.7]:
		panel(x,6.33,13.91,.17,3.85,.2,PAPER,.22)
		for y in [4.6,5.78,8.04]:
			panel(x,y,13.91,.32,.18,.33,STONE)
	for y in [4.56,5.62]:
		panel(32,y,13.92,11.7,.12,.18,PAPER,.22)
	for i in 52:
		panel(26.39+i*.22,5.09,13.92,.068,1,.09,STONE,.25)
	for x in [28,36]:
		for i in 6:
			panel(x,5.46-.14*i,14.04,2.06,.14,.035,Color.from_hsv([0,.07,.15,.34,.6,.76][i],.85,.92),.5)
	panel(32,8,14.12,6.8,.82,.12,INK)
	lettering("THE LOOKOUT BAR",32,8,14.21,6.43,.54,PAPER)
	panel(32,13.94,12.87,12.26,.31,.57,STONE)
