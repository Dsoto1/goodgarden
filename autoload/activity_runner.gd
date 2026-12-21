extends Node
## ActivityRunner: turns an ActivityDefinition into a running workspace.
##
## The runner owns the lifecycle shared by every activity: checking
## prerequisites, opening the reusable workspace, recording observations,
## applying world effects, journaling and autosaving. Workspaces and
## primitives never write world state themselves, so a gardening row, a table
## setting and a Scripture material all finish the same way.

signal activity_started(def: ActivityDefinition)
## Durable consequences belong here. The closing words may still be playing.
signal activity_committed(def: ActivityDefinition)
## `completed` is false when the child set the work aside to finish later.
signal activity_finished(def: ActivityDefinition, completed: bool)

const WORKSPACE_SCENE := "res://scenes/activities/activity_workspace.tscn"

## Where workspaces are shown; Main assigns its activity CanvasLayer.
var host: Node
var current: ActivityDefinition
var workspace: ActivityWorkspace
## The last work the child finished (as it was offered: day and level), so
## the finishing card can name it after `current` is cleared.
var last_completed: ActivityDefinition
var _committed := false


func is_running() -> bool:
	return current != null


func can_start(activity_id: String) -> bool:
	var def := Content.get_activity(activity_id)
	if def == null or is_running():
		return false
	if def.replay == "once" and WorldState.has_fact(completion_fact(def.id)):
		return false
	return WorldState.matches(def.prerequisites)


func start(activity_id: String) -> bool:
	if not can_start(activity_id):
		push_warning("ActivityRunner: cannot start '%s' now" % activity_id)
		return false
	current = Content.get_activity(activity_id).on_day(Days.current_day).at_level(str(Settings.get_value("work_level")))
	GameState.push_mode(GameState.Mode.REFLECTION if current.is_reflection() else GameState.Mode.ACTIVITY)
	Observations.record("activity_started", current.id)
	workspace = load(WORKSPACE_SCENE).instantiate()
	workspace.observed.connect(_on_observed)
	workspace.work_completed.connect(_commit.bind(workspace))
	workspace.finished.connect(_on_workspace_finished.bind(workspace))
	(host if host else get_tree().root).add_child(workspace)
	workspace.run(current)
	activity_started.emit(current)
	return true


## Only unfinished boards can be set aside. A child leaving during the
## closing words has already done the work.
func set_aside() -> void:
	if is_running():
		_finish()


func _on_workspace_finished(results: Dictionary, source: ActivityWorkspace) -> void:
	if source != workspace:
		return
	_commit(results, source)
	_finish()


## Commit at the last successful action, before the feedback timer and
## closing story. Dismissing the board must never award the work twice.
func _commit(results: Dictionary, source: ActivityWorkspace) -> void:
	if _committed or source != workspace:
		return
	_committed = true
	var def := current
	var tokens := {"day": Days.current_day, "activity": def.id}
	for step_id: String in results:
		for key: String in results[step_id]:
			tokens["%s.%s" % [step_id, key]] = results[step_id][key]
	WorldState.apply_effects(def.world_effects, tokens)
	if tokens.has("story.keepsake"):
		WorldState.set_fact("chapel.keepsake", tokens["story.keepsake"])
	WorldState.increment(completion_fact(def.id))
	WorldState.set_fact("activity.%s.last_day" % def.id, Days.current_day)
	Observations.record("activity_completed", def.id)
	last_completed = def
	if not def.journal_line.is_empty():
		# Practical work leaves a stamp on the day's journal page; stories
		# and prayers are not "done", so they keep only their words.
		var details := {} if def.ends_quietly() else {"stamp": DoneSeal.stamp_icon(def), "new": true}
		Journal.add("work", tr(def.journal_line), def.id, details)
	_offer_real_world_invitation(def)
	activity_committed.emit(def)
	SaveService.autosave()


func _finish() -> void:
	var def := current
	var completed := _committed
	_committed = false
	if not completed:
		Observations.record("activity_set_aside", def.id)
	if is_instance_valid(workspace):
		workspace.queue_free()
	workspace = null
	current = null
	GameState.pop_mode(GameState.Mode.REFLECTION if def.is_reflection() else GameState.Mode.ACTIVITY)
	activity_finished.emit(def, completed)


func _offer_real_world_invitation(def: ActivityDefinition) -> void:
	if def.real_world_invitation.is_empty() or not Settings.get_value("real_world_invitations"):
		return
	var rwi := Content.get_real_world(def.real_world_invitation)
	if not rwi.is_empty():
		Journal.add("real_world", tr(str(rwi.get("text", ""))), def.real_world_invitation)


func _on_observed(kind: String, data: Dictionary) -> void:
	if current:
		Observations.record(kind, current.id, data)


static func completion_fact(activity_id: String) -> String:
	return "activity.%s.completed" % activity_id
