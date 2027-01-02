class_name Roadside
extends Node3D
## Life along the roads, for a child who walks them rather than taking the
## map: a traveller on each road who stops to say a friendly word, small
## wayside wonders to notice (each one noted in the journal), benches with a
## view, and signposts that say where each road goes. Nothing is required or
## scored; it is there for whoever stops to look. Built from Roads.walk_line.
## Along a road that hasn't opened there is nobody and nothing to see from
## the valley, and no sign naming a place the child can't go to yet.

## Road indices (Terrain.ROADS / Roads.PLACES).
const WILD := 0
const FARM := 1
const Fingerposts := preload("res://scripts/world/farm_directions.gd")
const LAKE := 2
const COAST := 3
const MONASTERY := 4
const MOUNTAINS := 5
const CITY := 6

## Where each road's signpost says it goes.
const SIGN_NAMES := ["The Wilderness", "The Farm", "The Lake", "The Sea", "The Monastery", "The Mountains", "Bellhaven"]
const SIGN_SPOKEN := ["This road goes to the wilderness.", "This road goes to Mrs. Hannah's farm.", "This road goes to the lake.",
	"This road goes along the river to the sea.", "This road goes over the bridge to the monastery.",
	"This road goes up into the mountains.", "This road goes north to Bellhaven."]

## Travellers: road, metres along, side (left -1, right 1), look, lines, a
## companion animal ("" for none) and what petting it says.
const TRAVELLERS := [
	[WILD, 22.0, 1.0, {"skin": "skin_3", "hair": "hair_brown", "hair_style": "short", "shirt": "cloth_red", "pants": "cloth_brown", "hat": "cap", "height": 1.05, "person": "woodcutter", "sleeves": "rolled", "build": 1.13, "vest": "leather", "eyes": "iris_hazel"},
		["Good day! I'm the woodcutter. Listen: can you hear the woodpecker? Tap, tap, tap!", "I only cut the old trees, and I plant two for every one. Then there's always a forest."], ""],
	[FARM, 30.0, -1.0, {"skin": "skin_1", "hair": "hair_red", "hair_style": "tousled", "shirt": "cloth_green", "pants": "cloth_brown", "hat": "straw", "height": 1.0, "person": "drover", "freckles": true, "eyes": "iris_green", "hat_band": "cloth_blue"},
		["Hello! I'm walking this ewe down to Mrs. Hannah. She's a gentle old girl. Would you like to pet her?", "The milestones help me count the way. Only three more to the farm!"], "sheep"],
	[LAKE, 18.0, 1.0, {"skin": "skin_2", "hair": "hair_blond", "hair_style": "braid", "shirt": "cloth_blue", "skirt": "cloth_cream", "pants": "cloth_cream", "height": 0.76, "carry": "basket", "person": "duck_feeder", "gender": "girl", "outfit": "dress", "sleeves": "short", "eyes": "iris_grey", "shoes": "cloth_blue"},
		["Hello! I'm going fishing with Mr. Finn. He says to be quiet, so the fish don't hear us coming.", "I've got bread for the ducks in my basket. Not for the fish: they'd only argue over it!"], ""],
	[COAST, 50.0, -1.0, {"skin": "skin_4", "hair": "hair_black", "hair_style": "bun", "shirt": "cloth_purple", "skirt": "cloth_blue", "pants": "cloth_blue", "hat": "scarf", "height": 1.0, "carry": "basket", "person": "pedlar", "hat_color": "cloth_gold", "apron": "cloth_cream", "eyes": "iris_green"},
		["Ribbons and buttons, thread and pins! I walk from the city to the sea and back, selling as I go.", "Just looking is free, little one. And a smile is the best price of all."], ""],
	[MONASTERY, 34.0, 1.0, {"skin": "skin_2", "hair": "hair_grey", "hair_style": "cropped", "shirt": "cloth_brown", "pants": "cloth_brown", "height": 1.02, "person": "pilgrim", "eyes": "iris_blue", "glasses": true, "beard": "hair_grey"},
		["Peace be with you, little traveller. I'm walking to the monastery, to pray and to rest a while.", "Walking slowly is a good way to pray. You notice everything God has made."], ""],
	[MOUNTAINS, 40.0, -1.0, {"skin": "skin_3", "hair": "hair_brown", "hair_style": "tousled", "shirt": "cloth_gold", "pants": "cloth_brown", "height": 0.75, "person": "herder", "gender": "boy", "outfit": "explorer", "vest": "felt_blue", "backpack": "cloth_tan", "eyes": "iris_hazel"},
		["Hello! I help Mr. Silas with the sheep. This is my dog. She's the best herder on the mountain!", "When the mist comes down, I follow the trail stones. You marked them, didn't you? Thank you!"], "dog"],
	[CITY, 22.0, 1.0, {"skin": "skin_1", "hair": "hair_grey", "hair_style": "short", "shirt": "cloth_blue", "pants": "cloth_brown", "hat": "cap", "height": 1.05, "person": "keeper", "eyes": "iris_grey", "beard": "hair_grey", "hat_color": "felt_blue", "vest": "cloth_brown"},
		["I keep the old watchtower. No soldiers now, just me and the swallows!", "From the top you can see the sea on a clear day, and the mountains, and your own valley."], ""],
]

