class_name NPC
extends Node3D
## A named character the child can talk to. Dialogue content comes from data
## (content/dialogue/<dialogue_id>.json); where the NPC stands each day comes
## from the day definition's "npcs" anchors.

var npc_id: String
var dialogue_id: String
var model: CharacterModel
var talk: Interactable
var routine: Node


static func create(id: String, look: Dictionary, dialogue: String) -> NPC:
	var npc := NPC.new()
	npc.name = id.capitalize()
	npc.npc_id = id
	npc.add_to_group("npc_%s" % id)
	npc.dialogue_id = dialogue
	npc.model = CharacterModel.new().build(look)
	npc.add_child(npc.model)
	MeshKit.solid(npc, Vector3(0.6, 1.6, 0.6), Vector3(0, 0.8, 0), 0.0, MeshKit.LAYER_CHARACTER)
	npc.talk = Interactable.create(npc, Vector3.ZERO, "Talk to %s" % Dialogue.character_name(id), npc._on_talk, 0.7, 1.95 * float(look.get("height", 1.0)))
	npc.talk.reach = 2.2
	npc.talk.gift_name = Dialogue.character_name(id)
	npc.talk.guide_jobs.append("npc.%s.greeted_day" % id)
	if id == "miriam":
		npc.talk.guide_jobs.append("thank_you_card")
	SpeechBubbles.register(npc, Dialogue.character_name(id), float(look.get("height", 1.0)))
	return npc


func _on_talk() -> void:
	Dialogue.start(dialogue_id)


func _process(delta: float) -> void:
	if routine and routine.step(delta):
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	# Keep listening when the child pauses to choose a reply.
	var near := player != null and player.global_position.distance_squared_to(global_position) < 4.5 * 4.5
	model.look_at_point(player.global_position + Vector3.UP * player.model.eye_height() if near else null)
	if near:
		var to := player.global_position - global_position
		var turn := 6.0 if Dialogue.active_id == dialogue_id else 2.0
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), minf(delta * turn, 1.0))
	model.animate(delta, 0.0, Settings.get_value("reduced_motion"))
