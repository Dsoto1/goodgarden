extends "res://scripts/world/story_discovery.gd"
## Five things to linger over on the grassy edges of the market. Each
## moving part is baked independently, like the pieces of a wooden toy.

const SPOTS := {
	"leaven": {"pos": Vector3(2.08, 0, -35.25), "prompt": "Play with the dough", "action": "Knead the dough", "tap_size": 0.45, "icon": "bread",
		"focus": Vector3(0, 0.97, 0), "camera": Vector3(1.81, 21, 8),
		"hint": "Find the blue bowl beside the bakery's bread table."},
	"five_thousand": {"pos": Vector3(10.12, 0, -19.55), "prompt": "Share the picnic", "action": "Offer a crumb", "tap_size": 0.46, "icon": "bird",
		"focus": Vector3(0, 0.28, 0), "camera": Vector3(1.94, 40, 5), "radius": 0.8,
		"lawn": Rect2(-1.03, -0.79, 2.06, 1.58),
		"hint": "Look for a picnic between the village well and the bridge."},
	"good_samaritan": {"pos": Vector3(14.75, 0, -26.28), "prompt": "Feed the donkey", "action": "Give a carrot", "tap_size": 0.51, "icon": "heart",
		"focus": Vector3(-0.06, 0.9, 0), "camera": Vector3(2.59, 13, -19), "radius": 0.78,
		"hint": "A little donkey is waiting beside the blue house in the village."},
	"jesus_and_children": {"pos": Vector3(9.8, 0, -35.4), "prompt": "Play with the merry-go-round", "action": "Spin the ride", "tap_size": 0.51, "icon": "music",
		"focus": Vector3(0, 0.96, 0), "camera": Vector3(2.37, 8, -9),
		"hint": "Find a merry-go-round by the cart near Mr. Amos's workshop."},
	"forgiving_father": {"pos": Vector3(-2.6, 0, -28.7), "prompt": "Visit the little house", "action": "Knock on the door", "tap_size": 0.52, "icon": "home",
		"focus": Vector3(0, 0.87, 0), "camera": Vector3(1.97, 14, -3),
		"hint": "Look for a tiny house beside the yellow house in the village."},
}

var _dough: Node3D
var _before_press := 0.0
var _bubbles: Array[Node3D] = []
var _robin: Node3D
var _hop_from: Vector3
var _crumb: Node3D
var _head: Node3D
var _tail: Node3D
var _carrot: Node3D
var _ears: Array[Node3D] = []
var _walker: Node3D
var _legs: Array[Node3D] = []
var _sprig: Node3D
var _alongside := false
var _walk_time := 0.0
var _stride := 0.0
var _roundabout: Node3D
var _wreath: Node3D
var _spin_from := 0.0
var _spin_to := 0.0
var _doors: Array[Node3D] = []
var _father: Node3D
var _son: Node3D
var _lamplight: Node3D
var _garlands: Array[Node3D] = []


func _build() -> void:
	match story:
		"leaven": _bowl()
		"five_thousand": _picnic()
		"good_samaritan":
			_donkey()
			Days.day_started.connect(_show_cutting)
			WorldState.fact_changed.connect(_cutting_changed)
			_show_cutting(Days.current_day)
		"jesus_and_children": _carousel()
		"forgiving_father": _house()


func _targets() -> Array[Vector3]:
	match story:
		"leaven":
			return [Vector3(-0.24, 1.09, 0), Vector3(0.24, 1.09, 0)]
		"five_thousand":
			return [Vector3(-0.3, 0.41, 0), _robin.position, Vector3(0.43, 0.24, 0.22)]
		"good_samaritan":
			return [_head.transform * Vector3(-0.29, 0.32, 0.09), _muzzle(),
				Vector3(0.17, 0.86, 0.18), Vector3(-0.77, 0.33, 0.4)]
		"jesus_and_children":
			return [Vector3(-0.36, 0.68, 0), Vector3(0.36, 0.68, 0),
				Vector3(-0.36, 1.33, 0), Vector3(0.36, 1.33, 0)]
		"forgiving_father":
			return [Vector3(0.23, 0.95, 0.07), _son.position + Vector3.UP * 0.26]
	return []


func _play(index: int) -> void:
	match story:
		"leaven":
			_before_press = _dough.scale.y
			_echo("dough_rises")
		"five_thousand":
			_hop_from = _robin.position
			_echo("birds_peck" if play_count % 2 else "dawn")
		"good_samaritan":
			_echo("seed_scatter")
		"jesus_and_children":
			# Push either side of the wheel. A new push starts where the last
			# one left off, with a different child coming round to the front.
			_spin_from = fposmod(_roundabout.rotation.y, TAU)
			var step := TAU / 5
			var direction := 1 if index % 2 == 0 else -1
			_spin_to = snappedf(_spin_from, step) + direction * (TAU + step)
			_echo("feast_lanterns" if play_count % 2 else "bless_children")
		"forgiving_father":
			_echo("open_door")


func _choice() -> int:
	# The button kneads alternate sides just as two small hands might.
	return play_count % 2 if story == "leaven" else 0


func _drag(point: Vector2) -> void:
	# A finger crossing the bowl can knead back and forth. Leave a little
	# room in the middle so a wobbly hand makes just one press.
	if story != "leaven" or played < 0:
		return
	var side := _target_at(point)
	if side < 0 or side == played:
		return
	var centre := world.rig.camera.unproject_position(to_global(Vector3(0, 1.09, 0)))
	if absf(point.x - centre.x) > 24:
		_act(side)