## Errands a day's letter sends the child on: day, road, what the child
## hands over (the prompt), the traveller's thanks and the journal line.
## Done sets "roads.errand.<place>_day", which ticks the letter's job.
const ERRANDS := {
	171: [COAST, "Give the loaf", "A warm loaf from Mr. Tobias! Thank you, little one. I'll eat it by the sea, and think of you.", "I took a warm loaf from Mr. Tobias to the pedlar on the coast road."],
	177: [FARM, "Give the apple", "An apple from Mrs. Hannah? Just what a tired drover needs. Thank you kindly!", "I took an apple to the drover on the farm road."],
	186: [WILD, "Give the jam", "Plum jam! Mrs. Hannah's is the best in the land. I'll bring her extra kindling. Thank you!", "I took a jar of plum jam to the woodcutter on the wilderness road."],
	205: [MONASTERY, "Give the bread", "Bread for the way. God bless you, little traveller. You've made my walk lighter.", "I took bread to the pilgrim on the monastery road."],
	226: [MOUNTAINS, "Give the scarf", "A scarf from Mr. Silas! Oh, that's warm. Thank you. My dog says thank you too!", "I took a warm scarf to the shepherd boy on the mountain road."],
	241: [CITY, "Give the basket", "A harvest basket, for me? Nobody's brought me a present in years. Thank you, my friend.", "I took a harvest basket to the watchtower keeper on the Bellhaven road."],
}

