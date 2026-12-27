extends RefCounted
## Headwear, things the child carries, and the matching flowers the
## neighbours wear. All the static pieces are baked into their bone's mesh.

const FLOWERS := ["flower_pink", "flower_yellow", "flower_white", "flower_blue", "cloth_red"]


static func hat(head: Node3D, look: Dictionary) -> void:
	var fabric: String = look.get("hat_color", "cloth_red")
	var person: String = look.get("person", "")
	if person == "tobias":
		_toque(head)
	elif person == "amos":
		# A sharpened joiner's pencil behind his ear.
		var pencil := MeshKit.cylinder(head, 0.011, 0.011, 0.189, Vector3(-0.199,0.178,0.02), "cloth_gold", 6)
		pencil.rotation = Vector3(0.58,0,0.42)
		MeshKit.cone(pencil, 0.011, 0.029, Vector3(0,0.108,0), "wood_light", 6)
		MeshKit.cone(pencil, 0.005, 0.013, Vector3(0,0.119,0), "hair_black", 6)
	elif person == "ruth":
		# A pair of drop earrings to echo the beads on her gold collar.
		for side: int in [-1,1]:
			MeshKit.sphere(head, .014, Vector3(side*.194,.091,-.028), "gold", Vector3.ONE, 6,3)
			MeshKit.sphere(head, .018, Vector3(side*.195,.068,-.029), "cloth_purple", Vector3(.86,1.24,.88),6,3)
	elif person == "market_basket":
		_blossom(head, Vector3(0.132,0.25,-0.142), "flower_blue", 0.041, -0.84)
	match look.get("hat", ""):
		"bow":
			var bow := Node3D.new()
			head.add_child(bow)
			bow.position = Vector3(-0.128, 0.285, -0.144)
			if look.get("hair_style") == "curly":
				bow.position += Vector3(-0.017, 0.013, -0.012)
			bow.rotation = Vector3(0.29, 0.48, 0.39)
			for s: int in [-1, 1]:
				var loop := MeshKit.sphere(bow, 0.056, Vector3(0.046*s, 0.009, 0), fabric, Vector3(1, 0.81, 0.41), 12, 6)
				loop.rotation.z = 0.28*s
				MeshKit.sphere(bow, 0.032, Vector3(0.035*s, 0, -0.02), fabric, Vector3(1, 0.42, 0.29)).rotation.z = -0.17*s
				MeshKit.sphere(bow, 0.048, Vector3(0.029*s, -0.031, -0.005), fabric, Vector3(0.43, 1, 0.21)).rotation.z = 0.63*s
			MeshKit.sphere(bow, 0.027, Vector3(0, 0, -0.014), "gold", Vector3(1, 1, 0.78))
			MeshKit.sphere(bow, 0.009, Vector3(0.008, 0.007, -0.033), "cloth_cream")
		"straw":
			var brim := Node3D.new()
			head.add_child(brim)
			brim.position = Vector3(0, 0.281, 0.015)
			brim.rotation = Vector3(0.063, 0, -0.062)
			var band: String = look.get("hat_band", "cloth_green")
			MeshKit.cylinder(brim, 0.302, 0.302, 0.023, Vector3.ZERO, "cloth_tan", 28)
			MeshKit.cylinder(brim, 0.29, 0.299, 0.015, Vector3(0, 0.013, 0), "bread", 28)
			MeshKit.cylinder(brim, 0.19, 0.273, 0.028, Vector3(0, 0.025, 0), "cloth_tan", 28)
			MeshKit.cylinder(brim, 0.14, 0.182, 0.103, Vector3(0, 0.083, 0), "bread", 20)
			MeshKit.sphere(brim, 0.144, Vector3(0, 0.127, 0), "cloth_tan", Vector3(1, 0.20, 1), 20, 6)
			MeshKit.cylinder(brim, 0.177, 0.189, 0.044, Vector3(0, 0.057, 0), band, 20)
			MeshKit.cylinder(brim, 0.18, 0.183, 0.007, Vector3(0, 0.07, 0), "flower_yellow", 20)
			if person == "finn" or look.get("outfit") == "angler":
				brim.scale = Vector3(0.90, 1.09, 0.95)
				brim.rotation.z = 0.102
				_fish_pin(brim)
			elif person == "hannah":
				brim.scale = Vector3(1.08, 0.81, 1.04)
				brim.rotation.z = 0.054
				_wheat(brim)
			elif person in ["drover", "fieldhand"]:
				_wheat(brim)
			else:
				if person == "miriam":
					_blossom(brim, Vector3(-0.03, 0.081, -0.186), "flower_blue", 0.044, 0.16)
					for s: int in [-1,1]:
						var leaf := MeshKit.sphere(brim, 0.051, Vector3(-0.094+s*0.052,0.119,-0.167+s*0.025), "leaf", Vector3(0.42,1,0.25))
						leaf.rotation.z = -0.7*s
				_blossom(brim, Vector3(-0.104, 0.075, -0.156), "flower_white", 0.056, 0.58)
				_blossom(brim, Vector3(-0.153, 0.055, -0.111), "flower_pink", 0.034, 0.85)
		"cap":
			fabric = look.get("hat_color", "cloth_blue")
			MeshKit.sphere(head, 0.216, Vector3(0, 0.277, 0.008), fabric, Vector3(1.03, 0.55, 1.06), 18, 9).rotation.z = 0.1
			MeshKit.cylinder(head, 0.212, 0.2, 0.029, Vector3(0, 0.24, 0.002), "felt_blue", 20)
			MeshKit.sphere(head, 0.173, Vector3(0, 0.241, -0.156), fabric, Vector3(1, 0.105, 0.79), 16, 6).rotation.x = 0.075
			MeshKit.sphere(head, 0.029, Vector3(-0.02, 0.393, 0.01), "gold", Vector3(1, 0.49, 1))
			MeshKit.sphere(head, 0.018, Vector3(0, 0.296, -0.221), "gold")
			if person in ["keeper", "rigger"]:
				MeshKit.cylinder(head, 0.218, 0.218, 0.008, Vector3(0,0.247,0.003), "gold", 24)
				if person == "keeper":
					for s: int in [-1,1]:
						MeshKit.sphere(head, 0.032, Vector3(0.027*s,0.307,-0.221), "gold", Vector3(1,0.27,0.24)).rotation.z = 0.44*s
				else:
					_anchor(head)
			elif person == "market_scout":
				_blossom(head, Vector3(-0.116,0.293,-0.193), "flower_white", 0.045, 0.54)
		"scarf":
			MeshKit.sphere(head, 0.204, Vector3(0, 0.213, 0.056), fabric, Vector3(1.08, 0.87, 0.95), 18, 9)
			var wrap := MeshKit.sphere(head, 0.217, Vector3(0, 0.262, -0.004), fabric, Vector3(1.04, 0.37, 0.99), 20, 9)
			wrap.rotation.z = 0.16
			var fold := MeshKit.cylinder(head, 0.227, 0.225, 0.016, Vector3(0, 0.264, -0.004), "cloth_cream", 24)
			fold.scale.z = 0.97
			fold.rotation.z = 0.16
			# Long waves are full at the back. Tie the knot over them.
			var behind := 0.268 if look.get("hair_style", "") == "long" else 0.229
			MeshKit.sphere(head, 0.052, Vector3(0, 0.072, behind), fabric)
			for s: int in [-1, 1]:
				MeshKit.sphere(head, 0.091, Vector3(s * 0.042, 0.012, behind - 0.002), fabric, Vector3(0.43, 1, 0.28)).rotation.z = s * 0.48
			if person in ["mara", "deckhand"]:
				fold.material_override = Palette.mat("felt_blue")
				_anchor(head)
			elif person == "ruth":
				var crest := MeshKit.sphere(head, 0.207, Vector3(0,0.281,0), fabric, Vector3(1,0.34,1), 20, 8)
				crest.rotation.z = -0.23
				var knot := MeshKit.sphere(head, 0.062, Vector3(0.147,0.338,-0.09), fabric)
				knot.rotation.z = -0.31
				for s: int in [-1, 1]:
					MeshKit.sphere(knot, 0.073, Vector3(0.042*s,0.016,0.001), fabric, Vector3(1,0.73,0.45)).rotation.z = 0.66*s
				_blossom(head, Vector3(0.147,0.338,-0.15), "cloth_purple", 0.051, -0.68)
			else:
				_blossom(head, Vector3(-0.17, 0.251, -0.146), "cloth_cream", 0.044, 0.74)
		"crown":
			for k in 12:
				var a := k * TAU / 12.0
				var at := Vector3(-sin(a)*0.204, 0.248 + 0.012*cos(a), -cos(a)*0.196)
				MeshKit.sphere(head, 0.084, at, "pine", Vector3(1, 0.31, 0.23), 7, 4).rotation = Vector3(0, a, 0.24)
				_blossom(head, at * Vector3(1.08,1,1.08), FLOWERS[2 if k % 2 == 0 else 0], 0.054 if k % 2 == 0 else 0.043, a)
		"bobble":
			# A knitted winter hat, pulled down over the ears.
			var wool := Node3D.new()
			head.add_child(wool)
			wool.position = Vector3(0, 0.236, 0.012)
			wool.rotation.z = 0.06
			var edge := "cloth_cream" if fabric != "cloth_cream" else "cloth_red"
			# Half a ball, so no wool shows on the forehead below the brim.
			var dome := MeshKit.sphere(wool, 0.212, Vector3(0, 0.03, 0), fabric, Vector3(1.03, 0.86, 1.04), 20, 10)
			var half := SphereMesh.new()
			half.is_hemisphere = true
			half.radius = 0.212
			half.height = 0.212
			half.radial_segments = 20
			half.rings = 5
			dome.mesh = half
			MeshKit.cylinder(wool, 0.2, 0.213, 0.026, Vector3(0, 0.1, 0), edge, 22)
			MeshKit.cylinder(wool, 0.219, 0.222, 0.066, Vector3(0, 0.012, 0), edge, 22)
			for k in 22:
				var a := k * TAU / 22.0
				# (Few-sided: a whole village wears them, and half of each is hidden.)
				MeshKit.sphere(wool, 0.0165, Vector3(sin(a) * 0.219, 0.012, cos(a) * 0.219), edge, Vector3(1, 2.4, 1), 6, 3)
			for puff: Vector3 in [Vector3(0, 0.23, 0), Vector3(0.03, 0.236, 0.018), Vector3(-0.028, 0.24, 0.012), Vector3(0.004, 0.243, -0.026)]:
				MeshKit.sphere(wool, 0.046, puff, edge, Vector3.ONE, 8, 4)
		"hood":
			MeshKit.sphere(head, 0.231, Vector3(0, 0.161, 0.068), look.get("hat_color", "monk_brown"), Vector3(1, 1.05, 1.04), 16, 8)