func _animate(t: float, watching: bool) -> void:
	var active := watching and play_count > 0
	match story:
		"leaven": _knead(t, active)
		"five_thousand": _share(t, active)
		"good_samaritan":
			_nibble(t, active)
			_stroll(t, watching)
		"jesus_and_children":
			_roundabout.rotation.y = lerpf(_spin_from, _spin_to, beat(3.2)) if active else t * 0.26
			_wreath.visible = greeting
			if greeting:
				# One extra turn as the canopy bursts into flower.
				_roundabout.rotation.y += TAU * greet_beat(2.5)
				_wreath.scale.y = maxf(0.01, greet_beat(0.64))
		"forgiving_father": _welcome(t, active)


## Press one side of the dough, then let it rise through a little puff of bubbles.
func _knead(t: float, active: bool) -> void:
	var height := 1.09 + sin(t * 1.5) * 0.085
	var press := 0.0
	if greeting:
		var rise := greet_beat(1.24)
		height += 0.47 * rise + 0.31 * sin(PI * rise)
	if active:
		press = beat(0.13) - beat(1.94, 0.23)
		height = lerpf(_before_press, 0.38, beat(0.13)) + 0.89 * beat(1.94, 0.23)
		if reduced:
			height = 0.38 if play_count % 2 else 1.27
			press = 1.0 if play_count % 2 else 0.0
	_dough.scale.y = height
	_dough.rotation.z = press * (0.074 if played == 0 else -0.074)
	for i in _bubbles.size():
		var phase := fposmod(t * 0.49 + i * 0.31, 1.0)
		if active and not reduced:
			var age := maxf(play_age - i * 0.115, 0.0)
			phase = smoothstep(0, 0.81, age) if age < 0.81 else fposmod((age - 0.81) * 0.49, 1.0)
		var bubble := _bubbles[i]
		bubble.position.y = 1.02 + 0.265 * height + phase * (0.54 if greeting else 0.32)
		var size := 1.2 if active else 0.56
		bubble.scale = Vector3.ONE * (0.01 + sin(phase * PI) * (1.95 if greeting else size))


## Each crumb takes a short arc over the blanket. The robin hops to it,
## pecks, then lifts its beak with the crumb still held there.
func _share(t: float, active: bool) -> void:
	_crumb.visible = greeting or (active and (reduced or play_age < 1.78))
	_robin.rotation.y = 0
	if greeting:
		# Bring a crumb to the highest point on the basket handle.
		var hop := greet_beat(0.93)
		_robin.position = Vector3(0.74, 0.18, -0.36).lerp(Vector3(-0.291, 0.816, -0.26), hop)
		_robin.position.y += 0.49 * sin(PI * hop)
		_robin.rotation.y = 0.86 * hop
		_robin.rotation.z = -0.29 * sin(PI * hop) + 0.066 * sin(4.1 * t)
		_crumb.position = _robin.transform * Vector3(-0.289, 0.134, 0)
		return
	if not active:
		_robin.position = Vector3(0.74, 0.18, -0.36)
		_robin.rotation.z = 0.2 * pow(maxf(sin(4.1 * t), 0.0), 4)
		return
	var perch := Vector3(0.515, 0.18, -0.177) if play_count % 2 else Vector3(0.696, 0.18, -0.421)
	var walk := beat(0.72, 0.17)
	var peck := beat(0.21, 0.87) - beat(0.28, 1.12)
	_robin.position = _hop_from.lerp(perch, walk) + Vector3.UP * (0.128 * absf(sin(TAU * walk)))
	_robin.rotation.z = 0.65 * peck + 0.05 * sin(4.1 * t)
	if reduced or play_age >= 1.08:
		_crumb.position = _robin.transform * Vector3(-0.289, 0.134, 0)
	else:
		var flight := beat(0.62)
		_crumb.position = Vector3(-0.31, 0.54, 0.1).lerp(perch + Vector3(-0.309, -0.058, 0), flight)
		_crumb.position.y += sin(PI * flight) * 0.22


func _muzzle() -> Vector3:
	return _head.transform * Vector3(-0.467, 0.061, 0.303)


## A fed donkey walks a few steps with the child on the way to the well.
## Keep to the grassy strip between the stalls and Mrs. Ruth's pantry.
const TO_WELL := Vector3(-0.6, 0, 0.8)


func _cutting_changed(key: String, _value: Variant) -> void:
	if key == "kindness.cutting_day":
		_show_cutting(Days.current_day)


func _show_cutting(day: int) -> void:
	var shared := int(WorldState.get_fact("kindness.cutting_day", 0))
	_sprig.visible = shared > 0 and day >= shared + 2


