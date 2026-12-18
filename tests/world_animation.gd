extends RefCounted
## The lightweight world still hooks up each animation when it becomes useful.


static func run(suite: Node) -> void:
	var root := Node3D.new()
	suite.add_child(root)
	var first := Interactable.create(root, Vector3.ZERO, "First", Callable())
	var second := Interactable.create(root, Vector3.RIGHT * 5, "Second", Callable())
	suite.check(not first.is_processing() and not second.is_processing(), "unfocused markers sleep")
	Interaction.update_focus(first.position, Vector3.RIGHT)
	suite.check(first.is_processing() and not second.is_processing(), "only the focused marker animates")
	Interaction.update_focus(second.position, Vector3.RIGHT)
	suite.check(not first.is_processing() and second.is_processing(), "moving focus moves the animation")
	Interaction.clear_focus()
	suite.check(not second.is_processing(), "clearing focus stops the animation")

	var lamb := FarmAnimal.make("lamb")
	root.add_child(lamb)
	lamb.hop()
	suite.check(lamb.is_processing() and lamb.is_hopping(), "petting the lamb starts its hop timer")
	lamb._process(lamb._hopping + 0.01)
	suite.check(not lamb.is_processing() and lamb.anim.current_animation == FarmAnimal.IDLE, "the lamb breathes without a hop timer")

	var previous: String = Settings.get_value("scenery_quality")
	Settings.set_value("scenery_quality", "medium")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var person := CharacterModel.new().build(World.look_for("finn"))
	root.add_child(person)
	person.position = Vector3.FORWARD * 5.0
	person.animate(0.1, 0.0)
	var thigh := BodyMesh.Bone.L_THIGH
	var standing := person._skeleton.get_bone_pose_rotation(thigh)
	camera.position = Vector3.BACK * 100.0
	person.animate(0.1, 1.0)
	suite.check(person._phase > 0.0 and person._skeleton.get_bone_pose_rotation(thigh) == standing, "a distant walk advances without writing bones")
	camera.position = Vector3.ZERO
	person.animate(0.1, 1.0)
	suite.check(person._skeleton.get_bone_pose_rotation(thigh) != standing, "returning to the neighbour restores the stride immediately")
	root.free()
	Settings.set_value("scenery_quality", previous)
