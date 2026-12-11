class_name HomeKeepsakes
extends Node3D
## What the child has found and grown, kept at home where they can see it:
## a vase with a flower of each kind grown in the garden, a bowl of the
## special eggs the hens hid, and a little framed picture of each fish
## caught (and the old boot!) on the wall. Each appears the first time.
## Built by the home region, by the west wall; positions are the home's own.

const TABLE := Vector3(-3.45, 0.1, 1.3)
## Picture frames on the west wall, one per catch, in Fishing.FISH order.
const FRAME_Z := [0.15, 0.6, 1.05, 1.5, 1.95, 2.4]

var _stems: Dictionary = {} # seed kind -> stem node
var _eggs: Dictionary = {} # egg kind -> egg mesh
var _frames: Dictionary = {} # catch kind -> frame node


func build() -> void:
	# Shown and hidden as things are found, so never merged into the scenery.
	StaticBatch.mark_live(self)
	# A little side table with a vase and a bowl.
	MeshKit.box(self, Vector3(0.62, 0.05, 0.5), TABLE + Vector3(0, 0.55, 0), "wood")
	for dx: float in [-0.26, 0.26]:
		for dz: float in [-0.2, 0.2]:
			MeshKit.box(self, Vector3(0.05, 0.55, 0.05), TABLE + Vector3(dx, 0.275, dz), "wood_dark")
	MeshKit.solid(self, Vector3(0.62, 0.6, 0.5), TABLE + Vector3(0, 0.3, 0))
	var vase := TABLE + Vector3(0.05, 0.58, -0.1)
	MeshKit.cylinder(self, 0.05, 0.07, 0.18, vase + Vector3(0, 0.09, 0), "glass_blue", 10)
	var kinds := SeedGarden.KINDS.keys()
	for i in kinds.size():
		var stem := Node3D.new()
		stem.name = "Stem_" + str(kinds[i])
		add_child(stem)
		# Each stem leans out of the vase a little way round from the last.
		var a := TAU * i / kinds.size()
		var base := vase + Vector3(0, 0.12, 0)
		var tip := vase + Vector3(cos(a) * 0.1, 0.36 + (i % 3) * 0.05, sin(a) * 0.1)
		var lean := Node3D.new()
		lean.position = base
		lean.basis = Basis(Quaternion(Vector3.UP, (tip - base).normalized()))
		stem.add_child(lean)
		MeshKit.cylinder(lean, 0.007, 0.007, (tip - base).length(), Vector3(0, (tip - base).length() / 2.0, 0), "leaf", 5)
		MeshKit.sphere(stem, 0.045, tip, str(SeedGarden.KINDS[kinds[i]][4]), Vector3(1, 0.7, 1), 8, 4)
		_stems[kinds[i]] = stem
	var bowl := TABLE + Vector3(-0.14, 0.58, 0.14)
	MeshKit.cylinder(self, 0.1, 0.07, 0.06, bowl + Vector3(0, 0.03, 0), "wood_light", 10)
	var eggs := HomeSurprises.EGGS.keys()
	for i in eggs.size():
		var e := MeshKit.sphere(self, 0.035 if eggs[i] == "tiny" else 0.042, bowl + Vector3(-0.045 + (i % 2) * 0.09, 0.08, -0.035 + (i / 2) * 0.07), "white", Vector3(1, 1.3, 1), 6, 4)
		e.material_override = Style.flat(Color(str(HomeSurprises.EGGS[eggs[i]][2])))
		_eggs[eggs[i]] = e
	# A picture of each catch on the wall above, in a little wooden frame.
	var catches := Fishing.FISH.keys()
	for i in catches.size():
		var frame := Node3D.new()
		frame.name = "Frame_" + str(catches[i])
		frame.position = Vector3(-3.87, 1.55 + (0.36 if i % 2 == 0 else 0.0), FRAME_Z[i])
		add_child(frame)
		MeshKit.box(frame, Vector3(0.03, 0.3, 0.38), Vector3.ZERO, "wood_dark")
		MeshKit.box(frame, Vector3(0.02, 0.24, 0.32), Vector3(0.012, 0, 0), "cloth_cream")
		var fish := Fishing.make_fish(str(catches[i]))
		fish.rotation.y = PI / 2.0
		fish.scale = Vector3.ONE * (0.7 if catches[i] != "carp" else 0.6)
		fish.position = Vector3(0.04, -0.02 if catches[i] != "boot" else -0.09, 0)
		frame.add_child(fish)
		_frames[catches[i]] = frame
	Days.day_started.connect(func(_d: int) -> void: sync())
	WorldState.fact_changed.connect(func(key: String, _v: Variant) -> void:
		if key.begins_with("fish.") or key.begins_with("eggs.found.") or key.begins_with("garden."):
			sync())
	Journal.entry_added.connect(func(_e: Dictionary) -> void: sync())
	sync()


## Shows what has been grown, found and caught so far.
func sync() -> void:
	for kind: String in _stems:
		_stems[kind].visible = Journal.has_entry("found", "grew_" + kind)
	for kind: String in _eggs:
		_eggs[kind].visible = HomeSurprises.egg_found(kind)
	for kind: String in _frames:
		_frames[kind].visible = Fishing.caught(kind)


## How many keepsakes are showing (for the tests).
func shown() -> int:
	var n := 0
	for d: Dictionary in [_stems, _eggs, _frames]:
		for k: String in d:
			if d[k].visible:
				n += 1
	return n
