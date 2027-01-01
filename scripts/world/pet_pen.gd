class_name PetPen
extends Node3D
## The pets' pen in the west yard (docs/design/PLAYTEST_FUN.md, "My pets"):
## a low paddock with an open gap for a gate, a trough and wildflowers, there
## from the first day so the navigation mesh never changes. Houses appear as
## animals come home (a hutch, a kennel, a straw shelter, a bird house on a
## post), each with a little name sign. The sign on the gate post has fallen
## apart until the child mends and paints it (PenSign). Passive moment 1:
## coming home after being away, the pets and the hens trot to the fence and
## the cat comes to the door.

const Comforts := preload("res://scripts/world/pet_comforts.gd")

## Big enough that each animal shows clearly from the play camera while the
## child stands at the gate (the camera follows from the south, so the
## houses stand along the back and the sides, and the middle stays open).
const SIZE := Vector2(5.0, 4.0)
const GATE := 1.3 # the open gap in the south side
## Where each kind lives in the pen (local): an arc along the back, the
## corner houses turned in from the sides. Each potters in front of its door,
## well clear of the house and its name board.
const HOUSES := {
	"piglet": Vector3(-1.95, 0, -1.0),
	"bunny": Vector3(-1.05, 0, -1.5),
	"bird": Vector3(0.0, 0, -1.65),
	"puppy": Vector3(1.05, 0, -1.5),
	"lamb": Vector3(1.95, 0, -1.0),
	"calf": Vector3(-2.03, 0, 0.7),
	"foal": Vector3(2.03, 0, 0.7),
}
const TURNS := {"piglet": 0.35, "bunny": 0.1, "puppy": -0.1, "lamb": -0.35, "calf": 1.28, "foal": -1.28}
## Stagger the welcome in the same left-to-right order as the houses.
## The little bird gets the front, the big friends flank the gate and
## the east trough stays clear. Nobody aims at the child's feet.
const HELLO := {
	"piglet": Vector3(-1.53, 0, 0.35), "bunny": Vector3(-0.54, 0, 0.19),
	"puppy": Vector3(0.54, 0, 0.19), "lamb": Vector3(1.53, 0, 0.35),
	"calf": Vector3(-0.96, 0, 1.31), "bird": Vector3(0, 0, 1.29), "foal": Vector3(0.93, 0, 1.24),
}
const AWAY := 22.0
## Hetty and Dot live west of the ramp, Pearl east. They walk straight
## to their greeting spots, so a shared spot sent Dot through the coop
## where a tap on the door could pet a hen nobody could see.
const HEN_HELLO := [Vector3(-2.04, 0, -1.26), Vector3(-3.03, 0, -1.41), Vector3(3.1, 0, -1.85)]
## Beyond these the pets, their names and houses are a few pixels: they
## aren't drawn (the houses are one cheap mesh, so they carry further).
const FAR := 20.0
const HOUSES_FAR := 40.0
const NEAR := 8.0

var pets := {} # kind -> Wanderer
var _houses := {} # kind -> Node3D (holds the name; the meshes are in _built)
var _signs := {} # kind -> Label3D: the words on the boards
var _built: Node3D # the houses at home and their boards, as one merged mesh
var _built_for := ""
var _threads := {}
var _bedding: MeshInstance3D
var _home: Region
var _away := false
var _tick := 0.0


## The fence, trough and straw are plain scenery in `home`, so the region's
## merge draws them with the rest of the yard; the pen itself keeps only what
## changes (houses, name boards, pets).
static func make(home: Region, at: Vector3) -> PetPen:
	var yard := Node3D.new()
	yard.name = "PetPenYard"
	yard.position = at
	home.add_child(yard)
	var pen := PetPen.new()
	pen.name = "PetPen"
	pen.position = at
	home.add_child(pen)
	pen._home = home
	pen._build_pen(yard)
	return pen


