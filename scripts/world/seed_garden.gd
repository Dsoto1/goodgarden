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
var _visits := preload("res://scripts/world/bloom_visits.gd").new()


func build() -> void:
	add_child(_visits)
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
	it.round_thing(Vector3(0, 0.14, 0), Vector2(0.3, 0.28))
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
	it.round_thing(Vector3(0, 0.12, 0), Vector2(0.9, 0.24))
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
		_visits.follow_bunch()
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
	var perches: Array[Vector3] = []
	for k in _plots.size():
		var root := _plots[k]
		var it: Interactable = root.find_children("*", "Interactable", false, false)[0]
		var plant: Node3D = root.get_node("Plant")
		var kind := str(WorldState.get_fact(_fact(k, "kind"), ""))
		var s := stage(k)
		it.prompt = "Plant a seed" if kind.is_empty() else ("Pick them" if s >= 3 else "Water the plant")
		# Watering one seed shouldn't rebuild its three neighbours.
		var growth := kind + str(s)
		if plant.get_meta("growth", "") != growth:
			for c in plant.get_children():
				c.free()
			plant.set_meta("growth", growth)
			if not kind.is_empty():
				_draw_plant(plant, kind, s)
		if s == 3 and not kind.is_empty() and KINDS[kind][3] == "flowers":
			perches.append(root.position + (plant.get_meta("nectar") as Vector3))
	_visits.visit(perches)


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
					for i in 4:
						var leaf := MeshKit.sphere(at, 0.14, Vector3(0.146 * (-1 if i % 2 else 1), 0.47 + i * 0.21, 0), "leaf_light" if i % 2 else "leaf", Vector3(1.39, 0.27, 0.85), 7, 3)
						leaf.rotation.z = -0.47 if i % 2 else 0.47
					var head := Node3D.new()
					at.add_child(head)
					head.position = Vector3(0, 1.42, 0.05)
					head.rotation.x = -0.67
					for i in 13:
						var a := i * TAU / 13
						var petal := MeshKit.sphere(head, 0.116, Vector3(cos(a), sin(a), 0) * 0.17, "flower_yellow" if i % 2 else "cloth_gold", Vector3(1.0, 0.50, 0.22), 7, 3)
						petal.rotation.z = a
					MeshKit.sphere(head, 0.123, Vector3(0, 0, 0.02), "wood_dark", Vector3(1, 1, 0.46), 10, 4)
					for i in 8:
						var a := i * TAU / 8
						MeshKit.sphere(head, 0.011, Vector3(cos(a) * 0.085, sin(a) * 0.085, 0.061), "bread", Vector3.ONE, 5, 2)
					at.set_meta("nectar", head.transform * Vector3(0, 0.044, 0.111))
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
						var leaf := MeshKit.sphere(at, 0.085, Vector3(cos(a) * (r + 0.062), h * 0.48, sin(a) * (r + 0.062)), "leaf_light", Vector3(1.45, 0.34, 0.72), 5, 2)
						leaf.rotation = Vector3(0, -a, 0.48)
						if i == 2: # the tallest stem on the sunward side
							at.set_meta("nectar", Vector3(cos(a) * r, h + (0.154 if kind == "lavender" else 0.084), sin(a) * r))
						if kind == "lavender":
							for j in 3:
								var whorl := Vector3(cos(a) * r, h + j * 0.05, sin(a) * r)
								MeshKit.sphere(at, 0.05 - 0.007 * j, whorl, color, Vector3(1, 1.24, 1), 6, 3)
						else:
							var head := Node3D.new()
							at.add_child(head)
							head.position = Vector3(cos(a) * r, h, sin(a) * r)
							head.rotation = Vector3(-0.82, cos(a) * 0.44, a)
							for j in 5:
								var angle := j * TAU / 5
								var petal := MeshKit.sphere(head, 0.058, Vector3(cos(angle), sin(angle), 0) * 0.053, color, Vector3(1, 0.75, 0.29), 5, 2)
								petal.rotation.z = angle
							MeshKit.sphere(head, 0.038, Vector3(0, 0, 0.019), "gold", Vector3.ONE, 6, 3)

	# Stems, leaves and petals in each mature plot share one draw.
	if s == 3 and KINDS[kind][3] == "flowers":
		StaticBatch.bake_accessories(at)
