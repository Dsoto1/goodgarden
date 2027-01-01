class_name AnimalMoments
extends RefCounted
## Small, unscored moments with the animals: pet a lamb and it hops, the
## cat stays to be petted and purrs, scattered grain brings the hens running.
## Nothing is counted or required; they are there for a child who stops to
## look. Each moment says one short line, so a non-reader knows what happened.

# A single page per kind, even when the same friend is visited every day.
const Bond := preload("res://scripts/world/pet_bond.gd")
const KEEPSAKES := {
	"cat": "I stroked a cat. I could feel the purr in my fingers!",
	"dog": "I patted a little dog. What a waggy tail!",
	"pig": "I made friends with a pig with a curly tail.",
	"sheep": "I buried my fingers in a sheep’s thick wool.",
	"horse": "I stroked a horse’s nose. It was as soft as velvet.",
	"cow": "I gave a cow a good scratch. She looked at me with big, gentle eyes.",
	"hen": "I stroked a hen’s soft feathers.",
	"lamb": "I made friends with a lamb. Its wool felt warm and curly.",
	"bunny": "I tickled a bunny’s nose and it twitched!",
	"bird": "I made friends with a little bird. It fluffed up its feathers."
}


static func remember(kind: String) -> void:
	var friend: String = {"puppy":"dog", "piglet":"pig", "rabbit":"bunny"}.get(kind, kind)
	var key := "pet_" + friend
	if KEEPSAKES.has(friend) and not Journal.has_entry("found", key):
		Journal.add("found", tr_line(KEEPSAKES[friend]), key)


## Makes the animal walking about as `w` something the child can pet.
## `lines` are what the caption may say (one is picked each time); `sound`
## is a world sound name (see AudioService.FILES), played from the animal.
## Petting sets the fact "animals.<kind>.petted_day" (lamb, sheep, cat,
## dog, cow, horse, pig, hen), so a day's letter can ask for it. A lamb, dog or
## pig then offers a young one to come home (PetInvite).
static func pettable(w: Wanderer, prompt: String, lines: Array, sound := "", level_db := -4.0) -> Interactable:
	var it := Interactable.create(w, Vector3.ZERO, prompt, Callable(), 0.6, _marker_height(w))
	it.guide_jobs.append("animals.%s.petted_day" % kind_of(w))
	it.reach = 1.6
	it.done_from_jobs = false # each animal stops glowing once it is petted
	# Opened again later the same day, the garden remembers which kinds were
	# petted, not which lamb, so none of that kind asks again until tomorrow.
	if int(WorldState.get_fact("animals.%s.petted_day" % kind_of(w), -1)) == Days.current_day:
		it.mark_used()
	it.action = func() -> void:
		w.pause_for(5.0)
		WorldState.set_fact("animals.%s.petted_day" % kind_of(w), Days.current_day)
		remember(kind_of(w))
		AnimalLives.befriend(w)
		if not Settings.get_value("reduced_motion"):
			if w.model is FarmAnimal and not w.has_meta(&"pet_kind"):
				(w.model as FarmAnimal).grin()
			if w.model is FarmAnimal and (w.model as FarmAnimal).kind in ["lamb", "dog", "pig"]:
				(w.model as FarmAnimal).hop()
			else:
				wiggle(w.model, kind_of(w))
		# A soft little sparkle of notes says "that was nice", then the
		# animal answers in its own voice.
		AudioService.play("pet")
		hearts(w, Vector3(0, _marker_height(w) - 0.4, 0))
		if not sound.is_empty():
			w.create_tween().tween_callback(SoundSpot.once.bind(w, sound, Vector3(0, 0.6, 0), 14.0, level_db)).set_delay(0.35)
		w.get_tree().call_group("main", "show_caption", tr_line(Bond.answer(w, lines)), 3.0)
		# A young one of a pen kind may then be invited home (see PetInvite).
		if not w.is_in_group("home_pets") and not w is PetFollower:
			PetInvite.offer(Pets.kind_for_animal(kind_of(w)), w, _marker_height(w), it)
	return it