func _ready() -> void:
	add_to_group("pet_pen")
	WorldState.fact_changed.connect(func(key: String, _v: Variant) -> void:
		if key.begins_with("pets."):
			sync())
	Settings.changed.connect(func(key: String) -> void:
		if key == Christmas.KEY:
			sync()) # red ribbons


func _build_pen(fence: Node3D) -> void:
	var h := SIZE / 2.0
	var g := GATE / 2.0
	for side: Array in [[Vector3(-h.x, 0, -h.y), Vector3(h.x, 0, -h.y)], [Vector3(-h.x, 0, -h.y), Vector3(-h.x, 0, h.y)],
			[Vector3(h.x, 0, -h.y), Vector3(h.x, 0, h.y)], [Vector3(-h.x, 0, h.y), Vector3(-g, 0, h.y)], [Vector3(g, 0, h.y), Vector3(h.x, 0, h.y)]]:
		_low_fence(fence, side[0], side[1])
	# A water trough just inside the south rail and wildflowers by the gate.
	CraftedProps.water_trough(fence, Vector3(h.x - 0.8, 0, h.y - 0.23), 0.0)
	MeshKit.flowers(fence, Vector3(h.x - 0.4, 0, h.y + 0.35), 0.25, 5, 41)
	MeshKit.flowers(fence, Vector3(-h.x + 0.3, 0, h.y + 0.35), 0.2, 3, 42)
	# Straw on the floor of the pen.
	MeshKit.box(fence, Vector3(SIZE.x - 0.3, 0.02, SIZE.y - 0.3), Vector3(0, 0.01, 0), "roof_thatch")
	for kind: String in HOUSES:
		var house := Node3D.new()
		house.name = "House_" + kind
		house.position = HOUSES[kind]
		house.rotation.y = TURNS.get(kind, 0.0)
		house.visible = false
		add_child(house)
		_houses[kind] = house
		_signs[kind] = _name_label(house, kind)
	# The sign stands by the east front corner post, beside the gate rather
	# than in front of the animals (and clear of the orchard row to the west),
	# turned a little towards the path.
	PenSign.make(_home, "pets", position + Vector3(h.x + 0.1, 0, h.y + 0.2), -0.25)
	sync()


## A post-and-rail fence a little lower than the field fences, so the
## animals can be seen over it. Its collider keeps the child to the gate.
static func bays(length: float) -> int:
	return maxi(1, ceili(length / 1.1))


