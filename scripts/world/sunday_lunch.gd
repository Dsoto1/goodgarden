class_name SundayLunch
extends Node3D
## Sunday lunch after chapel. Once the child has been to the chapel on a
## Sunday and comes out again, the neighbours lay the long table in the
## village square and share lunch: Miss Miriam, Mrs. Ruth and Mr. Tobias
## stand at the table (their Sunday anchors move there), Pip, Rosie and Tom
## sit on the benches, and the child can sit down too. Who cooked, and what,
## changes each week (no lunch out of doors on a rainy Sunday). A day of rest: nothing to do, nothing scored.

const FACT := "sunday.lunch_day"
const CHAPEL_FACT := "sunday.chapel_day"
## Where each neighbour stands at the table (the long table's supper anchors).
const ANCHORS := {"miriam": "supper_miriam", "ruth": "supper_ruth", "tobias": "supper_tobias"}
## Where Pip, Rosie and Tom sit, relative to the long table, and which way.
const SEATS := [[Vector3(-0.67, 0, -0.95), 0.0], [Vector3(0.67, 0, -0.95), 0.0], [Vector3(0.0, 0, 0.95), PI]]
## This week's lunch: [who cooked, what, the dish on the table].
const MEALS := [
	["miriam", "vegetable soup from the garden", "stew_pot"],
	["ruth", "an egg and cheese pie", "food_cheese_wheel"],
	["tobias", "bread baked on Saturday, with butter and honey", "food_bread_round"],
	["miriam", "roast potatoes and carrots", "food_potato"],
	["ruth", "apple cake with cream", "food_cake"],
]
const CHAT := [
	"Rosie: Can I sit next to you? Pip always takes the last roll!",
	"Mrs. Ruth: Sunday is a day for resting, and for being together.",
	"Tom: After lunch, shall we go and look at the river?",
	"Mr. Tobias: Pass the jug, please. Thank you kindly!",
	"Pip: I'm saving room for pudding!",
]

var region: Node3D
var friends: HideAndSeek
var table := Vector3.ZERO
var _dish: Node3D
var _sit: Interactable
var _seated := false


func build(village: Node3D, at: Vector3, kids: HideAndSeek) -> void:
	region = village
	table = at
	friends = kids
	StaticBatch.mark_live(self)
	_dish = Node3D.new()
	add_child(_dish)
	_sit = Interactable.create(self, table + Vector3(-2.9, 0, 0), "Sit down for lunch", sit_down, 0.8, 1.2)
	HappeningHints.register(_sit, "pie")
	_sit.reach = 2.4
	Discovery.entered.connect(_on_entered)
	Days.day_started.connect(_on_day)
	sync.call_deferred()


## True when lunch is laid today (after the child came out of chapel).
static func on_now() -> bool:
	return Days.is_sunday() and int(WorldState.get_fact(FACT, -1)) == Days.current_day


## Where neighbour `id` stands while lunch is on ("" when it isn't).
static func anchor_for(id: String) -> String:
	return str(ANCHORS.get(id, "")) if on_now() else ""


static func meal(day: int) -> Array:
	return MEALS[(day / 7) % MEALS.size()]


func _on_entered(place: String) -> void:
	if not Days.is_sunday():
		return
	if place == "chapel":
		WorldState.set_fact(CHAPEL_FACT, Days.current_day)
	elif int(WorldState.get_fact(CHAPEL_FACT, -1)) == Days.current_day and not on_now() and not Days.raining():
		start()


## Lays the table and brings everyone to it.
func start() -> void:
	WorldState.set_fact(FACT, Days.current_day)
	var cook := str(meal(Days.current_day)[0])
	_say(tr("%s: Sunday lunch is ready at the long table in the village square! Come and eat with us.") % Dialogue.character_name(cook), 6.0)
	sync()


func _on_day(_day: int) -> void:
	_seated = false
	sync()


## Shows lunch (or not) as today says: the table, the dish, the friends on
## the benches, the neighbours at their places.
func sync() -> void:
	var on := on_now()
	if region and region.has_method("sync_with_world"):
		region.sync_with_world()
	for c in _dish.get_children():
		c.queue_free()
	_sit.visible = on
	if on:
		Props.place(_dish, str(meal(Days.current_day)[2]), table + Vector3(0, 0.8, 0))
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("place_npcs"):
		world.place_npcs()
	if friends:
		if on and not _seated:
			friends.sit_at(SEATS.map(func(s: Array) -> Array: return [region.to_global(table + (s[0] as Vector3)), s[1]]))
			_seated = true
		elif not on and _seated:
			friends.stop()
			_seated = false


## The child sits down: grace from today's cook, then a little table talk.
func sit_down() -> void:
	var m := meal(Days.current_day)
	var cook := Dialogue.character_name(str(m[0]))
	var lines := [
		tr("%s: Let's give thanks. Thank you, God, for this food, for Sunday, and for all of us here together. Amen.") % cook,
		tr("Today's lunch is from %s: %s. Mmm!") % [cook, tr(str(m[1]))],
	]
	var chat := CHAT.duplicate()
	chat.shuffle()
	for k in 2:
		lines.append(tr(str(chat[k])))
	var main := get_tree().get_first_node_in_group("main")
	if main and main.has_method("sit_quietly"):
		main.sit_quietly(region.to_global(table + Vector3(0, 0.9, 0)), 4.6, 22.0, -90.0)
	for k in lines.size():
		get_tree().create_timer(0.6 + k * 4.8).timeout.connect(func() -> void: _say(str(lines[k]), 4.6))
	var ref := "sunday_lunch_%d" % Days.current_day
	if not Journal.has_entry("work", ref):
		Journal.add("work", tr("I had Sunday lunch with my neighbours: %s.") % tr(str(m[1])), ref)


func _say(text: String, seconds := 4.0) -> void:
	get_tree().call_group("main", "show_caption", text, seconds)