## A warm scarf wound round the neck, one end hanging down in front.
## `width` is how broad the wearer is.
static func scarf(chest: Node3D, colour: String, width := 1.0) -> void:
	var edge := "cloth_cream" if colour != "cloth_cream" else "cloth_red"
	for turn: Array in [[0.205, 0.097, 0.05, 0.06], [0.232, 0.09, 0.042, -0.08]]:
		for k in 14:
			var a := k * TAU / 14.0
			var at := Vector3(sin(a) * float(turn[1]) * width, float(turn[0]) + sin(a) * 0.012, -cos(a) * (float(turn[1]) + 0.004) + float(turn[3]) * 0.1)
			var roll := MeshKit.sphere(chest, float(turn[2]), at, colour, Vector3(0.95, 0.72, 0.8), 7, 3)
			roll.rotation.y = -a
	var tail := Node3D.new()
	chest.add_child(tail)
	tail.position = Vector3(0.056 * width, 0.188, -0.142)
	tail.rotation = Vector3(0.2, 0, 0.1)
	MeshKit.sphere(tail, 0.046, Vector3(0, 0.0, 0.004), colour, Vector3(1, 0.8, 0.75), 9, 5)
	MeshKit.box(tail, Vector3(0.078, 0.2, 0.026), Vector3(0, -0.115, 0), colour)
	for y: float in [-0.15, -0.185]:
		MeshKit.box(tail, Vector3(0.08, 0.014, 0.029), Vector3(0, y, 0), edge)
	for k in 4:
		MeshKit.box(tail, Vector3(0.012, 0.034, 0.016), Vector3(-0.029 + k * 0.0193, -0.228, 0), colour)