func _low_fence(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var span := b - a
	var length := span.length()
	var dir := span / length
	var yaw := atan2(dir.x, dir.z)
	var posts := bays(length)
	for i in posts + 1:
		MeshKit.box(parent, Vector3(0.11, 0.66, 0.11), a + dir * (length * i / posts) + Vector3(0, 0.33, 0), "wood")
	for y: float in [0.24, 0.52]:
		MeshKit.box(parent, Vector3(0.05, 0.07, length), a + span * 0.5 + Vector3(0, y, 0), "wood_light", false, yaw)
	MeshKit.solid(parent, Vector3(0.25, 1.0, length), a + span * 0.5 + Vector3(0, 0.5, 0), yaw)


func _build_house(house: Node3D, kind: String) -> void:
	match kind:
		"bunny": # a raised hutch with a step
			MeshKit.box(house, Vector3(0.7, 0.4, 0.45), Vector3(0, 0.45, 0), "wood")
			MeshKit.roof(house, 0.8, 0.21, 0.6, Vector3(0, 0.75, 0), "roof_red", 0.0)
			MeshKit.box(house, Vector3(0.33, 0.29, 0.02), Vector3(0, 0.404, 0.231), "dark")
			MeshKit.box(house, Vector3(0.67, 0.048, 0.176), Vector3(0, 0.247, 0.26), "wood_light")
			for x: float in [-0.3, 0.3]:
				MeshKit.box(house, Vector3(0.05, 0.25, 0.05), Vector3(x, 0.12, 0), "wood_dark")
		"puppy": # a kennel with a round door
			MeshKit.box(house, Vector3(0.62, 0.48, 0.6), Vector3(0, 0.24, 0), "wood_light")
			MeshKit.roof(house, 0.74, 0.3, 0.72, Vector3(0, 0.628, 0), "roof_blue", 0.0)
			MeshKit.box(house, Vector3(.28, .21, .016), Vector3(0, .103, .305), "dark")
			var door := MeshKit.cylinder(house, 0.14, 0.14, 0.02, Vector3(0, 0.2, 0.31), "dark", 12)
			door.rotation.x = PI / 2.0
		"calf", "foal": # open stalls, with a low manger at the back
			var color := "roof_blue" if kind == "foal" else "roof_red"
			for x: float in [-0.35, 0.35]:
				MeshKit.box(house, Vector3(0.06, 0.65, 0.06), Vector3(x, 0.32, -0.27), "wood_dark")
				MeshKit.box(house, Vector3(0.06, 0.7, 0.06), Vector3(x, 0.35, 0.28), "wood_dark")
			MeshKit.box(house, Vector3(0.8, 0.055, 0.78), Vector3(0, 0.69, 0), color).rotation.x = -0.1
			MeshKit.box(house, Vector3(0.63, 0.2, 0.26), Vector3(0, 0.12, -0.15), "wood")
			MeshKit.sphere(house, 0.18, Vector3(0, 0.22, -0.15), "roof_thatch", Vector3(1.65, 0.6, 0.75), 8, 4)
		"lamb", "piglet": # a straw shelter: posts and a thatched lean-to
			for x: float in [-0.35, 0.35]:
				MeshKit.box(house, Vector3(0.06, 0.7, 0.06), Vector3(x, 0.35, -0.3), "wood_dark")
				MeshKit.box(house, Vector3(0.06, 0.45, 0.06), Vector3(x, 0.22, 0.3), "wood_dark")
			var roof := MeshKit.box(house, Vector3(0.85, 0.06, 0.75), Vector3(0, 0.6, 0), "roof_thatch")
			roof.rotation.x = 0.35
			MeshKit.sphere(house, 0.28, Vector3(0, 0.04, -0.1), "roof_thatch", Vector3(1.2, 0.25, 1), 8, 3)
		"bird": # a bird house on a tall post (plaster, not cloth: one merged draw)
			MeshKit.box(house, Vector3(0.07, 1.4, 0.07), Vector3(0, 0.7, 0), "wood_dark")
			MeshKit.box(house, Vector3(0.28, 0.26, 0.26), Vector3(0, 1.5, 0), "plaster")
			MeshKit.roof(house, 0.34, 0.14, 0.32, Vector3(0, 1.693, 0), "roof_red", 0.0)
			var hole := MeshKit.cylinder(house, 0.04, 0.04, 0.02, Vector3(0, 1.52, 0.135), "dark", 8)
			hole.rotation.x = PI / 2.0
			MeshKit.box(house, Vector3(0.22, 0.02, 0.06), Vector3(0, 1.4, 0.16), "wood")


## Name plates sit under the eaves, clearing the view of the doors, pets
## and the little things they keep there.
static func _board_at(kind: String) -> Vector3:
	match kind:
		"bird": return Vector3(0, 1.16, .09)
		"bunny": return Vector3(0, .61, .311)
		"puppy": return Vector3(0, .5, .374)
		"calf", "foal": return Vector3(0, .645, .407)
		_: return Vector3(0, .459, .372)


## The words on the small board on each house, the name, or the kind until it has one. A label rather
## than a TextMesh, which leaves out the W and the g of this font (their
## strokes overlap), so Maggie read "Ma ie". A typed name is display only (no
## translation, never spoken).
func _name_label(house: Node3D, kind: String) -> Label3D:
	var l := Label3D.new()
	l.name = "Name"
	l.font = UiStyle.font()
	l.font_size = 64
	l.outline_size = 0
	l.modulate = Color("8a2f26")
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.position = _board_at(kind) + Vector3(0, 0, 0.025)
	l.visibility_range_end = FAR
	house.add_child(l)
	return l


## Writes a name as large as its board allows.
static func _write(l: Label3D, text: String) -> void:
	l.text = text
	var width := l.font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size).x
	l.pixel_size = minf(0.0024, 0.399 / maxf(width, 1.0))