func _stroll(t: float, watching: bool) -> void:
	var delta := maxf(t - _walk_time, 0)
	_walk_time = t
	var child := to_local(world.player.global_position) * Vector3(1, 0, 1)
	_alongside = greeting and (_alongside or child.length() < 2.15)
	var ahead := child.dot(TO_WELL)
	var goal := 0.0
	if _alongside and absf(child.cross(TO_WELL).y) < 2.1:
		goal = clampf(ahead - 1.35, 0, 2.32)
	var here := spot.position.length()
	var facing := 0.0
	if goal > 0.001 or here > 0.001:
		facing = atan2(TO_WELL.z, -TO_WELL.x)
		if goal < here - 0.001:
			facing -= PI
	_walker.rotation.y = rotate_toward(_walker.rotation.y, facing, 5.2 * delta)
	# Turn before coming home so the hooves never slide backwards.
	var forward := maxf(0, cos(facing - _walker.rotation.y))
	var travel := move_toward(here, goal, 2.25 * delta * forward)
	var step := absf(travel - here)
	if watching or reduced or (not greeting and not _near.inside):
		travel = 0
		step = 0
		_walker.rotation.y = 0
	spot.position = TO_WELL * travel
	_stride += step * 5.6
	var walking := minf(1.0, step / maxf(0.001, delta * 1.65))
	_walker.position = spot.position + Vector3.UP * absf(sin(_stride)) * 0.032 * walking
	for i in _legs.size():
		_legs[i].rotation.z = (0.34 if i in [0, 3] else -0.34) * sin(_stride) * walking


func _nibble(t: float, active: bool) -> void:
	var dip := 0.0
	var bite := 0.0
	var perk := greet_beat(0.52)
	_head.rotation.y = 0.48 * perk
	if greeting:
		# Two eager nods, then ears up in case there's another carrot.
		dip = 0.62 * absf(sin(TAU * greet_beat(1.48, 0.17))) - 0.19 * perk
	_carrot.visible = active and (reduced or play_age < 2.6)
	if active:
		dip = beat(0.49) - beat(0.61, 0.57)
		for i in 3:
			var chew := beat(0.24, 1.11 + 0.47 * i)
			dip += sin(PI * chew) * 0.16
			bite += chew / 3.0
		if reduced:
			dip = 0.71 if play_count % 2 else 0.13
			bite = 0.0 if play_count % 2 else 0.48
	_head.rotation.z = 0.07 * sin(1.8 * t) + dip * 0.79
	_tail.rotation.x = 0.44 * sin(t * 2.3) + 0.46 * dip
	for i in 2:
		_ears[i].rotation.x = (i * 2 - 1) * (0.31 + 0.16 * sin(4.4 * t + i) - 0.24 * perk) + dip * 0.17
	if _carrot.visible:
		_carrot.position = Vector3(-0.98, 0.48, 0.48).lerp(_muzzle(), beat(0.48))
		_carrot.scale = Vector3.ONE * maxf(0.01, 1.0 - bite)
		_carrot.rotation.z = PI * 0.5 + 0.4 * dip


func _welcome(t: float, active: bool) -> void:
	var open := beat(0.83, 0.08) if active else greet_beat(0.64)
	var meet := beat(1.73, 0.78) if active else greet_beat(1.1, 0.54)
	_lamplight.visible = active or greeting
	for i in _garlands.size():
		_garlands[i].visible = i == play_count % 2 and open > 0.01
		_garlands[i].scale.y = maxf(0.01, open)
	for i in 2:
		_doors[i].rotation.y = (i * 2 - 1) * open * (2.98 if i == 0 else 2.02)
	_father.position = Vector3(0.332 - meet * 0.144, 0.529 + 0.032 * absf(sin(meet * PI * 5)), -0.195 + meet * 0.49)
	_son.position.x = -0.49 + meet * 0.342
	_father.rotation.z = 0.16 * meet + 0.022 * sin(t * 2)
	_son.rotation.z = -0.095 * meet - 0.038 * sin(t * 2.4)


func _part(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func _oval(parent: Node3D, at: Vector3, radii: Vector3, colour: String) -> MeshInstance3D:
	return MeshKit.sphere(parent, 1.0, at, colour, radii, 10, 5)


func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, colour: String) -> void:
	var v := b - a
	var bar := MeshKit.cylinder(parent, radius, radius, v.length(), (a + b) / 2, colour, 7)
	bar.quaternion = Quaternion(Vector3.UP, v.normalized())


func _flower(parent: Node3D, at: Vector3, radius: float, colour: String) -> void:
	for k in 5:
		var p := at + Vector3.UP.rotated(Vector3.BACK, k * TAU / 5) * radius * 0.61
		_oval(parent, p, Vector3(0.4, 0.4, 0.28) * radius, colour)
	_oval(parent, at + Vector3.BACK * radius * 0.2, Vector3(0.4, 0.4, 0.27) * radius, "flower_yellow")


