class_name HideAndSeek
extends Node3D
## Three village children who play hide-and-seek in the square. Ask Rosie
## to play: the child counts to ten with their eyes shut while the friends
## hide in three of the village's hiding places (each a little different
## every game), then finds them. Now and then a hidden friend giggles, so a
## child who can't find them can listen. Unscored; it ends when everyone is
## found, or when the child wanders off or the day ends.
## Built by the village region; positions are the village's own.

## name, look, where they play.
const FRIENDS := [
	["Pip", {"person": "pip", "gender": "boy", "skin": "skin_3", "hair": "hair_black", "hair_style": "curly",
			"eyes": "iris_hazel", "glasses": true, "outfit": "overalls", "shirt": "cloth_gold", "sleeves": "short",
			"pants": "cloth_blue", "shoes": "cloth_green", "height": 0.74}, Vector3(-3.18, 0, 3.54)],
	["Rosie", {"person": "rosie", "gender": "girl", "skin": "skin_1", "hair": "hair_red", "hair_style": "long",
			"eyes": "iris_green", "freckles": true, "hat": "bow", "hat_color": "cloth_gold", "outfit": "dress",
			"shirt": "cloth_purple", "sleeves": "short", "skirt": "cloth_cream", "pants": "cloth_cream",
			"shoes": "cloth_red", "height": 0.72}, Vector3(-3.27, 0, 4.94)],
	["Tom", {"person": "tom", "gender": "boy", "skin": "skin_4", "hair": "hair_brown", "hair_style": "tousled",
			"eyes": "iris_blue", "outfit": "play", "shirt": "cloth_blue", "sleeves": "short", "pants": "cloth_brown",
			"hat": "cap", "hat_color": "cloth_red", "height": 0.68}, Vector3(-1.74, 0, 4.56)],
]
## Enough for a few steps without walking into the produce stall or bench.
const HOME_RADIUS := 0.42
## Hiding places: where a friend crouches, and what to call it in a hint.
const SPOTS := [
	[Vector3(7.1, 0, 6.9), "the well"],
	[Vector3(-11.2, 0, 2.4), "the barrels"],
	[Vector3(10.6, 0, 6.0), "the crates"],
	[Vector3(-3.1, 0, -13.5), "the bread oven"],
	[Vector3(9.5, 0, -9.4), "the hand cart"],
	[Vector3(-17.9, 0, 3.3), "the big bush"],
	[Vector3(15.2, 0, 6.6), "the washing line"],
	[Vector3(-3.5, 0, 9.4), "the stone wall"],
	[Vector3(12.8, 0, -4.8), "the wood pile"],
	[Vector3(14.0, 0, 10.0), "the bush by the hens"],
]
const HINT_SECONDS := 22.0
## Recognise a playmate in a crowd, without giving away distant hiding places.
const STAR_RANGE := 8.0
const STAR_HEIGHT := 1.5
## Seconds between Rosie's "you count" and the counting.
const COUNT_DELAY := 2.5
## Further than this from the square and the game is over.
const PLAY_RADIUS := 30.0

var friends: Array[Wanderer] = []
## Indices into FRIENDS still hidden, and the SPOTS index each hides at.
var hidden := {}
var playing := false
var _ask: Interactable
var _found_prompts: Array[Interactable] = []
var _hellos: Array[Interactable] = []
var _stars: Array[Sprite3D] = []
## What Pip and Tom say when the child says hello.
const HELLOS := {
	"Pip": ["Hello! Have you tried skipping stones by the river? I can do five!", "Hi! Rosie's the best at hiding. Ask her for a game!"],
	"Tom": ["Hello! I like fishing by the big river. You have to be very quiet!", "Hi! Did you know the hens have names? Hetty, Dot and Pearl!"],
}
## And in Christmas Mode.
const HELLOS_CHRISTMAS := {
	"Pip": ["Merry Christmas! Have you seen the big tree on the square? It's taller than a house!", "Hello! I made a snow angel. It has two left wings!"],
	"Tom": ["Merry Christmas! The snowmen by the square like it when you wave.", "Hello! I can smell gingerbread all the way from the bakery!"],
	"Rosie": ["Merry Christmas! Do you know any carols? I know nearly one and a half!"],
}
var _count_in := 0.0
var _hint := 0.0
var _rng := RandomNumberGenerator.new()


