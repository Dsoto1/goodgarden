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
## The same for practise(): nothing in the village listens to this one.
signal practice_finished(def: ActivityDefinition, completed: bool)
## Every lesson of a planned unit is done, once for each unit
## (LearningPlan). Nothing is made of it yet.
signal unit_finished(unit_id: String)

const WORKSPACE_SCENE := "res://scenes/activities/activity_workspace.tscn"

## Where workspaces are shown; Main assigns its activity CanvasLayer.
var host: Node
var current: ActivityDefinition
var workspace: ActivityWorkspace
## The last work the child finished (as it was offered: day and level), so
## the finishing card can name it after `current` is cleared.
var last_completed: ActivityDefinition
## The board is open only for its own sake (see practise).
var practising := false
var _committed := false
var _helped := false
var _level := ""
## Whether the voice read out words the child was asked to read: true, false,
## or null when the lesson asked for no reading.
var _heard: Variant = null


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
	practising = false
	var def := Content.get_activity(activity_id).on_day(Days.current_day)
	var level := LearningRecord.level_of(activity_id)
	if WorldState.has_fact(completion_fact(activity_id)):
		var standing: Variant = WorldState.get_fact("made." + activity_id)
		def = def.done_before().at_level(level).with_other(standing if standing is Array else [])
	_open(def, level)
	return true


## The same board from any page: a lesson a grown-up picked, or the one in the
## morning letter. It is remembered as learning (LearningRecord, the plan and
## the grown-ups' notes) and changes nothing else: no job done, no gift, no
## journal page, nothing in the village. `level` "" is the child's own.
func practise(activity_id: String, level := "") -> bool:
	var def := Content.get_activity(activity_id)
	# With no garden open there is nobody to remember it for, and saving would
	# write an empty garden over the last one.
	if def == null or is_running() or not Settings.garden_active:
		return false
	practising = true
	_open(def, level if level in LearningRecord.LEVELS else LearningRecord.level_of(activity_id))
	return true


## A lesson done on another page with the child of the open garden. It is
## remembered just like practise().
func practised(activity_id: String, helped: bool, level: String) -> bool:
	var def := Content.get_activity(activity_id)
	if def == null or is_running() or not Settings.garden_active:
		return false
	_helped = helped
	_level = level
	_heard = null
	_remember(def, int(WorldState.get_fact(completion_fact(activity_id), 0)), true)
	SaveService.autosave()
	return true


func _open(def: ActivityDefinition, level: String) -> void:
	current = def.at_level(level)
	_level = level
	_helped = false
	_heard = null
	GameState.push_mode(GameState.Mode.REFLECTION if current.is_reflection() else GameState.Mode.ACTIVITY)
	Observations.record("activity_started", current.id)
	workspace = load(WORKSPACE_SCENE).instantiate()
	workspace.observed.connect(_on_observed)
	workspace.work_completed.connect(_commit.bind(workspace))
	workspace.finished.connect(_on_workspace_finished.bind(workspace))
	(host if is_instance_valid(host) else get_tree().root).add_child(workspace) # the runner outlives the gardens
	workspace.run(current)
	activity_started.emit(current)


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
	var before := int(WorldState.get_fact(completion_fact(def.id), 0))
	if practising:
		_remember(def, before, true)
		SaveService.autosave()
		return
	var tokens := {"day": Days.current_day, "activity": def.id}
	for step_id: String in results:
		for key: String in results[step_id]:
			tokens["%s.%s" % [step_id, key]] = results[step_id][key]
	WorldState.apply_effects(def.world_effects, tokens)
	if tokens.has("story.keepsake"):
		WorldState.set_fact("chapel.keepsake", tokens["story.keepsake"])
	WorldState.increment(completion_fact(def.id))
	WorldState.set_fact("activity.%s.last_day" % def.id, Days.current_day)
	_remember(def, before)
	last_completed = def
	if not def.journal_line.is_empty():
		# Practical work leaves a stamp on the day's journal page; stories
		# and prayers are not "done", so they keep only their words.
		var details := {} if def.ends_quietly() else {"stamp": DoneSeal.stamp_icon(def), "new": true}
		Journal.add("work", tr(def.journal_line), def.id, details)
	_offer_real_world_invitation(def)
	activity_committed.emit(def)
	SaveService.autosave()


## What a grown-up may want to look back on. Stories and prayers are only met:
## nothing says they were done alone, or at which level.
func _remember(def: ActivityDefinition, before: int, practice := false) -> void:
	Observations.record("activity_completed", def.id, {} if def.ends_quietly() else {"level": _level, "practice": practice, "heard": _heard})
	LearningRecord.note(def.id, not _helped and not def.ends_quietly(), _level, before)
	var unit := LearningPlan.finished(def.id)
	if not unit.is_empty():
		Milestones.remember(unit)
		unit_finished.emit(unit)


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
	if practising:
		practising = false
		practice_finished.emit(def, completed)
	else:
		activity_finished.emit(def, completed)


func _offer_real_world_invitation(def: ActivityDefinition) -> void:
	if def.real_world_invitation.is_empty() or not Settings.get_value("real_world_invitations"):
		return
	var rwi := Content.get_real_world(def.real_world_invitation)
	if not rwi.is_empty():
		Journal.add("real_world", tr(str(rwi.get("text", ""))), def.real_world_invitation)


func _on_observed(kind: String, data: Dictionary) -> void:
	if current:
		if kind == "help_requested":
			_helped = true
			# Only the part number helps disambiguate a demonstration on a
			# multi-part lesson. No answers, coordinates or words are kept.
			data = {}
			if workspace and current.steps.size() > 1 and not current.ends_quietly():
				data["part"] = workspace.step_index + 1
		if kind == "words_heard" or (kind == "words_to_read" and _heard == null):
			_heard = kind == "words_heard"
		Observations.record(kind, current.id, data)


static func completion_fact(activity_id: String) -> String:
	return "activity.%s.completed" % activity_id