## Painted earthenware, a spoon and three ears of wheat. The bright bubbles
## follow the crown of the dough as it swells over the rim.
func _bowl() -> void:
	var stand := _part(self)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.22, 0.22]:
			_rod(stand, Vector3(x * 1.15, 0, z * 1.12), Vector3(x, 0.49, z), 0.055, "wood_dark")
	MeshKit.box(stand, Vector3(1.3, 0.09, 0.83), Vector3(0, 0.51, 0), "wood")
	MeshKit.box(stand, Vector3(0.39, 0.02, 0.85), Vector3(-0.401, 0.56, 0), "cloth_red")
	MeshKit.box(stand, Vector3(0.39, 0.27, 0.022), Vector3(-0.401, 0.433, 0.424), "cloth_red")
	for y: float in [0.34, 0.38]:
		MeshKit.box(stand, Vector3(0.391, 0.017, 0.028), Vector3(-0.401, y, 0.424), "cloth_cream")
	MeshKit.cylinder(stand, 0.44, 0.245, 0.375, Vector3(0, 0.76, 0), "enamel_dark", 20)
	MeshKit.cylinder(stand, 0.44, 0.43, 0.043, Vector3(0, 0.906, 0), "enamel", 20)
	MeshKit.cylinder(stand, 0.469, 0.469, 0.049, Vector3(0, 0.95, 0), "cloth_gold", 20)
	for i in 9:
		var rosette := _part(stand)
		rosette.rotation.y = TAU * i / 9
		var enamel := _part(rosette, Vector3(0, 0.77, 0.352))
		enamel.rotation.x = 0.47
		_flower(enamel, Vector3.ZERO, 0.093, "white")
	for i in 3:
		var tip := Vector3(-0.56 - 0.093 * i, 1.16 + 0.16 * (i % 2), -0.24 + 0.066 * i)
		_rod(stand, Vector3(-0.38, 0.57, -0.23), tip, 0.013, "roof_thatch")
		for j in 6:
			var point := tip + Vector3(-0.04 * (j % 2), -0.036 * j, 0)
			_oval(stand, point, Vector3(0.03, 0.063, 0.025), "gold").rotation.z = -0.48 if j % 2 == 0 else 0.68
	_rod(stand, Vector3(0.28, 0.86, -0.12), Vector3(0.63, 1.38, -0.24), 0.03, "wood_dark")
	_oval(stand, Vector3(0.642, 1.39, -0.24), Vector3(0.065, 0.093, 0.036), "wood_light").rotation.z = -0.56
	StaticBatch.bake_accessories(stand)
	_dough = _part(self, Vector3(0, 0.945, 0))
	# Only the crown rises. Keep the underside inside the narrow bowl.
	var dough := _oval(_dough, Vector3.ZERO, Vector3(0.434, 0.315, 0.434), "cloth_tan")
	var crown := dough.mesh.duplicate() as SphereMesh
	crown.is_hemisphere = true
	crown.height = 1.0
	crown.radial_segments = 20
	dough.mesh = crown
	for i in 15:
		var a := i * 2.4
		var r := 0.12 + i * 0.016
		var p := Vector3(r * sin(a), sqrt(1.0 - r * r / 0.188) * 0.307, r * cos(a))
		_oval(_dough, p, Vector3(1, 0.59, 1) * (0.038 + 0.009 * (i % 3)), "dough" if i % 2 else "cloth_tan")
	StaticBatch.bake_accessories(_dough)
	for i in 3:
		var bead := _part(self, Vector3(-0.19 + i * 0.188, 0, 0.062 * (i % 2)))
		_oval(bead, Vector3.ZERO, Vector3.ONE * 0.047, "gold")
		_oval(bead, Vector3(-0.013, 0.022, 0.035), Vector3.ONE * 0.014, "white")
		StaticBatch.bake_accessories(bead)
		_bubbles.append(bead)


