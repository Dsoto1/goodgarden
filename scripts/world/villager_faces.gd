extends RefCounted
## Portraits at rest. A mood can still lift a brow or change a smile independently.
## Measured in the same millimetres as character_face.gdshader.
##   face     cheek width multiplier, jaw width multiplier, chin drop
##   eyes     distance from centre, half width, half height, outer corner lift
##   brows    height above eye line, arch depth, weight, one raised brow
##   smile    half width, curve, raised corner, dimples
##   nose     scale of the little sculpted nose

const FACES := {
	"miriam": {
		"face": Vector3(1.05, 0.94, -4), "nose": Vector3(1.03, 0.79, 0.94),
		"eyes": Vector4(64, 33, 29, 2), "brows": Vector4(58, 10, 5.9, 0),
		"smile": Vector4(43, 14, 0, 0.8), "lines": 0.85, "lashes": true,
	},
	"tobias": {
		"face": Vector3(1.105, 1.04, 1), "nose": Vector3(1.55, 1.16, 1.29),
		"eyes": Vector4(68, 29, 26, -1), "brows": Vector4(55, 12, 8.6, -2),
		"smile": Vector4(38, 16, 0, 0.6), "blush": 0.83,
	},
	"ruth": {
		"face": Vector3(0.96, 0.87, 9), "nose": Vector3(1.12, 0.93, 1.14),
		"eyes": Vector4(62, 35, 27, 7), "brows": Vector4(58, 7, 5.4, -2),
		"smile": Vector4(41, 10, 3, 0), "lashes": true,
	},
	"amos": {
		"face": Vector3(1.03, 1.12, 6), "nose": Vector3(1.09, 1.18, 1.29),
		"eyes": Vector4(60, 30, 27, 2), "brows": Vector4(50, 3, 8.4, 7),
		"smile": Vector4(34, 11, 3, 0), "blush": 0.33,
	},
	"greta": {
		"face": Vector3(1.04, 0.85, -5), "nose": Vector3(0.98, 0.79, 0.89),
		"eyes": Vector4(65, 30, 27, 4), "brows": Vector4(64, 12, 5.7, -5),
		"smile": Vector4(38, 15, -3, 0.5), "lashes": true,
	},
	"elias": {
		"face": Vector3(0.94, 0.94, 8), "nose": Vector3(1.06, 1.23, 1.41),
		"eyes": Vector4(64, 27, 28, -2), "brows": Vector4(63, 9, 6.5, 4),
		"smile": Vector4(30, 10, 0, 0), "lines": 0.7, "blush": 0.34,
	},
	"mara": {
		"face": Vector3(0.96, 0.95, 6), "nose": Vector3(0.98, 0.99, 1.12),
		"eyes": Vector4(60, 32, 26, 6), "brows": Vector4(53, 5, 6.1, 7),
		"smile": Vector4(44, 11, 5, 0.35), "lashes": true,
	},
	"finn": {
		"face": Vector3(0.98, 1.01, 3), "nose": Vector3(1.27, 0.96, 1.25),
		"eyes": Vector4(67, 32, 24, 1), "brows": Vector4(52, 7, 6.4, -5),
		"smile": Vector4(36, 15, -4, 0.25), "blush": 0.75,
	},
	"hannah": {
		"face": Vector3(1.095, 1.02, -6), "nose": Vector3(1.32, 0.91, 1.13),
		"eyes": Vector4(68, 31, 32, 1), "brows": Vector4(60, 9, 6.9, 1),
		"smile": Vector4(47, 15, 1, 1), "lashes": true, "blush": 0.73,
	},
	"silas": {
		"face": Vector3(1.02, 1.06, 4), "nose": Vector3(1.36, 1.11, 1.15),
		"eyes": Vector4(62, 32, 23, -3), "brows": Vector4(51, 10, 10, 1),
		"smile": Vector4(35, 12, 0, 0), "lines": 1.0,
	},
	# Sam has Ruth's swept-up eyes and a crooked smile when he shows a drawing.
	"sam": {
		"face": Vector3(0.97, 0.94, 9), "nose": Vector3(1.09, 0.92, 1.13),
		"eyes": Vector4(62, 35, 28, 7), "brows": Vector4(58, 6, 7.3, -5),
		"smile": Vector4(43, 12, -4, 0.35),
	},
	"pip": {
		"face": Vector3(1.07, 1.03, -5), "nose": Vector3(1.14, 0.85, 1.03),
		"eyes": Vector4(65, 35, 34, 1), "brows": Vector4(65, 9, 6, 1),
		"smile": Vector4(44, 16, 1, 0.85),
	},
	"rosie": {
		"face": Vector3(1.01, 0.92, 0), "nose": Vector3(0.94, 0.78, 0.88),
		"eyes": Vector4(64, 36, 35, 3), "brows": Vector4(60, 9, 4.9, -3),
		"smile": Vector4(39, 15, -2, 0.5), "lashes": true,
	},
	"tom": {
		"face": Vector3(1.04, 1.05, -2), "nose": Vector3(1.06, 0.87, 0.98),
		"eyes": Vector4(61, 34, 32, 2), "brows": Vector4(56, 5, 6.1, 5),
		"smile": Vector4(41, 12, 5, 0.7),
	},
	# The same faces follow people between indoors, work and Sunday lunch.
	"market_basket": {"eyes": Vector4(65, 31, 31, 3), "smile": Vector4(39, 10, 2, 0.4), "lashes": true},
	"market_joiner": {"eyes": Vector4(59, 32, 26, 1), "brows": Vector4(53, 4, 7, -2), "nose": Vector3(1.29, 1.03, 1.18)},
	"market_runner": {"eyes": Vector4(66, 35, 32, 4), "smile": Vector4(43, 13, -3, 0)},
	"market_granny": {"eyes": Vector4(65, 31, 26, -1), "smile": Vector4(38, 13, 0, 0.5), "lines": 1.0},
	"market_scout": {"eyes": Vector4(62, 34, 35, 2), "smile": Vector4(40, 14, 2, 0.8)},
	"woodcutter": {"eyes": Vector4(63, 31, 25, 1), "brows": Vector4(54, 6, 8, 5), "face": Vector3(1.06, 1.09, 5)},
	"drover": {"eyes": Vector4(64, 33, 29, -1), "smile": Vector4(45, 15, 4, 0), "blush": 0.72},
	"duck_feeder": {"eyes": Vector4(61, 35, 34, 3), "smile": Vector4(38, 12, 0, 0.9)},
	"pedlar": {"eyes": Vector4(66, 31, 27, 5), "brows": Vector4(59, 12, 6, -3), "lashes": true},
	"pilgrim": {"eyes": Vector4(64, 27, 26, 0), "lines": 0.9, "nose": Vector3(1.31, 1.12, 1.15)},
	"herder": {"eyes": Vector4(65, 35, 33, 1), "smile": Vector4(42, 15, 4, 0.4)},
	"keeper": {"eyes": Vector4(63, 31, 24, 2), "brows": Vector4(53, 7, 9, -4), "lines": 0.93},
	"deckhand": {"eyes": Vector4(64, 34, 27, 4), "smile": Vector4(45, 13, 3, 0.3)},
	"rigger": {"eyes": Vector4(66, 30, 26, -1), "smile": Vector4(43, 16, -2, 0.45)},
	"fieldhand": {"eyes": Vector4(64, 30, 28, -2), "smile": Vector4(44, 14, 0, 0.7), "blush": 0.73},
	"copyist": {"eyes": Vector4(65, 29, 27, 0), "brows": Vector4(65, 5, 6.5, 2), "lines": 0.83},
	"novice": {"eyes": Vector4(62, 32, 32, 3), "smile": Vector4(39, 11, 2, 0.35)},
	"cantor": {"eyes": Vector4(67, 30, 28, 1), "brows": Vector4(56, 10, 8, 1), "face": Vector3(1.07, 1.02, 0)},
}
