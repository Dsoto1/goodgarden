extends Node
## A village representation is a separate choice for this garden.
## A person is in one place at a time. Share a busy spot by taking turns.
const Family := preload("res://scripts/family.gd")
const SPOTS := {
	"home": ["home", preload("res://scripts/world/regions/cottage_room.gd").MEAL + Vector3(2.65,.1,-1.2), PI/2],
	"market": ["village", Vector3(3.39,0,2.34), -2.4],
	"flowers": ["home", Vector3(2.15,0,6.95), PI],
	"bakery": ["village_bakery", Vector3(-2.11,0,-1.43), PI],
	"shop": ["village_workshop", Vector3(-2.93,0,-.96), -2.56],
	"hearth": ["home", Vector3(2.04,.1,1.88), .5],
	"porch": ["home", Vector3(-1.75, 0, 4.85), -2.0] # by the door, looking out for the child
}
## In the evening the family comes home, wherever they spent the day.
const TOGETHER := ["home", "hearth", "porch"]
const MOMENTS := {
	"home": ["%s saves a seat for you.", "%s smiles. What made you smile today?"],
	"hearth": ["%s waves you over for supper.", "%s notices how carefully you set the table."],
	"market": ["%s points to the fruit. Can you find a pear?", "%s waves from the market stall."],
	"flowers": ["%s is watching for butterflies with you.", "%s stops to admire your garden."],
	"bakery": ["%s is shaping a loaf. Can you smell the bread?", "%s saves a warm roll for supper."],
	"porch": ["%s waited for you by the door. How was your day?", "%s is listening to the crickets with you."],
	"shop": ["%s taps out a rhythm on the wood.", "%s is making a little stool. Who could sit here?"]
}
var world: World
var guests := {}
var evening := false
var _last := {}
var _selections := {}


func build(scene: World) -> void:
	world = scene
	Days.day_started.connect(func(_day: int) -> void: sync())
	WorldState.fact_changed.connect(func(key: String, _value: Variant) -> void:
		if key == "home.table_set_day":
			sync())
	Settings.changed.connect(func(key: String) -> void:
		if key in ["households","family_tree","christmas_mode"]:
			sync())
	sync()


## Called while nobody is looking (VillageEvening), and in the morning.
func gather(home: bool) -> void:
	if evening != home:
		evening = home
		sync()


func sync() -> void:
	if not is_inside_tree() or world.is_queued_for_deletion():
		return
	var groups := {}
	for p in Family.household():
		var spot: String = p.style.place
		if not groups.has(spot):
			groups[spot] = []
		groups[spot].append(p)
	var day := Days.current_day
	var next := {}
	for spot: String in groups:
		var people: Array = groups[spot]
		next[spot] = people[posmod(day-1,people.size())]
	# The first grown-up coming home joins the meal. Keep the child's
	# seat free and the rest of the household in their chosen places.
	if WorldState.get_fact("home.table_set_day") == day:
		var returning := []
		for spot: String in next:
			if spot != "home" and next[spot].style.size != "Child":
				returning.append(spot)
		if returning.size():
			var from: String = returning[posmod(day-1, returning.size())]
			next["hearth" if next.has("home") else "home"] = next[from]
			next.erase(from)
	if evening:
		var free := TOGETHER.filter(func(spot: String) -> bool: return not next.has(spot))
		for spot: String in next.keys():
			if spot not in TOGETHER:
				var person: Dictionary = next[spot]
				next.erase(spot)
				if not free.is_empty():
					next[free.pop_front()] = person
	if _selections == next and _last.get("winter") == Christmas.on():
		return
	_selections = next
	_last = {"winter": Christmas.on()}
	for who in guests.values():
		who.get_parent().remove_child(who)
		who.queue_free()
	guests.clear()
	for place: String in next:
		_make(place, next[place])


func _make(place: String, person: Dictionary) -> void:
	var spec: Array = SPOTS[place]
	var room: Region = world.regions[spec[0]]
	var host := Node3D.new()
	guests[place] = host
	host.position = spec[1]
	StaticBatch.mark_live(host)
	room.add_child(host)
	var look := Family.portrait(person.style)
	var who := CharacterModel.new().build(look)
	host.add_child(who)
	who.rotation.y = spec[2]
	if place == "home":
		who.seat_pose(.35, false, 1.0)
	who.animate(0, 0, true)
	who.add_child(preload("res://scripts/world/visiting_neighbour.gd").new())
	var label: String = person.name
	var talk := Interactable.create(host, Vector3.ZERO, tr("Say hello to %s") % label, _hello.bind(place, who, label), .35, who.eye_height()+.28)
	talk.name = "Hello"
	talk.icon = "heart"
	talk.reach = 1.65
	var height := who.eye_height() - (.3 if place == "home" else 0.)
	talk.tap_box(Vector3.UP*height*.6, Vector3(.74, height*1.29, .6))


func _hello(place: String, who: CharacterModel, label: String) -> void:
	var i := int(_last.get(place,0))
	_last[place] = 1-i
	who.greet()
	HeartPuffs.burst(who, who.global_position + Vector3.UP * who.eye_height(), "heart",2)
	var words: String = MOMENTS[place][i]
	if place == "home" and WorldState.get_fact("home.table_set_day") == Days.current_day:
		words = ["%s smiles at the table you set.", "%s is ready to share supper with you."][i]
	get_tree().call_group("main","show_caption",tr(words) % label,4.0)