## Wayside wonders: id, road, metres along, side, what it is, the caption,
## and the journal line. Some only show in the warm months.
const WONDERS := [
	["nest", FARM, 20.0, 1.0, "nest", "A bird's nest in the hedge, with three blue eggs! Shh, the mother bird is close by.", "I found a bird's nest with three blue eggs by the farm road."],
	["ladybird", FARM, 46.0, -1.0, "ladybird", "A ladybird on a leaf. Count her spots: one, two, three, four, five, six, seven!", "I found a ladybird with seven spots by the farm road."],
	["strawberries", LAKE, 12.0, -1.0, "strawberries", "Wild strawberries, tiny and sweet. Leave some for the birds!", "I found wild strawberries by the lake road."],
	["snail", WILD, 14.0, -1.0, "snail", "A snail on a stone, carrying its house on its back. Slowly, slowly...", "I found a snail carrying its house by the wilderness road."],
	["mushrooms", WILD, 36.0, 1.0, "mushrooms", "A ring of mushrooms! Long ago people called it a fairy ring. It grows outward, a little every year.", "I found a ring of mushrooms by the wilderness road."],
	["butterflies", COAST, 22.0, 1.0, "butterflies", "Butterflies on the wild flowers, drinking the sweet nectar.", "I watched butterflies on the wild flowers by the coast road."],
	["frog", COAST, 74.0, -1.0, "frog", "A little green frog by a puddle. Ribbit! It hops away to the river.", "I found a little green frog by the coast road."],
	["feather", MONASTERY, 26.0, -1.0, "feather", "A long white feather. Perhaps a goose flew over on its way south.", "I found a long white feather by the monastery road."],
	["robin", MOUNTAINS, 22.0, 1.0, "robin", "A robin on a post, singing its heart out. It isn't afraid of you at all.", "I heard a robin singing by the mountain road."],
	["acorns", CITY, 34.0, -1.0, "acorns", "Acorns under an old oak tree. Each one could grow into a tree as big as this.", "I found acorns under an old oak by the Bellhaven road."],
]
## Wonders that only show in spring and summer.
const WARM_ONLY := ["ladybird", "strawberries", "butterflies", "frog"]

## Benches with a view: road, metres along, side, what to look toward (world
## x/z), and what the child sees.
const BENCHES := [
	[MOUNTAINS, 82.0, 1.0, Vector2(20, -20), "You can see all the way back to your own valley. Look how small the village is from up here!"],
	[COAST, 100.0, -1.0, Vector2(210, 30), "The sea! It goes on and on, all the way to the sky. Can you see a sail?"],
	[CITY, 44.0, -1.0, Vector2(26, -130), "Bellhaven, with its towers and red roofs. Listen: you can almost hear the bells."],
]
## How far beside the road's middle things stand: beside the verge (wonders,
## signs, benches), and on the road's edge (travellers).
const BESIDE := 3.0
const ON_EDGE := 1.5

var _warm: Array[Node3D] = []
var _along: Array = [] # [node, road, metres along]: what waits for its road
var _signs := {} # place -> its signpost, up once that place has opened
var _first_sign: Node3D # "The Monastery" where the coast road leaves the valley
var _talk := {} # road -> the traveller's "Say hello"


func build() -> void:
	for i in Terrain.ROADS.size() - 1: # (the Bellhaven road has the village's own sign)
		_signpost(i)
	for t: Array in TRAVELLERS:
		_traveller(t)
	for w: Array in WONDERS:
		_wonder(w)
	for b: Array in BENCHES:
		_bench(b)
	sync_ways()
	_sync_errands()
	Days.day_started.connect(func(_d: int) -> void:
		sync_ways()
		_sync_errands())


## A point `along` metres along road `i`'s walking line, `side` metres to its
## right (negative: left), on the ground; and the road's heading there.
static func spot(i: int, along: float, side: float) -> Dictionary:
	var line := Roads.walk_line(i)
	var walked := 0.0
	var p := line[0]
	var dir := (line[1] - line[0]).normalized()
	for k in range(1, line.size()):
		var seg := line[k - 1].distance_to(line[k])
		dir = (line[k] - line[k - 1]).normalized()
		if walked + seg >= along:
			p = line[k - 1] + dir * (along - walked)
			break
		walked += seg
		p = line[k]
	var right := Vector2(-dir.y, dir.x)
	var at := p + right * side
	return {"pos": Vector3(at.x, Terrain.height(at.x, at.y), at.y), "yaw": atan2(-dir.x, -dir.y), "dir": dir}


func _say(text: String) -> void:
	get_tree().call_group("main", "show_caption", tr(text), 4.5)