func build() -> void:
	add_to_group("hide_and_seek")
	_rng.randomize()
	for i in FRIENDS.size():
		var f: Array = FRIENDS[i]
		var w := Wanderer.new().setup(CharacterModel.new().build(f[1]), 90 + i)
		w.name = "Friend_" + str(f[0])
		SpeechBubbles.register(w, str(f[0]), float(f[1].get("height", 1.0)))
		w.position = f[2]
		w.radius = HOME_RADIUS
		w.speed = 0.9
		w.center_clearance = 2.25
		w.pause_range = Vector2(2, 5)
		add_child(w)
		friends.append(w)
		MeshKit.solid(w, Vector3(0.4, 1.2, 0.4), Vector3(0, 0.6, 0), 0.0, MeshKit.LAYER_CHARACTER)
		var found := Interactable.create(w, Vector3.ZERO, "Found you!", _found.bind(i), 0.6, STAR_HEIGHT - FocusBadge.RISE)
		found.icon = "star"
		# A small finger can aim for the picture or the child underneath it.
		found.tap_box(Vector3(0, 0.9, 0), Vector3(0.8, 1.8, 0.8))
		found.reach = 2.3
		found.from_afar = false
		found.visible = false
		_found_prompts.append(found)
		if i == 1:
			_ask = Interactable.create(w, Vector3.ZERO, "Play hide-and-seek", start, 0.6, 1.5)
			_ask.reach = 2.2
			_ask.add_to_group("square_game")
			_ask.gift_name = "Rosie"
			_ask.guide_jobs.append("play.hide_seek_day")
		else:
			var hello := Interactable.create(w, Vector3.ZERO, "Say hello to %s" % f[0], _hello.bind(i), 0.6, 1.5)
			hello.reach = 2.2
			hello.gift_name = str(f[0])
			hello.once_a_day = "play.hello.%s" % str(f[0]).to_lower()
			_hellos.append(hello)
	Days.day_started.connect(func(_d: int) -> void: stop())


func _process(delta: float) -> void:
	if not playing or not GameState.is_exploring():
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and player.global_position.distance_to(global_position) > PLAY_RADIUS:
		_say(tr("The friends come out of hiding. Let's play again another time!"))
		stop()
		return
	# Pause the count-in with the game. Leaving and asking again must
	# never let a timer from the previous round close the child's eyes.
	if hidden.is_empty():
		if _count_in > 0.0:
			_count_in = maxf(0.0, _count_in - delta)
			if _count_in == 0.0:
				var spots := range(SPOTS.size())
				spots.shuffle()
				get_tree().call_group("main", "count_to_ten", hide_all.bind(spots))
		return
	if player:
		_show_nearby_stars(player.global_position)
	if player is Player and player.approaching():
		return
	_hint -= delta
	if _hint <= 0.0:
		_hint = HINT_SECONDS
		giggle()


func _hello(i: int) -> void:
	var who := str(FRIENDS[i][0])
	friends[i].pause_for(4.0)
	friends[i].model.greet()
	_say(who + ": " + hello_words(who), 4.5)


## What one of the three says today when the child says hello.
static func hello_words(who: String) -> String:
	var words: Array = HELLOS.get(who, ["Hello! Isn't Saturday lovely?"])
	if Christmas.on():
		words = HELLOS_CHRISTMAS[who]
	return TranslationServer.translate(str(words.pick_random()))


## Rosie's game begins: eyes shut and count to ten.
func start() -> void:
	if playing or not Interaction.begin_play(_leave, _found_prompts):
		return
	playing = true
	friends[1].pause_for(COUNT_DELAY)
	friends[1].model.greet()
	_ask.visible = false
	_show_hellos(false)
	if _stars.is_empty():
		_make_stars()
	for star in _stars:
		star.show()
	_say(tr("Rosie: Count to ten! Look for our gold stars."), 3.0)
	_count_in = COUNT_DELAY


## Show the same picture above all three playmates before they hide. Reuse
## one village stamp, with depth testing so stars never shine through houses.
func _make_stars() -> void:
	var stamp := Icon.stamp("star") as AtlasTexture
	for friend in friends:
		var star := Sprite3D.new()
		star.texture = stamp.atlas
		star.region_enabled = true
		star.region_rect = stamp.region
		star.pixel_size = 0.62 / stamp.region.size.x
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.position.y = STAR_HEIGHT
		friend.add_child(star)
		_stars.append(star)


func _show_nearby_stars(at: Vector3) -> void:
	for i: int in hidden:
		var friend := _found_prompts[i]
		# The usual in-reach badge takes over, except on a repeat game
		# when today's used prompts no longer have a badge.
		var has_badge := Interaction.focused == friend and not friend.done_today()
		_stars[i].visible = not has_badge and at.distance_squared_to(friend.global_position) <= STAR_RANGE * STAR_RANGE


func _leave() -> void:
	var child := get_tree().get_first_node_in_group("player") as Player
	if child:
		child.stop()
	stop()
	_say(tr("Rosie: Come back when you want to play!"))


## Everyone hides (in the first three of `spots`) and the seeking begins.
func hide_all(spots: Array) -> void:
	if not playing:
		return
	for i in friends.size():
		_hide(i, spots[i])
	_hint = HINT_SECONDS
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		_show_nearby_stars(player.global_position)
	_say(tr("Tap a gold star to find Pip, Rosie or Tom!"), 4.0)


