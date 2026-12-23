class_name HomeSurprises
extends Node3D
## Little surprises in the everyday jobs at home, so the eggs, the water and
## the supper table never feel quite the same twice. On some days (about one
## day in three for each job, never in a pattern a child would notice):
## - after collecting the eggs, one hen has laid hers somewhere else in the
##   yard, and the child can hunt for it (a speckled egg, a blue egg...);
## - after pouring the water, the cat comes in for a drink too;
## - after setting the table, a neighbour or a friend comes to supper;
## - after feeding the hens in spring, a fluffy chick has hatched (once).
## Built by the home region; positions are the home's own.

## The hens, by name (see HomeRegion._build_coop).
const HENS := ["Hetty", "Dot", "Pearl"]
## The eggs a hen may hide: kind: [what to call it, its hen, colour, speckled].
const EGGS := {
	"speckled": ["a speckled egg", "Hetty", "e9d6b4", true],
	"blue": ["a pale blue egg", "Pearl", "b9d7dc", false],
	"tiny": ["a tiny bantam egg", "Dot", "f3e6cf", false],
	"brown": ["a big brown egg", "Hetty", "b98252", true],
}
## Where a hen hides her egg in the yard.
const COOP := Vector3(-9.1, 0, 8.75)
const WORKBENCH := Vector3(-6.75, 0, 4.27)
const HIDING := [Vector3(-3.5, 0, 3.75), Vector3(-5.3, 0, 1.7), Vector3(-4.3, 0, -2.4), Vector3(3.9, 0, 3.75),
	Vector3(-6.0, 0, 5.2), Vector3(3.1, 0, 6.9), Vector3(-7.1, 0, 7.4), Vector3(1.9, 0, 4.25)]
## Who may come to supper.
const GUESTS := ["miriam", "ruth", "tobias", "amos", "rosie"]
const GUEST_LINES := {
	"miriam": "Thank you for having me! Supper always tastes better with a friend.",
	"ruth": "What a lovely table you've set. I brought some eggs... oh, you have plenty!",
	"tobias": "I've brought a fresh loaf for the table. Let's share it!",
	"amos": "A fine table, set straight and true. Thank you, friend.",
	"rosie": "Thank you for having me! After supper, shall we play hide-and-seek?",
}

var region: Node3D
var cat: Wanderer
var _egg: Node3D
var _egg_use: Interactable
var _bowl: Node3D
var _guest: Node3D
var _guest_talk: Interactable
var _visit_day := -1
var _away: Node3D
var _chicks: Node3D


func build(home: Node3D, home_cat: Wanderer) -> void:
	# Shown and hidden as things are found, so never merged into the scenery.
	StaticBatch.mark_live(self)
	region = home
	cat = home_cat
	_egg = Node3D.new()
	_egg.name = "HiddenEgg"
	add_child(_egg)
	_egg_use = Interactable.create(_egg, Vector3.ZERO, "Pick up the egg", _found_egg, 0.4, 0.6)
	HappeningHints.register(_egg_use, "egg")
	_egg_use.reach = 1.5
	_bowl = Node3D.new()
	_bowl.name = "CatBowl"
	add_child(_bowl)
	MeshKit.cylinder(_bowl, 0.13, 0.1, 0.06, Vector3(2.5, 0.13, 0.4), "cloth_blue", 10)
	MeshKit.cylinder(_bowl, 0.1, 0.1, 0.01, Vector3(2.5, 0.165, 0.4), "water", 10)
	_guest = Node3D.new()
	_guest.name = "SupperGuest"
	_guest.hide()
	add_child(_guest)
	_chicks = Node3D.new()
	_chicks.name = "Chicks"
	add_child(_chicks)
	ActivityRunner.activity_committed.connect(_on_job_committed)
	ActivityRunner.activity_finished.connect(_on_job_done)
	WorldState.fact_changed.connect(_on_fact)
	Days.day_started.connect(func(_d: int) -> void: sync())
	sync()


## True on the days `job` brings a surprise (about one in three).
static func surprise_day(day: int, job: String) -> bool:
	return (day * 7 + job.length() * 5 + day / 3) % 3 == 0


## Today's hidden egg kind, if any.
static func egg_today(day: int) -> String:
	return EGGS.keys()[(day / 2) % EGGS.size()]


static func egg_found(kind: String) -> bool:
	return WorldState.has_fact("eggs.found." + kind)


## The egg, the guest and the portions must already be in the save by
## the time the closing words appear. Let the child hear about them later.
func _on_job_committed(def: ActivityDefinition) -> void:
	var today := Days.current_day
	match def.id:
		"home_eggs":
			if surprise_day(today, "eggs"):
				WorldState.set_fact("home.hidden_egg_day", today)
		"home_pour_water":
			if surprise_day(today, "water"):
				WorldState.set_fact("home.cat_in_day", today)
		"home_set_table":
			if def.steps[0].get("supper") == "three_rolls":
				WorldState.set_fact("home.three_rolls_day", today)
			if surprise_day(today, "table"):
				WorldState.set_fact("home.guest_day", today)
		_:
			return
	sync()