## Rebuilds the houses at home as one merged mesh (a few draw calls for the
## whole pen, however many have come home).
func _build_houses(kinds: Array) -> void:
	var key := ",".join(kinds)
	if key == _built_for:
		return
	_built_for = key
	if _built:
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "Houses"
	add_child(_built)
	for kind: String in kinds:
		var house := Node3D.new()
		house.position = HOUSES[kind]
		house.rotation.y = TURNS.get(kind, 0.0)
		_built.add_child(house)
		_build_house(house, kind)
		var at := _board_at(kind)
		var span := .54 if kind == "bird" else .76
		MeshKit.box(house, Vector3(span, .17, .126), at + Vector3(0, 0, -.068), "wood_dark")
		MeshKit.box(house, Vector3(.486, .147, .028), at, "plaster")
	StaticBatch.merge(_built, INF)
	_fade_out(_built, HOUSES_FAR)


static func _fade_out(root: Node3D, far: float) -> void:
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.visibility_range_end == 0.0:
			gi.visibility_range_end = far
			gi.visibility_range_end_margin = 2.0


## New arrivals and wardrobe changes only. A new name, pat or walk
## leaves the mesh alone, and the details fade with the pets.
func _furnish(kinds: Array) -> void:
	var threads := {}
	for kind: String in kinds:
		threads[kind] = Comforts.thread(kind)
	if threads == _threads:
		return
	_threads = threads
	if is_instance_valid(_bedding):
		_bedding.free()
		_bedding = null
	if kinds.is_empty():
		return
	var batch := Trimmings.new()
	for kind: String in kinds:
		var sewing := Comforts.new()
		sewing.furnish(kind, threads[kind])
		sewing.sew_into(batch, (_houses[kind] as Node3D).transform)
	_bedding = batch.finish(_built, "Bedding")
	_bedding.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bedding.visibility_range_end = FAR
	_bedding.visibility_range_end_margin = 2.


## Houses, signs and pets match the facts.
func sync() -> void:
	var at_home: Array = []
	for kind: String in HOUSES:
		if Pets.is_home(kind):
			at_home.append(kind)
	_build_houses(at_home)
	_furnish(at_home)
	for kind: String in HOUSES:
		var home := Pets.is_home(kind)
		(_houses[kind] as Node3D).visible = home
		_write(_signs[kind], Pets.display_name(kind) if home else "")
		var have: Wanderer = pets.get(kind)
		if home and have == null:
			_add_pet(kind)
		elif not home and have != null:
			pets.erase(kind)
			have.queue_free()
		elif have and have.get_meta(&"look") != Pets.look(kind):
			_add_pet(kind)
		elif have and have.get_meta(&"at_gate", false) and Pets.has_met(kind):
			# Named at the gate: it trots over to its own house.
			have.set_meta(&"at_gate", false)
			have.go_home_to(door(kind), 0.19)


## Where a pet potters (pen-local): just in front of its house, inside the fence.
static func door(kind: String) -> Vector3:
	var h := SIZE / 2.0
	var at: Vector3 = HOUSES[kind] + Vector3(0, 0, 1.1).rotated(Vector3.UP, TURNS.get(kind, 0.0))
	return Vector3(clampf(at.x, -h.x + 0.6, h.x - 0.6), 0, clampf(at.z, -h.y + 0.6, h.y - 0.6))


