extends RefCounted
## One sculpted head per species. The original rig supplies every movement.
## Keep these additions together, under the head joint, even in a jump.

static var _faces := {}


static func fit(model: Node3D, kind: String) -> void:
	var rig := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var index := rig.find_bone("Head")
	if index < 0:
		return
	var link := BoneAttachment3D.new()
	link.name = "Face"
	rig.add_child(link)
	link.bone_name = "Head"
	# Build upright in animal space, in metres. A lamb wears the same face
	# as a sheep, scaled down by the model with the rest of its fleece.
	var basis := rig.get_bone_global_rest(index)
	var parent: Node = rig
	while parent is Node3D:
		basis = (parent as Node3D).transform * basis
		if parent == model:
			break
		parent = parent.get_parent()
	if kind == "lamb":
		kind = "sheep"
		basis = basis.scaled(Vector3.ONE * (.19 / .12))
	if not _faces.has(kind):
		var art := Node3D.new()
		_sculpt(art, kind)
		StaticBatch.bake_accessories(art)
		_faces[kind] = (art.get_child(0) as MeshInstance3D).mesh
		art.free()
	var head := MeshInstance3D.new()
	head.name = "Cheeks"
	head.mesh = _faces[kind]
	head.material_override = StaticBatch.baked_material()
	head.transform = basis.affine_inverse()
	link.add_child(head)


## The wide end of each muzzle overlaps the original angular nose.
static func _sculpt(root: Node3D, kind: String) -> void:
	var pig := kind == "pig"
	var horse := kind == "horse"
	var cow := kind == "cow"
	var wool := kind == "sheep"
	var coat := "cheek" if pig else ("white" if cow else ("monk_brown" if horse else "hair_dark"))
	var ear := "hair_dark" if cow else coat
	var muzzle := "flower_pink" if pig else ("cheek" if cow else ("trunk" if horse else "leather"))
	var height: float = {"cow": 1.06, "horse": 1.53, "pig": .459, "sheep": .715}[kind]
	var front: float = {"cow": 1.02, "horse": 1.01, "pig": .65, "sheep": .545}[kind]
	var size: float = {"cow": .232, "horse": .225, "pig": .168, "sheep": .142}[kind]
	var c := Vector3(0, height, -front)
	var add := func(p: Vector3, r: Vector3, color: String, tilt := 0.0, sides := 8) -> MeshInstance3D:
		var piece := MeshKit.sphere(root, size, c + p * size, color, r, sides, 3)
		piece.rotation.z = tilt
		return piece
	add.call(Vector3.ZERO, Vector3(1, .98, 1.06), coat, 0, 12)
	var nose_y := -.36 if pig else -.59
	var nose_z := -.93 if pig else -1.04
	var nose := Vector3(0, nose_y, nose_z)
	if horse or cow:
		add.call(nose * .69, Vector3(.73,.70,.80), coat, 0, 10)
	add.call(nose, Vector3(.64, .46, .41), muzzle, 0, 12)
	for side: float in [-1, 1]:
		var tip := Vector3(side * .88, .60 if pig or horse else .46, .02)
		var curl := side * (-.4 if horse else (-.83 if pig else -1.67))
		var length := .71 if horse else .60
		add.call(tip, Vector3(.26, length, .23), ear, curl)
		add.call(tip + Vector3(0, 0, -.10), Vector3(.18, length * .75, .18), "cloth_red" if pig else "cheek", curl)
		if cow:
			add.call(Vector3(side * .42,.90,.03), Vector3(.13,.33,.14), "plaster_warm", -side * .43)
			if side > 0:
				add.call(Vector3(.63,.25,-.5), Vector3(.49,.60,.43), ear, -.23)
		if wool:
			add.call(Vector3(side * .46,.72,-.33), Vector3(.47,.42,.52), "white")
		var eye := Vector3(side * .56, .12, -.728)
		var normal := Vector3(side * .44, 0, -.90)
		add.call(eye, Vector3(.234, .27, .22), "hair_black")
		add.call(eye + normal * .055, Vector3(.205, .232, .196), "iris_brown")
		add.call(eye + normal * .11, Vector3(.175, .203, .16), "hair_black")
		add.call(eye + normal * .24 + Vector3(-.023,.084,0), Vector3.ONE * .074, "eye_white", 0, 6)
		add.call(Vector3(side * .762,-.19,-.595), Vector3(.16,.081,.10), "flower_pink" if pig else "cheek", 0, 7)
		if not wool:
			add.call(nose + Vector3(side * .264,.035,-.36), Vector3(.075,.105,.062), "lips" if pig or cow else "hair_dark", -side * .24)
	if wool:
		add.call(Vector3(0,.75,-.55), Vector3(.46,.44,.5), "eye_white")
		add.call(nose + Vector3(0,.09,-.35), Vector3(.21,.12,.15), "hair_black")
	elif horse:
		add.call(Vector3(0,.165,-.955), Vector3(.17,.49,.165), "cloth_cream", .06)
		for i in 3:
			add.call(Vector3(-.24 + i * .23,.76,-.53), Vector3(.24,.48,.31), "hair_dark", -.42)