func _on_job_done(def: ActivityDefinition, completed: bool) -> void:
	if not completed or def == null:
		return
	var today := Days.current_day
	match def.id:
		"home_eggs":
			if surprise_day(today, "eggs"):
				var kind := egg_today(today)
				_say(tr("Cluck, cluck! %s laid an extra egg, but not in the nest. She's hidden it somewhere in the yard. Can you find it?") % str(EGGS[kind][1]), 6.0)
		"home_pour_water":
			if surprise_day(today, "water"):
				_say(tr("Mew! The cat heard the water and came in for a drink too."), 4.5)
		"home_set_table":
			if surprise_day(today, "table"):
				_say(tr("Knock, knock! %s has come to share your supper tonight.") % guest_name(today), 5.0)


func _on_fact(key: String, _value: Variant) -> void:
	if key == "home.guest_day" or key == "home.guest_left_day":
		_sync_guest()
	# The first spring feeding on a surprise day, a chick hatches.
	if key == "home.hens_fed_day" and not WorldState.has_fact("home.chick_day") and Days.season() == "Spring" and Days.current_day >= 8:
		WorldState.set_fact("home.chick_day", Days.current_day)
		_say(tr("Peep, peep! Look by the coop: a fluffy chick has hatched!"), 5.0)
		sync()


static func guest_for(day: int) -> String:
	return GUESTS[(day / 3) % GUESTS.size()]


static func guest_name(day: int) -> String:
	var id := guest_for(day)
	return "Rosie" if id == "rosie" else Dialogue.character_name(id)


## Shows what today brought: the hidden egg (until found), the cat inside,
## the supper guest, and the chick once hatched.
func sync() -> void:
	var today := Days.current_day
	var egg_day := int(WorldState.get_fact("home.hidden_egg_day", -1)) == today and int(WorldState.get_fact("home.egg_picked_day", -1)) != today
	_egg.visible = egg_day
	if egg_day:
		for c in _egg.get_children():
			if c is MeshInstance3D:
				c.queue_free()
		var kind := egg_today(today)
		_egg.position = HIDING[(today * 5) % HIDING.size()]
		var e := MeshKit.sphere(_egg, 0.07 if kind != "tiny" else 0.05, Vector3(0, 0.08, 0), "white", Vector3(1, 1.3, 1), 8, 5)
		e.material_override = Style.flat(Color(str(EGGS[kind][2])))
	var cat_in := int(WorldState.get_fact("home.cat_in_day", -1)) == today
	_bowl.visible = cat_in
	if cat and is_instance_valid(cat):
		if cat_in and cat.home.distance_to(Vector3(2.2, 0, 0.6)) > 0.5:
			cat.relocate(region.to_global(Vector3(2.2, 0.1, 0.6)), 0.3, PI)
		elif not cat_in and cat.home.distance_to(Vector3(1.8, 0, 5.2)) > 0.5:
			cat.relocate(region.to_global(Vector3(1.8, 0, 5.2)), 1.2)
	_sync_guest()
	if WorldState.has_fact("home.chick_day") and _chicks.get_child_count() == 0:
		var chick := Wanderer.new().setup(AnimalModel.make("chicken"), 31)
		chick.scale = Vector3.ONE * 0.45
		chick.gait = "hop"
		chick.speed = 0.4
		chick.radius = 1.2
		chick.position = COOP + Vector3(.5,0,1.5)
		chick.set_meta(&"animal_kind", "hen")
		_chicks.add_child(chick)
		AnimalMoments.pettable(chick, "Pet the chick", ["The chick is soft as a dandelion. Peep, peep!", "Peep! The chick snuggles into your hands."], "hens")


## The meal is remembered tomorrow even if the friend has already left.
## The roof closes as the child steps out, so nobody vanishes in view.
func end_visit() -> void:
	if _visit_day == Days.current_day:
		WorldState.set_fact("home.guest_left_day", Days.current_day)


