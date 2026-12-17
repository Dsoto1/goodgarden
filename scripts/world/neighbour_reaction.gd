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
var _guest := false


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
				_guest = true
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
	_speak(words, "joy", false)
	var actor := model.get_parent()
	if actor is Wanderer:
		actor.pause_for(_duration)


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
	_elapsed = 0.0
	_duration = clampf(0.35 + words.split(" ", false).size() * 0.32, 1.0, 7.5)
	_strength = 0.78 if mood in ["joy", "wonder"] else (0.5 if mood == "smile" else 0.28)
	model.set_expression(mood)
	set_process(true)


func _process(delta: float) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	_elapsed += delta
	if _thanks and _elapsed >= 0.42 and _elapsed - delta < 0.42:
		model.set_expression("joy")
	var fade := smoothstep(0.0, 0.17, _elapsed) * smoothstep(0.0, 0.32, _duration - _elapsed)
	model.set_talking(fade if not still else 0.0)
	# One small hand lift for emphasis, then listen with relaxed arms.
	var lift := smoothstep(0.0, 0.45, _elapsed) * (1.0 - smoothstep(0.62, 1.35, _elapsed))
	model.gesture(lift * _strength * fade if not still else 0.0)
	if _thanks and dialogue_id.is_empty():
		var player := get_tree().get_first_node_in_group("player") as Player
		model.look_at_point(player.global_position + Vector3.UP * player.model.eye_height() if player else null)
	if _elapsed >= _duration:
		_stop()
	if _guest: # the house guest has no walking or idle animation driver
		model.animate(delta if is_processing() else 0.25, 0.0, still)


func _stop() -> void:
	if _thanks and dialogue_id.is_empty():
		model.look_at_point(null)
	_thanks = false
	model.set_talking(0.0)
	model.gesture(0.0)
	model.set_expression("smile")
	set_process(false)
