extends "res://scripts/world/story_discovery.gd"
## Five things to linger over on the grassy edges of the market. Each
## moving part is baked independently, like the pieces of a wooden toy.

const SPOTS := {
	"leaven": {"pos": Vector3(2.08, 0, -35.25), "prompt": "Watch the dough rise", "icon": "bread",
		"focus": Vector3(0, 0.97, 0), "camera": Vector3(1.81, 21, 8),
		"hint": "Find the blue bowl beside the bakery's bread table."},
	"five_thousand": {"pos": Vector3(10.12, 0, -19.55), "prompt": "Look in the picnic basket", "icon": "fish",
		"focus": Vector3(0, 0.28, 0), "camera": Vector3(1.94, 40, 5), "radius": 0.8,
		"hint": "Look for a picnic between the village well and the bridge."},
	"good_samaritan": {"pos": Vector3(14.75, 0, -26.28), "prompt": "Greet the donkey", "icon": "heart",
		"focus": Vector3(-0.06, 0.9, 0), "camera": Vector3(2.59, 13, -19), "radius": 0.78,
		"hint": "A little donkey is waiting beside the blue house in the village."},
	"jesus_and_children": {"pos": Vector3(9.8, 0, -35.4), "prompt": "Watch the merry-go-round", "icon": "music",
		"focus": Vector3(0, 0.96, 0), "camera": Vector3(2.37, 8, -9),
		"hint": "Find a merry-go-round by the cart near Mr. Amos's workshop."},
	"forgiving_father": {"pos": Vector3(-2.6, 0, -28.7), "prompt": "Watch the homecoming", "icon": "home",
		"focus": Vector3(0, 0.87, 0), "camera": Vector3(1.97, 14, -3),
		"hint": "Look for a tiny house beside the yellow house in the village."},
}

var _dough: Node3D
var _bubbles: Array[Node3D] = []
var _robin: Node3D
var _head: Node3D
var _tail: Node3D
var _ears: Array[Node3D] = []
var _roundabout: Node3D
var _doors: Array[Node3D] = []
var _father: Node3D
var _son: Node3D


func _build() -> void:
	match story:
		"leaven": _bowl()
		"five_thousand": _picnic()
		"good_samaritan": _donkey()
		"jesus_and_children": _carousel()
		"forgiving_father": _house()


func _animate(t: float, watching: bool) -> void:
	match story:
		"leaven":
			var rise := smoothstep(0.35, 3.7, t) if watching else 0.36 + sin(t * 1.5) * 0.085
			_dough.scale.y = 0.36 + (0.9 if reduced else 0.92 * rise)
			for i in _bubbles.size():
				var phase := fposmod(t * 0.49 + i * 0.31, 1.0)
				var bubble := _bubbles[i]
				bubble.position.y = 1.02 + 0.265 * _dough.scale.y + phase * 0.32
				bubble.scale = Vector3.ONE * (0.01 + sin(phase * PI) * (1.0 if watching else 0.64))
		"five_thousand":
			var walk := smoothstep(0.5, 2.4, t) if watching else 0.0
			var hop := absf(sin(walk * PI * 3))
			_robin.position = Vector3(0.74 - walk * 0.24, 0.18 + 0.13 * hop, -0.36 + walk * 0.32)
			var peck := pow(maxf(sin(4.1 * t), 0.0), 4)
			_robin.rotation.z = (0.2 + walk * 0.77) * peck - hop * 0.12
		"good_samaritan":
			var dip := pow(maxf(0.0, sin((t - 0.55) * 1.28)), 1.5) if watching else 0.0
			_head.rotation.z = 0.07 * sin(1.8 * t) + dip * 1.09
			_tail.rotation.x = 0.44 * sin(t * 2.3)
			for i in 2:
				_ears[i].rotation.x = (i * 2 - 1) * (0.31 + 0.16 * sin(4.4 * t + i)) + dip * 0.17
		"jesus_and_children":
			_roundabout.rotation.y = 0.26 * t + (TAU * smoothstep(0.25, 5.4, t) if watching else 0.0)
		"forgiving_father":
			var open := smoothstep(0.15, 1.2, t) if watching else 0.24
			var meet := smoothstep(1.08, 2.98, t) if watching else 0.0
			if reduced:
				open = 1.0
				meet = 1.0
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


## The Samaritan's gentle animal. The oil flask and clean rolled bandages
## travel in a leather bag on the near side of the saddle blanket.
func _donkey() -> void:
	var body := _part(self)
	_oval(body, Vector3(0.04, 0.8, 0), Vector3(0.635, 0.367, 0.33), "stone_dark")
	_oval(body, Vector3(0.041, 0.663, 0), Vector3(0.536, 0.239, 0.296), "hair_grey")
	for side: float in [-1, 1]:
		for end: float in [-1, 1]:
			var p := Vector3(0.414 * side + 0.04, 0, end * 0.172)
			var hock := p + Vector3(side * 0.039, 0.342, 0)
			_oval(body, p + Vector3.UP * 0.665, Vector3(0.185, 0.329, 0.141), "stone_dark")
			_rod(body, p + Vector3.UP * 0.554, hock, 0.099, "stone_dark")
			_rod(body, hock, p + Vector3.UP * 0.096, 0.077, "hair_grey")
			MeshKit.cylinder(body, 0.084, 0.113, 0.137, p + Vector3(-0.014, 0.093, 0), "dark", 9)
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
	# A little posy to sniff.
	for i in 3:
		var p := Vector3(-0.86 + i * 0.091, 0.31 + (i % 2) * 0.084, 0.406)
		_rod(body, Vector3(-0.765, 0, 0.395), p, 0.014, "pine")
		_oval(body, p - Vector3.UP * 0.152, Vector3(0.091, 0.041, 0.046), "leaf").rotation.z = i - 1
		_flower(body, p, 0.071, "flower_pink" if i == 1 else "white")
	StaticBatch.bake_accessories(body)
	_tail = _part(self, Vector3(0.613, 0.934, 0))
	_rod(_tail, Vector3.ZERO, Vector3(0.19, -0.43, 0), 0.043, "stone_dark")
	_oval(_tail, Vector3(0.197, -0.438, 0), Vector3(0.078, 0.143, 0.071), "dark").rotation.z = 0.3
	StaticBatch.bake_accessories(_tail)
	_head = _part(self, Vector3(-0.33, 0.937, 0))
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
