extends "res://frontages.gd"
## Local +Z faces the street. The south row turns as a unit so text reads correctly.
var south := false
const SOOT := Color("#202329")
const WINE := Color("#81223a")
const GREEN := Color("#174038")
const BRASS := Color("#d09a55")
const BLUE := Color("#334756")
const CREAM := Color("#e6d8b6")
const COPPER := Color("#b5613d")
const LIME := Color("#acaaa1")

func _ready() -> void:
	name = "YorkSouth" if south else "YorkNorth"
	venue = get_parent().get_parent()
	brick = venue.tex_material("red_brick",2.2)
	if south:
		south_row()
	else:
		north_row()

# Street numbers are reference addresses. Bay widths and storeys are estimates.
func shell(x: float, w: float, floors: int, bays: int, tint: Color, frame: Color, masonry := false) -> void:
	var h := 4.7 + floors*3.35
	var wall: StandardMaterial3D = (brick if masonry else venue.tex_material("concrete_sidewalk",2.8)).duplicate()
	wall.albedo_color = tint
	wall.emission_enabled = true
	wall.emission = tint
	wall.emission_energy_multiplier = .085
	panel(x,h/2,-3.5,w,h,7,wall,0,true)
	panel(x,4.24,.08,w,.18,.32,frame)
	panel(x,h-.38,.08,w,.17,.31,frame)
	panel(x,h,.11,w+.04,.24,.47,STONE)
	var spacing := w/bays
	for i in bays:
		var u := x-w/2+spacing*(i+.5)
		for floor_index in floors:
			var y := 6.02+floor_index*3.35
			var lit := (int(abs(x)*2)+i*3+floor_index*5)%7 == 0
			var pane := Color("#e9a65d") if lit else Color("#213449")
			var width := minf(spacing*.56,1.82)
			window(u,y,.05,width,1.98,frame,pane)
			panel(u,y+1.15,.1,width+.34,.15,.24,STONE)
			if lit:
				for offset in [-.5,.48]:
					panel(u+offset*width*.5,y+offset,.145,width*.43,.84,.02,pane,.43)
		for dx in [-.27,.27]:
			panel(u+dx*spacing,h-.18,.17,.14,.23,.29,frame)
	for edge in [-1,1]:
		panel(x+edge*(w/2-.16),2.05,.09,.3,4.1,.33,frame)

func shop(x: float, w: float, bays: int, door_index: int, frame: Color, accent: Color, shelves := false) -> void:
	panel(x,1.99,.052,w-.54,3.98,.11,frame)
	var pitch := (w-.72)/bays
	for i in bays:
		var u := x + (i-(bays-1)*.5)*pitch
		if i == door_index:
			door(u,.18,minf(1.58,pitch-.1),accent)
			panel(u,2.94,.23,pitch-.16,.21,.05,GOLD,.56)
			continue
		panel(u,1.79,.14,pitch-.16,2.46,.09,GLASS,.15)
		panel(u,2.75,.2,pitch-.21,.41,.04,accent,.52)
		panel(u,.48,.19,pitch-.05,.13,.31,accent)
		panel(u,1.57,.193,pitch-.29,1.82,.015,Color("#704932"),.24)
		if shelves:
			for level in 3:
				var y := .86+level*.54
				panel(u,y,.21,pitch-.3,.054,.04,BRASS,.35)
				for k in 4:
					var height := .14+.062*((k+level+i)%4)
					panel(u+(k-1.5)*(pitch-.36)/4,y+height/2,.212,.11,height,.04,[CREAM,RED,GREEN,BRASS][(k+i+level)%4],.42)
		else:
			panel(u,1.57,.21,.065,1.95,.06,frame)
			for side in [-1,1]:
				panel(u+side*pitch*.23,2.25,.222,.19,.14,.05,GOLD,1.3)

