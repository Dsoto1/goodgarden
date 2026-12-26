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
	var root := _hen() if kind == "chicken" else Node3D.new()
	match kind:
		"deer":
			# A slender red deer: body, neck, head, white tail, thin legs, antlers.
			MeshKit.sphere(root, 0.32, Vector3(0, 0.78, 0), "trunk", Vector3(0.8, 0.85, 1.6), 9, 5)
			var neck := MeshKit.capsule(root, 0.09, 0.5, Vector3(0, 1.08, -0.42), "trunk", Vector3(-0.7, 0, 0))
			neck.name = "Neck"
			MeshKit.sphere(root, 0.13, Vector3(0, 1.32, -0.6), "trunk", Vector3(0.8, 0.85, 1.35), 8, 4)
			MeshKit.sphere(root, 0.04, Vector3(0, 1.28, -0.77), "dark", Vector3.ONE, 5, 3)
			MeshKit.sphere(root, 0.07, Vector3(0, 0.86, 0.5), "white", Vector3(1, 1.2, 0.7), 6, 3)
			for x: float in [-0.12, 0.12]:
				for z: float in [-0.32, 0.32]:
					MeshKit.cylinder(root, 0.03, 0.04, 0.62, Vector3(x, 0.31, z), "trunk", 5)
				MeshKit.sphere(root, 0.05, Vector3(x * 0.8, 1.44, -0.56), "trunk", Vector3(0.6, 1.2, 0.4), 5, 3)
				var antler := MeshKit.cylinder(root, 0.012, 0.018, 0.34, Vector3(x * 0.7, 1.58, -0.56), "wood_light", 4)
				antler.rotation.z = signf(x) * -0.45
				var tine := MeshKit.cylinder(root, 0.01, 0.014, 0.16, Vector3(x * 1.4, 1.66, -0.6), "wood_light", 4)
				tine.rotation = Vector3(-0.6, 0, signf(x) * -0.2)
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
	# Keep the butterfly wing pivots independent for animation.
	if kind == "chicken":
		StaticBatch.bake_accessories(root)
		(root.get_child(0).material_override as ShaderMaterial).set_shader_parameter("stays_whole", true)
	return root


## The pieces of a hen, each marked with the joint it hangs on (lives/joints.gd).
static func _hen() -> Node3D:
	var root := Node3D.new()
	MeshKit.sphere(root, 0.18, Vector3(0, 0.25, 0), "white", Vector3(0.9, 0.9, 1.2), 10, 6)
	for side: float in [-1.0, 1.0]:
		_on(MeshKit.sphere(root, 0.10, Vector3(side * 0.131, 0.261, 0.026), "cloth_cream", Vector3(0.51, 0.85, 1.49), 8, 5), &"wing_l" if side < 0.0 else &"wing_r").rotation.x = 0.22
		MeshKit.sphere(root, 0.064, Vector3(side * 0.042, 0.327, 0.183), "white", Vector3(0.62, 0.84, 1.7), 8, 4).rotation.x = -0.77
	_on(MeshKit.sphere(root, 0.1, Vector3(0, 0.42, -0.14), "white", Vector3.ONE, 9, 5), &"head")
	_on(MeshKit.sphere(root, 0.085, Vector3(0, 0.34, -0.12), "white", Vector3(1.0, 1.1, 0.9), 8, 5), &"neck")
	for k in 3:
		_on(MeshKit.sphere(root, 0.03, Vector3(0, 0.513 - abs(k - 1) * 0.011, -0.18 + k * 0.038), "cloth_red", Vector3(0.65, 1.27, 1), 7, 4), &"head")
	_on(MeshKit.sphere(root, 0.02, Vector3(0, 0.372, -0.232), "cloth_red", Vector3(0.7, 1.3, 0.7), 6, 4), &"head")
	for side: float in [-1.0, 1.0]:
		_on(MeshKit.sphere(root, 0.017, Vector3(side * 0.065, 0.437, -0.21), "hair_black", Vector3.ONE, 7, 4), &"head")
		_on(MeshKit.sphere(root, 0.006, Vector3(side * 0.072, 0.443, -0.222), "white", Vector3.ONE, 6, 3), &"head")
	_on(MeshKit.cone(root, 0.03, 0.08, Vector3(0, 0.42, -0.25), "gold", 5), &"head").rotation.x = -PI / 2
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
