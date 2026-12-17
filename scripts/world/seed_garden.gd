class_name SeedGarden
extends Node3D
## Seeds to find, and a garden patch at home to grow them in. A pouch of
## seeds waits in each place (sunflowers at the monastery, pumpkins at the
## farm...); once found, a kind can be planted as often as the child likes.
## A planted seed grows a stage each night after a day it was watered:
## a sprout, a leafy plant, then in bloom. Flowers go into the child's bunch
## (to give away); beans, strawberries and pumpkins are for supper.

## kind: [name, where its pouch waits (anchor, offset), what it gives, colour].
const KINDS := {
	"sunflower": ["sunflowers", "monastery_arrive", Vector3(3.7, 0, 1.4), "flowers", "flower_yellow"],
	"pumpkin": ["pumpkins", "farmlands_arrive", Vector3(-3.6, 0, 1.6), "pumpkin", "cloth_gold"],
	"bean": ["runner beans", "garden_miriam", Vector3(1.6, 0, 1.4), "beans", "flower_pink"],
	"poppy": ["poppies", "wilderness_arrive", Vector3(2.8, 0, 1.4), "flowers", "cloth_red"],
	"strawberry": ["strawberries", "lake_arrive", Vector3(2.0, 0, 1.8), "strawberries", "cloth_red"],
	"lavender": ["lavender", "mountains_arrive", Vector3(-3.1, 0, 0.8), "flowers", "cloth_purple"],
	"sweetpea": ["sweet peas", "city_arrive", Vector3(3.9, 0, 0.5), "flowers", "flower_pink"],
	"thrift": ["sea pinks", "coast_arrive", Vector3(-2.2, 0, 2.0), "flowers", "flower_pink"],
}
## The home patch beside the garden fence, east of the bridge lane.
const PATCH := Vector2(9.45, -4.4)
const PLOTS := [PATCH + Vector2(-0.6, -0.6), PATCH + Vector2(0.6, -0.6), PATCH + Vector2(-0.6, 0.6), PATCH + Vector2(0.6, 0.6)]

var _plots: Array[Node3D] = []


func build() -> void:
	for kind: String in KINDS:
		_pouch(kind)
	MeshKit.box(self, Vector3(2.7, 0.12, 2.7), Vector3(PATCH.x, 0.06, PATCH.y), "wood_dark")
	for k in PLOTS.size():
		_plot(k)
	sync()
	Days.day_started.connect(func(_d: int) -> void: sync())


static func found(kind: String) -> bool:
	return WorldState.has_fact("seeds." + kind)


static func found_kinds() -> Array[String]:
	var out: Array[String] = []
	for kind: String in KINDS:
		if found(kind):
			out.append(kind)
	return out


func _say(text: String, seconds := 4.0) -> void:
	get_tree().call_group("main", "show_caption", text, seconds)


## A little cloth pouch of seeds, waiting near where the child arrives.
func _pouch(kind: String) -> void:
	var k: Array = KINDS[kind]
	var world := get_parent() as World
	var a := world.anchor(str(k[1])) if world else null
	if a == null:
		return
	var root := Node3D.new()
	root.name = "Seeds_" + kind
	add_child(root)
	root.global_position = a.global_position + a.global_basis * (k[2] as Vector3)
	MeshKit.sphere(root, 0.13, Vector3(0, 0.12, 0), "cloth_tan", Vector3(1, 1.1, 1), 8, 4)
	MeshKit.cylinder(root, 0.05, 0.07, 0.08, Vector3(0, 0.26, 0), "cloth_tan", 6)
	MeshKit.cylinder(root, 0.075, 0.075, 0.02, Vector3(0, 0.23, 0), str(k[4]), 8)
	var it := Interactable.create(root, Vector3.ZERO, "Pick up the seeds", Callable(), 0.5, 0.8)
	it.reach = 1.6
	it.conditions = [{"fact": "seeds." + kind, "exists": false}]
	it.action = func() -> void:
		WorldState.set_fact("seeds." + kind, Days.current_day)
		root.visible = false
		AudioService.play("pet")
		Journal.add("found", tr("I found a pouch of %s seeds.") % tr(k[0]), "seeds_" + kind)
		var n := found_kinds().size()
		_say(tr("A pouch of %s seeds! Plant them in the four beds outside Miss Miriam's garden fence.") % tr(k[0]) + " " + tr("That's %d of %d kinds of seed.") % [n, KINDS.size()], 5.5)
	root.visible = not found(kind)