func awning(x: float,w: float,cloth: Color,words: String,ink := PAPER) -> void:
	panel(x,3.67,.64,w,.12,1.25,cloth,.13).rotation.x = .35
	panel(x,3.23,1.21,w,.55,.1,cloth,.22)
	panel(x,2.96,1.22,w,.04,.12,ink,.45)
	lettering(words,x,3.23,1.28,minf(w-.56,words.length()*.31),.31,ink)

func board(x: float,w: float,paint: Color,words: String,ink: Color) -> void:
	panel(x,3.61,.24,w,.94,.2,paint,.32)
	for y in [3.19,4.03]:
		panel(x,y,.355,w-.11,.033,.025,ink,.6)
	lettering(words,x,3.61,.37,minf(w-.46,words.length()*.49),.48,ink)

func arch(x: float, radius: float, base: float, trim: Color) -> void:
	for i in 15:
		var a := PI*(i+.5)/15
		panel(x+radius*cos(a),base+radius*sin(a),.31,.18,PI*radius/15+.02,.22,trim).rotation.z = a
	for side in [-1,1]:
		panel(x+side*radius,base/2,.31,.18,base,.22,trim)

func sconces(x: float,w: float) -> void:
	for side in [-1,1]:
		var u: float = x+side*(w/2-.28)
		panel(u,2.72,.39,.21,.43,.22,GOLD,1.6)
		for y in [2.48,2.96]:
			panel(u,y,.39,.31,.07,.29,INK)

func north_row() -> void:
	shell(-51,8,2,3,STONE,SOOT)
	shop(-51,8,4,1,SOOT,STONE)
	for u in [-51.81,-50.19]:
		door(u,.35,1.58,RED)
	awning(-51,6.9,INK,"YORK STREET SPA")
	lettering("Nº 11",-51,2.36,.58,1.09,.22,PAPER)
	sconces(-51,8)
	shell(-41,12,3,5,CREAM,BLUE)
	shop(-41,12,5,2,BLUE,STONE,true)
	for i in 5:
		arch(-45.52+i*2.26,1.06,2.74,STONE)
	board(-41,3.13,BLUE,"17 – 19",PAPER)
	shell(-30.5,9,2,3,Color("#daaea0"),INK,true)
	shop(-30.5,9,4,2,INK,BRASS)
	awning(-30.5,8.52,INK,"THE BRIG PUB",GOLD)
	board(-30.5,5.58,INK,"THE BRIG PUB",GOLD)
	sconces(-30.5,9)
	shell(-22,8,2,3,Color("#bf8e6a"),WINE,true)
	shop(-22,8,4,0,Color("#442a23"),COPPER)
	board(-22,7.41,RED,"DALDONGNAE",PAPER)
	lettering("K O R E A N   B B Q",-22,2.76,.31,3.67,.22,PAPER)
	for i in 5:
		panel(-24.05+i*1.24,4.43,.38,.28,.38,.28,RED,1.2)
	shell(40.5,5,2,2,LIME,SLATE)
	shop(40.5,5,3,0,SLATE,STONE,true)
	board(40.5,4.61,SOOT,"MR. SMOKE",PAPER)
	panel(40.5,4.55,.35,.68,.54,.13,INK)
	panel(40.5,4.28,.35,1.1,.08,.16,INK)
	shell(46,6,3,2,CREAM,SOOT)
	shop(46,6,3,1,INK,BRASS)
	board(46,5.51,INK,"L U X E",GOLD)
	sconces(46,6)
	shell(52,6,2,2,STONE,SOOT,true)
	shop(52,6,3,1,INK,STONE)
	for u in [50.24,52,53.76]:
		arch(u,.83,2.45,STONE)
	awning(52,5.8,INK,"CASA DI MONI")
	lettering("CAFÉ  &  GELATO",52,3.85,.43,2.6,.21,PAPER)