## A signpost where the road leaves the valley (or the road it branches from).
func _signpost(i: int) -> void:
	if i == FARM:
		# Let the wheel tracks lead south between the gardens. The barn
		# appears on the east verge only after the last beds.
		var bend := spot(FARM, 4.85, -BESIDE)
		_signs["farmlands"] = Fingerposts.place(self, bend.pos, true)
		var back := Fingerposts.place(self, Vector3(-17.25,Terrain.site_level("farmlands"),71.3), false)
		_along.append([back, FARM, 0.0])
		var edges := Node3D.new()
		add_child(edges)
		Fingerposts.flowers(edges)
		_warm.append(edges)
		_along.append([edges, FARM, 0.0])
		return
	var at := 3.0 if Roads.is_branch(i) else 0.0
	if not Roads.is_branch(i):
		# Just past the valley's edge, where the road comes out.
		var line := Roads.walk_line(i)
		var k := 0.0
		while k < 40.0 and ValleyRegion.BOUNDS.has_point(_point_on(line, k)):
			k += 0.5
		at = k + 1.5
	# Keep the painted face toward the valley camera even on east-west
	# trails. The arrow follows the actual tangent of this stretch of road.
	var side := 1.0 if i in [MONASTERY, LAKE] else -1.0
	var s := spot(i, at, side * BESIDE)
	var post := _sign("Signpost_" + Roads.PLACES[i], s, side, SIGN_NAMES[i], SIGN_SPOKEN[i])
	_signs[Roads.PLACES[i]] = post
	# The coast road leads to the monastery first, a week before the sea.
	if i == COAST:
		_first_sign = _sign("FirstSign", s, side, SIGN_NAMES[MONASTERY], SIGN_SPOKEN[MONASTERY])


func _sign(id: String, s: Dictionary, side: float, words: String, spoken: String) -> Node3D:
	var faces: Array[AABB] = []
	var root: Node3D = preload("res://scripts/world/wayfinding.gd").make(self, s.pos, [[words, s.yaw]], -side * 0.21, false, faces)
	root.name = id
	StaticBatch.merge(root, INF) # some thirty pieces, drawn as one
	var it := Interactable.create(root, Vector3.ZERO, tr("Read the sign"), Callable(), 0.6, 2.0)
	# A finger on the arrow counts. The grass beneath it stays free to walk on.
	it.leaves_room = true
	it.round_thing(Vector3.UP * 0.9, Vector2(0.32, 1.8), false)
	for face in faces:
		it.tap_box(face.get_center(), face.size)
	it.reach = 2.2
	it.action = func() -> void:
		AudioService.narrate(tr(spoken), true)
		_say(spoken)
	return root


## Shows what stands along each road only as far as the road is open. The
## warm-weather wonders (strawberries, ladybirds, butterflies, frogs) also
## wait for spring or summer.
func follow(roads: Roads) -> void:
	roads.ways_changed.connect(sync_ways)


func sync_ways() -> void:
	var warm := Days.season() in ["Spring", "Summer"]
	var reach: Array[float] = []
	for i in Terrain.ROADS.size():
		reach.append(Roads.open_length(i))
	for place: String in _signs:
		var post: Node3D = _signs[place]
		post.visible = Roads.place_open(place)
		# Hannah's letter offers a guided walk. For a child who chooses
		# to explore, the cart tracks are enough without a screen arrow.
		var sign: Interactable = post.find_children("*", "Interactable", false, false)[0]
		if place != "farmlands" and _opened_today(place):
			HappeningHints.register(sign, "road")
		else:
			sign.remove_from_group(HappeningHints.GROUP)
	_first_sign.visible = Roads.place_open("monastery") and not Roads.place_open("coast")
	for item: Array in _along:
		var node: Node3D = item[0]
		var open: bool = float(item[2]) < reach[item[1]]
		node.visible = open and (warm or not node in _warm)
		if node is Wanderer:
			node.process_mode = Node.PROCESS_MODE_INHERIT if open else Node.PROCESS_MODE_DISABLED


## True on the day the calendar, or a parade, opens the road to `place`.
static func _opened_today(place: String) -> bool:
	if int(WorldState.get_fact("parade.road." + place, 0)) == Days.current_day:
		return true
	return str(Almanac.opening(Days.current_day).get("id", "")) == place


