extends "res://scripts/world/story_discovery.gd"
## A little boat and an empty net on the river, a dove over the pond,
## a manger by the orchard and a garden among the chapel stones.

const SPOTS := {
	"calming_storm": {
		"pos": Vector3(0.2, Terrain.RIVER_LEVEL, -11.7), "prompt": "Sail the little boat", "icon": "boat",
		"action": "Fill the sail", "tap_size": 0.52,
		"focus": Vector3(0, 0.39, 0), "camera": Vector3(1.89, 22, 12),
		"touch": Vector3(0, 0, 0.4), "radius": 0.78, "reach": 2.25,
		"hint": "Follow the river from the stone bridge towards the mill. Look for a little red flag."
	},
	"fishers": {
		"pos": Vector3(21.55, Terrain.RIVER_LEVEL, -12.58), "prompt": "Play with the fish", "icon": "fish",
		"action": "Make a fish leap",
		"focus": Vector3(0, 0.22, 0), "camera": Vector3(1.76, 27, -9),
		"touch": Vector3(0, 0, 0.44), "radius": 0.78, "reach": 2.25,
		"hint": "Walk past the rowing boat on the river. Look for fish jumping beside an empty net."
	},
	"noah": {
		"pos": Vector3(-24.1, 0.05, 8.44), "prompt": "Fly with the dove", "icon": "bird",
		"action": "Light the rainbow", "tap_size": 0.56,
		"focus": Vector3(0, 0.48, 0), "camera": Vector3(1.89, 19, 9),
		"touch": Vector3(0.1, 0, 0.38), "radius": 0.85, "reach": 2.2,
		"hint": "Walk round the pond beyond the orchard. Look for a white dove with a green leaf."
	},
	"nativity": {
		"pos": Vector3(-19.70, 0, 2.95), "prompt": "Visit the manger", "icon": "sheep",
		"action": "Play a lullaby",
		"focus": Vector3(0, 0.53, 0), "camera": Vector3(2.04, 18, -8), "radius": 0.76,
		"hint": "On the way from home to the pond, look for a little manger at the end of the orchard."
	},
	"empty_tomb": {
		"pos": Vector3(-30.25, 0.31, -26.64), "prompt": "Visit the lilies", "icon": "flower",
		"action": "Open a lily",
		"focus": Vector3(0, 0.37, 0.13), "camera": Vector3(2.18, 22, -13), "radius": 0.77,
		"hint": "Walk round the outside of the chapel library. Look for white lilies by a round stone."
	},
}

var _boat: Node3D
var _pennant: Node3D
var _ripples: Array[Node3D] = []
var _fish: Array[Node3D] = []
var _spray: Array[Node3D] = []
var _dove: Node3D
var _wings: Array[Node3D] = []
var _rainbow: Node3D
var _lamb: Node3D
var _star: Node3D
var _baby: Node3D
var _lilies: Array[Node3D] = []
var _butterfly: Node3D
var _glints: Array[Node3D] = []
var _notes: Array[Node3D] = []
var _from := Vector3.ZERO
var _course := 0.0
var _jumped := [-10.0, -10.0]
var _launch := [Vector3.ZERO, Vector3.ZERO]
var _opened := 0


func _targets() -> Array[Vector3]:
	match story:
		"calming_storm":
			return [_boat.position + Vector3.UP * 0.48, Vector3(-0.73, 0.13, 0), Vector3(0.73, 0.13, 0)]
		"fishers":
			return [_fish[0].position, _fish[1].position]
		"noah":
			return [_dove.position, Vector3(-0.61, 0.45, -0.54), Vector3(0.61, 0.45, -0.54)]
		"nativity":
			return [_baby.position, _star.position + Vector3.DOWN * 0.36, _lamb.position]
	var buds: Array[Vector3] = []
	for lily in _lilies:
		buds.append(lily.position + Vector3.UP * 0.055)
	return buds


func _choice() -> int:
	match story:
		"fishers": return play_count % 2
		"nativity": return play_count % 3
		"empty_tomb": return (played + 1) % _lilies.size()
	return 0


func _reset_play() -> void:
	_course = 0
	_jumped.fill(-10.0)
	_opened = 0


func _play(index: int) -> void:
	match story:
		"calming_storm", "noah":
			# Touch a bank to steer, or touch the boat or bird to cross again.
			var sailing := story == "calming_storm"
			_from = _boat.position if sailing else _dove.position
			var side := -1.0 if index == 1 or (index == 0 and _course > 0) else 1.0
			var span := 0.46 if sailing else 0.39
			_course = side * span if _course != side * span else 0.0
			_echo("leave_nets" if sailing else "rainbow")
		"fishers":
			# Both fish can be in the air at once.
			_launch[index] = _fish[index].position
			_jumped[index] = _time
			_echo("cast_net" if index == 0 else "sea_and_sky")
		"nativity":
			_echo(["manger_glow", "heavenly_host", "mary_remembers"][index])
		"empty_tomb":
			_from = _butterfly.position
			_opened |= 1 << index
			_echo("dawn" if play_count % 2 else "seed_sprouts")


