extends Node
## The recipient's expression and hands follow the words, not the time the
## child takes to read a line. Only the current speaker needs frame updates.

var model: CharacterModel
var dialogue_id := ""
var speaker_id := ""
var _duration := 0.0
var _elapsed := 0.0
var _strength := 0.0
var _thanks := false
var _waiting_for_reply := false
var _reply_at := -1.0


func _ready() -> void:
	set_process(false)
	var target := get_parent() as Interactable
	var actor := target.get_parent()
	if actor is NPC:
		model = actor.model
		dialogue_id = actor.dialogue_id
		speaker_id = actor.npc_id
	elif actor is Wanderer:
		model = actor.model as CharacterModel
		dialogue_id = actor.talk_dialogue_id
		speaker_id = dialogue_id
	elif actor is CharacterModel:
		model = actor # the Saturday picnic, kites and snowman
	else:
		# A supper guest shares a group with the plate and stool.
		for child in actor.get_children():
			if child is CharacterModel:
				model = child
				break
	if not model:
		return
	if not actor.is_in_group(SpeechBubbles.GROUP) and not model.is_in_group(SpeechBubbles.GROUP):
		SpeechBubbles.register(model, Gifts.speaker(target.gift_name), model.eye_height() / 1.6)
	add_to_group("recipient_" + target.gift_name.to_snake_case())
	if not dialogue_id.is_empty():
		Dialogue.line_shown.connect(_on_line)
		Dialogue.conversation_ended.connect(_on_end)
	Days.day_started.connect(_on_day)
	_on_day(Days.current_day)


func _on_day(_day: int) -> void:
	_stop()
	var who := (get_parent() as Interactable).gift_name
	wear(Gifts.received(who))


func wear(n: int) -> void:
	# The same character can be present as a guest or a market trader.
	# Tell the prop builder whose journal entry belongs to this model.
	model.set_meta(&"flower_recipient", (get_parent() as Interactable).gift_name)
	model.hold_gift(n)


func thank(words: String) -> void:
	if not model:
		return
	var child := get_tree().get_first_node_in_group("player") as Player
	if child and child.global_position.distance_to(model.global_position) <= 3.0:
		child.give_flowers_to(model)
	_speak(words, "wonder", true)
	var actor := model.get_parent()
	if actor is Wanderer:
		actor.pause_for(maxf(4.5, _duration))
	AnimalMoments.hearts(model, Vector3.UP * (model.eye_height() + 0.35))


func remember(words: String) -> void:
	if not model:
		return
	# Keep the speaker's eyes open while the gardener watches their hands.
	_speak(words, "delighted", false)
	_waiting_for_reply = model.personality != null and not Settings.get_value("reduced_motion")
	var actor := model.get_parent()
	if actor is Wanderer:
		actor.pause_for(_duration)


## One playful imitation if the child lingers. Never interrupt a wave,
## steer the child, or hold up an errand for a prettier pose.
func _answer() -> void:
	if not GameState.is_exploring() or Interaction.focused != get_parent() or _elapsed > 1.8:
		_waiting_for_reply = false
		return
	var child := get_tree().get_first_node_in_group("player") as Player
	if not child or child._greeting >= 0.0:
		return
	_waiting_for_reply = false
	var toward := model.global_position - child.global_position
	if child._giving > 0.0 or child.walk_goal() != null or child.facing().dot(toward) <= 0.0:
		return
	child.model.echo_greeting(model)
	_reply_at = _elapsed


func _on_line(line: Dictionary) -> void:
	if Dialogue.active_id != dialogue_id:
		return
	if line.get("speaker", "") != speaker_id:
		_stop()
		return
	_speak(line["text"], line["mood"], false)


func _on_end(id: String) -> void:
	if id == dialogue_id:
		_stop()


func _speak(words: String, mood: String, thanks: bool) -> void:
	_thanks = thanks
	_waiting_for_reply = false
	_reply_at = -1.0
	_elapsed = 0.0
	_duration = clampf(0.35 + words.split(" ", false).size() * 0.32, 1.0, 7.5)
	_strength = 1.0 if mood in ["joy", "wonder", "delighted"] else (0.76 if mood == "smile" else 0.48)
	model.set_expression(mood)
	set_process(true)


func _process(delta: float) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	_elapsed += delta
	if _thanks and _elapsed >= 0.42 and _elapsed - delta < 0.42:
		model.set_expression("joy")
	if _waiting_for_reply and _elapsed >= 0.78:
		if still:
			_waiting_for_reply = false
		else:
			_answer()
	if _reply_at >= 0.0:
		var t := _elapsed - _reply_at
		if still or t >= 1.04:
			model.set_expression("delighted")
			_reply_at = -1.0
		elif t >= 0.53 and t - delta < 0.53:
			model.set_expression("joy")
	var fade := smoothstep(0.0, 0.17, _elapsed) * smoothstep(0.0, 0.32, _duration - _elapsed)
	model.set_talking(fade if not still else 0.0)
	# One small hand lift for emphasis, then listen with relaxed arms.
	var beat := _elapsed * (model.personality.tempo if model.personality else 1.0)
	var lift := smoothstep(0.0, 0.38, beat) * (1.0 - smoothstep(0.73, 1.47, beat))
	model.gesture(lift * _strength * fade if not still else 0.0)
	if _thanks and dialogue_id.is_empty():
		var player := get_tree().get_first_node_in_group("player") as Player
		model.look_at_point(player.global_position + Vector3.UP * player.model.eye_height() if player else null)
	if _elapsed >= _duration:
		_stop()


func _stop() -> void:
	if _thanks and dialogue_id.is_empty():
		model.look_at_point(null)
	_thanks = false
	model.set_talking(0.0)
	model.gesture(0.0)
	model.set_expression("smile")
	set_process(false)
