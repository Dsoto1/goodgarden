extends RefCounted
## Compare the cast at the same instant in a greeting. Measure the children
## at rest so hats, hairstyles and idle poses do not affect their height.

const B := BodyMesh.Bone
const ADULTS := ["miriam", "tobias", "ruth", "amos", "greta", "elias", "mara", "finn", "hannah", "silas"]


static func run(suite: Node) -> void:
	var wash := load("res://assets/pigment.png") as Texture2D
	suite.check(wash.get_size() == Vector2(256,256), "the brush sheet fits the tablet texture budget")
	for kind: String in ["face","solid","ground","cloth","foliage"]:
		suite.check(Style.shader(kind).get_default_texture_parameter(&"pigment") == wash, kind + " shares the same brush texture")
	var poses := {}
	var faces := {}
	for id: String in ADULTS:
		var look := World.look_for(id)
		var actor := CharacterModel.new().build(look)
		suite.add_child(actor)
		suite.check(look.get("person") == id and actor.personality and actor.personality.person == id, id + " has a personality of their own")
		var body := actor._skeleton.get_node("Body") as MeshInstance3D
		suite.check(body.material_override.shader == Style.shader("cloth") and body.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] != null, id + " carries the wash with their clothes")
		var hat := actor._crown.get_node("Batched") as MeshInstance3D
		suite.check(hat.mesh.get_surface_count() == 1 and hat.material_override.get_shader_parameter("tailored") == true, id + " shares a single surface for hair and headwear")
		var face := actor._face_ink
		var features := [face.get_shader_parameter("eye_shape"), face.get_shader_parameter("smile_shape")]
		faces[features] = true
		poses[_greeting(suite, actor, id)] = true
		actor.free()
	suite.eq(faces.size(), ADULTS.size(), "every neighbour has a different combination of eyes and smile")
	suite.eq(poses.size(), ADULTS.size(), "every named neighbour greets differently")
	var portraits := preload("res://scripts/world/villager_faces.gd").FACES
	var all_roles := CharacterModel.Manner.MANNERS.keys() + CharacterModel.Manner.COMPANY.keys()
	suite.check(all_roles.size() == 32 and portraits.has_all(all_roles), "all 32 village, market and roadside roles have a face and manner")

	var sam := World.look_for("sam")
	var visitor := CharacterModel.new().build(sam)
	suite.check(sam.get("person") == "sam" and visitor.personality != null and visitor.eye_height() > 1.35, "Sam has a shared adult look for the library and supper")
	visitor.free()
	var villagers: Array = Content.get_world("characters").villagers
	var seen := {}
	for look: Dictionary in villagers:
		var id: String = look.get("person", "")
		if not id.is_empty() and id not in ADULTS and id != "sam":
			seen[id] = true
	suite.check(villagers.size() == 5 and seen.size() == 5, "all five passers-by have distinct identities")

	_child(suite, "player", Player.current_look())
	for friend: Array in HideAndSeek.FRIENDS:
		_child(suite, str(friend[0]).to_lower(), friend[1])
	for trip: Array in Roadside.TRAVELLERS:
		var traveller: Dictionary = trip[3]
		suite.check(traveller.get("person") in CharacterModel.Manner.COMPANY, "the traveller has a greeting for road %s" % trip[0])
		if traveller.has("gender"):
			_child(suite, traveller.person, traveller)


static func _greeting(suite: Node, actor: CharacterModel, id: String) -> Array:
	var hand := B.L_HAND if actor._carrying else B.R_HAND
	var bones := actor._skeleton
	actor.animate(0.3, 0.0, true)
	var rest := bones.get_bone_global_pose(hand).origin
	actor.personality.greet()
	for frame in 12:
		actor.animate(0.05, 0.0)
	suite.check(bones.get_bone_global_pose(hand).origin.y > rest.y + 0.13, id + " greets a child without waiting for a conversation")
	actor.gesture(1.0)
	actor.set_expression("joy")
	for i in 8:
		actor.animate(0.05, 0.0)
	var joy: Vector4 = actor._face_ink.get_shader_parameter("mood")
	var wave := bones.get_bone_global_pose(hand).origin
	suite.check(joy.x > 1.0 and wave.y > rest.y + 0.13, id + " smiles and lifts a free hand")
	var head := bones.get_bone_pose_rotation(B.HEAD).get_euler()
	# Compare visible differences, ignoring small shifts from breathing.
	var pose := [head.snapped(Vector3.ONE * 0.04), wave.snapped(Vector3.ONE * 0.04)]
	actor.gesture(0.0)
	actor.set_expression("concern")
	var lowered := false
	for i in 48:
		actor.animate(0.05, 0.0)
		if bones.get_bone_global_pose(hand).origin.distance_to(rest) < 0.1:
			lowered = true
	var concern: Vector4 = actor._face_ink.get_shader_parameter("mood")
	suite.check(concern.x < 0.0 and lowered, id + " lowers the hand and follows a change of expression")
	suite.check(_stays_still(actor), id + " stays still between lines with Less motion")
	return pose


static func _stays_still(actor: CharacterModel) -> bool:
	var bones := actor._skeleton
	actor.animate(0.5, 0.0, true)
	var still: Array[Transform3D] = []
	for joint in bones.get_bone_count():
		still.append(bones.get_bone_pose(joint))
	actor.animate(1.4, 0.0, true)
	for joint in bones.get_bone_count():
		if not bones.get_bone_pose(joint).is_equal_approx(still[joint]):
			return false
	return true


static func _child(suite: Node, id: String, look: Dictionary) -> void:
	var actor := CharacterModel.new().build(look)
	suite.add_child(actor)
	if id == "player":
		suite.check(actor.personality == null, "the player keeps control of the gardener")
	else:
		suite.check(look.get("person") == id and look.get("gender") in ["girl", "boy"] and actor.personality != null, id + " has a distinct playmate look")
	var skull := actor._head.get_node("Skull") as MeshInstance3D
	var head := actor._skeleton.global_transform * actor._skeleton.get_bone_global_rest(B.HEAD)
	var top := (head * actor._head.transform * skull.transform * skull.get_aabb()).end.y
	suite.check(absf(top - 1.17) < 0.11, "%s has child proportions (%.2f m)" % [id, top])
	suite.check(absf(actor.eye_height() - 1.04) < 0.10 and actor.eye_height() < top, "%s looks across at other children (%.2f m)" % [id, actor.eye_height()])
	actor.free()