func _build() -> void:
	match story:
		"calming_storm": _sailboat()
		"fishers": _fishing_net()
		"noah": _olive_leaf()
		"nativity": _manger()
		"empty_tomb": _garden()


func _animate(t: float, watching: bool) -> void:
	match story:
		"calming_storm": _sail(t, watching)
		"fishers": _leap(t, watching)
		"noah": _fly(t, watching)
		"nativity": _sleep(t, watching)
		"empty_tomb": _bloom(t, watching)


static func _part(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var p := Node3D.new()
	p.position = at
	parent.add_child(p)
	return p


static func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, paint: String) -> MeshInstance3D:
	var rod := MeshKit.cylinder(parent, radius, radius, a.distance_to(b), (a + b) / 2, paint, 6)
	rod.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return rod


## A broken ellipse reads as a ripple even where the river catches the sun.
func _ripple() -> void:
	var wave := _part(self)
	for i in 24:
		if i % 7 == 0:
			continue
		var a := TAU * i / 24
		var b := TAU * (i + 1) / 24
		_rod(wave, Vector3(cos(a), 0, sin(a)), Vector3(cos(b), 0, sin(b)), 0.017, "white")
	StaticBatch.bake_accessories(wave)
	_ripples.append(wave)


func _sailboat() -> void:
	_boat = _part(self)
	# Curved planking, a narrow gold strake and a painted gunwale.
	for band: Array in [["enamel_dark", 0.465, 0.13, 0.01], ["gold", 0.54, 0.038, 0.09], ["roof_red", 0.585, 0.066, 0.14]]:
		var plank := MeshKit.cylinder(_boat, band[1], band[1] - 0.065, band[2], Vector3(0, band[3], 0), band[0], 12)
		plank.scale.z = 0.445
	MeshKit.cylinder(_boat, 0.49, 0.51, 0.014, Vector3(0, 0.172, 0), "wood_dark", 12).scale.z = 0.43
	for x: float in [-0.28, 0.25]:
		MeshKit.box(_boat, Vector3(0.115, 0.036, 0.35), Vector3(x, 0.19, 0), "wood_light")
	for i in 7:
		var x := (i - 3) * 0.125
		MeshKit.sphere(_boat, 0.014, Vector3(x, 0.146, 0.244 * sqrt(1 - x * x / 0.29)), "gold")
	_rod(_boat, Vector3(0, 0.17, 0), Vector3(0, 1.02, 0), 0.021, "wood")
	MeshKit.sphere(_boat, 0.037, Vector3(0, 1.03, 0), "gold")
	for side in [-1, 1]:
		_rod(_boat, Vector3(0, 0.89, 0), Vector3(side * 0.49, 0.18, 0), 0.007, "cloth_tan")
	# The linen bows out between the two spars. Each strip shares its edges.
	for i in 9:
		var y0 := i / 9.0
		var y1 := (i + 1) / 9.0
		var a := _sail_edge(y0)
		var b := _sail_edge(y1)
		var cloth := MeshKit.box(_boat, Vector3(0.69 - 0.13 * y0, a.distance_to(b) + 0.005, 0.012),
			(a + b) / 2, "cloth_red" if i in [1, 7] else "cloth_cream")
		cloth.rotation.x = atan2(b.z - a.z, b.y - a.y)
	for h: float in [0.0, 1.0]:
		var spar := _sail_edge(h)
		_rod(_boat, spar - Vector3.RIGHT * 0.37, spar + Vector3.RIGHT * 0.37, 0.014, "wood_light")
	# A gold sun on the centre panel, with a blue enamel ring.
	var sun := _sail_edge(0.5) + Vector3.BACK * 0.008
	MeshKit.sphere(_boat, 0.069, sun, "enamel_dark", Vector3(1, 1, 0.12), 16, 5)
	MeshKit.sphere(_boat, 0.053, sun + Vector3.BACK * 0.009, "gold", Vector3(1, 1, 0.14), 16, 5)
	for i in 8:
		var a := i * PI / 4
		var ray := Vector3(cos(a), sin(a), 0)
		_rod(_boat, sun + ray * 0.088, sun + ray * 0.122, 0.009, "roof_thatch")
	StaticBatch.bake_accessories(_boat)
	_pennant = _part(_boat, Vector3(0, 0.965, 0))
	MeshKit.roof(_pennant, 0.112, 0.26, 0.014, Vector3(-0.13, 0, 0), "roof_red").rotation.z = PI / 2
	for i in 3:
		_ripple()


static func _sail_edge(h: float) -> Vector3:
	return Vector3(0, 0.29 + h * 0.56, 0.044 + 0.111 * sin(h * PI))


