class_name SeedGarden
extends Node3D
## Seeds to find, and a garden patch at home to grow them in. A pouch of
## seeds waits in each place (sunflowers at the monastery, pumpkins at the
## farm...); once found, a kind can be planted as often as the child likes.
## A planted seed grows a stage each night after a day it was watered:
## a sprout, a leafy plant, then in bloom. Flowers go into the child's bunch
## (to give away); beans, strawberries and pumpkins are for supper.

const Feedback := preload("res://scripts/world/plot_feedback.gd")
const PEEK := ["Tap again to see the roots.", "Tap again to find the sunshine.", "Tap again to meet a bee."]
## kind: [name, where its pouch waits (anchor, offset), what it gives, colour].
const KINDS := {
	"sunflower": ["sunflowers", "monastery_arrive", Vector3(3.7, 0, 1.4), "flowers", "flower_yellow"],
	"pumpkin": ["pumpkins", "farmlands_arrive", Vector3(-3.6, 0, 1.6), "pumpkin", "cloth_gold"],
	"bean": ["runner beans", "garden_seeds", Vector3.ZERO, "beans", "flower_pink"],
	"poppy": ["poppies", "wilderness_arrive", Vector3(2.8, 0, 1.4), "flowers", "cloth_red"],
	"strawberry": ["strawberries", "lake_arrive", Vector3(2.0, 0, 1.8), "strawberries", "cloth_red"],
	"lavender": ["lavender", "mountains_arrive", Vector3(-3.1, 0, 0.8), "flowers", "cloth_purple"],
	"sweetpea": ["sweet peas", "city_arrive", Vector3(3.9, 0, 0.5), "flowers", "flower_pink"],
	"thrift": ["sea pinks", "coast_arrive", Vector3(-2.2, 0, 2.0), "flowers", "flower_pink"],
}
## Gardeners can begin on the first morning without collecting a pouch.
## These are home varieties, separate from the eight finds in the journal.
const HOME_FLOWERS := {
	"daisy": ["daisies", "daisy", "flower_white"],
	"rose": ["pink roses", "rose", "flower_pink"],
}
const BACK := 8.64
const FRONT := 10.98
const PATCH := Vector2(-0.67, (BACK + FRONT) / 2.0)
## Keep plots 0–3 together in the same order for returning gardeners.
const PLOTS := [
	Vector2(-3.70, BACK), Vector2(-2.05, BACK), Vector2(-3.70, FRONT), Vector2(-2.05, FRONT),
	Vector2(0.71, BACK), Vector2(2.36, BACK), Vector2(0.71, FRONT), Vector2(2.36, FRONT),
]
var yard := preload("res://scripts/world/cottage_garden.gd").new()
var _plots: Array[Node3D] = []
var _sculptures := {} # per garden, shared by repeated crops and growth stages
var _visits := preload("res://scripts/world/bloom_visits.gd").new()


func build() -> void:
	add_child(_visits)
	for kind: String in KINDS:
		_pouch(kind)
	add_child(yard)
	yard.build()
	yard.pinwheel.breeze.connect(_visits.lift)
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


static func crop_name(kind: String) -> String:
	return HOME_FLOWERS[kind][0] if kind in HOME_FLOWERS else KINDS[kind][0]


static func icon(kind: String) -> String:
	return HOME_FLOWERS[kind][1] if kind in HOME_FLOWERS else kind


static func produce(kind: String) -> String:
	return "flowers" if kind in HOME_FLOWERS else KINDS[kind][3]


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
		_say(tr("A pouch of %s seeds! Plant them in your garden in front of your cottage.") % tr(k[0]) + " " + tr("That's %d of %d kinds of seed.") % [n, KINDS.size()], 5.5)
	root.visible = not found(kind)


## One bed of the home patch.
func _plot(k: int) -> void:
	var at: Vector2 = PLOTS[k]
	var root := Node3D.new()
	root.name = "Plot%d" % k
	root.position = Vector3(at.x, 0.15, at.y)
	add_child(root)
	var soil := MeshKit.box(root, Vector3(1.39, 0.068, 1.08), Vector3(0, 0.034, 0), "soil")
	soil.name = "Soil"
	var plant := Node3D.new()
	plant.name = "Plant"
	root.add_child(plant)
	# Aim at the centre so both sides of each bed are in reach.
	var it := Interactable.create(root, Vector3.ZERO, "Plant a seed", Callable(), 0.42, 0.9)
	it.round_thing(Vector3(0, 0.14, 0), Vector2(1.38, 0.3), false)
	it.tap_box(Vector3(0, 0.13, 0), Vector3(1.46, 0.34, 1.22))
	it.tap_box(Vector3(0,.48,-.12),Vector3(.79,.86,.72))
	it.get_child(-1).name = "PlantTap"
	it.reach = 1.64
	it.approach_axis = Vector3.BACK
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