func _add_pet(kind: String) -> void:
	var old: Wanderer = pets.get(kind)
	var look := Pets.look(kind)
	var w := Wanderer.new().setup(PetModel.make(kind, look), 300 + Pets.KINDS.find(kind))
	w.name = "Pet_" + kind
	w.set_meta(&"look", look)
	w.set_meta(&"pet_kind", kind)
	w.set_meta(&"animal_kind", {"bunny": "rabbit", "bird": "bird", "lamb": "lamb", "puppy": "dog", "piglet": "pig", "foal": "horse", "calf": "cow"}[kind])
	w.add_to_group("home_pets")
	# A new pet waits at the gate to be named; then it lives by its house.
	var spot := door(kind)
	w.set_meta(&"at_gate", not Pets.has_met(kind))
	if not Pets.has_met(kind):
		# Three welcome spots. Reuse a gap when a friend has gone back
		# to its house. Further arrivals wait by their own name boards.
		for x: float in [0.0, 0.78, -0.78]:
			var at := Vector3(x, 0, SIZE.y / 2.0 - 0.55)
			if not pets.values().any(func(p: Wanderer) -> bool: return p != old and (p.home.distance_to(at) < 0.67 or p.position.distance_to(at) < 0.67)):
				spot = at
				break
	w.rotation.y = PI + 0.35 * (Pets.KINDS.find(kind) % 3 - 1) # looking out towards the gate
	if old and is_instance_valid(old):
		spot = old.position
		w.rotation.y = old.rotation.y
		pets.erase(kind)
		old.queue_free()
	w.position = spot
	w.radius = 0.09 if not Pets.has_met(kind) else 0.19
	w.speed = 0.3
	w.pause_range = Vector2(4, 10)
	w.gait = "hop" if kind in ["bunny", "bird"] else "walk"
	add_child(w)
	if Pets.has_met(kind):
		w.home = door(kind) # a new coat keeps its place, but not a home at the gate
	pets[kind] = w
	_fade_out(w, FAR)
	# Like the yard's other small things, the pets skip the shadow pass on the
	# lighter tiers (a few draw calls each, standing right in front of them).
	if not Quality.value("small_shadows"):
		for g in w.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PetMoments.pettable(w, kind)
	var follower := get_tree().get_first_node_in_group("pet_follower") as PetFollower
	if follower:
		follower.sync()


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.5
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or not is_instance_valid(_home):
		return
	var d := Vector2(player.global_position.x - _home.global_position.x, player.global_position.z - _home.global_position.z).length()
	if d > AWAY:
		_away = true
	elif _away and d < NEAR and GameState.is_exploring():
		_away = false
		welcome_home()


## Moment 1: the pets and hens trot to their own fence spots; the cat comes
## to the door. With Less motion they stay put and just say hello.
func welcome_home() -> void:
	var still: bool = Settings.get_value("reduced_motion")
	var follower := get_tree().get_first_node_in_group("pet_follower") as PetFollower
	for kind: String in pets:
		var w: Wanderer = pets[kind]
		if not w.visible:
			continue
		if still:
			AnimalMoments.wiggle(w.model)
		else:
			w.visit(to_global(HELLO[kind]), 7.0, 0.075, 1.45)
	for i in HomeSurprises.HENS.size():
		var hen := _home.get_node_or_null(str(HomeSurprises.HENS[i])) as Wanderer
		if hen and not still and not hen.is_visiting():
			hen.visit(_home.to_global(HomeSurprises.COOP + HEN_HELLO[i]), 6.0, 0.35)
	var cat := _home.get_node_or_null("Cat") as Wanderer
	if cat and cat.visible and not still and (follower == null or follower.kind != "cat"):
		cat.visit(_home.to_global(Vector3(0.9, 0, 3.9)), 8.0, 0.3)
	if not pets.is_empty():
		SoundSpot.once(self, "hens" if still else str(PetMoments.SOUNDS.get(pets.keys()[0], "")) if PetMoments.SOUNDS.get(pets.keys()[0], "") != "" else "hens", Vector3(0, 0.5, 0), 16.0, -10.0)