func _sail(t: float, watching: bool) -> void:
	# A puff of wind fills the sail. As the boat slows the pennant falls,
	# leaving only the small rings of its wake.
	var wind := 1.0 - smoothstep(0.15, 2.25, t) if watching else 0.48
	var progress := beat(1.82)
	var cross := 0.0
	var heading := 0.0
	var x := 0.065 * sin(t * 1.5)
	if watching and played >= 0:
		heading = signf(_course - _from.x)
		cross = sin(progress * PI)
		wind = 1.0 - beat(1.65, 0.63)
		x = lerpf(_from.x, _course + x * 0.36, progress)
	elif greeting:
		# A fresh breeze brings the boat round to the child's bank.
		progress = greet_beat(2.2)
		heading = 1.0
		cross = sin(progress * PI)
		wind = 1.0 - 0.77 * greet_beat(1.32, 0.95)
		x += 0.48 * progress
	if reduced:
		wind = 0.0
	_boat.position = Vector3(x, 0.008 + (0.008 + 0.032 * wind) * sin(t * 3.7), 0.105 * cross)
	if greeting:
		_boat.position.z += 0.29 * progress
	_boat.rotation = Vector3(0.026 + wind * 0.11 * sin(t * 3), -0.16 + 0.095 * sin(t) - 0.28 * cross * heading, (0.018 + wind * 0.156) * cos(t * 3.7))
	_pennant.rotation = Vector3(0, (PI if heading < 0 else 0.0) + 0.36 * wind * sin(t * 8), 0.62 * (1.0 - wind) + 0.11 * cos(t * 6.1))
	for i in _ripples.size():
		var u := fposmod(t * 0.48 + i / 3.0, 1.0)
		var wave := _ripples[i]
		wave.position = Vector3(x - u * cross * heading * 0.51, 0.012, _boat.position.z)
		wave.scale = Vector3(0.43 + 0.6 * u, 0.36, 0.17 + 0.42 * u)
		wave.visible = u < 0.42 + wind * 0.56 and (wind > 0.05 or i == 1)


func _fishing_net() -> void:
	var shore := _part(self, Vector3(-0.52, 0, -0.22))
	# The net hangs empty between weathered stakes, out of the fishes' way.
	for x: float in [-0.37, 0.37]:
		_rod(shore, Vector3(x, -0.11, 0), Vector3(x, 0.67 + x * 0.2, 0), 0.032, "wood")
		MeshKit.cylinder(shore, 0.036, 0.034, 0.056, Vector3(x, 0.53 + x * 0.2, 0), "wood_light")
	for i in 10:
		for j in 6:
			var a := _knot(i, j)
			if i < 9:
				_rod(shore, a, _knot(i + 1, j), 0.006 if j > 0 else 0.012, "cloth_tan")
			if j < 5:
				_rod(shore, a, _knot(i, j + 1), 0.006, "cloth_tan")
			if j == 0:
				MeshKit.sphere(shore, 0.029, a, "roof_red" if i % 2 == 0 else "cloth_cream", Vector3(0.85, 1.3, 0.85))
	StaticBatch.bake_accessories(shore)
	for i in 2:
		var fish := _part(self)
		var paint := "bread" if i == 0 else "enamel"
		MeshKit.sphere(fish, 0.103, Vector3.ZERO, paint, Vector3(1.86, 1.0, 0.74), 12, 7)
		MeshKit.sphere(fish, 0.087, Vector3(0.009, -0.057, 0), "cloth_cream", Vector3(1.66, 0.63, 0.71), 12, 7)
		for side in [-1, 1]:
			MeshKit.sphere(fish, 0.065, Vector3(-0.19, side * 0.04, 0), paint, Vector3(1.42, 0.56, 0.4)).rotation.z = -side * 0.65
			MeshKit.sphere(fish, 0.028, Vector3(0.12, 0.027, 0.053 * side), "white")
			MeshKit.sphere(fish, 0.016, Vector3(0.131, 0.03, 0.071 * side), "dark")
			MeshKit.sphere(fish, 0.052, Vector3(-0.02, -0.02, 0.076 * side), "gold", Vector3(1.4, 0.47, 0.36)).rotation.z = 0.43
			for j in 4:
				MeshKit.sphere(fish, 0.01, Vector3(0.038 - 0.033 * j, 0.042, side * 0.063), "white")
		StaticBatch.bake_accessories(fish)
		_fish.append(fish)
		var drops := _part(self)
		for j in 8:
			var a := j * TAU / 8
			MeshKit.sphere(drops, 0.015, Vector3(0.17 * cos(a), 0.09 + j % 3 * 0.064, 0.12 * sin(a)), "white", Vector3(1, 1.7, 1))
		StaticBatch.bake_accessories(drops)
		_spray.append(drops)
		_ripple()


static func _knot(i: int, j: int) -> Vector3:
	var x := (i / 9.0 - 0.5) * 0.74
	return Vector3(x, 0.52 + 0.2 * x - 0.06 * j - 0.11 * sin(i * PI / 9), 0.04 * sin(j * PI / 5))


func _leap(t: float, watching: bool) -> void:
	for i in 2:
		if watching or greeting:
			_splash(i, t)
			continue
		var u := fposmod(t + 0.57 - i * 0.63, 3.38)
		if reduced:
			u = 0.73 - 0.51 * i
		var x := lerpf(-0.29, 0.73, minf(u, 1))
		var z := 0.24 - 0.37 * i
		_fish[i].position = Vector3(x, 4 * u * (1 - u) * (0.64 - 0.14 * i) - 0.09, z)
		_fish[i].rotation = Vector3(0, 0, atan((2.15 - 0.58 * i) * (1.0 - 2 * u)))
		_fish[i].visible = u < 1.1
		var splash := smoothstep(0.88, 1.05, u) * (1 - smoothstep(1.05, 1.35, u))
		_spray[i].position = Vector3(0.73, 0, z)
		_spray[i].visible = splash > 0.02
		_spray[i].scale = Vector3(1, maxf(0.01, splash), 1)
		var ring := _ripples[i]
		ring.position = Vector3(x, 0.009, z)
		if u < 0.95:
			ring.position.x = -0.29
		var spread := 0.13 + 0.35 * fmod(u, 0.95)
		ring.scale = Vector3(spread, 0.44, spread * 0.72)
		ring.visible = u < 1.85


