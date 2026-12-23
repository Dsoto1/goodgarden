extends RefCounted
## The lightweight world still hooks up each animation when it becomes useful.


static func run(suite: Node) -> void:
	var root := Node3D.new()
	suite.add_child(root)
	var first := Interactable.create(root, Vector3.ZERO, "First", Callable())
	var second := Interactable.create(root, Vector3.RIGHT * 5, "Second", Callable())
	suite.check(not first.is_processing() and not second.is_processing(), "usable things need no frame updates")
	Interaction.update_focus(first.position, Vector3.RIGHT)
	suite.check(not first.is_processing() and not second.is_processing(), "not even the focused one: its glow breathes in the shader")
	Interaction.update_focus(second.position, Vector3.RIGHT)
	suite.check(Interaction.focused == second and not second.is_processing(), "moving focus wakes nothing")
	var third := Interactable.create(root, second.position, "Third", Callable())
	second.enabled = false
	Interaction.update_focus(second.position, Vector3.RIGHT)
	suite.check(Interaction.focused == third, "a thing that has only just appeared beside the child is found at once")
	third.free()
	second.enabled = true
	Interaction.update_focus(second.position, Vector3.RIGHT)
	suite.check(Interaction.focused == second, "and one that has gone is let go")
	Interaction.clear_focus()
	suite.check(not second.is_processing() and not second.is_marked(), "clearing focus clears the glow")

	var lamb := FarmAnimal.make("lamb")
	root.add_child(lamb)
	var enabler := lamb.get_node("AnimateInView") as VisibleOnScreenEnabler3D
	suite.check(enabler.get_node(enabler.enable_node_path) == lamb.anim and lamb.can_process(), "visibility gates only the animal's bone player")
	lamb.set_moving(true, 0.3)
	suite.check(lamb.anim.current_animation == FarmAnimal.WALK and not lamb.anim.can_process(), "an offscreen animal can change gait while its skeleton sleeps")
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
	var stride := person._skeleton.get_bone_pose_rotation(thigh)
	var clock := person._phase
	camera.rotation.y = PI
	person.animate(0.1, 1.0)
	suite.check(person._phase > clock and person._skeleton.get_bone_pose_rotation(thigh) == stride, "nor is anyone posed behind the camera's back")
	person.position = Vector3.FORWARD * 3.0
	person.animate(0.1, 1.0)
	suite.check(person._skeleton.get_bone_pose_rotation(thigh) != stride, "but for those whose shadow could show")
	camera.rotation.y = 0.0
	var hen := Wanderer.new().setup(AnimalModel.make("chicken"), Engine.get_process_frames() + 1)
	root.add_child(hen)
	hen.position = Vector3.FORWARD * 60.0
	hen._target = hen.position + Vector3.RIGHT
	hen._wait = 0.0
	hen._process(0.05)
	suite.check(hen.position.x == 0.0, "a hen on the far side of the valley takes its steps a few at a time")
	hen._process(0.15)
	suite.check(is_equal_approx(hen.position.x, 0.2 * hen.speed), "and gets just as far")
	# Choose a neighbour whose distant step falls on a different frame.
	var walker := Wanderer.new().setup(CharacterModel.new().build(World.look_for("hannah")), Engine.get_process_frames() + 1)
	root.add_child(walker)
	walker.position = Vector3.FORWARD * 100.0
	walker._target = walker.position + Vector3.RIGHT
	walker._wait = 0.0
	walker._process(0.05)
	suite.check(walker.position.x == 0.0 and walker._t > 0.0, "a distant passerby's clock runs between steps")
	walker._process(0.15)
	suite.check(is_equal_approx(walker.position.x, 0.2 * walker.speed), "distant steps include elapsed time")
	walker._process(0.05)
	camera.position = walker.position + Vector3.BACK * 5.0
	walker._process(0.01)
	suite.check(is_equal_approx(walker.position.x, 0.21 * walker.speed), "the first visible step is immediate and has no catch-up jump")
	camera.position = Vector3.ZERO
	walker.pause_for(2.0)
	walker._process(0.05)
	suite.check(is_equal_approx(walker._face_player, 1.95), "an interaction always advances immediately")
	root.free()
	Settings.set_value("scenery_quality", previous)
