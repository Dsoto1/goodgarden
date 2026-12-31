extends Node
## DialogueService: runs small, data-authored conversations.
##
## A dialogue file lists entry points guarded by WorldState conditions; the
## first matching entry starts the conversation, so characters naturally
## remember what the child has done. Nodes may carry actions that run when the
## node is shown or a choice is picked. Activities requested by dialogue start
## after the conversation closes, so the two never overlap.

signal conversation_started(dialogue_id: String)
## {"speaker": id, "name": display name, "text": String, "choices": Array[String],
##  "greeting": bool, "reply": String}. "reply" is what the child says to move on (the Next
## button): a greeting the first time they meet a grown-up each day, a goodbye
## on the last line ("Let's begin!" when work together follows), or a node's
## own "reply" ("You're welcome, Ruth!"). Job choices carry their own
## pictures and short verbs. The neighbour greets the child above them.
signal line_shown(line: Dictionary)
signal conversation_ended(dialogue_id: String)
## A grown-up the child already heard out today waves instead of talking.
signal waved(speaker: String, words: String)

var active_id := ""
var _data: Dictionary
var _node: Dictionary
var _queued_activity := ""
var _first_line := false
var _heard_start := ""
var _finished := false # the talk reached its last line (not cut short)
## What a grown-up says when the child comes back after hearing them out.
## A dialogue entry can give its own ("again": "...").
const AGAIN := ["Hello again, little gardener!", "Lovely to see you again!", "Off you go and enjoy the day!", "I'm glad you came by."]


func is_active() -> bool:
	return not active_id.is_empty()


func start(dialogue_id: String) -> bool:
	if is_active():
		return false
	var data := Content.get_dialogue(dialogue_id)
	if data.is_empty():
		push_warning("Dialogue: unknown dialogue '%s'" % dialogue_id)
		return false
	var start_node := ""
	for entry: Dictionary in data.get("entries", []):
		if WorldState.matches(entry.get("when", [])):
			start_node = entry["start"]
			break
	if start_node.is_empty():
		return false
	if heard_today(dialogue_id, start_node) and not _leads_to_work(data, start_node):
		# The child has already heard this today and nothing waits on it:
		# a wave and a short line instead of the whole talk again.
		_wave(data, start_node)
		return true
	active_id = dialogue_id
	_heard_start = start_node
	_finished = false
	_data = data
	_queued_activity = ""
	GameState.push_mode(GameState.Mode.DIALOGUE)
	conversation_started.emit(dialogue_id)
	_first_line = true
	_show(start_node)
	return true


## Moves past a line without choices.
func advance() -> void:
	if not is_active():
		return
	if _node.get("choices", []).size() > 0:
		return
	if _first_line:
		_mark_greeted()
	var next := str(_node.get("next", ""))
	if next.is_empty():
		_finished = true
		end()
	else:
		_show(next)


func choose(index: int) -> void:
	if not is_active():
		return
	var choices: Array = _node.get("choices", [])
	if index < 0 or index >= choices.size():
		return
	var choice: Dictionary = choices[index]
	if _first_line:
		_mark_greeted()
	_run_actions(choice.get("actions", []))
	var next := str(choice.get("next", ""))
	if next.is_empty():
		_finished = true
		end()
	else:
		_show(next)


func end() -> void:
	if not is_active():
		return
	var finished := active_id
	if _finished:
		_finished = false
		WorldState.set_fact("talk.%s.heard" % finished, "%d:%s" % [Days.current_day, _heard_start])
	active_id = ""
	_node = {}
	GameState.pop_mode(GameState.Mode.DIALOGUE)
	conversation_ended.emit(finished)
	if not _queued_activity.is_empty():
		var activity := _queued_activity
		_queued_activity = ""
		ActivityRunner.start(activity)


func current_line() -> Dictionary:
	return _line_for(_node) if is_active() else {}


func _show(node_id: String) -> void:
	var nodes: Dictionary = _data.get("nodes", {})
	if not nodes.has(node_id):
		push_warning("Dialogue: '%s' has no node '%s'" % [active_id, node_id])
		end()
		return
	_node = opening(nodes, node_id) if _first_line else nodes[node_id]
	_run_actions(_node.get("actions", []))
	line_shown.emit(_line_for(_node))


## Let a neighbour greet the child and offer a job on the same page.
## Join only a plain question from the same speaker. Keep the greeting's
## own actions (e.g. first meeting) and never change the shared dialogue.
static func opening(nodes: Dictionary, id: String) -> Dictionary:
	var first: Dictionary = nodes[id]
	if not first.has("next") or first.has("choices") or first.has("reply") or first.has("speaker"):
		return first
	var offer: Dictionary = nodes.get(first.next, {})
	if not offer.has("choices") or not offer.keys().all(func(k: String) -> bool: return k in ["text", "mood", "choices"]):
		return first
	for choice: Dictionary in offer.choices:
		if choice.get("actions", []).any(func(a: Dictionary) -> bool: return a.get("op") == "start_activity"):
			var joined := first.duplicate()
			joined.erase("next")
			joined["question"] = offer.text
			joined["choices"] = offer.choices
			return joined
	return first