## The boy's five loaves and two small fish, with a robin looking for crumbs.
func _picnic() -> void:
	var mat := _part(self)
	MeshKit.box(mat, Vector3(1.8, 0.065, 1.29), Vector3(0, 0.061, 0), "cloth_red")
	for side: float in [-1.0, 1.0]:
		for d: float in [0.05, 0.113]:
			MeshKit.box(mat, Vector3(1.8, 0.009, 0.029), Vector3(0, 0.095, side * (0.645 - d)), "cloth_cream")
			MeshKit.box(mat, Vector3(0.029, 0.012, 1.29), Vector3(side * (0.9 - d), 0.095, 0), "cloth_cream")
	for i in 18:
		MeshKit.box(mat, Vector3(0.028, 0.018, 0.085), Vector3(i * 0.1 - 0.85, 0.07, 0.67), "dough")
	var basket := _part(mat, Vector3(-0.291, 0.1, -0.066))
	MeshKit.cylinder(basket, 0.464, 0.367, 0.229, Vector3.UP * 0.114, "bread", 18)
	for i in 4:
		MeshKit.cylinder(basket, 0.39 + i * 0.03, 0.39 + i * 0.03, 0.025, Vector3.UP * (0.029 + 0.063 * i), "roof_thatch", 18)
	for i in 18:
		var side := Vector3.BACK.rotated(Vector3.UP, i * TAU / 18)
		_rod(basket, side * 0.36, side * 0.465 + Vector3.UP * 0.232, 0.014, "wood_light")
	for i in 12:
		var a := i * PI / 12
		var b := (i + 1) * PI / 12
		_rod(basket, Vector3(cos(a), sin(a), -0.48) * 0.404 + Vector3.UP * 0.212, Vector3(cos(b), sin(b), -0.48) * 0.404 + Vector3.UP * 0.212, 0.023, "wood")
	for i in 5:
		var roll := _part(basket, Vector3((i % 3 - 1) * 0.253 if i < 3 else (i - 3.5) * 0.304, 0.27 if i < 3 else 0.34, 0.124 if i < 3 else -0.144))
		roll.rotation.y = 0.22 * sin(i * 2.6)
		_oval(roll, Vector3.ZERO, Vector3(0.137, 0.121, 0.178), "bread")
		for z: float in [-0.059, 0, 0.059]:
			_oval(roll, Vector3(0, 0.11 - absf(z) * 0.1, z), Vector3(0.083, 0.021, 0.019), "dough").rotation.y = 0.26
	var plate := _part(mat, Vector3(0.434, 0.1, 0.239))
	MeshKit.cylinder(plate, 0.313, 0.236, 0.069, Vector3.UP * 0.034, "enamel_dark", 16)
	MeshKit.cylinder(plate, 0.281, 0.281, 0.019, Vector3.UP * 0.069, "cloth_cream", 16)
	for z: float in [-0.092, 0.092]:
		var fish := _part(plate, Vector3(-0.023, 0.123, z))
		fish.rotation.y = 0.07
		_oval(fish, Vector3.ZERO, Vector3(0.178, 0.051, 0.072), "enamel")
		for side: float in [-1.0, 1.0]:
			_oval(fish, Vector3(0.176, 0, side * 0.029), Vector3(0.069, 0.025, 0.026), "felt_blue").rotation.y = -side * 0.66
		_oval(fish, Vector3(-0.096, 0.041, 0), Vector3.ONE * 0.017, "dark")
		for i in 3:
			_oval(fish, Vector3(i * 0.044, 0.046, 0.018), Vector3(0.012, 0.007, 0.023), "white")
	for i in 5:
		_oval(mat, Vector3(0.26 + i * 0.069, 0.11, -0.072 - (i % 2) * 0.072), Vector3.ONE * 0.021, "dough")
	StaticBatch.bake_accessories(mat)
	_robin = _part(self)
	_oval(_robin, Vector3(0, 0.059, 0), Vector3(0.16, 0.125, 0.104), "wood_dark")
	_oval(_robin, Vector3(-0.118, 0.151, 0), Vector3.ONE * 0.102, "hair_brown")
	_oval(_robin, Vector3(-0.119, 0.068, 0.035), Vector3(0.086, 0.095, 0.071), "roof_red")
	_oval(_robin, Vector3(0.163, 0.108, 0), Vector3(0.13, 0.029, 0.056), "dark").rotation.z = 0.4
	MeshKit.cone(_robin, 0.035, 0.089, Vector3(-0.237, 0.135, 0), "gold", 6).rotation.z = PI / 2
	for side: float in [-1, 1]:
		_oval(_robin, Vector3(-0.159, 0.19, 0.082 * side), Vector3.ONE * 0.017, "dark")
		_oval(_robin, Vector3(-0.166, 0.196, 0.095 * side), Vector3.ONE * 0.006, "white")
		_oval(_robin, Vector3(0.049, 0.082, 0.077 * side), Vector3(0.114, 0.067, 0.041), "wood_light")
		_rod(_robin, Vector3(0, -0.08, 0.03 * side), Vector3(0, 0, 0.03 * side), 0.014, "wood_dark")
	StaticBatch.bake_accessories(_robin)
	_crumb = _part(self)
	_oval(_crumb, Vector3.ZERO, Vector3(0.058, 0.045, 0.052), "bread")
	_oval(_crumb, Vector3(-0.021, 0.008, 0.013), Vector3(0.047, 0.037, 0.051), "dough")
	StaticBatch.bake_accessories(_crumb)