static func _point_on(line: PackedVector2Array, along: float) -> Vector2:
	var walked := 0.0
	for k in range(1, line.size()):
		var seg := line[k - 1].distance_to(line[k])
		if walked + seg >= along:
			return line[k - 1].lerp(line[k], (along - walked) / seg)
		walked += seg
	return line[line.size() - 1]


## A traveller standing at the road's edge, who stops and turns to say a word.
func _traveller(t: Array) -> void:
	# On the rise, keep the drover and ewe on the leafy shoulder. The
	# child can still reach them from inside the walkable verge.
	var edge := 2.62 if t[0] == FARM else ON_EDGE
	var s := spot(t[0], t[1], float(t[2]) * edge)
	var w := Wanderer.new().setup(CharacterModel.new().build(t[3]), int(t[1] * 10) + t[0])
	w.name = "Traveller_" + Roads.PLACES[t[0]]
	w.position = s["pos"]
	w.rotation.y = s["yaw"] + PI / 2.0 * float(t[2])
	w.radius = 0.35
	w.speed = 0.3
	w.pause_range = Vector2(4, 9)
	add_child(w)
	_along.append([w, t[0], t[1]])
	MeshKit.solid(w, Vector3(0.5, 1.6, 0.5), Vector3(0, 0.8, 0), 0.0, MeshKit.LAYER_CHARACTER)
	var lines: Array = t[4]
	var road: int = t[0]
	var it := Interactable.create(w, Vector3.ZERO, tr("Say hello"), Callable(), 0.6, 2.0)
	it.leaves_room = road == FARM
	it.reach = 1.8
	it.gift_name = tr(["the woodcutter", "the drover", "the fisher girl", "the pedlar", "the pilgrim", "the shepherd boy", "the watchtower keeper"][road])
	_talk[road] = it
	it.guide_jobs.append(_errand_fact(road))
	var turn := [0]
	it.action = func() -> void:
		w.pause_for(6.0)
		w.model.greet()
		if _errand_due(road):
			var e: Array = ERRANDS[Days.current_day]
			WorldState.set_fact(_errand_fact(road), Days.current_day)
			Journal.add("work", tr(e[3]), "errand_%d" % Days.current_day)
			AudioService.play("pet")
			AnimalMoments.hearts(w, Vector3(0, 2.0, 0))
			_say(e[2])
			_sync_errands()
			return
		_say(lines[turn[0] % lines.size()])
		turn[0] += 1
	var kind := str(t[5])
	if kind.is_empty():
		return
	var pet := Wanderer.new().setup(AnimalModel.make(kind), int(t[1] * 7) + 3)
	pet.position = s["pos"] + Vector3(s["dir"].x, 0, s["dir"].y) * 1.4
	if road == FARM:
		# Across the lane she has a silhouette of her own even when
		# we are looking up the hill from just behind the drover.
		pet.position = spot(FARM, t[1] + 1.4, 2.42).pos
	pet.radius = 0.42 if road == FARM else 0.8
	pet.speed = 0.3
	pet.pause_range = Vector2(4, 10)
	add_child(pet)
	_along.append([pet, t[0], t[1]])
	if kind == "sheep":
		var ewe := AnimalMoments.pettable(pet, "Pet the sheep", ["The old ewe leans into your hand. Baa!", "Her wool is thick and soft and warm."], "sheep")
		ewe.leaves_room = road == FARM
	else:
		AnimalMoments.pettable(pet, "Pet the dog", ["The sheepdog sits and offers a paw!", "She wags her whole body. What a good dog."], "dog", -10.0)