static func _toque(head: Node3D) -> void:
	var hat := Node3D.new()
	head.add_child(hat)
	hat.position = Vector3(0,0.248,0.018)
	hat.rotation.z = -0.11
	MeshKit.cylinder(hat, 0.203, 0.198, 0.074, Vector3(0,0.035,0), "flour", 22)
	MeshKit.cylinder(hat, 0.201, 0.201, 0.009, Vector3(0,0.014,0), "cloth_blue", 22)
	MeshKit.sphere(hat, 0.224, Vector3(-0.038,0.126,0), "cloth_cream", Vector3(1.13,0.51,1), 16, 7)
	for i in 11:
		var a := i*TAU/11.0
		var roll := MeshKit.sphere(hat, 0.086, Vector3(-0.038 + sin(a)*0.18,0.113 + 0.012 * cos(a*3),cos(a)*0.158), "cloth_cream", Vector3(0.86,1.01,1), 9, 5)
		roll.rotation.y = a


static func _fish_pin(brim: Node3D) -> void:
	var fish := MeshKit.sphere(brim, 0.051, Vector3(0.073,0.081,-0.18), "felt_blue", Vector3(1,0.59,0.3), 10, 5)
	fish.rotation = Vector3(0.13,-0.39,0.16)
	MeshKit.sphere(fish, 0.009, Vector3(-0.021,0.009,-0.047), "glass_gold")
	for s: int in [-1,1]:
		MeshKit.sphere(fish, 0.024, Vector3(0.055,0.026*s,0), "felt_blue", Vector3(0.52,1.73,0.65)).rotation.z = -0.42*s