## In the close-up, the fish linger just above the water where a little
## finger can reach them. Each fish has its own takeoff and landing.
func _splash(i: int, t: float) -> void:
	var elapsed := t - float(_jumped[i])
	if greeting:
		# One fish leads and the other answers. They stay nose to nose.
		elapsed = 0.44 + 0.2 * i if reduced else maxf(0.0, greeting_age - 0.24 * i)
	elif reduced:
		_jumped[i] = -10.0
		elapsed = (0.33 if play_count % 2 else 0.66) if played == i else 2.0
	var u := clampf(elapsed, 0, 1)
	var arc := 4.0 * u * (1.0 - u)
	var x := 0.54 - 0.62 * i + 0.06 * sin(1.5 * t + i)
	var z := 0.14 - 0.12 * i
	var tilt := 0.08 * cos(3.2 * t + i) + 0.93 * sin(TAU * u)
	_fish[i].visible = true
	var pos := Vector3(x - 0.125 * sin(TAU * u), 0.047 + (0.58 - 0.08 * i) * arc + 0.012 * sin(3.2 * t), z)
	# A second tap mid-leap mustn't teleport the fish down to the surface.
	_fish[i].position = pos if greeting else _launch[i].lerp(pos, smoothstep(0.0, 0.24, u))
	_fish[i].rotation = Vector3(0, PI if i == 0 else 0.0, tilt)
	var splash := maxf(1.0 - smoothstep(0.12, 0.74, elapsed), 1.0 - smoothstep(0.0, 0.39, absf(1.0 - elapsed)))
	_spray[i].position = Vector3(x, 0, z)
	_spray[i].visible = splash > 0.03
	_spray[i].scale = Vector3(1.35, maxf(0.01, 1.45 * splash), 1.4)
	var ring := _ripples[i]
	var spread := 0.24 + 0.025 * cos(t * 3.2) + 0.18 * sin(PI * clampf(elapsed / 1.44, 0, 1))
	ring.position = Vector3(x, 0.013, z)
	ring.visible = true
	ring.scale = Vector3(spread, 0.52, spread * 0.72)


func _olive_leaf() -> void:
	# The lower half of each ring is hidden below the pond. Shared edges
	# between the coloured bands keep the bow continuous as it opens.
	_rainbow = _part(self, Vector3(0, -0.045, -0.54))
	for i in 6:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.71 + i * 0.05
		ring.outer_radius = ring.inner_radius + 0.057
		ring.rings = 48
		ring.ring_segments = 6
		var band := ["cloth_purple", "flower_blue", "sprout", "flower_yellow", "bread", "cloth_red"][i] as String
		MeshKit._instance(_rainbow, ring, Vector3.ZERO, band).rotation.x = PI / 2
	StaticBatch.bake_accessories(_rainbow)
	# A line of tiny gilded glints runs along the bow in the dove's wake.
	for i in 9:
		var light := _part(_rainbow)
		var angle := PI * (0.08 + 0.105 * i)
		light.position = Vector3(0.87 * cos(angle), 0.87 * sin(angle), 0.047)
		for j in 4:
			var ray := Vector3.UP.rotated(Vector3.BACK, j * PI / 2)
			var length := 0.094 if j % 2 == 0 else 0.061
			MeshKit.cone(light, 0.032, length, ray * length * 0.5, "glass", 4).rotation.z = j * PI / 2
		StaticBatch.bake_accessories(light)
		_glints.append(light)
	# The seven long feathers fan from each shoulder as the wings rise.
	_dove = _part(self)
	MeshKit.sphere(_dove, 0.128, Vector3.ZERO, "white", Vector3(1, 0.93, 1.47), 14, 8)
	MeshKit.sphere(_dove, 0.103, Vector3(0, 0.117, 0.112), "white", Vector3.ONE, 14, 8)
	for i in range(-2, 3):
		var feather := MeshKit.sphere(_dove, 0.04, Vector3(i * 0.034, -0.027, -0.23), "white", Vector3(1, 0.43, 3.75))
		feather.rotation = Vector3(-0.16, -i * 0.2, 0)
	for side in [-1, 1]:
		MeshKit.sphere(_dove, 0.014, Vector3(side * 0.064, 0.143, 0.188), "dark")
		MeshKit.sphere(_dove, 0.005, Vector3(side * 0.065, 0.15, 0.199), "white")
	MeshKit.cone(_dove, 0.035, 0.083, Vector3(0, 0.096, 0.239), "bread").rotation.x = 1.72
	var twig := Vector3(0, 0.09, 0.268)
	_rod(_dove, twig + Vector3(0.065, -0.03, 0), twig + Vector3(-0.298, 0.118, 0), 0.007, "hair_brown")
	for i in 5:
		var leaf := MeshKit.sphere(_dove, 0.026, twig + Vector3(-0.122 - i * 0.046, i * 0.017 + 0.086 * (i % 2), 0), "leaf_light" if i % 2 else "pine", Vector3(2.18, 1, 0.58))
		leaf.rotation.z = 0.47 - 1.52 * (i % 2)
	StaticBatch.bake_accessories(_dove)
	for side in [-1, 1]:
		var wing := _part(_dove, Vector3(0.089 * side, 0.018, -0.006))
		for i in 7:
			var feather := MeshKit.sphere(wing, 0.046, Vector3(side * (0.245 - i * 0.018), 0.022, 0.103 - i * 0.05),
				"white" if i % 2 else "plaster", Vector3(5.3 - i * 0.38, 0.44, 1.05))
			feather.rotation.y = side * (i - 2) * 0.132
		MeshKit.sphere(wing, 0.102, Vector3(0.106 * side, 0.016, -0.01), "white", Vector3(1.85, 0.53, 1.46))
		StaticBatch.bake_accessories(wing)
		_wings.append(wing)
	_ripple()