func _planted(k: int) -> String:
	var kind := str(WorldState.get_fact(_fact(k, "kind"), ""))
	return kind if kind in KINDS or kind in HOME_FLOWERS else ""


func _use(k: int) -> void:
	var kind := _planted(k)
	if kind.is_empty():
		var have := found_kinds()
		have.append_array(HOME_FLOWERS.keys())
		get_tree().call_group("main", "open_seed_picker", have, func(chosen: String) -> void:
			if not is_inside_tree() or chosen not in have or not _planted(k).is_empty():
				return
			WorldState.set_fact(_fact(k, "kind"), chosen)
			WorldState.set_fact(_fact(k, "waters"), 0)
			WorldState.set_fact(_fact(k, "planted_day"), Days.current_day)
			WorldState.set_fact(_fact(k, "watered_day"), -1)
			AudioService.play("place")
			sync()
			Feedback.plant(_plots[k])
			_say(tr("You planted %s! Tap the soil to water them.") % tr(crop_name(chosen))))
		return
	if stage(k) >= 3:
		_harvest(k, kind)
		return
	if int(WorldState.get_fact(_fact(k, "watered_day"), -1)) == Days.current_day:
		# A quick second tap belongs to the pour. Another deliberate
		# visit opens the cutaway, without consuming a day or more water.
		if Time.get_ticks_msec() >= int(_plots[k].get_meta(&"peek_after", 0)):
			get_tree().call_group("main", "open_garden_window", kind, stage(k))
		return
	WorldState.set_fact(_fact(k, "watered_day"), Days.current_day)
	WorldState.set_fact(_fact(k, "waters"), int(WorldState.get_fact(_fact(k, "waters"), 0)) + 1)
	AudioService.play("place")
	sync()
	_plots[k].set_meta(&"peek_after", Time.get_ticks_msec() + 420)
	Feedback.water(_plots[k])
	_say(tr("Watered!") + " " + tr(PEEK[stage(k)]))


## The potting shed borrows a bloom, never a flower from the child's hands.
## Older journals recorded the first harvest of each variety.
static func last_flower() -> String:
	var recent := str(WorldState.get_fact("discovery.potting.flower",""))
	if _flower(recent):
		return recent
	var logbook := Journal.entries()
	for i in range(logbook.size()-1,-1,-1):
		var ref := str(logbook[i].get("ref",""))
		if ref.begins_with("grew_") and _flower(ref.trim_prefix("grew_")):
			return ref.trim_prefix("grew_")
	return ""


static func _flower(kind: String) -> bool:
	return kind in HOME_FLOWERS or (kind in KINDS and produce(kind)=="flowers")


func _harvest(k: int, kind: String) -> void:
	var gives := produce(kind)
	if gives == "flowers":
		if Gifts.count() >= Gifts.MAX:
			_say(tr("Your hands are full of flowers! Give them to someone you love."))
			return
		WorldState.set_fact("discovery.potting.flower", kind)
		Gifts.pick(get_tree(), kind, 3)
		_visits.follow_bunch()
		_say(tr("You picked a bunch of %s! Who will you give them to?") % tr(crop_name(kind)))
	else:
		WorldState.set_fact("home.harvest." + gives, Days.current_day)
		_say(tr("You picked %s! Look on the table at home.") % tr({"pumpkin": "a big pumpkin", "beans": "a basket of beans", "strawberries": "a bowl of strawberries"}[gives]), 4.5)
	AudioService.play("pet")
	var ref := "grew_" + kind
	if not Journal.has_entry("found", ref):
		Journal.add("found", tr("I grew %s in my garden at home.") % tr(crop_name(kind)), ref)
	WorldState.set_fact(_fact(k, "kind"), "")
	sync()
	Feedback.picked(_plots[k])