static func _wheat(brim: Node3D) -> void:
	var stalk := MeshKit.cylinder(brim, 0.004, 0.005, 0.155, Vector3(-0.102,0.104,-0.157), "gold", 6)
	stalk.rotation = Vector3(0.19,0.44,0.67)
	for i in 7:
		var side := 1 if i%2 else -1
		MeshKit.sphere(stalk, 0.024, Vector3(0.013*side,-0.013+i*0.016,0), "flower_yellow" if i%2 else "glass_gold", Vector3(0.49,1,0.39), 6, 3).rotation.z = -side*0.55
	_blossom(brim, Vector3(-0.065,0.064,-0.186), "cloth_red", 0.04, 0.31)


static func _anchor(head: Node3D) -> void:
	var crest := MeshKit.sphere(head, 0.049, Vector3(0,0.285,-0.222), "felt_blue", Vector3(1,1,0.28), 14, 6)
	MeshKit.box(crest, Vector3(0.009,0.058,0.021), Vector3(0,0,-0.052), "gold")
	MeshKit.box(crest, Vector3(0.041,0.008,0.021), Vector3(0,0.011,-0.052), "gold")
	MeshKit.sphere(crest, 0.009, Vector3(0,0.027,-0.053), "gold")
	for s: int in [-1,1]:
		MeshKit.box(crest, Vector3(0.038,0.009,0.021), Vector3(0.015*s,-0.017,-0.05), "gold").rotation.z = s*0.49


## Seasonal embroidery and a rolled blanket. Use the same geometry in
## every season so the bag still joins the single chest mesh.
static func backpack(chest: Node3D, color: String, season := "Spring") -> void:
	for s: int in [-1, 1]:
		var strap := MeshKit.capsule(chest, 0.02, 0.34, Vector3(s * 0.110, 0.023, -0.123), "leather")
		strap.rotation.x = -0.08
		strap.scale = Vector3(1, 1, 0.65)
		MeshKit.box(chest, Vector3(0.042, 0.023, 0.014), Vector3(s * 0.11, -0.033, -0.141), "gold")
		MeshKit.capsule(chest, 0.02, 0.262, Vector3(s * 0.109, 0.18, 0.015), "leather", Vector3(PI/2,0,0))
	MeshKit.capsule(chest, 0.154, 0.387, Vector3(0, -0.018, 0.185), "leather").scale.z = 0.61
	MeshKit.capsule(chest, 0.145, 0.365, Vector3(0, -0.021, 0.201), color).scale.z = 0.62
	MeshKit.sphere(chest, 0.157, Vector3(0, 0.062, 0.227), "leather", Vector3(1, 0.52, 0.53), 14, 7)
	# Let the child's colour choice cover the flap. The first satchel
	# keeps its familiar red lid and green pocket.
	var classic := color == "cloth_tan"
	MeshKit.sphere(chest, 0.148, Vector3(0, 0.071, 0.238), "cloth_red" if classic else color, Vector3(1, 0.5, 0.53), 14, 7)
	MeshKit.capsule(chest, 0.067, 0.211, Vector3(0, -0.087, 0.282), "cloth_green" if classic else "cloth_tan", Vector3(0,0,PI/2)).scale.z = 0.52
	for side: int in [-1,1]:
		# A curved line of running stitch and two little leaves.
		for i in 4:
			var x := .035 + i*.023
			var seam := MeshKit.box(chest, Vector3(.014,.005,.005), Vector3(side*x,.036+x*x*1.5,.308-1.92*x*x), "cloth_cream")
			seam.rotation = Vector3(0,side*x*3.8,side*x*3.0)
		var leaf := MeshKit.sphere(chest,.027,Vector3(side*.058,-.095,.317), "cloth_gold" if classic else "cloth_green",Vector3(.96,.47,.19),6,2)
		leaf.rotation.z = .52*side
	MeshKit.box(chest, Vector3(0.044, 0.083, 0.015), Vector3(0, 0.035, 0.318), "leather")
	MeshKit.sphere(chest, 0.023, Vector3(0, 0.015, 0.332), "gold", Vector3(1, 1, 0.46))
	var thread: Array = {
		"Summer": ["flower_yellow", "cloth_green"],
		"Autumn": ["cloth_gold", "hair_red"],
		"Winter": ["flower_white", "cloth_purple"],
		"Christmas": ["cloth_red", "pine"],
		"Rain": ["flower_blue", "cloth_gold"]
	}.get(season, ["flower_white", "felt_blue"])
	_blossom(chest, Vector3(0, -0.087, 0.32), thread[0], 0.048, PI)
	# A picnic blanket, tied down on both sides.
	MeshKit.cylinder(chest, 0.057, 0.057, 0.375, Vector3(0, 0.146, 0.208), thread[1], 14).rotation.z = PI/2
	for s: int in [-1, 1]:
		for part in [[0.154, "cloth_cream", 0.012], [0.099, "leather", 0.029]]:
			MeshKit.cylinder(chest, 0.06, 0.06, part[2], Vector3(s * part[0], 0.146, 0.208), part[1], 14).rotation.z = PI/2