## Something small to notice beside the road. Finding it notes it in the
## journal, once, and says how many of the wonders the child has found.
func _wonder(w: Array) -> void:
	var id := str(w[0])
	var s := spot(w[1], w[2], float(w[3]) * BESIDE)
	var root := Node3D.new()
	root.name = "Wonder_" + id
	root.position = s["pos"]
	root.rotation.y = s["yaw"]
	add_child(root)
	_along.append([root, w[1], w[2]])
	_wonder_look(root, str(w[4]))
	if id in WARM_ONLY:
		_warm.append(root)
	var caption: String = w[5]
	var journal: String = w[6]
	var it := Interactable.create(root, Vector3.ZERO, tr("Look closely"), Callable(), 0.6, 0.9)
	it.reach = 2.4
	it.action = func() -> void:
		AudioService.play("pet")
		AnimalMoments.hearts(root, Vector3(0, 0.6, 0))
		var key := "roads.found." + id
		var first := not WorldState.has_fact(key)
		if first:
			WorldState.set_fact(key, Days.current_day)
			Journal.add("found", tr(journal), id)
		var n := 0
		for x: Array in WONDERS:
			if WorldState.has_fact("roads.found." + str(x[0])):
				n += 1
		var tail := ""
		if first:
			tail = " " + (tr("You've found every wayside wonder!") if n == WONDERS.size() else tr("That's %d of %d wayside wonders.") % [n, WONDERS.size()])
		get_tree().call_group("main", "show_caption", tr(caption) + tail, 5.5)


func _wonder_look(root: Node3D, kind: String) -> void:
	match kind:
		"nest":
			Props.place(root, "bush", Vector3(0, 0, 0.6), 0.0, 1.1)
			MeshKit.cylinder(root, 0.22, 0.16, 0.12, Vector3(0, 0.62, 0), "wood", 10)
			for k in 3:
				MeshKit.sphere(root, 0.05, Vector3(-0.06 + k * 0.06, 0.7, 0.02 * k), "cloth_blue", Vector3(0.8, 1.0, 0.8), 6, 4)
			MeshKit.box(root, Vector3(0.08, 0.62, 0.08), Vector3(0, 0.3, 0), "wood_dark")
		"ladybird":
			Props.place(root, "fern", Vector3.ZERO, 0.4, 1.2)
			MeshKit.sphere(root, 0.06, Vector3(0.05, 0.42, 0.05), "cloth_red", Vector3(1.0, 0.6, 1.1), 8, 4)
			MeshKit.sphere(root, 0.03, Vector3(0.05, 0.43, -0.01), "dark", Vector3.ONE, 6, 3)
		"strawberries":
			for k in 9:
				var a := k * 2.4
				var r := 0.12 + (k % 3) * 0.1
				MeshKit.sphere(root, 0.1, Vector3(cos(a) * r, 0.06, sin(a) * r), "leaf", Vector3(1.4, 0.4, 1.4), 6, 3)
				MeshKit.sphere(root, 0.035, Vector3(cos(a) * r + 0.04, 0.09, sin(a) * r), "cloth_red", Vector3(1, 1.2, 1), 6, 3)
		"snail":
			Props.place(root, "rock_flat", Vector3.ZERO, 0.0, 1.0)
			MeshKit.sphere(root, 0.09, Vector3(0, 0.3, 0), "cloth_gold", Vector3(1, 1, 0.7), 8, 4)
			MeshKit.sphere(root, 0.04, Vector3(0, 0.24, -0.12), "stone", Vector3(1, 0.8, 2.2), 6, 3)
		"mushrooms":
			for k in 7:
				var a := k * TAU / 7.0
				Props.place(root, "mushroom", Vector3(cos(a) * 0.7, 0, sin(a) * 0.7), a, 0.9)
		"butterflies":
			Props.place(root, "flowers_a", Vector3.ZERO, 0.0, 1.0)
			Props.place(root, "flowers_b", Vector3(0.6, 0, 0.3), 1.0, 1.0)
			for k in 2:
				var b := Wanderer.new().setup(AnimalModel.make("butterfly"), 700 + k)
				b.gait = "flutter"
				b.radius = 1.2
				b.position = Vector3(0.3 * k, 0.6, 0)
				root.add_child(b)
		"frog":
			var puddle := MeshKit.cylinder(root, 0.45, 0.45, 0.02, Vector3(0, 0.02, 0), "water", 14)
			puddle.material_override = Palette.mat("water")
			MeshKit.sphere(root, 0.09, Vector3(0.45, 0.08, 0.1), "grass", Vector3(1.1, 0.7, 1.3), 8, 4)
			for side: float in [-0.04, 0.04]:
				MeshKit.sphere(root, 0.025, Vector3(0.45 + side, 0.15, 0.02), "white", Vector3.ONE, 6, 3)
		"feather":
			var f := MeshKit.box(root, Vector3(0.05, 0.01, 0.34), Vector3(0, 0.02, 0), "white")
			f.rotation.y = 0.6
			Props.place(root, "grass_tuft", Vector3(0.2, 0, 0.2), 0.0, 1.0)
		"robin":
			MeshKit.box(root, Vector3(0.12, 1.0, 0.12), Vector3(0, 0.5, 0), "wood_dark")
			var bird := AnimalModel.make("bird")
			bird.position = Vector3(0, 1.0, 0)
			root.add_child(bird)
		"acorns":
			# The oak stands beyond the acorns, not between them and the camera.
			Props.place(root, "tree_a", Vector3(0, 0, -1.8), 0.4, 1.2)
			for k in 6:
				MeshKit.sphere(root, 0.04, Vector3(-0.3 + k * 0.12, 0.04, (k % 2) * 0.15), "wood", Vector3(0.9, 1.2, 0.9), 6, 3)