## Shows each bed as it is: empty soil, seeds, a sprout, a leafy plant, or in bloom.
func sync() -> void:
	var perches: Array[Vector3] = []
	var oldest := 1 << 30
	_visits.loved = 0
	for k in _plots.size():
		var root := _plots[k]
		var it: Interactable = root.find_children("*", "Interactable", false, false)[0]
		var plant: Node3D = root.get_node("Plant")
		var kind := _planted(k)
		var s := stage(k)
		var wet := not kind.is_empty() and int(WorldState.get_fact(_fact(k, "watered_day"), -1)) == Days.current_day
		var previous := it.prompt
		if kind.is_empty():
			it.prompt = "Plant a seed"
			it.icon = "seedling"
		elif s == 3:
			it.prompt = tr("Pick %s") % tr(crop_name(kind))
			it.icon = icon(kind)
		elif wet:
			it.prompt = tr(["Find the roots", "Find the sun", "Help a bee"][s])
			it.icon = ["lens", "sun", "bee"][s]
		else:
			it.prompt = tr("Water %s") % tr(crop_name(kind))
			it.icon = "water"
		if it == Interaction.focused and it.prompt != previous:
			Interaction.focus_changed.emit(it)
		var soil := root.get_node("Soil") as MeshInstance3D
		soil.material_override = Palette.mat("soil_dark" if wet else "soil")
		# Watering one seed shouldn't rebuild its neighbours.
		var growth := kind + str(s)
		if plant.get_meta("growth", "") != growth:
			preload("res://scripts/world/plot_touch.gd").fit(it, kind, s)
			for c in plant.get_children():
				c.free()
			plant.set_meta("growth", growth)
			if not kind.is_empty():
				_draw_plant(plant, kind, s)
		if s == 3 and not kind.is_empty() and produce(kind) == "flowers":
			var since := int(WorldState.get_fact(_fact(k, "planted_day"), 0))
			if since < oldest:
				oldest = since
				_visits.loved = perches.size() # it keeps to the flower planted first
			perches.append(root.position + (plant.get_meta("nectar") as Vector3))
	_visits.visit(perches)


func _draw_plant(at: Node3D, kind: String, s: int) -> void:
	var key := kind + str(s)
	if _sculptures.has(key):
		var saved: Array = _sculptures[key]
		var copy := MeshInstance3D.new()
		copy.name = "Batched"
		copy.mesh = saved[0]
		copy.material_override = saved[1]
		at.add_child(copy)
		at.set_meta("nectar", saved[2])
		return
	var color: String = HOME_FLOWERS[kind][2] if kind in HOME_FLOWERS else KINDS[kind][4]
	match s:
		0:
			for i in 3:
				var spot := Vector3(-0.36 + i * 0.36, 0.077, 0)
				MeshKit.sphere(at, 0.128, spot, "soil_dark", Vector3(1, 0.47, 0.88), 7, 3)
				MeshKit.sphere(at, 0.055, spot + Vector3.UP * 0.053, "bread", Vector3(1, 0.56, 0.8), 7, 3)
			_seed_sculpture(at,kind,color)
		1, 2:
			# Fresh paired seed leaves, then taller folded leaves and a bud.
			var tall := s == 2
			for i in 3:
				var x := (i-1)*.37
				var h := (.49 if tall else .24) * (1.14 if i==1 else .87)
				var z := -.07 if i==1 else .091
				MeshKit.cylinder(at,.018,.024,h,Vector3(x,.07+h*.5,z),"leaf",6)
				for side in [-1,1]:
					_leaf(at,Vector3(x,h,z),side,.96 if tall else .76)
					if tall:
						_leaf(at,Vector3(x,h*.56,z+.01),side,.86)
				if tall:
					MeshKit.sphere(at,.067,Vector3(x,h+.078,z),color if produce(kind)=="flowers" else "leaf_light",Vector3(1,1.53,1),7,3)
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
						var r := 0.185 + (i % 2) * 0.14
						var h := 0.45 + (i % 3) * 0.12
						MeshKit.cylinder(at, 0.01, 0.01, h, Vector3(cos(a) * r, h / 2.0, sin(a) * r), "leaf", 4)
						var leaf := MeshKit.sphere(at, 0.122, Vector3(cos(a) * (r + 0.062), h * 0.48, sin(a) * (r + 0.062)), "leaf_light", Vector3(1.45, 0.34, 0.72), 5, 2)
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
							_flower_head(head, kind, color)

	# Bake only the plant that changed. The pumpkin is an imported prop.
	if s != 3 or kind != "pumpkin":
		StaticBatch.bake_accessories(at)
		var model := at.get_node("Batched") as MeshInstance3D
		_sculptures[key] = [model.mesh, model.material_override, at.get_meta("nectar",Vector3.ZERO)]


func _leaf(host: Node3D, p: Vector3, side: int, scale_by: float) -> void:
	var centre := p + Vector3(side*.108,.054,.008)*scale_by
	var leaf := MeshKit.sphere(host,.11*scale_by, centre, "leaf_light" if side==1 else "leaf", Vector3(1.31,.35,.71),7,3)
	leaf.rotation.z = .5*side
	MeshKit.sphere(host,.081*scale_by,centre+Vector3.UP*.031*scale_by,"leaf_light",Vector3(1,.12,.1),5,2).rotation.z=.5*side


