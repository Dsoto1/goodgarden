class_name ActivityDefinition
extends RefCounted
## Typed view over one activity's JSON definition (content/activities/*.json).
##
## Content authors write JSON; systems read this class. Keeping the parse in one
## place means the runner, validator and parent tools agree on what a field
## means. See docs/CONTENT_GUIDE.md for the authoring reference.

enum Mode { TASK, REFLECTION }

var id: String
var title: String
var mode: Mode = Mode.TASK
var location: String
## Free-form readiness hints, e.g. {"ages": [5, 8], "math": "counting_to_12"}.
var readiness: Dictionary
var concepts: PackedStringArray
var formation_themes: PackedStringArray
## Visual style of the close-up work surface ("soil_bed", "wood_table", "atrium_felt").
var surface: String
## WorldState conditions that must hold before the activity is offered.
var prerequisites: Array
## Lines spoken before the first step: [{"speaker": "miriam", "text": "..."}].
var intro: Array
var steps: Array
var outro: Array
## Facts written when the activity is completed; strings may use $tokens.
var world_effects: Array
## "free" (repeat whenever the child chooses) or "once".
var replay: String
var real_world_invitation: String
## Child-facing sentence added to the Journal on completion.
var journal_line: String
## Optional words said to the child when the work is finished, naming what
## they did ("Your beans are planted!"). Without it, the first sentence of
## the journal line is turned to "you" (see DoneSeal.achievement_for).
var achievement: String
## Gentle line shown when the child tries it but it isn't available right now.
var unavailable_text: String
var review_status: String
var source: Dictionary
## Changes for older children (about 7-8): "intro", "outro", "journal_line" and
## "achievement" replace the usual ones; each step may also carry its own
## "older" settings. See at_level().
var older: Dictionary
## The same for the oldest (about 9-10), on top of "older".
var oldest: Dictionary
## Alternative boards and narration for specific days of a repeatable job.
## The original ID, prerequisites and completion effects always stay the same.
var variations: Array
## Words for doing it again: "intro", "outro" and "journal_line" as they are
## once the child has done this work before. See done_before().
var again: Dictionary
## True when the heart of the activity is a prayer (a grace, a thank-you to
## God). Like a chapel story it ends quietly: no "Done!" seal and no confetti,
## so the prayer itself is never the thing accomplished.
var prayer: bool


static func from_dict(data: Dictionary) -> ActivityDefinition:
	var def := ActivityDefinition.new()
	def.id = str(data.get("id", ""))
	def.title = str(data.get("title", def.id))
	def.mode = Mode.REFLECTION if data.get("mode", "task") == "reflection" else Mode.TASK
	def.location = str(data.get("location", ""))
	def.readiness = data.get("readiness", {})
	def.concepts = PackedStringArray(data.get("concepts", []))
	def.formation_themes = PackedStringArray(data.get("formation_themes", []))
	def.surface = str(data.get("surface", "wood_table"))
	def.prerequisites = data.get("prerequisites", [])
	def.intro = data.get("intro", [])
	def.steps = data.get("steps", [])
	def.outro = data.get("outro", [])
	def.world_effects = data.get("world_effects", [])
	def.replay = str(data.get("replay", "free"))
	def.real_world_invitation = str(data.get("real_world_invitation", ""))
	def.journal_line = str(data.get("journal_line", ""))
	def.achievement = str(data.get("achievement", ""))
	def.unavailable_text = str(data.get("unavailable_text", ""))
	def.review_status = str(data.get("review_status", ""))
	def.source = data.get("source", {})
	def.older = data.get("older", {})
	def.oldest = data.get("oldest", {})
	def.variations = data.get("variations", [])
	def.again = data.get("again", {})
	def.prayer = bool(data.get("prayer", false))
	return def


func _copy() -> ActivityDefinition:
	var def := ActivityDefinition.new()
	for prop: Dictionary in get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			def.set(prop["name"], get(prop["name"]))
	return def


## Pick the same work even after a restart or a skipped day. Select this
## before the work level so the new steps can carry their own older settings.
func on_day(day: int) -> ActivityDefinition:
	for choice: Dictionary in variations:
		# Godot parses JSON numbers as floats. Array.has needs the same type.
		var dates: Array = choice.get("days", [])
		if day in dates or float(day) in dates:
			return with_variation(choice)
	return self


func with_variation(choice: Dictionary) -> ActivityDefinition:
	var def := _copy()
	def.variations = []
	def.intro = choice.get("intro", intro)
	def.steps = choice.get("steps", steps)
	def.outro = choice.get("outro", outro)
	def.journal_line = str(choice.get("journal_line", journal_line))
	# A different board on this date did different work: name that work.
	def.achievement = str(choice.get("achievement", "" if choice.has("journal_line") else achievement))
	def.older = choice.get("older", {})
	def.oldest = choice.get("oldest", {})
	return def