## One bed of the home patch.
func _plot(k: int) -> void:
	var at: Vector2 = PLOTS[k]
	var root := Node3D.new()
	root.name = "Plot%d" % k
	root.position = Vector3(at.x, 0.12, at.y)
	add_child(root)
	MeshKit.box(root, Vector3(1.0, 0.06, 1.0), Vector3(0, 0.03, 0), "soil")
	var plant := Node3D.new()
	plant.name = "Plant"
	root.add_child(plant)
	var it := Interactable.create(root, Vector3.ZERO, "Plant a seed", Callable(), 0.5, 0.9)
	it.reach = 1.3
	it.action = func() -> void:
		_use(k)
	_plots.append(root)


func _fact(k: int, what: String) -> String:
	return "garden.plot%d.%s" % [k, what]


## How far a bed's plant has grown: 0 just planted, up to 3 in bloom. It grows
## a stage for each earlier day it was watered.
func stage(k: int) -> int:
	var waters := int(WorldState.get_fact(_fact(k, "waters"), 0))
	if int(WorldState.get_fact(_fact(k, "watered_day"), -1)) == Days.current_day:
		waters -= 1
	return clampi(waters, 0, 3)


func _use(k: int) -> void:
	var kind := str(WorldState.get_fact(_fact(k, "kind"), ""))
	if kind.is_empty():
		var have := found_kinds()
		if have.is_empty():
			_say(tr("Find seeds on your travels, and plant them here!"))
			return
		get_tree().call_group("main", "open_seed_picker", have, func(chosen: String) -> void:
			WorldState.set_fact(_fact(k, "kind"), chosen)
			WorldState.set_fact(_fact(k, "waters"), 0)
			WorldState.set_fact(_fact(k, "watered_day"), -1)
			AudioService.play("place")
			_say(tr("You planted %s. Water them every day, and see them grow!") % tr(KINDS[chosen][0]))
			sync())
		return
	if stage(k) >= 3:
		_harvest(k, kind)
		return
	if int(WorldState.get_fact(_fact(k, "watered_day"), -1)) == Days.current_day:
		_say(tr("You've watered it today. Come back tomorrow to see it grow!"))
		return
	WorldState.set_fact(_fact(k, "watered_day"), Days.current_day)
	WorldState.set_fact(_fact(k, "waters"), int(WorldState.get_fact(_fact(k, "waters"), 0)) + 1)
	AudioService.play("place")
	_say(tr("Drip, drip. The %s drink it up. Come back tomorrow!") % tr(KINDS[kind][0]))
	sync()


func _harvest(k: int, kind: String) -> void:
	var gives := str(KINDS[kind][3])
	if gives == "flowers":
		for i in 3:
			Gifts.pick(get_tree())
		_say(tr("You picked a bunch of %s! Who will you give them to?") % tr(KINDS[kind][0]))
	else:
		_say(tr("You picked %s! They're for supper tonight.") % tr({"pumpkin": "a big pumpkin", "beans": "a basket of beans", "strawberries": "a bowl of strawberries"}[gives]), 4.5)
	AudioService.play("pet")
	var ref := "grew_" + kind
	if not Journal.has_entry("found", ref):
		Journal.add("found", tr("I grew %s in my garden at home.") % tr(KINDS[kind][0]), ref)
	WorldState.set_fact(_fact(k, "kind"), "")
	sync()


## Shows each bed as it is: empty soil, seeds, a sprout, a leafy plant, or in bloom.
func sync() -> void:
	for k in _plots.size():
		var root := _plots[k]
		var it: Interactable = root.find_children("*", "Interactable", false, false)[0]
		var plant: Node3D = root.get_node("Plant")
		for c in plant.get_children():
			c.free()
		var kind := str(WorldState.get_fact(_fact(k, "kind"), ""))
		if kind.is_empty():
			it.prompt = "Plant a seed"
			continue
		var s := stage(k)
		it.prompt = "Pick them" if s >= 3 else "Water the plant"
		_draw_plant(plant, kind, s)


