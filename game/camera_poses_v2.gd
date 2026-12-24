extends RefCounted
## Camera poses for Zaphod's Revisited v2 (keys 1-6 inside, 7-0 York Street, F3-F7 neighbouring storefronts).
## yaw_deg: 0 = facing -Z (toward stage), +90 = facing -X (left/bar), -90 = facing +X (right/booths).

const EYE_HEIGHT := 1.62
const FOV := 66.0

# Keys 1-6 (inside), 7-0 (York Street), F3-F7 (storefronts)
const KEYS := [
	"lobby",
	"holodeck",
	"bar_end",
	"bar_to_floor",
	"dance_floor",
	"dj_corner",
	"approach",
	"arrival",
	"across",
	"block",
	"brig",
	"luxe",
	"laff",
	"courts",
	"sussex",
]

const POSES := {
	"wc_corridor": {
		"file": "wc-1-corridor.png",
		"label": "Washroom corridor: M then F on the right",
		"feet": Vector3(-8.95, -1.41, 5.55),
		"yaw_deg": 90.0,
		"pitch_deg": -2.0,
		"fov": 78.0,
	},
	"wc_mens": {
		"file": "wc-2-mens.png",
		"label": "Men's washroom",
		"feet": Vector3(-9.95, -1.41, 4.05),
		"yaw_deg": 12.0,
		"pitch_deg": -8.0,
		"fov": 82.0,
	},
	"wc_womens": {
		"file": "wc-3-womens.png",
		"label": "Women's washroom",
		"feet": Vector3(-13.85, -1.41, 4.05),
		"yaw_deg": -18.0,
		"pitch_deg": -8.0,
		"fov": 82.0,
	},
	# Inside views (keys 1-6)
	"lobby": {
		"file": "01-lobby.png",
		"feet": Vector3(0.35, 0.03, 5.85),
		"yaw_deg": 48.0,
		"pitch_deg": -4.0,
		"fov": 72.0,
	},
	"holodeck": {
		"file": "04-holodeck.png",
		"feet": Vector3(4.55, 0.56, 2.65),
		"yaw_deg": 66.0,
		"pitch_deg": -5.0,
		"fov": 72.0,
	},
	"bar_end": {
		"file": "03-bar-end.png",
		"feet": Vector3(-2.65, 0.56, 3.65),
		"yaw_deg": -24.0,
		"pitch_deg": -5.0,
		"fov": 70.0,
	},
	"bar_to_floor": {
		"file": "05-reverse.png",
		"feet": Vector3(0.0, 0.94, -12.80),
		"yaw_deg": 180.0,
		"pitch_deg": -5.0,
		"fov": 70.0,
	},
	"dance_floor": {
		"file": "dance-floor.png",
		"feet": Vector3(1.15, 0.03, -5.45),
		"yaw_deg": 16.0,
		"pitch_deg": -2.0,
		"fov": 68.0,
	},
	"dj_corner": {
		"file": "06-dj.png",
		"feet": Vector3(2.90, 0.03, -11.35),
		"yaw_deg": -128.0,
		"pitch_deg": -2.0,
		"fov": 68.0,
	},
	# York Street views (keys 7, 8, 9, 0)
	"approach": {"file": "07-approach.png", "feet": Vector3(49.0, 0.03, 14.04), "yaw_deg": 88.0, "pitch_deg": 4.0, "fov": 64.0},
	"arrival": {"file": "08-arrival.png", "feet": Vector3(6.0, 0.03, 15.26), "yaw_deg": 73.0, "pitch_deg": 9.0, "fov": 64.0},
	"across": {"file": "09-across.png", "feet": Vector3(11.0, -0.11, 29.0), "yaw_deg": 33.0, "pitch_deg": 12.0, "fov": 64.0},
	"block": {"file": "10-block.png", "feet": Vector3(23.0, -0.11, 30.5), "yaw_deg": 0.0, "pitch_deg": 14.0, "fov": 64.0},
	# Storefront showcase views (F3-F7 + barefax hero)
	"barefax": {"file": "11-barefax.png", "feet": Vector3(-5.0, -0.11, 28.5), "yaw_deg": 3.0, "pitch_deg": 21.0, "fov": 64.0},
	"brig": {"file": "12-brig.png", "feet": Vector3(-36.0, -0.11, 32.0), "yaw_deg": 0.0, "pitch_deg": 14.0, "fov": 64.0},
	"luxe": {"file": "13-luxe.png", "feet": Vector3(43.0, -0.11, 26.0), "yaw_deg": -12.0, "pitch_deg": 16.0, "fov": 64.0},
	"laff": {"file": "14-laff.png", "feet": Vector3(35.0, -0.11, 30.0), "yaw_deg": 180.0, "pitch_deg": 12.0, "fov": 64.0},
	"courts": {"file": "15-courts.png", "feet": Vector3(0.0, -0.11, 29.0), "yaw_deg": 180.0, "pitch_deg": 14.0, "fov": 64.0},
	"sussex": {"file": "16-sussex.png", "feet": Vector3(-36.0, -0.11, 30.0), "yaw_deg": 180.0, "pitch_deg": 12.0, "fov": 64.0},
}