## A bench beside the road with a view: sitting down turns the camera to
## look out over it for a few moments.
func _bench(b: Array) -> void:
	var s := spot(b[0], b[1], float(b[2]) * BESIDE)
	var target: Vector2 = b[3]
	var here := Vector2(s["pos"].x, s["pos"].z)
	var look := (target - here).normalized()
	var root := Node3D.new()
	root.name = "Bench_" + Roads.PLACES[b[0]]
	root.position = s["pos"]
	root.rotation.y = atan2(look.x, look.y) + PI # the seat faces the view
	add_child(root)
	_along.append([root, b[0], b[1]])
	Props.place(root, "garden_bench", Vector3.ZERO, 0.0, 1.0)
	var text: String = b[4]
	var it := Interactable.create(root, Vector3.ZERO, tr("Sit and look"), Callable(), 0.8, 1.4)
	it.round_thing(Vector3(0, 0.2, 0), Vector2(1.5, 0.4))
	it.reach = 1.45
	it.is_seat = true
	it.action = func() -> void:
		# Keep the child in the foreground, looking out over the road.
		var forward := Vector3(look.x, 0, look.y)
		var seat := root.global_position + Vector3.UP * 0.36
		var aim := seat + forward * 1.0 + Vector3.UP * 0.74
		get_tree().call_group("main", "take_seat", seat, root.global_rotation.y, false, aim,
			3.84, 9.5, rad_to_deg(root.global_rotation.y) - 15.0, seat + Vector3.UP * 0.46 - forward * 0.48)
		_say(text)


static func _errand_fact(road: int) -> String:
	return "roads.errand.%s_day" % Roads.PLACES[road]


## Whether today's letter sends the child to the traveller on `road`, and
## the errand isn't done yet.
static func _errand_due(road: int) -> bool:
	var e: Variant = ERRANDS.get(Days.current_day)
	return e != null and int(e[0]) == road and int(WorldState.get_fact(_errand_fact(road), -1)) != Days.current_day


## On an errand day, that traveller's prompt says what to hand over.
func _sync_errands() -> void:
	for road: int in _talk:
		var it: Interactable = _talk[road]
		it.prompt = tr(ERRANDS[Days.current_day][1]) if _errand_due(road) else tr("Say hello")