func _fly(t: float, watching: bool) -> void:
	var soaring := watching and played >= 0
	var arc := beat(1.02) if watching and play_count <= 1 else 1.0
	_rainbow.position.y = -0.045 - 0.68 * (1 - arc)
	for i in _glints.size():
		var delay := 0.092 * (8 - i if _course > 0 else i) + (0.38 if play_count == 1 else 0.0)
		var brightness := beat(0.19, delay) * (1 - beat(0.67, delay + 0.34))
		if greeting:
			brightness = greet_beat(0.24, delay) * (1.0 - greet_beat(0.8, delay + 0.48))
		if reduced:
			brightness = 1.0 if (i + play_count) % 2 == 0 else 0.33
		_glints[i].visible = (soaring or greeting) and brightness > 0.01
		_glints[i].scale = Vector3.ONE * maxf(0.01, brightness)
	_dove.position = Vector3(sin(t * 0.87) * 0.24, 0.47 + 0.092 * sin(t * 1.6) + 0.03 * cos(t * 6.7), 0.074 * cos(t))
	_dove.rotation = Vector3(-0.05, -0.18 + 0.28 * cos(t * 0.87), -0.12 * sin(t * 0.87))
	if soaring:
		var crossing := beat(1.59)
		var bank := sin(crossing * PI) * signf(_course - _from.x)
		_dove.position.x = _course + _dove.position.x * 0.33
		_dove.position = _from.lerp(_dove.position, crossing)
		_dove.position.y = lerpf(_dove.position.y, 0.655, absf(bank))
		_dove.rotation.y += 0.72 * bank - _course * crossing
		_dove.rotation.z -= 0.29 * bank
	elif greeting:
		# Glide under the glittering bow and offer the olive leaf.
		var glide := greet_beat(1.86)
		_dove.position.z += 0.39 * glide
		_dove.position.y += 0.39 * sin(PI * glide)
		_dove.rotation.x += 0.28 * sin(TAU * glide)
	var flap := 0.23 + 0.66 * cos(t * 6.7 + 0.75)
	_wings[0].rotation.z = -flap
	_wings[1].rotation.z = flap
	_ripples[0].position = Vector3(_dove.position.x, 0.011, _dove.position.z if greeting else 0.015)
	_ripples[0].scale = Vector3(0.39 + 0.09 * sin(t * 1.6), 0.28, 0.24 + 0.063 * sin(t * 1.6))