## Manners are part of every conversation: the child greets each grown-up the
## first time they meet that day, and says goodbye when the talk is done.
func _reply_for(node: Dictionary, speaker: String) -> String:
	if speaker == "narrator" or speaker.is_empty() or not node.get("choices", []).is_empty():
		return tr(str(node.get("reply", "")))
	var name := character_name(speaker)
	var greet := _first_line and not _greeted_today(speaker)
	if node.has("reply"):
		return (tr("Hello!") + " " if greet else "") + tr(str(node["reply"]))
	if greet:
		return tr("Hello, %s!") % name
	if str(node.get("next", "")).is_empty():
		# Work together comes next, so it isn't goodbye yet.
		return tr("Let's begin!") if not _queued_activity.is_empty() else tr("Goodbye, %s!") % name
	return ""


func _greeted_today(speaker: String) -> bool:
	return int(WorldState.get_fact("npc.%s.greeted_day" % speaker, 0)) == Days.current_day


func _mark_greeted() -> void:
	_first_line = false
	var speaker := str(_node.get("speaker", _data.get("speaker", "")))
	if speaker != "narrator" and not speaker.is_empty():
		WorldState.set_fact("npc.%s.greeted_day" % speaker, Days.current_day)


func _line_for(node: Dictionary) -> Dictionary:
	var speaker := str(node.get("speaker", _data.get("speaker", "")))
	var choices: Array[String] = []
	var icons: Array[String] = []
	var words := tr(str(node.get("text", "")))
	if node.has("question"):
		words += " " + tr(str(node.question))
	# Keep the greeting above a pictured choice instead of repeating it
	# inside every button. Plain conversation still uses a spoken reply.
	var greet := _first_line and speaker != "narrator" and not speaker.is_empty() and not _greeted_today(speaker)
	var replies: Array = node.get("choices", [])
	var hello := greet and not replies.any(func(c: Dictionary) -> bool: return c.has("icon"))
	for c: Dictionary in replies:
		icons.append(str(c.get("icon", "")))
		choices.append((tr("Hello!") + " " if hello else "") + tr(str(c.get("text", ""))))
	return {
		"speaker": speaker,
		"name": character_name(speaker),
		"text": words,
		"icons": icons,
		"greeting": greet,
		"mood": str(node.get("mood", "smile")),
		"choices": choices,
		"reply": _reply_for(node, speaker),
	}


func _run_actions(actions: Array) -> void:
	for action: Dictionary in actions:
		match action.get("op", ""):
			"start_activity":
				_queued_activity = str(action.get("id", ""))
			"set_fact", "set", "increment", "clear":
				var effect := action.duplicate()
				effect["op"] = "set" if action["op"] == "set_fact" else action["op"]
				WorldState.apply_effects([effect], {"day": Days.current_day})
			var unknown:
				push_warning("Dialogue: unknown action '%s'" % unknown)


static func character_name(speaker_id: String) -> String:
	var characters: Dictionary = Content.get_world("characters").get("characters", {})
	return str(characters.get(speaker_id, {}).get("name", speaker_id.capitalize()))


## True when the child heard this conversation through to the end today.
static func heard_today(dialogue_id: String, start_node: String) -> bool:
	return str(WorldState.get_fact("talk.%s.heard" % dialogue_id, "")) == "%d:%s" % [Days.current_day, start_node]


## True when some path from `start_node` starts an activity: the child may
## have said "not yet", so the offer is made again.
static func _leads_to_work(data: Dictionary, start_node: String) -> bool:
	var nodes: Dictionary = data.get("nodes", {})
	var seen := {}
	var queue := [start_node]
	while not queue.is_empty():
		var id := str(queue.pop_back())
		if seen.has(id) or not nodes.has(id):
			continue
		seen[id] = true
		var node: Dictionary = nodes[id]
		var steps: Array = [node]
		steps.append_array(node.get("choices", []))
		for step: Dictionary in steps:
			for action: Dictionary in step.get("actions", []):
				if action.get("op", "") == "start_activity":
					return true
			if not str(step.get("next", "")).is_empty():
				queue.append(str(step.next))
	return false


func _wave(data: Dictionary, start_node: String) -> void:
	var speaker := str(data.get("speaker", ""))
	var words := ""
	for entry: Dictionary in data.get("entries", []):
		if entry.get("start", "") == start_node:
			words = str(entry.get("again", ""))
	if words.is_empty():
		var count := int(WorldState.get_fact("talk.waves", 0))
		WorldState.set_fact("talk.waves", count + 1)
		words = AGAIN[count % AGAIN.size()]
	waved.emit(speaker, tr(words))
	get_tree().call_group("main", "show_caption", "%s: %s" % [character_name(speaker), tr(words)], 3.0)