## The same board on another day, with words that fit: nobody says "Tomorrow's
## the fair!" twice. They are for every level, so the older children's own
## words from the first time go too.
func done_before() -> ActivityDefinition:
	if again.is_empty():
		return self
	var def := _copy()
	def.again = {}
	def.older = older.duplicate()
	def.oldest = oldest.duplicate()
	for key: String in ["intro", "outro", "journal_line"]:
		if again.has(key):
			def.set(key, again[key])
			def.older.erase(key)
			def.oldest.erase(key)
	if again.has("journal_line"):
		def.achievement = "" # named from the line, as on a varied board
		def.older.erase("achievement")
		def.oldest.erase("achievement")
	return def


## A pattern done again lays the one that isn't up: a step's "other" settings
## take the place of its own while the row `standing` in the world is its first
## pattern. Nothing known of it (an older garden) means the same,
## so what the child made changes every time. Ask after at_level(), as each
## level has its own pair.
func with_other(standing: Array) -> ActivityDefinition:
	if not steps.any(func(step: Dictionary) -> bool: return step.has("other")):
		return self
	var def := _copy()
	def.steps = steps.map(func(step: Dictionary) -> Dictionary:
		var cfg := step.duplicate(true)
		var unit: Array = cfg.get("unit", [])
		var first := not unit.is_empty()
		for i in standing.size():
			first = first and str(standing[i]) == str(unit[i % unit.size()])
		if first:
			cfg.merge(cfg.get("other", {}), true)
		cfg.erase("other")
		return cfg)
	return def


## This activity as it is offered at a work level (LearningRecord.LEVELS).
## "older" lays each step's "older" settings over its usual ones, so the same
## work asks a little more (bigger numbers, fewer helps). "oldest" lays its own
## on top of those: where a lesson has none, the oldest children get the older
## version. Settings that name another "primitive" stand on their own: nothing of
## the usual board is left but the step's id. A step may name the "levels" it is
## for; others never meet it.
func at_level(level: String) -> ActivityDefinition:
	var layers := _layers(level)
	if layers.is_empty() and not steps.any(func(step: Variant) -> bool: return step is Dictionary and step.has("levels")):
		return self
	var def := _copy()
	def.steps = steps_at(level).duplicate(true) # a board may change its settings as it goes
	for name: String in layers:
		var words: Dictionary = get(name)
		def.intro = words.get("intro", def.intro)
		def.outro = words.get("outro", def.outro)
		def.journal_line = str(words.get("journal_line", def.journal_line))
		def.achievement = str(words.get("achievement", def.achievement))
	return def


static func _layers(level: String) -> Array:
	return {"older": ["older"], "oldest": ["older", "oldest"]}.get(level, [])


## Only the steps of at_level(), to look at and not to change: what is inside
## them belongs to the lesson itself. For a page that reads the whole library.
func steps_at(level: String) -> Array:
	var out := []
	for step: Dictionary in steps:
		if not level in step.get("levels", [level]):
			continue
		var cfg := step
		if step.has("older") or step.has("oldest") or step.has("levels"):
			cfg = step.duplicate()
			for key: String in ["older", "oldest", "levels"]:
				cfg.erase(key)
			for name: String in _layers(level):
				var extra: Dictionary = step.get(name, {})
				if extra.has("primitive"):
					cfg = {"id": cfg.get("id", "")}
				cfg.merge(extra, true)
		out.append(cfg)
	return out


func is_reflection() -> bool:
	return mode == Mode.REFLECTION


## Chapel stories and prayers end without a seal, a chime or confetti.
func ends_quietly() -> bool:
	return is_reflection() or prayer


## Structural problems only; cross-references are checked by ContentValidator.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.is_empty():
		errors.append("activity is missing an id")
	if steps.is_empty():
		errors.append("%s: has no steps" % id)
	if replay not in ["free", "once"]:
		errors.append("%s: replay must be 'free' or 'once'" % id)
	var step_ids := {}
	for step: Variant in steps:
		if not step is Dictionary:
			errors.append("%s: every step must be an object" % id)
			continue
		var step_id := str(step.get("id", ""))
		if step_id.is_empty():
			errors.append("%s: a step is missing its id" % id)
		elif step_ids.has(step_id):
			errors.append("%s: duplicate step id '%s'" % [id, step_id])
		step_ids[step_id] = true
		if not PrimitiveRegistry.has(str(step.get("primitive", ""))):
			errors.append("%s/%s: unknown primitive '%s'" % [id, step_id, step.get("primitive", "")])
	for line: Variant in intro + outro:
		if not (line is Dictionary and line.has("text")):
			errors.append("%s: intro/outro lines need a 'text' field" % id)
	return errors
