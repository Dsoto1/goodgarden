class_name PetMoments
extends RefCounted
## Small things the child's pets do (docs/design/PLAYTEST_FUN.md, "My pets"
## and passive moments 1, 4 and 5). No buttons and no captions beyond the
## one line a pat already says; each has a Less motion version.

const SOUNDS := {"cat": "purr", "puppy": "dog", "lamb": "sheep", "piglet": "pig", "bunny": "", "bird": ""}
const LINES := {
	"cat": ["The cat purrs and rubs against your hand.", "Purr, purr. The cat stays to be petted."],
	"bunny": ["The bunny's nose twitches. It snuggles into your hand.", "Soft, soft fur. The bunny stays very still."],
	"bird": ["The little bird hops onto your finger and sings.", "Cheep! The bird fluffs up its feathers."],
	"lamb": ["The lamb nuzzles your hand. Baa!", "The lamb leans against you, warm and woolly."],
	"puppy": ["The puppy wags and wags.", "The puppy licks your hand. Woof!"],
	"piglet": ["The piglet gives a happy little grunt.", "The piglet wiggles its curly tail."],
}


## Makes a pet walking about as `w` something to pat. The very first pat
## of a pet the child has never looked after opens its card, so it can be
## named; after that a pat is only a pat (the card is in the backpack).
static func pettable(w: Wanderer, kind: String) -> Interactable:
	var prompt := "Pet the %s" % str(Pets.WORDS.get(kind, kind))
	var it := AnimalMoments.pettable(w, prompt, LINES.get(kind, LINES["cat"]), str(SOUNDS.get(kind, "")))
	var pat := it.action
	it.action = func() -> void:
		pat.call()
		if not Pets.has_met(kind) and Pets.is_home(kind):
			Pets.mark_met(kind)
			w.get_tree().create_timer(1.1).timeout.connect(func() -> void:
				if is_instance_valid(w) and GameState.is_exploring():
					w.get_tree().call_group("main", "open_pets", kind))
	return it


## Moment 4: the pet lies down beside her seat. The cat kneads and purrs, the
## puppy sighs, the bird tucks its head. `t` is the pet's clock.
static func curl_up(model: Node3D, kind: String, t: float, first: bool, sound_at: Node3D) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	var rest: Vector3 = model.get_meta(&"rest_scale", model.scale)
	if not model.has_meta(&"rest_scale"):
		model.set_meta(&"rest_scale", rest)
	if model is FarmAnimal:
		(model as FarmAnimal).set_moving(false)
	var knead := 0.0 if still or kind != "cat" else sin(t * 5.0) * 0.03
	model.scale = rest * Vector3(1.08, 0.72 + knead, 1.05)
	model.position.y = 0.0
	model.rotation.x = 0.25 if kind == "bird" else 0.0
	if first and sound_at:
		var sound := "purr" if kind == "cat" else ("dog" if kind == "puppy" and not still else "")
		if not sound.is_empty():
			SoundSpot.once(sound_at, sound, Vector3(0, 0.3, 0), 10.0, -10.0 if kind == "cat" else -16.0)


static func stand_up(model: Node3D) -> void:
	if model.has_meta(&"rest_scale"):
		model.scale = model.get_meta(&"rest_scale")
	model.rotation.x = 0.0


## Moment 5: a long stretch, front paws out, then back up. Returns the tween
## (null with Less motion, which skips the stretch).
static func stretch(model: Node3D) -> Tween:
	if Settings.get_value("reduced_motion"):
		return null
	var rest: Vector3 = model.get_meta(&"rest_scale", model.scale)
	if not model.has_meta(&"rest_scale"):
		model.set_meta(&"rest_scale", rest)
	var tw := model.create_tween()
	tw.tween_property(model, "rotation:x", 0.35, 0.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(model, "scale", rest * Vector3(0.95, 0.9, 1.18), 0.6)
	tw.tween_interval(0.5)
	tw.tween_property(model, "rotation:x", -0.2, 0.5).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(model, "scale", rest * Vector3(1.0, 1.06, 0.95), 0.5)
	tw.tween_property(model, "rotation:x", 0.0, 0.4)
	tw.parallel().tween_property(model, "scale", rest, 0.4)
	return tw


## A happy wag while waiting on the doorstep (no motion with Less motion).
static func wag(model: Node3D, t: float) -> void:
	if Settings.get_value("reduced_motion"):
		return
	model.rotation.z = sin(t * 9.0) * 0.06