## A grain bin by a coop: scattering grain brings `hens` to peck at it for a
## while, and a little grain lies on the ground until they have eaten it.
static func grain_bin(parent: Node3D, pos: Vector3, scatter_at: Vector3, hens: Array[Wanderer]) -> Interactable:
	# A small lidded tub with a scoop resting on it.
	MeshKit.cylinder(parent, 0.26, 0.22, 0.5, pos + Vector3(0, 0.25, 0), "wood_dark", 10)
	MeshKit.cylinder(parent, 0.28, 0.28, 0.05, pos + Vector3(0, 0.52, 0), "wood", 10)
	var scoop := MeshKit.cylinder(parent, 0.07, 0.06, 0.1, pos + Vector3(0.08, 0.6, 0), "stone_dark", 6)
	scoop.rotation.z = 1.2
	var it := Interactable.create(parent, pos, "Scatter grain for the hens", Callable(), 0.6, 1.1)
	it.round_thing(pos + Vector3(0, 0.28, 0), Vector2(0.56, 0.56))
	it.guide_jobs.append("home.hens_fed_day")
	var grain := Node3D.new()
	grain.name = "Grain"
	grain.position = scatter_at
	parent.add_child(grain)
	# More grain restarts the visit. Leaving the garden cancels the timer.
	var meal := Timer.new()
	meal.one_shot = true
	meal.timeout.connect(grain.hide)
	parent.add_child(meal)
	it.action = func() -> void:
		# Scatter again by rotating the same batch of 26 grains.
		if grain.get_child_count() == 0:
			var rng := RandomNumberGenerator.new()
			for k in 26:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * 0.75
				var g := MeshKit.box(grain, Vector3(0.035, 0.012, 0.025), Vector3(cos(a) * r, 0.02, sin(a) * r), "gold", false, rng.randf() * PI)
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			StaticBatch.bake_accessories(grain)
			(grain.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grain.rotation.y = randf() * TAU
		grain.visible = true
		for h in hens:
			if is_instance_valid(h):
				h.visit(grain.global_position, 12.0, 0.6, 2.6)
		meal.start(12.0)
		WorldState.set_fact("home.hens_fed_day", Days.current_day)
		SoundSpot.once(parent, "hens", scatter_at + Vector3(0, 0.4, 0), 16.0)
		HeartPuffs.burst(parent, grain.global_position + Vector3(0, 0.25, 0), "sparkle", 3)
		parent.get_tree().call_group("main", "show_caption", tr_line("Chook, chook! The hens come running for the grain."), 3.5)
	return it


## A happy wriggle: the animal squashes down and springs back, like a
## pleased little shiver under the child's hand.
static func wiggle(model: Node3D, kind := "") -> void:
	if Settings.get_value("reduced_motion"):
		return
	if not model.has_meta(&"rest_scale"):
		model.set_meta(&"rest_scale", model.scale)
	var base: Vector3 = model.get_meta(&"rest_scale")
	# Petting again restarts the wriggle rather than stacking a second one.
	var last: Variant = model.get_meta(&"wiggle") if model.has_meta(&"wiggle") else null
	if last is Tween and (last as Tween).is_valid():
		(last as Tween).kill()
	var tw := model.create_tween()
	model.set_meta(&"wiggle", tw)
	# A long, lazy arch for a cat, two soft nods from a horse or cow.
	# Local scale keeps the feet planted and leaves the wanderer's yaw alone.
	if kind in ["cat", "horse", "cow", "sheep", "rabbit"]:
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if kind == "cat":
			tw.tween_property(model, "scale", base * Vector3(.96,1.13,.95), .44)
			tw.tween_property(model, "scale", base * Vector3(1.02,.94,1.05), .43)
		else:
			var beat := .145 if kind == "rabbit" else .36
			for dip in [.94, .97]:
				tw.tween_property(model, "scale", base * Vector3(1.01,dip,1.02), beat)
				tw.tween_property(model, "scale", base, beat)
		tw.tween_property(model, "scale", base, .31)
		return
	for k in 2:
		tw.tween_property(model, "scale", base * Vector3(1.08, 0.9, 1.08), 0.12).set_trans(Tween.TRANS_SINE)
		tw.tween_property(model, "scale", base * Vector3(0.96, 1.06, 0.96), 0.14).set_trans(Tween.TRANS_SINE)
	tw.tween_property(model, "scale", base, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A few round hearts puff up from `pos` (parent-local), wobble and float
## away. They come from a small shared pool (HeartPuffs), so a child can pet
## as often as they like.
static func hearts(parent: Node3D, pos: Vector3) -> void:
	if parent.is_inside_tree():
		HeartPuffs.burst(parent, parent.to_global(pos), "heart", 3)


static func tr_line(text: String) -> String:
	return TranslationServer.translate(text)


static func kind_of(w: Wanderer) -> String:
	if w.has_meta(&"animal_kind"):
		return str(w.get_meta(&"animal_kind"))
	return (w.model as FarmAnimal).kind if w.model is FarmAnimal else "cat"


static func _marker_height(w: Wanderer) -> float:
	if w.has_meta(&"pet_kind"):
		return 1.0
	if w.model is FarmAnimal:
		return {"cow": 1.9, "horse": 2.2, "sheep": 1.3, "lamb": 1.0, "pig": 1.0, "dog": 0.9}.get((w.model as FarmAnimal).kind, 1.2)
	return 0.9