func _manger() -> void:
	var stable := _part(self)
	MeshKit.sphere(stable, 0.76, Vector3.ZERO, "roof_thatch", Vector3(1.1, 0.09, 0.71), 14, 5)
	for i in 25:
		var a := TAU * i / 25
		var p := Vector3(0.74 * cos(a), 0.043, 0.45 * sin(a))
		MeshKit.box(stable, Vector3(0.16, 0.012, 0.022), p, "gold" if i % 2 else "cloth_tan", false, -a - 0.73)
	# A thatched gable above a low, open manger.
	for side in [-1, 1]:
		var post := Vector3(side * 0.68, 0.49, -0.235)
		MeshKit.box(stable, Vector3(0.098, 0.98, 0.1), post, "wood")
		_rod(stable, post + Vector3.UP * 0.19, Vector3(side * 0.42, 0.98, -0.24), 0.035, "wood_dark")
		_rod(stable, Vector3(side * 0.86, 0.87, -0.24), Vector3(0, 1.24, -0.24), 0.067, "wood_dark")
		for i in 8:
			var roof := Vector3(side * 0.43, 1.106, -0.48 + i * 0.075)
			MeshKit.box(stable, Vector3(0.94 + (i % 3) * 0.02, 0.092, 0.084), roof,
				"roof_thatch" if i % 3 else "bread").rotation.z = -0.4 * side
		for dir in [-1, 1]:
			var leg := Vector3(-0.17 + side * 0.268, 0.196, 0.091)
			MeshKit.box(stable, Vector3(0.054, 0.409, 0.054), leg, "wood_dark").rotation.x = dir * 0.92
	for i in 3:
		MeshKit.box(stable, Vector3(0.77, 0.063, 0.038), Vector3(-0.17, 0.247 + 0.06 * i, 0.17 + 0.054 * i), "wood").rotation.x = 0.73
	for side in [-1, 1]:
		MeshKit.box(stable, Vector3(0.04, 0.17, 0.32), Vector3(-0.17 + side * 0.356, 0.313, 0.095), "wood_light")
	for i in 15:
		var at := Vector3(-0.52 + 0.05 * i, 0.389 + 0.015 * sin(4.6 * i), 0.1)
		MeshKit.sphere(stable, 0.059, at, "gold" if i % 2 else "roof_thatch", Vector3(1, 0.6, 3.25)).rotation.y = 0.22 * cos(i)
	StaticBatch.bake_accessories(stable)
	_baby = _part(self, Vector3(-0.17, 0.45, 0.1))
	MeshKit.sphere(_baby, 0.125, Vector3(0.06, 0, 0), "white", Vector3(1.66, 0.92, 1))
	MeshKit.sphere(_baby, 0.129, Vector3(-0.195, 0.021, 0), "cloth_cream")
	MeshKit.sphere(_baby, 0.108, Vector3(-0.19, 0.059, 0.038), "skin_2", Vector3.ONE, 12, 7)
	MeshKit.sphere(_baby, 0.045, Vector3(-0.245, 0.141, 0.069), "hair_brown", Vector3(1.22, 0.52, 1))
	for side in [-1, 1]:
		var cheek := Vector3(-0.186 + side * 0.051, 0.1, 0.119)
		MeshKit.sphere(_baby, 0.019, cheek, "cheek")
		MeshKit.sphere(_baby, 0.017, Vector3(-0.19 + 0.035 * side, 0.125, 0.114), "hair_brown", Vector3(1.1, 0.34, 0.48))
		MeshKit.cylinder(_baby, 0.119, 0.119, 0.03, Vector3(0.057 + side * 0.043, 0, 0), "cloth_tan", 16).rotation.z = 1.27
	MeshKit.sphere(_baby, 0.012, Vector3(-0.19, 0.106, 0.13), "skin_1")
	for side in [-1, 1]:
		_rod(_baby, Vector3(-0.19, 0.089, 0.141), Vector3(-0.19 + side * 0.014, 0.094, 0.139), 0.003, "lips")
	StaticBatch.bake_accessories(_baby)
	_lamb = _part(self, Vector3(0.55, 0.23, 0.168))
	for i in 7:
		var a := TAU * i / 7
		MeshKit.sphere(_lamb, 0.114, Vector3(0.092 * cos(a), 0.017, 0.112 * sin(a)), "white")
	MeshKit.sphere(_lamb, 0.142, Vector3(0, 0.039, 0), "white")
	MeshKit.sphere(_lamb, 0.119, Vector3(-0.112, 0.128, 0.087), "hair_brown", Vector3(0.95, 1.14, 0.85))
	for side in [-1, 1]:
		var face := Vector3(-0.112, 0.128, 0.087)
		MeshKit.sphere(_lamb, 0.038, face + Vector3(side * 0.114, 0.055, 0), "hair_brown", Vector3(1.85, 0.77, 0.86)).rotation.z = side * 0.39
		MeshKit.sphere(_lamb, 0.014, face + Vector3(side * 0.046, 0.026, 0.091), "white")
		MeshKit.sphere(_lamb, 0.009, face + Vector3(side * 0.046, 0.026, 0.103), "dark")
		MeshKit.sphere(_lamb, 0.046, Vector3(side * 0.098, -0.104, 0.081), "hair_brown", Vector3(0.76, 1.44, 0.76))
	for i in 3:
		MeshKit.sphere(_lamb, 0.053, Vector3(-0.18 + i * 0.065, 0.24, 0.115), "white")
	StaticBatch.bake_accessories(_lamb)
	_star = _part(self, Vector3(0, 1.238, -0.035))
	_rod(_star, Vector3.ZERO, Vector3(0, -0.3, 0), 0.006, "gold")
	for i in 8:
		var a := TAU * i / 8
		var d := Vector3(sin(a), cos(a), 0)
		var r := 0.095 if i % 2 else 0.153
		MeshKit.cone(_star, 0.041, r, Vector3(0, -0.362, 0) + d * r * 0.55, "gold", 5).rotation.z = -a
	MeshKit.sphere(_star, 0.062, Vector3(0, -0.362, 0), "cloth_cream")
	StaticBatch.bake_accessories(_star)
	var material := (_star.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	material.set_shader_parameter("emission_color", Color(0.8, 0.39, 0.046))
	# Tiny wooden notes are already here before play. A fresh phrase rises
	# beside the star each time the child taps the cradle, star or lamb.
	for i in 3:
		var note := _part(self)
		var paint := "glass_gold" if i % 2 else "flower_yellow"
		MeshKit.sphere(note, 0.042, Vector3.ZERO, paint, Vector3(1.18, 0.78, 0.53)).rotation.z = 0.33
		_rod(note, Vector3(0.034, 0, 0), Vector3(0.034, 0.151, 0), 0.009, paint)
		_rod(note, Vector3(0.034, 0.145, 0), Vector3(0.09, 0.117, 0), 0.015, paint)
		StaticBatch.bake_accessories(note)
		_notes.append(note)


func _sleep(t: float, watching: bool) -> void:
	var singing := watching and played >= 0
	var nod := beat(0.8) * (1 - beat(0.96, 1.62)) if singing else 0.0
	if greeting:
		nod = greet_beat(0.78) * (1.0 - 0.56 * greet_beat(0.95, 1.62))
	if reduced and singing:
		nod = 1.0 if play_count % 2 else 0.5
	var age := greeting_age if greeting else play_age
	var swing := nod * (1.0 - greet_beat(0.88, 1.62))
	_star.rotation.z = 0.19 * sin(1.85 * t) + (0.51 * sin(age * 5) * swing if not reduced else 0.0)
	_star.rotation.y = 0.24 * sin(t * 2.7)
	_baby.scale.y = 1.0 + sin(t * 2.9) * 0.044
	_lamb.rotation.y = -0.14 - 0.47 * nod
	_lamb.rotation.z = 0.048 * cos(2 * t) + 0.37 * nod
	for i in _notes.size():
		var note := _notes[i]
		var amount := beat(1.95, i * 0.28) if singing else 0.0
		if greeting:
			amount = greet_beat(2.26, i * 0.31)
		if reduced and (singing or greeting):
			amount = 0.68 - 0.18 * i
		note.visible = amount > 0.01 and amount < 0.99
		if not note.visible:
			continue
		var side := -1.0 if (i + play_count) % 2 else 1.0
		var origin := _targets()[1 if greeting else played]
		var top := Vector3(side * (0.48 + 0.123 * i), 1.7 if greeting else 1.1, 0.18)
		note.position = origin.lerp(top, amount) + Vector3(0, 0.1, 0.21)
		note.rotation.z = 0.17 * side + 0.11 * cos(t * 4.2)
		note.scale = Vector3.ONE * maxf(0.02, sin(PI * amount))


func _garden() -> void:
	var hill := _part(self)
	# A low, mossy outcrop keeps the entrance above the meadow grass.
	MeshKit.cylinder(hill, 1.01, 1.16, 0.33, Vector3(0, -0.197, 0), "stone_dark", 16).scale.z = 0.78
	MeshKit.cylinder(hill, 0.99, 1.04, 0.084, Vector3(0, -0.038, 0), "grass", 16).scale.z = 0.78
	for i in 15:
		var a := TAU * i / 15
		var ledge := Vector3(0.992 * cos(a), -0.221, 0.748 * sin(a))
		MeshKit.sphere(hill, 0.15, ledge, "stone" if i % 3 else "grass_dark", Vector3(1.1, 1.0, 0.85), 6, 4)
	MeshKit.sphere(hill, 0.71, Vector3(-0.1, 0.02, -0.25), "stone_dark", Vector3(1.27, 1.05, 0.77), 12, 6)
	MeshKit.sphere(hill, 0.68, Vector3(-0.1, 0.16, -0.32), "grass", Vector3(1.32, 0.99, 0.78), 12, 6)
	# A deep inset entrance surrounded by a rough arch of individual stones.
	MeshKit.cylinder(hill, 0.28, 0.28, 0.042, Vector3(-0.15, 0.28, 0.31), "dark", 16).rotation.x = PI / 2
	MeshKit.box(hill, Vector3(0.54, 0.29, 0.059), Vector3(-0.15, 0.15, 0.30), "dark")
	for i in 11:
		var a := i * PI / 10
		var rock := Vector3(-0.15 + 0.355 * cos(a), 0.25 + 0.373 * sin(a), 0.25)
		var block := MeshKit.box(hill, Vector3(0.197, 0.128, 0.36 + 0.02 * sin(i)), rock, "stone" if i % 3 else "cobble")
		block.rotation.z = a + 0.042 * sin(i * 12.4)
	for side in [-1, 1]:
		MeshKit.box(hill, Vector3(0.214, 0.21, 0.354), Vector3(-0.15 + side * 0.361, 0.1, 0.25), "stone")
		MeshKit.sphere(hill, 0.262, Vector3(-0.15 + side * 0.59, 0.014, 0.16), "stone_dark", Vector3(1.18, 0.82, 1), 7, 4)
	for i in 3:
		MeshKit.sphere(hill, 0.146, Vector3(-0.15 + i * 0.033, 0.04 + i * 0.036, 0.399), "cloth_cream" if i == 1 else "white", Vector3(1.12, 0.21, 0.59))
	var stone := _part(hill, Vector3(0.503, 0.296, 0.379))
	stone.rotation = Vector3(-0.12, 0.07, 0)
	MeshKit.cylinder(stone, 0.322, 0.322, 0.204, Vector3.ZERO, "stone_dark", 16).rotation.x = PI / 2
	var face := MeshKit.cylinder(stone, 0.291, 0.322, 0.045, Vector3(0, 0, 0.122), "stone", 16)
	face.rotation.x = PI / 2
	face.material_override = Style.flat(Color("bea997"))
	for i in 11:
		var p := Vector3(0.69 * cos(i * 2.4) - 0.09, 0.52 + 0.24 * absf(sin(i * 2.4)), -0.12)
		MeshKit.sphere(hill, 0.143, p, "leaf" if i % 2 else "pine", Vector3(1.05, 0.8, 1))
		for j in 3:
			var sprig := p + Vector3(0.044 * (j - 1), 0.052 + 0.028 * (j % 2), 0.113)
			MeshKit.sphere(hill, 0.032, sprig, "flower_blue" if i % 3 else "flower_pink")
	for i in 5:
		var foot := Vector3([-0.82, -0.693, -0.49, 0.88, 0.675][i], 0.035, [0.28, 0.47, 0.565, 0.19, 0.509][i])
		var bud := foot + Vector3(-0.046, [0.39, 0.31, 0.215, 0.57, 0.208][i], 0.045)
		_rod(hill, foot, bud, 0.012, "pine")
		for side in [-1, 1]:
			var leaf := MeshKit.sphere(hill, 0.044, foot + Vector3(0.055 * side, 0.074, 0.034), "leaf_light", Vector3(1, 2.78, 0.54))
			leaf.rotation.z = -side * 0.68
		var lily := _part(self, bud)
		for j in 6:
			var a := TAU * j / 6
			var petal := MeshKit.sphere(lily, 0.041, Vector3(0.064 * sin(a), 0.046, 0.064 * cos(a)),
				"white" if j % 2 else "cloth_cream", Vector3(1, 0.55, 1.92))
			petal.rotation = Vector3(-0.64, a, 0)
		MeshKit.sphere(lily, 0.032, Vector3(0, 0.049, 0), "gold")
		StaticBatch.bake_accessories(lily)
		_lilies.append(lily)
	StaticBatch.bake_accessories(hill)
	_butterfly = _part(self)
	MeshKit.sphere(_butterfly, 0.014, Vector3.ZERO, "hair_brown", Vector3(1, 0.93, 3.7))
	for side in [-1, 1]:
		var wing := _part(_butterfly)
		for j in 2:
			var center := Vector3(side * (0.041 + j * 0.015), 0, -0.035 + j * 0.065)
			var size := 0.039 + j * 0.019
			MeshKit.sphere(wing, size, center, "enamel_dark", Vector3(1.24, 0.14, 0.93))
			MeshKit.sphere(wing, size * 0.8, center, "flower_blue", Vector3(1.27, 0.23, 0.91))
			MeshKit.sphere(wing, 0.013, center + Vector3(side * 0.023, 0.008, 0), "white")
		StaticBatch.bake_accessories(wing)
		_wings.append(wing)


func _bloom(t: float, watching: bool) -> void:
	for i in _lilies.size():
		var open := 1.0
		if watching:
			open = 1.0 if _opened & (1 << i) else 0.17
			if played == i:
				open = 0.17 + beat(0.68) * 1.08
		elif greeting:
			# The lilies unfurl in a wave, ending at the butterfly's perch.
			var order := i if i < 3 else 7 - i
			open = 1.0 - 0.62 * greet_beat(0.28) + 0.94 * greet_beat(0.73, 0.28 + 0.22 * order)
		var flower := _lilies[i]
		flower.rotation = Vector3(0.54, 0, 0.18 * sin(i * 2.4 + t))
		flower.scale = Vector3(0.28 + 0.72 * open, 1.28 - 0.28 * open, 0.28 + 0.72 * open)
	var x := -0.07 + 0.636 * sin(t * 0.92 - 1.44)
	_butterfly.position = Vector3(x, 0.585 + 0.375 * (1 - x * x * 1.66) + 0.039 * sin(5 * t), 0.46 + 0.087 * cos(1.87 * t))
	_butterfly.rotation = Vector3(0.76, 0.52 * cos(t), 0.13 * sin(t * 3.4))
	if watching and played >= 0:
		var flight := beat(1.28)
		var side := 1.0 if play_count % 2 else -1.0
		var perch := _lilies[played].position + Vector3(side * 0.061, 0.146 + 0.012 * sin(t * 3), 0.084)
		_butterfly.position = _from.lerp(perch, flight)
		_butterfly.position.y += sin(flight * PI) * 0.31
		_butterfly.rotation.y = -side * 0.39
	elif greeting:
		var flight := greet_beat(1.85, 0.21)
		_butterfly.position = _butterfly.position.lerp(_lilies[3].position + Vector3(-0.03, 0.151, 0.084), flight)
		_butterfly.position.y += 0.29 * sin(PI * flight)
	var flap := 0.68 + 0.58 * sin(t * 14.5)
	if watching and played >= 0:
		flap = lerpf(flap, 0.32 + 0.19 * sin(t * 3), beat(0.57, 1.05))
	elif greeting:
		flap = lerpf(flap, 0.32 + 0.19 * sin(t * 3), greet_beat(0.57, 1.65))
	_wings[0].rotation.z = -flap
	_wings[1].rotation.z = flap
