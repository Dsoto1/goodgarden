extends RefCounted
## A throw, roll or hop borrows the art instead of rebuilding it.

const Toys := preload("res://scripts/world/pet_toys.gd")
const Finds := preload("res://scripts/world/pet_finds.gd")


static func run(suite: Node, _main: Main) -> void:
	var original := Finds._gift("puppy").get_aabb()
	var kinds := {}
	var largest := 0
	var shared := true
	var centred := true
	var shapes := true
	for kind: String in Pets.KINDS:
		var toy := Toys.make(kind)
		var other := Toys.make(kind)
		kinds[toy.mesh] = true
		suite.check(toy.mesh.get_surface_count() == 1 and toy.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and
			toy.get_child_count() == 0, "%s plaything is one shadowless drawing without a second tap target" % kind)
		shared = shared and toy != other and toy.mesh == other.mesh and toy.material_override == other.material_override
		var arrays := toy.mesh.surface_get_arrays(0)
		var count: int = arrays[Mesh.ARRAY_VERTEX].size() if arrays[Mesh.ARRAY_INDEX] == null else arrays[Mesh.ARRAY_INDEX].size()
		largest = maxi(largest, count / 3)
		var box := toy.mesh.get_aabb()
		centred = centred and box.get_center().length() < .001 and absf(Toys.height(kind) + box.position.y) < .001
		match kind:
			"cat", "calf":
				shapes = shapes and box.size[box.size.min_axis_index()] >= .37 and box.size[box.size.max_axis_index()] < .45
			"lamb":
				shapes = shapes and box.size.x > .90 and box.size.y < .18
			"puppy":
				shapes = shapes and box.size.x > original.size.x and box.size.y < .09
		toy.free()
		other.free()
	suite.eq(kinds.size(), Pets.KINDS.size(), "every pet has its own toy")
	suite.check(shared, "a second round reuses every mesh and material")
	suite.check(centred and shapes, "each toy rests on the path and rolls or spins about its middle")
	suite.check(largest <= 1100, "the largest plaything takes %d triangles" % largest)
	suite.eq(original, Finds._gift("puppy").get_aabb(), "a throw never changes the stick in the puppy's mouth")