## The Samaritan's gentle animal. The oil flask and clean rolled bandages
## travel in a leather bag on the near side of the saddle blanket.
func _donkey() -> void:
	_walker = _part(self)
	var body := _part(_walker)
	_oval(body, Vector3(0.04, 0.8, 0), Vector3(0.635, 0.367, 0.33), "stone_dark")
	_oval(body, Vector3(0.041, 0.663, 0), Vector3(0.536, 0.239, 0.296), "hair_grey")
	for side: float in [-1, 1]:
		for end: float in [-1, 1]:
			var leg := _part(_walker, Vector3(0.414 * side + 0.04, 0.665, end * 0.172))
			var p := Vector3.DOWN * 0.665
			var hock := p + Vector3(side * 0.039, 0.342, 0)
			_oval(leg, Vector3.ZERO, Vector3(0.185, 0.329, 0.141), "stone_dark")
			_rod(leg, p + Vector3.UP * 0.554, hock, 0.099, "stone_dark")
			_rod(leg, hock, p + Vector3.UP * 0.096, 0.077, "hair_grey")
			MeshKit.cylinder(leg, 0.084, 0.113, 0.137, p + Vector3(-0.014, 0.093, 0), "dark", 9)
			StaticBatch.bake_accessories(leg)
			_legs.append(leg)
	# Woven blue saddle blanket, striped hem and brass buckle.
	_oval(body, Vector3(0.085, 0.814, 0), Vector3(0.406, 0.391, 0.359), "felt_blue")
	_oval(body, Vector3(0.115, 1.138, 0), Vector3(0.335, 0.127, 0.278), "leather")
	MeshKit.box(body, Vector3(0.623, 0.348, 0.075), Vector3(0.09, 0.854, 0.325), "enamel_dark")
	for x: float in [-0.183, 0.361]:
		MeshKit.box(body, Vector3(0.035, 0.352, 0.084), Vector3(x, 0.854, 0.325), "gold")
	var bag := Vector3(0.095, 0.83, 0.409)
	_oval(body, bag, Vector3(0.253, 0.22, 0.144), "wood")
	MeshKit.box(body, Vector3(0.455, 0.171, 0.16), bag + Vector3(0, 0.047, 0.06), "cloth_brown")
	MeshKit.box(body, Vector3(0.085, 0.166, 0.036), bag + Vector3(0, 0.035, 0.151), "leather")
	_oval(body, bag + Vector3(0, 0, 0.17), Vector3.ONE * 0.033, "gold")
	_oval(body, bag + Vector3(0.114, 0.186, 0), Vector3(0.096, 0.119, 0.086), "enamel")
	MeshKit.cylinder(body, 0.044, 0.045, 0.072, bag + Vector3(0.114, 0.302, 0), "enamel_dark")
	MeshKit.cylinder(body, 0.036, 0.031, 0.041, bag + Vector3(0.114, 0.352, 0), "wood_light")
	for y: float in [0.164, 0.239]:
		var roll := bag + Vector3(-0.096, y, 0)
		MeshKit.cylinder(body, 0.054, 0.054, 0.203, roll, "white", 10).rotation.z = PI / 2
		MeshKit.cylinder(body, 0.056, 0.056, 0.041, roll, "dough", 10).rotation.z = PI / 2
	StaticBatch.bake_accessories(body)
	_sprig = preload("res://scripts/world/discoveries/blue_flowers.gd").cutting()
	_sprig.position = bag + Vector3(0.1, 0.112, 0.107)
	_sprig.rotation.z = -0.44
	_walker.add_child(_sprig)
	# The posy stays by the blue house while the donkey walks.
	var posy := _part(self)
	for i in 3:
		var p := Vector3(-0.86 + i * 0.091, 0.31 + (i % 2) * 0.084, 0.406)
		_rod(posy, Vector3(-0.765, 0, 0.395), p, 0.014, "pine")
		_oval(posy, p - Vector3.UP * 0.152, Vector3(0.091, 0.041, 0.046), "leaf").rotation.z = i - 1
		_flower(posy, p, 0.071, "flower_pink" if i == 1 else "white")
	StaticBatch.bake_accessories(posy)
	_tail = _part(_walker, Vector3(0.613, 0.934, 0))
	_rod(_tail, Vector3.ZERO, Vector3(0.19, -0.43, 0), 0.043, "stone_dark")
	_oval(_tail, Vector3(0.197, -0.438, 0), Vector3(0.078, 0.143, 0.071), "dark").rotation.z = 0.3
	StaticBatch.bake_accessories(_tail)
	_head = _part(_walker, Vector3(-0.33, 0.937, 0))
	_oval(_head, Vector3(-0.065, 0.152, 0.011), Vector3(0.214, 0.367, 0.21), "stone_dark").rotation.z = 0.54
	for i in 5:
		_oval(_head, Vector3(0.08 - i * 0.043, 0.21 + i * 0.069, -0.058), Vector3(0.088, 0.113, 0.114), "dark")
	var head := _part(_head, Vector3(-0.259, 0.339, 0.072))
	head.rotation.y = 0.749
	_oval(head, Vector3.ZERO, Vector3(0.245, 0.261, 0.233), "stone")
	_oval(head, Vector3(-0.159, -0.073, 0), Vector3(0.161, 0.205, 0.112), "hair_grey")
	_oval(head, Vector3(-0.216, -0.177, 0), Vector3(0.178, 0.149, 0.196), "cloth_cream")
	_oval(head, Vector3(-0.092, 0.2, 0), Vector3(0.134, 0.081, 0.147), "dark")
	for side: float in [-1, 1]:
		_oval(head, Vector3(-0.359, -0.145, side * 0.09), Vector3(0.027, 0.043, 0.04), "hair_brown")
		_oval(head, Vector3(-0.132, 0.054, side * 0.174), Vector3(0.073, 0.093, 0.067), "cloth_cream")
		_oval(head, Vector3(-0.153, 0.06, side * 0.192), Vector3(0.058, 0.077, 0.053), "dark")
		_oval(head, Vector3(-0.192, 0.093, side * 0.221), Vector3.ONE * 0.017, "white")
		_rod(head, Vector3(0.071, 0.217, side * 0.124), Vector3(-0.018, -0.086, side * 0.222), 0.022, "leather")
		_oval(head, Vector3(-0.018, -0.086, side * 0.224), Vector3.ONE * 0.037, "gold")
	StaticBatch.bake_accessories(_head)
	for side: float in [-1, 1]:
		var ear := _part(_head, Vector3(-0.266 + side * 0.064, 0.497, 0.081 + side * 0.091))
		ear.rotation.z = -0.21
		_oval(ear, Vector3(0, 0.171, 0), Vector3(0.087, 0.24, 0.092), "stone_dark")
		_oval(ear, Vector3(-0.056, 0.187, 0.047), Vector3(0.054, 0.181, 0.046), "cheek")
		StaticBatch.bake_accessories(ear)
		_ears.append(ear)
	# The carrot's narrow end rests at the donkey's lips.
	_carrot = _part(self)
	var root := MeshKit.cylinder(_carrot, 0.08, 0.017, 0.318, Vector3.UP * 0.15, "bread", 10)
	root.material_override = Style.flat(Color("ed782f"))
	_oval(_carrot, Vector3.UP * 0.31, Vector3(0.081, 0.038, 0.081), "bread").material_override = root.material_override
	for side in [-1, 0, 1]:
		var p := Vector3(side * 0.044, 0.387, 0.034)
		_oval(_carrot, p, Vector3(0.035, 0.106, 0.044), "leaf" if side else "leaf_light").rotation.z = -side * 0.56
	StaticBatch.bake_accessories(_carrot)