func _draw_plant(at: Node3D, kind: String, s: int) -> void:
	var color := str(KINDS[kind][4])
	match s:
		0:
			for i in 3:
				MeshKit.sphere(at, 0.05, Vector3(-0.2 + i * 0.2, 0.06, 0), "soil_dark", Vector3(1, 0.5, 1), 6, 3)
		1:
			MeshKit.cylinder(at, 0.012, 0.012, 0.14, Vector3(0, 0.07, 0), "leaf", 5)
			for side: float in [-1.0, 1.0]:
				MeshKit.sphere(at, 0.05, Vector3(side * 0.05, 0.15, 0), "leaf_light", Vector3(1.2, 0.4, 0.7), 6, 3)
		2:
			MeshKit.cylinder(at, 0.02, 0.02, 0.4, Vector3(0, 0.2, 0), "leaf", 5)
			for i in 4:
				var a := i * TAU / 4.0
				MeshKit.sphere(at, 0.09, Vector3(cos(a) * 0.12, 0.18 + i * 0.05, sin(a) * 0.12), "leaf", Vector3(1.2, 0.4, 0.8), 6, 3)
		_:
			match kind:
				"sunflower":
					MeshKit.cylinder(at, 0.03, 0.03, 1.4, Vector3(0, 0.7, 0), "leaf", 6)
					var head := MeshKit.cylinder(at, 0.22, 0.22, 0.05, Vector3(0, 1.45, 0.05), "flower_yellow", 14)
					head.rotation.x = PI / 2.4
					var middle := MeshKit.cylinder(at, 0.1, 0.1, 0.06, Vector3(0, 1.45, 0.08), "wood_dark", 10)
					middle.rotation.x = PI / 2.4
				"pumpkin":
					Props.place(at, "food_pumpkin", Vector3.ZERO, 0.4, 1.1)
					for i in 3:
						MeshKit.sphere(at, 0.14, Vector3(-0.25 + i * 0.25, 0.06, 0.25), "leaf", Vector3(1.3, 0.3, 1.0), 6, 3)
				"bean":
					MeshKit.cylinder(at, 0.02, 0.02, 1.2, Vector3(0, 0.6, 0), "wood", 5)
					for i in 6:
						MeshKit.sphere(at, 0.07, Vector3((i % 2) * 0.1 - 0.05, 0.25 + i * 0.15, 0.04), "leaf", Vector3(1, 0.5, 1), 6, 3)
						MeshKit.capsule(at, 0.02, 0.14, Vector3((i % 2) * -0.1 + 0.05, 0.3 + i * 0.15, 0.05), "leaf_light")
				"strawberry":
					for i in 6:
						var a := i * TAU / 6.0
						MeshKit.sphere(at, 0.1, Vector3(cos(a) * 0.2, 0.06, sin(a) * 0.2), "leaf", Vector3(1.3, 0.4, 1.3), 6, 3)
						MeshKit.sphere(at, 0.045, Vector3(cos(a + 0.5) * 0.28, 0.06, sin(a + 0.5) * 0.28), "cloth_red", Vector3(1, 1.2, 1), 6, 3)
				_:
					# Flowers: a clump of stems, each with a bloom in the kind's colour.
					for i in 7:
						var a := i * TAU / 7.0
						var r := 0.12 + (i % 2) * 0.1
						var h := 0.45 + (i % 3) * 0.12
						MeshKit.cylinder(at, 0.01, 0.01, h, Vector3(cos(a) * r, h / 2.0, sin(a) * r), "leaf", 4)
						if kind == "lavender":
							MeshKit.capsule(at, 0.03, 0.16, Vector3(cos(a) * r, h + 0.06, sin(a) * r), color)
						else:
							MeshKit.sphere(at, 0.07, Vector3(cos(a) * r, h + 0.02, sin(a) * r), color, Vector3(1, 0.7, 1), 7, 3)