func _hide(i: int, spot: int) -> void:
	var w := friends[i]
	var at: Vector3 = SPOTS[spot][0]
	# Tucked down low, peeping toward the square.
	w.relocate(to_global(at), 0.0, atan2(-at.x, -at.z))
	(w.model as CharacterModel).sit(0.12)
	hidden[i] = spot
	_stars[i].hide()
	_found_prompts[i].visible = true


## Called when the child finds friend `i`.
func _found(i: int) -> void:
	if not hidden.has(i):
		return
	hidden.erase(i)
	_stars[i].hide()
	_hint = HINT_SECONDS
	_found_prompts[i].visible = false
	var w := friends[i]
	(w.model as CharacterModel).sit(0.0)
	w.pause_for(2.0)
	w.model.greet()
	AnimalMoments.wiggle(w.model)
	ToyPiano.play_at(w, "giggle")
	AnimalMoments.hearts(w, Vector3(0, 1.4, 0))
	var name := str(FRIENDS[i][0])
	get_tree().create_timer(2.2).timeout.connect(func() -> void:
		if is_instance_valid(w) and not hidden.has(i):
			w.relocate(to_global(FRIENDS[i][2]), HOME_RADIUS))
	if hidden.is_empty():
		_say(tr("You found %s! That's everyone. What a good seeker you are!") % name, 4.5)
		var ref := "hide_seek_%d" % Days.current_day
		if not Journal.has_entry("work", ref):
			Journal.add("work", tr("I played hide-and-seek with Pip, Rosie and Tom, and found them all."), ref)
		WorldState.set_fact("play.hide_seek_day", Days.current_day)
		playing = false
		Interaction.end_play(_leave)
		_ask.visible = true
		_show_hellos(true)
	else:
		var left := hidden.size()
		_say(tr("You found %s!") % name + " " + (tr("One more to find.") if left == 1 else tr("%d more to find.") % left), 3.5)
		_hint = HINT_SECONDS


## A hidden friend giggles, and the caption says where it came from.
func giggle() -> void:
	if hidden.is_empty():
		return
	var i: int = hidden.keys().pick_random()
	ToyPiano.play_at(friends[i], "giggle", 9.0)
	_say(tr("Hee hee! Was that a giggle near %s?") % tr(str(SPOTS[hidden[i]][1])), 3.5)


## Everyone comes back to play in the square.
func stop() -> void:
	if at_lunch:
		at_lunch = false
		for i in friends.size():
			if is_instance_valid(friends[i]):
				(friends[i].model as CharacterModel).sit(0.0)
				friends[i].speed = 0.9
				friends[i].relocate(to_global(FRIENDS[i][2]), HOME_RADIUS)
	for i in friends.size():
		if hidden.has(i) and is_instance_valid(friends[i]):
			(friends[i].model as CharacterModel).sit(0.0)
			friends[i].relocate(to_global(FRIENDS[i][2]), HOME_RADIUS)
		_found_prompts[i].visible = false
	for star in _stars:
		star.hide()
	hidden.clear()
	_count_in = 0.0
	playing = false
	Interaction.end_play(_leave)
	if _ask:
		_ask.visible = is_out()
	_show_hellos(is_out())


## Sunday lunch: everyone sits on the benches at the long table
## (`seats`: [world position, facing] each) until `stop()`.
var at_lunch := false


func sit_at(seats: Array) -> void:
	stop()
	at_lunch = true
	if _ask:
		_ask.visible = false
	for i in mini(friends.size(), seats.size()):
		var w := friends[i]
		w.relocate(seats[i][0], 0.0, seats[i][1])
		w.speed = 0.0
		(w.model as CharacterModel).sit(0.45)


## On a Saturday with something happening by the pond, the friends are
## there instead of in the square (SaturdayFun has its own of them).
var away := false


func set_away(on: bool) -> void:
	away = on
	_present()


## Late in the evening, once the child has left the square (VillageEvening).
var gone_home := false


func go_home(on: bool) -> void:
	gone_home = on
	_present()


func is_out() -> bool:
	return not away and not gone_home


func _present() -> void:
	var on := not is_out()
	if on:
		stop()
	for w in friends:
		w.visible = not on
		w.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
		for c in w.get_children():
			if c is StaticBody3D:
				(c as StaticBody3D).collision_layer = 0 if on else MeshKit.LAYER_CHARACTER
	if _ask:
		_ask.visible = not on
	_show_hellos(not on)


func _show_hellos(on: bool) -> void:
	for h in _hellos:
		if is_instance_valid(h):
			h.visible = on


func _say(text: String, seconds := 4.0) -> void:
	get_tree().call_group("main", "show_caption", text, seconds)
