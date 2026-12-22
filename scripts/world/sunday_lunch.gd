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
const SEATS := [[Vector3(-0.67, 0, -0.95), PI], [Vector3(0.67, 0, -0.95), PI], [Vector3(0.0, 0, 0.95), 0.0]]
## This week's lunch: [who cooked, what, the dish on the table].
const MEALS := [
	["miriam", "vegetable soup from the garden", "stew_pot"],
	["ruth", "an egg and cheese pie", "food_cheese_wheel"],
	["tobias", "bread baked on Saturday, with butter and honey", "food_bread_round"],
	["miriam", "roast potatoes and carrots", "food_potato"],
	["ruth", "apple cake with cream", "food_cake"],
]
## A question across the table and the cook's reply, in meal order.
const CHAT := [
	["pip", "How did a pea get in my spoon?", "It swam all the way across the soup!"],
	["rosie", "Mrs. Ruth, who made the little leaves on the pie?", "I did. I traced a mint leaf from my windowsill."],
	["tom", "Mr. Tobias, may I have the end piece?", "The crunchy one? I saved it for you, Tom."],
	["pip", "This carrot has two legs!", "I had to catch it before it ran away!"],
	["rosie", "Is there a piece for Mr. Amos?", "Yes, a corner with lots of apples. His favourite!"],
]

var region: Node3D
var friends: HideAndSeek
var table := Vector3.ZERO
var _dish: Node3D
var _sit: Interactable
var _seated := false
var _company := {}
var _lines := []
var _turn := -1
var _beat := 0.0
var _length := 0.0
var _caption := ""


func build(village: Node3D, at: Vector3, kids: HideAndSeek) -> void:
	set_process(false)
	region = village
	table = at
	friends = kids
	StaticBatch.mark_live(self)
	_dish = Node3D.new()
	add_child(_dish)
	_sit = Interactable.create(self, table + Vector3(-2.9, 0, 0), "Sit down for lunch", sit_down, 0.8, 1.2)
	HappeningHints.register(_sit, "pie")
	_sit.round_thing(table + Vector3(-1.9, 0.45, 0), Vector2(1.2, 0.9), false) # this end of the long table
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
	_stand()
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
	var cook: String = m[0]
	var chat: Array = CHAT[(Days.current_day / 7) % MEALS.size()]
	var main := get_tree().get_first_node_in_group("main") as Main
	if not main or not on_now() or not _company.is_empty():
		return
	var world := main.world
	_company = {"miriam": world.npcs.miriam, "ruth": region._villagers.ruth[0], "tobias": region._villagers.tobias[0]}
	for i in friends.friends.size():
		_company[str(HideAndSeek.FRIENDS[i][0]).to_lower()] = friends.friends[i]
	for actor: Node3D in _company.values():
		actor.set_process(false)
		var offset := region.to_local(actor.global_position) - table
		actor.rotation.y = 0.0 if offset.z > 0 else PI
	_lines = [
		[cook, "", tr("Let's give thanks. Thank you, God, for this food, for Sunday, and for all of us here together. Amen.")],
		[cook, chat[0], tr("I brought %s to share.") % tr(str(m[1]))],
		[chat[0], cook, tr(str(chat[1]))],
		[cook, chat[0], tr(str(chat[2]))],
	]
	_turn = -1
	_beat = 0.0
	_length = 0.6
	set_process(true)
	var seat := region.to_global(table + Vector3(-1.89, 0.48, 0.94))
	main.take_seat(seat, 0.0, false, region.to_global(table + Vector3(0, 0.9, 0)), 5.2, 22.0, -67.0, seat + Vector3(-0.43, 0.42, 0), _stand)
	var ref := "sunday_lunch_%d" % Days.current_day
	if not Journal.has_entry("work", ref):
		Journal.add("work", tr("I had Sunday lunch with my neighbours: %s.") % tr(str(m[1])), ref)


## Stay with the reader for each line. Standing up ends even a half-told
## joke, so nobody calls across the valley after the child leaves.
func _process(delta: float) -> void:
	if GameState.mode() != GameState.Mode.REFLECTION or _company.is_empty():
		return
	_beat += delta
	if _beat > _length and not AudioService.is_speaking():
		_turn += 1
		if _turn >= _lines.size():
			_stand()
			return
		_beat = 0.0
		var line: Array = _lines[_turn]
		var words: String = line[2]
		_length = maxf(4.2, 1.55 + words.split(" ", false).size() * 0.40)
		var who: String = line[0]
		var speaker := Dialogue.character_name(who) if ANCHORS.has(who) else who.capitalize()
		_caption = speaker + ": " + words
		_say(_caption, _length)
		for actor: Node3D in _company.values():
			actor.model.set_expression("gentle" if _turn == 0 else ("joy" if _turn == 3 else "smile"))
	var still: bool = Settings.get_value("reduced_motion")
	var dish := region.to_global(table + Vector3.UP)
	var voice: String = _lines[_turn][0] if _turn >= 0 else ""
	for id: String in _company:
		var person: CharacterModel = _company[id].model
		var speaking := id == voice
		var eyes := dish
		if _turn > 0:
			var other: CharacterModel = _company[_lines[_turn][1] if speaking else voice].model
			eyes = other.global_position + Vector3.UP * other.eye_height()
		person.look_at_point(null if still else eyes)
		person.set_talking(1.0 if speaking and not still and _beat < _length - 1.0 else 0.0)
		var lift := smoothstep(0.0, 0.38, _beat) * (1.0 - smoothstep(0.7, 1.36, _beat))
		person.gesture(0.55 * lift if speaking and _turn > 0 and not still else 0.0)
		person.animate(delta, 0.0, still)


func _stand() -> void:
	if _company.is_empty():
		return
	set_process(false)
	for actor: Node3D in _company.values():
		var person: CharacterModel = actor.model
		person.look_at_point(null)
		person.gesture(0.0)
		person.set_expression("smile")
		person.set_talking(0.0)
		actor.set_process(true)
	_company.clear()
	var main := get_tree().get_first_node_in_group("main") as Main
	if main and main.hud and not _caption.is_empty():
		main.hud.finish_caption(_caption)
	_caption = ""


func _say(text: String, seconds := 4.0) -> void:
	get_tree().call_group("main", "show_caption", text, seconds)
