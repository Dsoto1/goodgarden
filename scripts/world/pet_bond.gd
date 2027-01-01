extends RefCounted
## Each garden remembers shared experiences, never time spent away.
## A second kind of kindness or a return on another day builds trust.
## A habit is the first thing the two choose to do together again.
const ACTIONS := ["pat", "walk", "rest", "guide", "play"]
const LINES := {
	"cat": "A soft cheek rubs your hand. Then comes the purr.",
	"bunny": "Whiskers tickle your fingers. The bunny knows your hand.",
	"bird": "A little chirp, a pause, then two more. Your special hello!",
	"lamb": "The lamb rests a warm chin on your knee.",
	"puppy": "That wag goes all the way to the puppy’s toes!",
	"piglet": "Sniff, sniff! The piglet knows those fingers.",
	"calf": "The calf tilts one ear for a scratch.",
	"foal": "You feel a soft puff of breath in your palm.",
}
const FINDS := {
	"puppy": "A little forked stick, just for you!",
	"bunny": "A daisy! The bunny holds it out to you.",
	"piglet": "Look what that little snout found. An acorn!",
	"calf": "A sprig of clover for you, and a nibble for the calf.",
	"foal": "The foal has found a golden oat stem.",
}


static func memory(kind: String) -> Dictionary:
	var raw: Variant = WorldState.get_fact("bond." + kind)
	return raw if raw is Dictionary else {}


static func familiar(kind: String) -> bool:
	var trust: Variant = memory(kind).get("trust")
	return trust is bool and trust


static func favorite(kind: String) -> String:
	var choice: Variant = memory(kind).get("habit", "")
	return choice if choice is String and choice in ACTIONS else ""


static func _shared(day: Variant) -> bool:
	return (day is int or day is float) and day > 0


## At most one change per shared experience per day. A pat is always
## welcome, but tapping over and over cannot hurry the friendship along.
static func share(kind: String, action: String) -> bool:
	if not Pets.is_home(kind) or not action in ACTIONS or (action == "guide") != (kind == Pets.GUIDE):
		return false
	var before := memory(kind)
	var day := Days.current_day
	var last: Variant = before.get(action)
	var again := _shared(last)
	if again and last == day:
		return false
	var record := before.duplicate()
	if again and favorite(kind).is_empty():
		record.habit = action
	if again or ACTIONS.any(func(act: String) -> bool: return _shared(before.get(act))):
		record.trust = true
	record[action] = day
	WorldState.set_fact("bond." + kind, record)
	return true


## One existing caption, with a bit of history once the two know each other.
static func answer(who: Wanderer, lines: Array) -> String:
	var kind := str(who.get_meta(&"pet_kind", ""))
	if not kind in Pets.KINDS or not Pets.is_home(kind):
		return lines.pick_random()
	var fresh := share(kind, "pat")
	var found := str(who.model.get_meta(&"offering", ""))
	if found == "butterfly":
		return "A butterfly kiss, right on the nose!"
	if found == "gift" and kind in FINDS:
		return FINDS[kind]
	if fresh and familiar(kind):
		# Let the same daily hello tell the child what their pet loves.
		# No friendship meter, new dialogue or spoken names.
		match favorite(kind):
			"play": return "That little wiggle! Your friend remembers playing together."
			"rest": return "One little yawn. Your friend loves a nap beside you."
			"walk": return "Your friend knows those shoes. You’ve had some good walks!"
			"pat": return "Eyes closed, leaning in. You know just where to scratch!"
		return LINES[kind]
	return lines.pick_random()


## The pet book, pen and walker each have their own material. Only the
## pet being greeted gets a short tween. No clocks on the rest of the pen.
static func expression(model: Node3D, closed: bool, duration := 0.0) -> void:
	var body := model.get_node_or_null("Batched") as MeshInstance3D
	if not body or not body.material_override is ShaderMaterial:
		return
	var paint := body.material_override as ShaderMaterial
	var last: Tween = body.get_meta(&"blink") if body.has_meta(&"blink") else null
	if last and last.is_valid():
		last.kill()
	if duration <= 0.0:
		paint.set_shader_parameter("smile", 1.0 if closed else 0.0)
		return
	var blink := body.create_tween()
	body.set_meta(&"blink", blink)
	blink.tween_property(paint, "shader_parameter/smile", 1.0, 0.09)
	blink.tween_interval(duration)
	blink.tween_property(paint, "shader_parameter/smile", 1.0 if closed else 0.0, 0.14)
