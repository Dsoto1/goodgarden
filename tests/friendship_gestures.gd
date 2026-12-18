extends RefCounted
## A memory is a conversation in gestures too. Check the actual joints,
## from the first look up through the moment a player walks away.

const B := BodyMesh.Bone
const LINE := "I saw a little green hook this morning. One of your beans!"


static func run(suite: Node) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	GameState.push_mode(GameState.Mode.EXPLORE)
	var child := Player.new()
	suite.add_child(child)
	var model := child.model
	var actor := NPC.create("miriam", World.look_for("miriam"), "miriam")
	suite.add_child(actor)
	actor.position = Vector3.FORWARD * 1.5
	actor.rotation.y = PI
	Interaction.update_focus(child.position, child.facing())
	var reaction := actor.talk.get_node("NeighbourReaction")
	var hands := model._skeleton
	model.animate(0.1, 0.0)
	var rest := hands.get_bone_global_pose(B.R_HAND).origin
	var at := child.transform
	reaction.remember(LINE)
	reaction._process(0.4)
	suite.check(actor.model._gesture > 0.8 and not model._echo, "the friend speaks first")
	child.wave_back()
	reaction._process(0.5)
	suite.check(not model._echo, "a memory waits for the passing wave")
	child._greeting = -1.0
	reaction._process(0.1)
	suite.check(model._echo and model._echo.sign == "petal" and not model.personality, "the gardener borrows Miriam's sign just once")
	for i in 15:
		reaction._process(0.05)
		model.animate(0.05, 0.0)
	var raised := hands.get_bone_global_pose(B.R_HAND).origin
	suite.check(raised.y > rest.y + 0.35 and raised.x > 0.42 and model._head_pitch > 0, "the gardener opens a hand and looks up")
	suite.check(actor.model._expr_target == CharacterModel.MOODS.joy and model._face_ink.get_shader_parameter("mood").x > 1.4, "they smile together")
	for i in 18:
		reaction._process(0.05)
		model.animate(0.05, 0.0)
	suite.check(not model._echo and child.transform == at and hands.get_bone_global_pose(B.R_HAND).origin.distance_to(rest) < 0.03, "the hands settle without moving the gardener")
	var captain := CharacterModel.new().build(World.look_for("mara"))
	suite.add_child(captain)
	model.echo_greeting(captain)
	model.animate(0.5, 0.0)
	var salute := hands.get_bone_global_pose(B.R_HAND).origin
	suite.check(salute.y > raised.y + 0.2 and salute.x < raised.x - 0.2, "the captain gets a salute in return")
	model.animate(0.05, 1.0)
	suite.check(not model._echo and model._glance_left == 0.0, "the first step cancels the imitation")
	model.echo_greeting(captain)
	model.animate(0.05, 0.0, true)
	suite.check(not model._echo, "Less motion interrupts an active reply")
	Settings.set_value("reduced_motion", true)
	reaction.remember(LINE)
	reaction._process(1.0)
	suite.check(not model._echo and actor.model._gesture == 0.0 and actor.model._expr_target == CharacterModel.MOODS.delighted, "a quiet memory keeps its warm expression")
	Interaction.clear_focus()
	captain.free()
	actor.free()
	child.free()
	GameState.pop_mode(GameState.Mode.EXPLORE)
	Settings.set_value("reduced_motion", still)