func _sync_guest() -> void:
	var day := Days.current_day
	var invited: bool = WorldState.get_fact("home.guest_day") == day and WorldState.get_fact("home.guest_left_day") != day
	if _visit_day >= 0 and (_visit_day != day or not invited):
		_guest.hide()
		for child in _guest.get_children():
			_guest.remove_child(child)
			child.queue_free()
		_guest_talk = null
		_visit_day = -1
		if is_instance_valid(_away) and not _away.is_queued_for_deletion():
			_away.remove_from_group("at_supper")
			# Rosie may have gone to a Saturday picnic overnight.
			var friends := _away.get_parent() as HideAndSeek
			if not friends or not friends.away:
				_away.process_mode = Node.PROCESS_MODE_INHERIT
				_away.show()
		_away = null
	if not invited or _visit_day == day:
		return
	# Continue builds the cottage before the village, then places the
	# regular residents and any Saturday or Sunday gathering.
	var world := region.get_parent() as World
	if world and world.player == null:
		world.ready.connect(_resume_visit, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	_welcome_guest(day)


func _welcome_guest(day: int) -> void:
	_visit_day = day
	var id := guest_for(day)
	var guest := guest_name(day)
	# The same group already keeps gifts consistent across appearances.
	# Suspend the visible actor, including the collider and tap target.
	for reaction in get_tree().get_nodes_in_group("recipient_" + guest.to_snake_case()):
		var actor := reaction.get_parent().get_parent() as Node3D
		if actor.is_visible_in_tree() and not actor.is_queued_for_deletion():
			_away = actor
			actor.add_to_group("at_supper")
			actor.hide()
			actor.process_mode = Node.PROCESS_MODE_DISABLED
			break
	var look: Dictionary = HideAndSeek.FRIENDS[1][1] if id == "rosie" else World.look_for(id)
	look = look.duplicate()
	look.erase("carry")
	var who := CharacterModel.new().build(look)
	# The table already has two stools, plates and the child's finished food.
	who.position = Vector3(2.65, 0.1, -1.2)
	who.rotation.y = PI / 2.0
	who.seat_pose(0.35, false, 1.0)
	who.animate(0.0, 0.0, true)
	SpeechBubbles.register(who, guest, who.eye_height() / 1.6)
	_guest.add_child(who)
	who.add_child(preload("res://scripts/world/visiting_neighbour.gd").new())
	_guest_talk = Interactable.create(_guest, Vector3(2.65, 0, -1.2), "Talk to %s" % guest, func() -> void:
		who.greet()
		if id != "rosie":
			WorldState.set_fact("npc.%s.greeted_day" % id, day)
		_say(guest + ": " + tr(str(GUEST_LINES[id])), 5.0), 0.6, who.eye_height() + 0.32)
	_guest_talk.reach = 2.0
	_guest_talk.gift_name = guest
	if id != "rosie":
		_guest_talk.guide_jobs.append("npc.%s.greeted_day" % id)
	HappeningHints.register(_guest_talk, "talk")
	_guest.show()


func _resume_visit() -> void:
	# Older gardens kept the supper fact for the whole day. If the
	# child already went outside, leave the neighbour at their usual job.
	var world := region.get_parent() as World
	if WorldState.get_fact("home.guest_day") != Days.current_day:
		return
	var at := region.to_local(world.player.global_position)
	if absf(at.x) > 4.0 or absf(at.z) > 3.0:
		WorldState.set_fact("home.guest_left_day", Days.current_day)
	else:
		_sync_guest()


func _found_egg() -> void:
	var today := Days.current_day
	var kind := egg_today(today)
	WorldState.set_fact("home.egg_picked_day", today)
	var first := not egg_found(kind)
	WorldState.set_fact("eggs.found." + kind, today)
	AudioService.play("pet")
	var picture := EggPicture.new()
	picture.kind = kind
	PictureCard.pop(get_tree(), PictureCard.make(picture, tr(str(EGGS[kind][0])).capitalize(), first))
	_say(tr("You found %s's hidden egg: %s! Into the basket it goes.") % [str(EGGS[kind][1]), tr(str(EGGS[kind][0]))], 5.0)
	if first:
		Journal.add("found", tr("I found %s, hidden by %s the hen.") % [tr(str(EGGS[kind][0])), str(EGGS[kind][1])], "egg_" + kind)
	sync()


func _say(text: String, seconds := 4.0) -> void:
	get_tree().call_group("main", "show_caption", text, seconds)


## A drawn egg for its picture card: speckled, blue, tiny or big and brown.
class EggPicture:
	extends Control
	var kind := "speckled"

	func _draw() -> void:
		var c := size / 2.0
		var s := minf(size.x, size.y) * (0.32 if kind == "tiny" else 0.42)
		var color := Color(str(EGGS[kind][2]))
		var egg := PackedVector2Array()
		for i in 32:
			var a := TAU * i / 32.0
			var y := sin(a)
			# Narrower at the top, like an egg.
			egg.append(c + Vector2(cos(a) * (0.72 if y < 0.0 else 0.8), y * 1.0) * s)
		draw_colored_polygon(egg, color.darkened(0.15))
		var inner := PackedVector2Array()
		for p in egg:
			inner.append(c + (p - c) * 0.94)
		draw_colored_polygon(inner, color)
		draw_circle(c + Vector2(-0.28, -0.4) * s, 0.12 * s, Color(1, 1, 1, 0.55))
		if EGGS[kind][3]:
			var rng := RandomNumberGenerator.new()
			rng.seed = kind.hash()
			for k in 18:
				draw_circle(c + Vector2(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.7, 0.75)) * s, rng.randf_range(0.02, 0.05) * s, color.darkened(0.45))
		# A little nest of straw beneath.
		for k in 9:
			var x := -0.9 + k * 0.22
			draw_line(c + Vector2(x, 1.0) * s, c + Vector2(x + 0.3, 0.85) * s, Color("c9a55a"), 3.0)