# A carved miniature of what will grow, fixed above the three seed mounds.
# No square label, camera-facing sprite, or illustration atlas in the soil.
func _seed_sculpture(at: Node3D, kind: String, color: String) -> void:
	MeshKit.cylinder(at,.035,.046,.46,Vector3(0,.305,-.19),"wood_light",8)
	MeshKit.cylinder(at,.061,.059,.055,Vector3(0,.378,-.19),"cloth_gold",9)
	for side in [-1,1]:
		_leaf(at,Vector3(0,.29,-.19),side,1.08)
	var head := Node3D.new()
	at.add_child(head)
	head.position = Vector3(0,.626,-.183)
	head.rotation.x = -.57
	match kind:
		"pumpkin":
			for i in 9:
				var a := i*TAU/9
				MeshKit.sphere(head,.122,Vector3(cos(a)*.123,0,sin(a)*.123),"cloth_gold" if i%2 else "bread",Vector3(1,1.49,1),7,4)
			MeshKit.cylinder(head,.036,.047,.12,Vector3.UP*.211,"pine",7).rotation.z=-.28
		"bean":
			for side in [-1,1]:
				for j in 5:
					var p := Vector3(side*(.061+.039*j),.156-j*.086,0)
					MeshKit.sphere(head,.068,p,"leaf_light" if side==1 else "leaf",Vector3(1,1.36,1),7,3)
					MeshKit.sphere(head,.036,p+Vector3.BACK*.049,"leaf_light",Vector3.ONE,6,3)
		"strawberry":
			MeshKit.sphere(head,.204,Vector3.UP*.067,"cloth_red",Vector3(1,.86,.88),10,5)
			MeshKit.cone(head,.201,.304,Vector3.DOWN*.108,"cloth_red",10).rotation.x=PI
			for i in 5:
				MeshKit.sphere(head,.084,Vector3((i-2)*.064,.211,0),"leaf",Vector3(.61,1.23,1),6,3).rotation.z=(2-i)*.53
			for j in 3:
				for side in [-1,0,1]:
					MeshKit.sphere(head,.016,Vector3(side*(.107-j*.025),.111-j*.097,.175-abs(side)*.029-j*j*.015),"cloth_cream",Vector3.ONE,5,2)
		"lavender":
			for i in [-1,0,1]:
				for j in 5:
					var spot := Vector3(i*(.085+.021*j), j*.081-.158-abs(i)*.089,0)
					MeshKit.sphere(head,.077-.007*j,spot,"cloth_purple" if j%2 else "flower_pink",Vector3(1,1.27,1),7,3)
		"sunflower":
			for i in 13:
				var a := i*TAU/13
				MeshKit.sphere(head,.124,Vector3(cos(a),sin(a),0)*.167,"flower_yellow" if i%2 else "cloth_gold",Vector3(1,.49,.31),7,3).rotation.z=a
			MeshKit.sphere(head,.142,Vector3.BACK*.044,"wood_dark",Vector3(1,1,.61),10,4)
			for i in 8:
				MeshKit.sphere(head,.019,Vector3(.085,0,.113).rotated(Vector3.BACK,i*TAU/8),"bread",Vector3.ONE,6,2)
		"sweetpea","thrift":
			for i in 3:
				var bud := Node3D.new()
				head.add_child(bud)
				bud.position = Vector3((i-1)*.153,.061 if i==1 else -.08,0)
				bud.rotation.z = (1-i)*.43
				_flower_head(bud,kind,"flower_white" if i==1 and kind=="sweetpea" else color)
		_:
			head.scale = Vector3.ONE * 1.78
			_flower_head(head, kind, color)


## A ring of slim white petals, a pink cup with a curled centre, or a
## single open wildflower. Bake the petals with the stems once at bloom.
func _flower_head(head: Node3D, kind: String, color: String) -> void:
	var petals := 9 if kind == "daisy" else 5
	for j in petals:
		var a := j * TAU / petals
		var rim := Vector3(cos(a), sin(a), 0)
		var scale := Vector3(1.2, 0.44, 0.24) if kind == "daisy" else Vector3(1, 0.88, 0.32)
		var petal := MeshKit.sphere(head, 0.069, rim * 0.074, color, scale, 6, 3)
		petal.rotation.z = a
		if kind == "rose":
			petal.rotation.y = -0.48
			var curl := MeshKit.sphere(head, 0.05, rim * 0.035 + Vector3.BACK * 0.04, color, Vector3(1, 0.86, 0.54), 6, 3)
			curl.rotation = Vector3(0, -0.82, a + 0.61)
	if kind == "rose":
		MeshKit.sphere(head, 0.033, Vector3.BACK * 0.065, "cloth_red", Vector3.ONE, 6, 3)
	else:
		MeshKit.sphere(head, 0.044, Vector3.BACK * 0.019, "gold", Vector3.ONE, 6, 3)