## Painted wooden figures. The arms meet at the edge of the little circle.
func _figure(holder: Node3D, robe: String, skin: String, hair: String, style: int) -> void:
	MeshKit.cylinder(holder, 0.078, 0.104, 0.23, Vector3.UP * 0.174, robe, 12)
	MeshKit.cylinder(holder, 0.103, 0.108, 0.029, Vector3.UP * 0.082, "cloth_gold", 12)
	for side: float in [-1, 1]:
		_oval(holder, Vector3(side * 0.052, 0.038, 0.02), Vector3(0.042, 0.042, 0.064), "shoe")
		_oval(holder, Vector3(side * 0.046, 0.391, 0.107), Vector3(0.013, 0.021, 0.011), "dark")
		_oval(holder, Vector3(side * 0.073, 0.358, 0.091), Vector3(0.019, 0.011, 0.008), "cheek")
		if style < 3:
			var hand := Vector3(side * 0.202, 0.287, -0.121)
			_rod(holder, Vector3(side * 0.057, 0.241, 0), hand, 0.037, robe)
			_oval(holder, hand, Vector3.ONE * 0.043, skin)
		else:
			var hand := Vector3(side * 0.101, 0.219 if style == 3 else 0.254, 0.182)
			_rod(holder, Vector3(side * 0.064, 0.23, 0), hand, 0.037, robe)
			_oval(holder, hand, Vector3.ONE * 0.041, skin)
	_oval(holder, Vector3.UP * 0.392, Vector3.ONE * 0.12, skin)
	_oval(holder, Vector3(0, 0.453, -0.024), Vector3(0.135, 0.091, 0.132), hair)
	for i in 3:
		_oval(holder, Vector3((i - 1) * 0.071, 0.473 + 0.022 * sin(i * 4.0), 0.063), Vector3.ONE * 0.053, hair)
	if style == 1:
		for side: float in [-1, 1]:
			_oval(holder, Vector3(side * 0.133, 0.455, -0.042), Vector3.ONE * 0.077, hair)
	elif style == 2:
		_oval(holder, Vector3(0, 0.545, -0.077), Vector3.ONE * 0.079, hair)
		_flower(holder, Vector3(0.097, 0.485, 0.107), 0.047, "flower_white")
	elif style == 3:
		_oval(holder, Vector3(0, 0.328, 0.054), Vector3(0.115, 0.097, 0.086), hair)
	var smile := Vector3(0, 0.337, 0.113 if style != 3 else 0.141)
	for side: float in [-1, 1]:
		_rod(holder, smile, smile + Vector3(0.023 * side, 0.012, -0.001), 0.007, "hair_brown")


func _carousel() -> void:
	var stand := _part(self)
	for ring: Array in [[0.55, 0.075, 0.15, "wood_dark"], [0.473, 0.151, 0.088, "gold"], [0.43, 0.23, 0.17, "enamel_dark"]]:
		MeshKit.cylinder(stand, ring[0], ring[0], ring[2], Vector3.UP * ring[1], ring[3], 20)
	MeshKit.cylinder(stand, 0.069, 0.074, 1.32, Vector3.UP * 0.913, "wood", 14)
	for i in 8:
		var flower := _part(stand)
		flower.rotation.y = i * TAU / 8
		_flower(flower, Vector3(0, 0.24, 0.433), 0.068, "white")
	StaticBatch.bake_accessories(stand)
	_roundabout = _part(self)
	MeshKit.cylinder(_roundabout, 0.605, 0.617, 0.084, Vector3.UP * 0.346, "wood_light", 24)
	MeshKit.cylinder(_roundabout, 0.617, 0.617, 0.031, Vector3.UP * 0.344, "cloth_red", 24)
	for i in 5:
		var angle := i * TAU / 5
		var child := _part(_roundabout, Vector3.BACK.rotated(Vector3.UP, angle) * 0.361 + Vector3.UP * 0.387)
		child.rotation.y = angle
		_figure(child, ["cloth_blue", "cloth_red", "cloth_purple", "pine", "gold"][i], ["skin_3", "skin_1", "skin_2", "skin_4", "skin_2"][i], ["hair_dark", "hair_blond", "hair_brown", "dark", "hair_red"][i], i % 3)
	# A scalloped canopy with alternating cream and red wedges.
	for i in 12:
		var wedge := _part(_roundabout)
		wedge.rotation.y = i * TAU / 12
		var cloth := "cloth_cream" if i % 2 else "awning_red"
		var panel := MeshKit.roof(wedge, 0.364, 0.755, 0.05, Vector3(0, 1.436, 0.325), cloth)
		panel.rotation.x = -1.04
		_oval(wedge, Vector3(0, 1.235, 0.655), Vector3(0.188, 0.12, 0.052), cloth)
		_oval(wedge, Vector3(0, 1.184, 0.702), Vector3.ONE * 0.034, "gold")
	MeshKit.cylinder(_roundabout, 0.024, 0.024, 0.252, Vector3.UP * 1.722, "wood_dark")
	MeshKit.sphere(_roundabout, 0.09, Vector3.UP * 1.65, "gold")
	MeshKit.roof(_roundabout, 0.164, 0.293, 0.028, Vector3(0.149, 1.785, 0), "enamel").rotation.z = -PI / 2
	StaticBatch.bake_accessories(_roundabout)
	_wreath = _part(_roundabout, Vector3.UP * 1.24)
	for i in 12:
		var flower := _part(_wreath)
		flower.rotation.y = i * TAU / 12
		_flower(flower, Vector3(0, 0, 0.713), 0.096, "flower_pink" if i % 2 else "flower_yellow")
	StaticBatch.bake_accessories(_wreath)