func courtyard(x: float,w: float,title: String,sub: String) -> void:
	# A closed passage seen from York, with a directory rather than street-facing
	# retail bays for the stores deeper in the courtyard.
	panel(x,2,-.18,w,4,.36,INK,0,true)
	for i in 21:
		panel(x+(i-10)*w/21,1.58,.07,.046,3.16,.06,SLATE)
	for side in [-1,1]:
		panel(x+side*(w/2-.23),2.07,.1,.46,4.14,.58,STONE)
	board(x,w-.7,GREEN,title,PAPER)
	panel(x,1.84,.16,3.92,.7,.14,GREEN,.21)
	lettering(sub,x,1.84,.25,3.54,.23,GOLD)
	sconces(x,w)

func south_row() -> void:
	# Looking from Zaphod's toward the south side, street numbers decrease left to right.
	shell(-45,20,2,7,PAPER,INK)
	shop(-45,20,9,4,INK,BRASS)
	awning(-45,7.5,INK,"STARLING")
	board(-51.85,5.57,INK,"APOTHECARY",PAPER)
	board(-38.16,5.36,INK,"ROOFTOP",PAPER)
	lettering("5 4",-45,4.62,.33,1,.41,PAPER)
	for i in 39:
		var u := -54.5+i*.5
		var y := 4.97-.34*sin(i*PI/9.5)
		panel(u,y,.51,.48,.034,.04,INK).rotation.z = -.22*cos(i*PI/9.5)
		panel(u,y-.087,.51,.074,.116,.075,GOLD,1.5)
	shell(-26,18,2,6,LIME,RED)
	shop(-26,18,8,3,WINE,BRASS)
	awning(-30.4,8.7,INK,"CHÂTEAU LAFAYETTE")
	awning(-21.6,8.7,INK,"THE LAFF")
	panel(-26,4.5,.46,10.66,1.14,.28,PAPER,1)
	lettering("OTTAWA’S OLDEST TAVERN",-26,4.71,.64,8.54,.31,INK)
	lettering("LIVE MUSIC    •    SINCE 1849",-26,4.26,.64,7.23,.29,RED)
	panel(-26,8.06,.58,1.76,5.93,.44,RED,.5)
	panel(-26,8.06,.82,1.5,5.72,.06,INK)
	for i in 5:
		lettering("HOUSE"[i],-26,10.17-i*1.07,.88,.9,.81,GOLD)
	for side in [-1,1]:
		panel(-26+side*.77,8.06,.87,.042,5.82,.04,RED,1.6)
	sconces(-26,18)
	courtyard(-13,8,"CLARENDON COURT","PLANET COFFEE   •   ROADTRIP")
	shell(-2,14,3,5,STONE,GREEN)
	shop(-2,14,5,2,GREEN,STONE,true)
	board(-2,6.5,GREEN,"22   •   YORK",PAPER)
	sconces(-2,14)
	shell(12.5,15,2,5,LIME,INK)
	shop(12.5,15,5,2,INK,STONE)
	for i in 5:
		arch(6.78+i*2.86,1.31,2.82,CREAM)
	panel(12.5,3.68,.48,1.9,1.31,.21,INK)
	lettering("18",12.5,3.72,.61,1.26,.86,PAPER)
	panel(12.5,4.75,.26,5.92,.74,.25,SOOT)
	lettering("e18hteen",12.5,4.75,.42,3.67,.42,PAPER)
	sconces(12.5,15)
	courtyard(24.5,9,"SUSSEX COURTYARDS","SIDEDOOR")
	shell(34,10,2,3,COPPER,WINE,true)
	shop(34,10,5,1,WINE,CREAM)
	awning(34,9.55,WINE,"R U B Y ’ S")
	sconces(34,10)
	courtyard(43,8,"P   •   8 YORK","PARKING")
	shell(51,8,2,3,CREAM,SLATE)
	shop(51,8,4,3,SOOT,STONE,true)
	board(51,7.48,INK,"S T U N N I N G !",PAPER)
