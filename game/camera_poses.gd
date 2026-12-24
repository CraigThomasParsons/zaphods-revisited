extends RefCounted
## Saved review camera poses for repeatable screenshots.
## Each pose places the walker's feet; the eye is EYE_HEIGHT above that point.
## Angles are degrees: yaw turns left (+) / right (-) from facing the venue (-Z),
## pitch looks up (+) / down (-).
## Note: Godot Camera3D.fov is vertical FOV (KEEP_HEIGHT); 62-68 deg vertical equals
## ~93-100 deg horizontal on 16:9, avoiding fish-eye miniaturization.

const EYE_HEIGHT := 1.65
const FOV := 62.0

const POSES := {
	# York Street sidewalk in front of the storefront, facing the sign and cyan-over-pink neon.
	"sidewalk": {
		"file": "sidewalk.png",
		"feet": Vector3(-0.4, -0.11, 21.5),
		"yaw_deg": 0.0,
		"pitch_deg": 7.0,
		"fov": 62.0,
	},
	# Center hall looking into the dance floor & rear stage at natural 1:1 club scale:
	# raised bar with 45-deg chamfered wood soffit & swagged string lights on the left,
	# L-wrap banquette & art row beyond it, wide open dance floor in the center,
	# step-up booths and DJ booth on the right, and the 22' x 16' x 3' stage at the back.
	"dance_floor": {
		"file": "dance-floor.png",
		"feet": Vector3(0.0, 0.03, 2.5),
		"yaw_deg": 0.0,
		"pitch_deg": -3.0,
		"fov": 68.0,
	},
	"threshold": {"file":"01-threshold.png","feet":Vector3(-2.5,0.03,10.18),"yaw_deg":46,"pitch_deg":-10},
	"ticket-turn": {"file":"02-ticket-turn.png","feet":Vector3(-4.58,0.03,8.49),"yaw_deg":0,"pitch_deg":-8},
	"bar-end": {"file":"03-bar-end.png","feet":Vector3(-4.8,0.405,3.65),"yaw_deg":-133,"pitch_deg":-8},
	"holodeck": {"file":"04-holodeck.png","feet":Vector3(4.76,0.405,8.9),"yaw_deg":26,"pitch_deg":-9},
	"reverse": {"file":"05-reverse.png","feet":Vector3(-0.5,0.03,-5.9),"yaw_deg":-165,"pitch_deg":-4},
	"dj": {"file":"06-dj.png","feet":Vector3(2.16,0.03,-5.65),"yaw_deg":-89,"pitch_deg":-5},
	"approach": {"file":"07-approach.png","feet":Vector3(49,.03,14.04),"yaw_deg":88,"pitch_deg":4},
	"arrival": {"file":"08-arrival.png","feet":Vector3(6,.03,15.26),"yaw_deg":73,"pitch_deg":9},
	"across": {"file":"09-across.png","feet":Vector3(11,-.11,29),"yaw_deg":33,"pitch_deg":12},
	"block": {"file":"10-block.png","feet":Vector3(23,-.11,30.5),"yaw_deg":0,"pitch_deg":14},
	"barefax": {"file":"11-barefax.png","feet":Vector3(-5,-.11,28.5),"yaw_deg":3,"pitch_deg":21},
	"brig": {"file":"12-brig.png","feet":Vector3(-36,-.11,32),"yaw_deg":0,"pitch_deg":14},
	"luxe": {"file":"13-luxe.png","feet":Vector3(43,-.11,26),"yaw_deg":-12,"pitch_deg":16},
	"laff": {"file":"14-laff.png","feet":Vector3(35,-.11,30),"yaw_deg":180,"pitch_deg":12},
	"courts": {"file":"15-courts.png","feet":Vector3(0,-.11,29),"yaw_deg":180,"pitch_deg":14},
	"sussex": {"file":"16-sussex.png","feet":Vector3(-36,-.11,30),"yaw_deg":180,"pitch_deg":12},
}

static func names() -> Array:
	return POSES.keys()