## An open-fronted clockwork house. The traveller moves along the rail
## while the two shutters swing open and the father comes out to meet him.
func _house() -> void:
	var stage := _part(self)
	for x: float in [-0.535, 0.535]:
		MeshKit.box(stage, Vector3(0.113, 0.494, 0.423), Vector3(x, 0.249, 0), "wood_dark")
	MeshKit.box(stage, Vector3(1.494, 0.162, 0.936), Vector3(0, 0.448, 0), "wood")
	MeshKit.box(stage, Vector3(1.5, 0.044, 0.94), Vector3(0, 0.465, 0), "gold")
	MeshKit.box(stage, Vector3(1.253, 0.022, 0.059), Vector3(0, 0.531, 0.305), "leather")
	MeshKit.box(stage, Vector3(0.885, 0.72, 0.086), Vector3(0.233, 0.888, -0.419), "plaster_warm")
	for x: float in [-0.157, 0.625]:
		MeshKit.box(stage, Vector3(0.087, 0.689, 0.456), Vector3(x, 0.874, -0.19), "wood_light")
	MeshKit.roof(stage, 1.062, 0.34, 0.672, Vector3(0.233, 1.396, -0.197), "roof_red")
	MeshKit.roof(stage, 0.844, 0.277, 0.026, Vector3(0.233, 1.369, 0.148), "plaster_warm")
	_oval(stage, Vector3(0.233, 1.339, 0.172), Vector3(0.074, 0.074, 0.024), "gold")
	_rod(stage, Vector3(-0.496, 0.526, -0.248), Vector3(-0.496, 1.058, -0.248), 0.043, "wood_dark")
	for i in 6:
		var p := Vector3(-0.49, 1.057, -0.254) + Vector3.UP.rotated(Vector3.BACK, i * TAU / 6) * 0.125
		_oval(stage, p, Vector3.ONE * 0.14, "leaf" if i % 2 else "leaf_light")
		_oval(stage, p + Vector3.BACK * 0.124, Vector3.ONE * 0.043, "awning_red")
	for x: float in [-0.46, -0.32, 0.417, 0.583]:
		_flower(stage, Vector3(x, 0.601, -0.014), 0.078, "flower_white")
	StaticBatch.bake_accessories(stage)
	for side: float in [-1.0, 1.0]:
		var door := _part(self, Vector3(0.233 + 0.35 * side, 0.873, 0.033))
		for i in 3:
			MeshKit.box(door, Vector3(0.111, 0.662, 0.052), Vector3(-side * (0.059 + 0.115 * i), 0, 0), "enamel" if i != 1 else "enamel_dark")
		for y: float in [-0.219, 0.219]:
			MeshKit.box(door, Vector3(0.34, 0.05, 0.063), Vector3(-side * 0.173, y, 0), "enamel_dark")
		_oval(door, Vector3(-side * 0.267, 0, 0.045), Vector3.ONE * 0.032, "gold")
		StaticBatch.bake_accessories(door)
		_doors.append(door)
	_father = _part(self)
	_figure(_father, "cloth_blue", "skin_3", "hair_grey", 3)
	_father.rotation.y = -0.698
	_father.scale = Vector3.ONE * 1.17
	StaticBatch.bake_accessories(_father)
	_son = _part(self, Vector3(-0.48, 0.529, 0.31))
	_figure(_son, "cloth_red", "skin_2", "hair_brown", 4)
	_son.rotation.y = 0.717
	StaticBatch.bake_accessories(_son)
	_lamplight = _part(self)
	MeshKit.box(_lamplight, Vector3(0.714, 0.66, 0.014), Vector3(0.233, 0.877, -0.362), "lantern")
	_oval(_lamplight, Vector3(0.233, 1.339, 0.194), Vector3(0.06, 0.06, 0.012), "lantern")
	for x: float in [-0.627, 0.627]:
		var lamp := Vector3(x, 0.614, 0.348)
		MeshKit.cylinder(_lamplight, 0.045, 0.054, 0.119, lamp, "lantern", 8)
		MeshKit.cone(_lamplight, 0.07, 0.06, lamp + Vector3.UP * 0.089, "enamel_dark")
		MeshKit.cylinder(_lamplight, 0.06, 0.069, 0.038, lamp - Vector3.UP * 0.066, "enamel_dark", 8)
	StaticBatch.bake_accessories(_lamplight)
	# Hang a fresh string of little flags or flowers for each homecoming.
	for i in 2:
		var garland := _part(self, Vector3(-0.16, 1.222, 0.178))
		for j in 9:
			var p := Vector3(j * 0.092, 0.012 - 0.055 * sin(PI * j / 8), 0)
			if i == 0:
				_flower(garland, p, 0.052, "white" if j % 2 else "flower_pink")
			else:
				MeshKit.cone(garland, 0.052, 0.113, p, ["enamel", "cloth_red", "gold"][j % 3], 4).rotation.z = PI
		StaticBatch.bake_accessories(garland)
		_garlands.append(garland)
