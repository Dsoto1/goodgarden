class_name AnimalModel
extends RefCounted
## Ambient animals, each a Node3D facing -Z. Farm animals (sheep, lamb, cow,
## horse, pig, dog) are animated models (FarmAnimal); hens, the cats, birds
## and butterflies are built from primitives.

## Too big to look over: the camera cuts a hole through these when they stand
## between it and the child, as it does through a wall. The rest stay whole.
const BIG := ["cow", "horse", "deer"]


## Which animal a model is, for its habits (lives/animal_lives.gd).
const SPECIES := &"species"
const Paint := preload("res://scripts/world/pet_paint.gd")
static var _hen_mesh: ArrayMesh


static func make(kind: String) -> Node3D:
	var animal := _make(kind)
	animal.set_meta(SPECIES, kind)
	return animal


static func _make(kind: String) -> Node3D:
	if FarmAnimal.is_kind(kind):
		var animal := FarmAnimal.make(kind)
		Style.no_snow(animal, not kind in BIG)
		return animal
	if kind == "cat":
		return PetModel.make("cat", {"marks": "tabby"})
	if kind == "bird":
		return PetModel.make("bird")
	if kind in ["deer", "doe", "fawn", "squirrel", "fox"]:
		return preload("res://scripts/world/woodland_animal.gd").new().dress(kind)
	var root := Node3D.new()
	if kind == "chicken":
		if not _hen_mesh:
			var parts := _hen()
			StaticBatch.bake_accessories(parts)
			_hen_mesh = (parts.get_child(0) as MeshInstance3D).mesh
			parts.free()
		var hen := MeshInstance3D.new()
		hen.name = "Batched"
		hen.mesh = _hen_mesh
		hen.material_override = Paint.finish()
		root.add_child(hen)
		return root
	match kind:
		"butterfly":
			MeshKit.sphere(root, 0.008, Vector3.ZERO, "dark", Vector3(1, 1, 5), 7, 4)
			MeshKit.sphere(root, 0.011, Vector3(0, 0, -0.034), "dark", Vector3.ONE, 7, 4)
			for side: float in [-1.0, 1.0]:
				MeshKit.cylinder(root, 0.0016, 0.0016, 0.035, Vector3(side * 0.008, 0.009, -0.054), "dark", 5).quaternion = Quaternion(Vector3.UP, Vector3(side, 1, -2).normalized())
			StaticBatch.bake_accessories(root)
			# Separate hinges at the thorax, with cream eyespots on both
			# faces so a butterfly also reads against the grass from above.
			for side: float in [-1.0, 1.0]:
				var wing := Node3D.new()
				wing.name = "Wing%d" % (0 if side < 0 else 1)
				root.add_child(wing)
				for fore in [true, false]:
					var p := Vector3(side * (0.05 if fore else 0.037), 0, -0.018 if fore else 0.026)
					var shape := Vector3(1.58, 0.09, 1.0) if fore else Vector3(1.25, 0.085, 1.0)
					var angle := side * (0.55 if fore else -0.68)
					MeshKit.sphere(wing, 0.033, p, "felt_blue", shape, 12, 5).rotation.y = angle
					MeshKit.sphere(wing, 0.028, p * 0.86, "flower_yellow" if fore else "cloth_gold", shape * Vector3(1, 1.45, 1), 10, 5).rotation.y = angle
					MeshKit.sphere(wing, 0.006, p * 1.53, "cloth_cream", Vector3(1, 0.7, 1), 8, 4)
				StaticBatch.bake_accessories(wing)
	Style.no_snow(root, not kind in BIG)
	return root


## The pieces of a hen, each marked with the joint it hangs on (lives/joints.gd).
static func _hen() -> Node3D:
	var root := Node3D.new()
	MeshKit.sphere(root, 0.18, Vector3(0, 0.25, 0), "white", Vector3(0.9, 0.9, 1.2), 10, 6)
	for side: float in [-1.0, 1.0]:
		_on(MeshKit.sphere(root, 0.10, Vector3(side * 0.131, 0.261, 0.026), "cloth_cream", Vector3(0.51, 0.85, 1.49), 8, 5), &"wing_l" if side < 0.0 else &"wing_r").rotation.x = 0.22
		MeshKit.sphere(root, 0.064, Vector3(side * 0.042, 0.327, 0.183), "white", Vector3(0.62, 0.84, 1.7), 8, 4).rotation.x = -0.77
		var wing := &"wing_l" if side < 0.0 else &"wing_r"
		for i in 3:
			var feather := Paint.puff(root, Vector3(side * (0.167 - 0.004 * i), 0.232 + i * 0.019, 0.037 + i * 0.035),
				Vector3(0.018, 0.031, 0.088), Color("f4c990").lerp(Paint.CREAM, i * 0.41), Paint.DOWN, 7, 3)
			_on(feather, wing).rotation.x = -0.14 - i * 0.16
	Paint.dye(root, "white", Color("fff4de"), Paint.DOWN)
	Paint.dye(root, "cloth_cream", Color("fce3be"), Paint.DOWN)
	_on(Paint.puff(root, Vector3(0, 0.418, -0.14), Vector3(0.125, 0.119, 0.116), Color("fff9e7"), Paint.DOWN, 12, 6), &"head")
	_on(Paint.puff(root, Vector3(0, 0.34, -0.12), Vector3(0.108, 0.107, 0.095), Paint.CREAM, Paint.DOWN), &"neck")
	for k in 3:
		var point := Vector3(0, 0.533 - absf(k - 1) * 0.009, -0.183 + k * 0.048)
		_on(Paint.puff(root, point, Vector3(0.024, 0.049, 0.033), Color("e9503d"), Paint.SHORT, 7), &"head").rotation.x = 0.27
	_on(Paint.puff(root, Vector3(0, 0.368, -0.244), Vector3(0.018, 0.029, 0.019), Color("e6483a")), &"head")
	for side: float in [-1.0, 1.0]:
		_on(Paint.puff(root, Vector3(0.073 * side, 0.401, -0.205), Vector3(0.047, 0.041, 0.039), Paint.CREAM, Paint.DOWN, 8), &"head")
		_on(Paint.puff(root, Vector3(0.086 * side, 0.406, -0.242), Vector3(0.021, 0.011, 0.007), Paint.ROSE, Paint.DOWN, 7, 3), &"head").rotation.y = -side * 0.44
		Paint.eye(root, Vector3(0.065 * side, 0.441, -0.237), 0.029, side)
		_on(root.get_child(-1), &"head")
	_on(Paint.puff(root, Vector3(0, 0.397, -0.264), Vector3(0.031, 0.013, 0.03), Color("ea853a")), &"head")
	_on(Paint.puff(root, Vector3(0, 0.416, -0.269), Vector3(0.04, 0.021, 0.042), Color("ffbe43")), &"head")
	for side: float in [-1.0, 1.0]:
		var leg := &"leg_l" if side < 0.0 else &"leg_r"
		_on(MeshKit.cylinder(root, 0.012, 0.012, 0.14, Vector3(side * 0.06, 0.07, 0), "gold", 4), leg)
		for toe in 3:
			var way := Vector3(sin((toe - 1) * 0.55), 0, -cos((toe - 1) * 0.55))
			var claw := _on(MeshKit.cylinder(root, 0.004, 0.010, 0.075, Vector3(side * 0.06, 0.010, 0) + way * 0.034, "gold", 3), leg)
			claw.quaternion = Quaternion(Vector3.UP, way)
	return root


static func _on(piece: MeshInstance3D, joint: StringName) -> MeshInstance3D:
	piece.set_meta(&"joint", joint)
	return piece