static func basket(hand: Node3D) -> void:
	var trug := Node3D.new()
	trug.position = Vector3(0.03, -0.133, -0.019)
	hand.add_child(trug)
	MeshKit.cylinder(trug, 0.151, 0.109, 0.131, Vector3(0, -0.069, 0), "wood_light", 16)
	for i in 4:
		var r := 0.118 + i * 0.013
		MeshKit.cylinder(trug, r, r, 0.015, Vector3(0,-0.12+i*0.038,0), "wood", 16)
	for i in 10:
		var a := PI*(i+0.5)/10.0
		MeshKit.cylinder(trug, 0.012, 0.012, 0.05, Vector3(0.141*cos(a), 0.137*sin(a), 0), "wood_dark", 7).rotation.z = a
	for i in 5:
		var a := TAU*i/5.0
		var at := Vector3(cos(a)*0.083, 0.011, sin(a)*0.083)
		MeshKit.sphere(trug, 0.055, at, "roof_red" if i % 2 == 0 else "flower_yellow")
		MeshKit.sphere(trug, 0.035, at + Vector3(0.019,0.052,0), "pine", Vector3(1, 0.43, 0.67)).rotation.z = 0.51


## Match the stems in a child's hand and the pin the neighbour wears.
## The model owns the attachment bones, which can vary with the outfit.
static func _stems(parent: Node, n: int, pin: bool) -> Array:
	if not pin:
		return Gifts.carried()
	var actor := parent
	while actor != null:
		if actor.has_meta(&"flower_recipient"):
			return Gifts.worn(actor.get_meta(&"flower_recipient"), n)
		actor = actor.get_parent()
	return []


static func flowers(parent: Node3D, n: int, pin: bool) -> void:
	var stem := 0.043 if pin else 0.179
	MeshKit.cylinder(parent, 0.012, 0.015, stem+0.064, Vector3(0, stem*0.5-0.032, 0), "pine", 6)
	for s: int in [-1, 1]:
		var at := Vector3(s*0.032, stem-0.047, 0)
		MeshKit.sphere(parent, 0.054, at, "leaf_light" if s < 0 else "pine", Vector3(0.43,1,0.31), 7, 4).rotation.z = -s*0.97
	var kinds := _stems(parent, n, pin)
	for i in mini(n, FLOWERS.size()):
		var a := i * 2.4
		var offset := Vector3.ZERO if i == 0 else Vector3(sin(a)*0.064, cos(a)*0.044, 0.026)
		var dye: String = Gifts.COLOURS[kinds[i]] if i < kinds.size() else FLOWERS[i]
		_blossom(parent, Vector3(0, stem, -0.024) + offset, dye, 0.056 if i == 0 else 0.042, -offset.x * 7.0)
	StaticBatch.bake_accessories(parent)
	for part in parent.get_children():
		if part is MeshInstance3D and part.mesh:
			part.visibility_range_end = Quality.value("face_range")


static func _blossom(parent: Node3D, at: Vector3, colour: String, radius: float, yaw: float) -> void:
	var bloom := Node3D.new()
	bloom.position = at
	bloom.rotation = Vector3(0.21, yaw, 0.26)
	parent.add_child(bloom)
	for i in 5:
		var a := i*TAU/5.0
		var p := Vector3(-sin(a),cos(a),0) * radius * 0.58
		MeshKit.sphere(bloom, radius*0.51, p, colour, Vector3(0.73,1,0.46), 6, 3).rotation.z = a
	MeshKit.sphere(bloom, radius*0.42, Vector3(0,0,-radius*0.23), "bread" if colour == "flower_yellow" else "gold", Vector3(1,1,0.69), 7, 4)
