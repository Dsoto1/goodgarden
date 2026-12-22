class_name SaturdayFun
extends Node3D
## Saturday is a free day, and the village children come out to play in the
## meadow by the pond: a picnic one week, kites the next, and a snowman when
## snow lies on the ground. The child can join in, and the journal keeps a
## line about it. Nothing is scored. Lives in the valley region; while the
## friends are here on a Saturday, they are not in the village square.

## Where each happening takes place (valley-local, open meadow by the pond).
const PICNIC := Vector3(-14.0, 0, 9.0)
const KITES := Vector3(-36.0, 0, -7.0)
const SNOWMAN := Vector3(-14.0, 0, 9.0)
## Kite colours, one for each friend (and the child's own).
const KITE_COLOURS := [Color("e8b33c"), Color("a46ac8"), Color("d9564a"), Color("4f8fd0")]
## The picnic's little moments as the child sits down with the friends.
const PICNIC_LINES := [
	"Rosie: Have a jam sandwich! I helped make them this morning.",
	"Pip: Look, a ladybird on the blanket! It likes the jam too.",
	"Tom: Let's say grace. Thank you, God, for our food and our friends. Amen!",
	"Rosie: Saturdays are the best. We can play all day!",
]
## Said when the child sits down at the picnic again the same day.
const PICNIC_AGAIN := [
	"Rosie: You're back! There's still some cake left.",
	"Pip: Sit with us! The ladybird is still here.",
	"Tom: More jam sandwiches? I saved you one!",
]
const SNOW_STEPS := [
	["Roll the big snowball", "Push, push! A big round snowball for the bottom."],
	["Roll the middle", "Tom helps you lift the middle onto the bottom. Heave!"],
	["Put on the head", "Pip stands on tiptoe to put the head on top."],
	["Give him a face", "A carrot nose, two stones for eyes, and Rosie's red scarf. Hello, snowman!"],
]

var event := ""
var _models: Array[CharacterModel] = []
var _kites: Array[Node3D] = []
var _child_kite: Node3D
var _child_kite_until := 0.0
var _snow_step := 0
var _snow_use: Interactable
var _snowman: Node3D
var _t := 0.0
var _village_friends: HideAndSeek
var _picnic_chat: Tween
var _picnic_day := -1


func build() -> void:
	StaticBatch.mark_live(self)
	Days.day_started.connect(_on_day)
	Settings.changed.connect(_on_setting_changed)
	# After every region is built, so the village friends can be found.
	_on_day.call_deferred(Days.current_day)


## Snow for Christmas on a Saturday: the friends build a snowman instead.
func _on_setting_changed(key: String) -> void:
	if key == Christmas.KEY and event != event_for(Days.current_day):
		_on_day(Days.current_day)


## What happens this Saturday ("" on other days): picnic or kites by week,
## and a snowman whenever snow lies on the ground.
static func event_for(day: int) -> String:
	if Days.weekday(day) != "saturday" or day in preload("res://scripts/world/parade_company.gd").FEASTS:
		return ""
	if Christmas.on() or float(Content.get_day(day).get("snow", 0.0)) > 0.3:
		return "snowman"
	if Days.raining(day):
		return "" # a rainy Saturday, everyone stays in
	return "picnic" if (day / 7) % 2 == 0 else "kites"


## The morning line for a Saturday ("" otherwise).
static func morning_line(day: int) -> String:
	match event_for(day):
		"picnic":
			return TranslationServer.translate("Pip, Rosie and Tom are having a picnic in the meadow by the pond. Come and join them!")
		"kites":
			return TranslationServer.translate("It's windy! Pip, Rosie and Tom are flying kites on the hill by the pond.")
		"snowman":
			return TranslationServer.translate("Snow! Pip, Rosie and Tom are building a snowman in the meadow by the pond. Come and help!")
	return ""


func _on_day(day: int) -> void:
	for c in get_children():
		c.queue_free()
	_models.clear()
	_kites.clear()
	_child_kite = null
	_snow_step = 0
	event = event_for(day)
	if _village_friends == null:
		_village_friends = get_tree().get_first_node_in_group("hide_and_seek") as HideAndSeek
	if _village_friends:
		_village_friends.set_away(not event.is_empty())
	match event:
		"picnic":
			_build_picnic()
		"kites":
			_build_kites()
		"snowman":
			_build_snowman()


func _friend(i: int, at: Vector3, facing: float) -> CharacterModel:
	var f: Array = HideAndSeek.FRIENDS[i]
	var m := CharacterModel.new().build(f[1]) as CharacterModel
	m.name = "Saturday_" + str(f[0])
	SpeechBubbles.register(m, str(f[0]), float(f[1].get("height", 1.0)))
	m.position = at
	m.rotation.y = facing
	add_child(m)
	_models.append(m)
	MeshKit.solid(m, Vector3(0.4, 1.1, 0.4), Vector3(0, 0.55, 0), 0.0, MeshKit.LAYER_CHARACTER)
	var hello := Interactable.create(m, Vector3.ZERO, "Say hello to %s" % f[0], func() -> void:
		m.greet()
		_say(str(f[0]) + ": " + HideAndSeek.hello_words(str(f[0])), 4.0), 0.6, 1.4)
	hello.reach = 2.0
	hello.gift_name = str(f[0])
	hello.once_a_day = "play.hello.%s" % str(f[0]).to_lower()
	return m


# --- Picnic -----------------------------------------------------------------

func _build_picnic() -> void:
	Props.place(self, "rug_stripes", PICNIC, 0.3, 1.4)
	Props.place(self, "food_cake", PICNIC + Vector3(0.0, 0.02, 0.0), 0.0, 0.55)
	Props.place(self, "food_bread_round", PICNIC + Vector3(-0.45, 0.02, 0.2))
	Props.place(self, "food_apple_red", PICNIC + Vector3(0.4, 0.02, -0.25))
	Props.place(self, "food_jam", PICNIC + Vector3(0.35, 0.02, 0.3))
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		Props.place(self, "plate", PICNIC + Vector3(cos(a), 0.02, sin(a)) * 0.75)
	var seats := [Vector3(-1.2, 0, -0.4), Vector3(0.2, 0, -1.25), Vector3(1.2, 0, 0.3)]
	for i in 3:
		var at: Vector3 = PICNIC + seats[i]
		var m := _friend(i, at, atan2(at.x - PICNIC.x, at.z - PICNIC.z))
		m.sit(0.12)
	var join := Interactable.create(self, PICNIC + Vector3(0.3, 0, 1.3), "Join the picnic", _join_picnic, 0.8, 1.2)
	HappeningHints.register(join, "apple")
	join.round_thing(PICNIC + Vector3(0, 0.12, 0), Vector2(2.6, 0.24), false)
	join.reach = 2.4


func _join_picnic() -> void:
	var main := get_tree().get_first_node_in_group("main") as Main
	if not main:
		return
	var seat := to_global(PICNIC + Vector3(-0.34, 0.02, 1.26))
	main.take_seat(seat, -0.27, true, to_global(PICNIC + Vector3(0, 0.49, 0)), 4.2, 24.0, 24.0,
		seat + Vector3(0, 0.43, 0.42), _leave_picnic)
	# The friends chat through the picnic once a day. Sitting down again
	# (after giving Pip a flower, say) carries on with one happy line
	# instead of starting the whole picnic over.
	if _picnic_chat:
		_picnic_chat.kill()
	_picnic_chat = create_tween()
	_picnic_chat.tween_interval(0.8)
	for line: String in picnic_lines():
		_picnic_chat.tween_callback(_say.bind(tr(line), 4.4))
		_picnic_chat.tween_interval(4.6)
	_note("I had a picnic with Pip, Rosie and Tom in the meadow.")


## What the friends say as the child sits down: the whole picnic the first
## time today, one line after that.
func picnic_lines() -> Array:
	var lines: Array = PICNIC_LINES if _picnic_day != Days.current_day else [PICNIC_AGAIN.pick_random()]
	_picnic_day = Days.current_day
	return lines


func _leave_picnic() -> void:
	if _picnic_chat:
		_picnic_chat.kill()


# --- Kites ------------------------------------------------------------------

func _build_kites() -> void:
	var spots := [Vector3(-1.6, 0, 0.6), Vector3(0.4, 0, -0.3), Vector3(2.2, 0, 0.8)]
	for i in 3:
		var at: Vector3 = KITES + spots[i]
		_friend(i, at, 0.7) # looking up at the kites
		var kite := _make_kite(KITE_COLOURS[i])
		add_child(kite)
		_kites.append(kite)
	var fly := Interactable.create(self, KITES + Vector3(0.6, 0, 2.2), "Fly a kite", _fly_kite, 0.8, 1.2)
	HappeningHints.register(fly, "kite")
	fly.round_thing(KITES + Vector3(0.6, 0.12, 2.0), Vector2(1.1, 0.24))
	fly.reach = 2.4


func _make_kite(colour: Color) -> Node3D:
	var k := Node3D.new()
	var body := MeshInstance3D.new()
	var quad := PrismMesh.new()
	quad.size = Vector3(0.7, 0.9, 0.03)
	body.mesh = quad
	body.material_override = Style.flat(colour)
	k.add_child(body)
	var lower := MeshInstance3D.new()
	var tri := PrismMesh.new()
	tri.size = Vector3(0.7, 0.45, 0.03)
	lower.mesh = tri
	lower.rotation.z = PI
	lower.position.y = -0.67
	lower.material_override = Style.flat(colour.lightened(0.3))
	k.add_child(lower)
	for b in 3:
		MeshKit.sphere(k, 0.06, Vector3(0, -1.05 - b * 0.28, 0), "cloth_red" if b % 2 == 0 else "cloth_cream", Vector3.ONE, 6, 3)
	var string := MeshInstance3D.new()
	string.name = "String"
	var line := CylinderMesh.new()
	line.top_radius = 0.008
	line.bottom_radius = 0.008
	line.height = 1.0
	line.radial_segments = 4
	string.mesh = line
	string.material_override = Style.flat(Color("f4ecd8"))
	string.top_level = true
	k.add_child(string)
	k.top_level = true
	return k


func _fly_kite() -> void:
	if _child_kite and is_instance_valid(_child_kite):
		_say(tr("Your kite is already up in the sky. Look at it go!"), 3.0)
		return
	_child_kite = _make_kite(KITE_COLOURS[3])
	add_child(_child_kite)
	_child_kite_until = _t + 45.0
	_say(tr("Pip hands you a blue kite. Run with it... up it goes! Walk about and it follows you."), 4.5)
	_note("I flew a kite on the hill with Pip, Rosie and Tom.")


func _process(delta: float) -> void:
	_t += delta
	var still: bool = Settings.get_value("reduced_motion") == true
	for m in _models:
		if is_instance_valid(m):
			m.animate(delta, 0.0, still)
	for i in _kites.size():
		var sway := 0.0 if still else sin(_t * 0.9 + i * 1.7)
		# The string follows each wrist. A wave should not jerk the kite.
		var friend := _models[i]
		var top := friend.global_position + Vector3(-2.35 + sway * 0.8, 7.0 + i * 0.9 + sway * 0.4, -3.0)
		_place_kite(_kites[i], friend.hand_position(), top, sway)
	if _child_kite and is_instance_valid(_child_kite):
		var player := get_tree().get_first_node_in_group("player") as Player
		if player == null or _t > _child_kite_until:
			_child_kite.queue_free()
			_child_kite = null
			_say(tr("The wind drops and your kite floats gently down. That was fun!"), 3.5)
		else:
			var sway := 0.0 if still else sin(_t * 1.1)
			var top := player.global_position + Vector3(-2.0 + sway * 0.7, 6.5 + sway * 0.4, -2.5)
			_place_kite(_child_kite, player.model.hand_position(), top, sway)


func _place_kite(kite: Node3D, hand: Vector3, top: Vector3, sway: float) -> void:
	kite.global_position = top
	kite.rotation = Vector3(0.25, 0.4, sway * 0.25)
	# The string: a thin cylinder (1 m tall) stretched from the hand to the kite.
	var string := kite.get_node("String") as MeshInstance3D
	var from := top + Vector3(0, -0.6, 0)
	var y := from - hand
	var x := y.cross(Vector3.FORWARD)
	x = x.normalized() if x.length() > 0.001 else Vector3.RIGHT
	var z := x.cross(y.normalized())
	string.global_transform = Transform3D(Basis(x, y, z), (hand + from) / 2.0)


# --- Snowman ----------------------------------------------------------------

func _build_snowman() -> void:
	var spots := [Vector3(-1.4, 0, 0.3), Vector3(0.1, 0, -1.3), Vector3(1.4, 0, 0.2)]
	for i in 3:
		var at: Vector3 = SNOWMAN + spots[i]
		_friend(i, at, atan2(at.x - SNOWMAN.x, at.z - SNOWMAN.z))
	_snowman = Node3D.new()
	_snowman.position = SNOWMAN
	add_child(_snowman)
	_snow_use = Interactable.create(self, SNOWMAN + Vector3(0, 0, 1.3), str(SNOW_STEPS[0][0]), _snow_next, 0.8, 1.2)
	HappeningHints.register(_snow_use, "child")
	_snow_use.round_thing(SNOWMAN + Vector3(0, 0.6, 0), Vector2(0.9, 1.2))
	_snow_use.reach = 2.4


## One step of the snowman; returns how many steps are done.
func _snow_next() -> int:
	if _snow_step >= SNOW_STEPS.size():
		return _snow_step
	var snow := Color("f6f8fb")
	match _snow_step:
		0:
			MeshKit.sphere(_snowman, 0.45, Vector3(0, 0.4, 0), "white", Vector3.ONE, 12, 8).material_override = Style.flat(snow)
		1:
			MeshKit.sphere(_snowman, 0.32, Vector3(0, 1.0, 0), "white", Vector3.ONE, 12, 8).material_override = Style.flat(snow)
		2:
			MeshKit.sphere(_snowman, 0.22, Vector3(0, 1.45, 0), "white", Vector3.ONE, 10, 6).material_override = Style.flat(snow)
		3:
			var nose := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.045
			cone.height = 0.22
			nose.mesh = cone
			nose.material_override = Style.flat(Color("e8822e"))
			nose.position = Vector3(0, 1.45, 0.3)
			nose.rotation.x = PI / 2.0
			_snowman.add_child(nose)
			for side in [-1, 1]:
				MeshKit.sphere(_snowman, 0.03, Vector3(side * 0.08, 1.52, 0.19), "dark", Vector3.ONE, 6, 3)
			var scarf := MeshKit.sphere(_snowman, 0.25, Vector3(0, 1.25, 0), "cloth_red", Vector3(1, 0.25, 1), 10, 4)
			scarf.material_override = Style.flat(Color("c9423a"))
	_say(tr(str(SNOW_STEPS[_snow_step][1])), 4.0)
	_snow_step += 1
	if _snow_step < SNOW_STEPS.size():
		_snow_use.prompt = str(SNOW_STEPS[_snow_step][0])
	else:
		_snow_use.visible = false
		_note("I built a snowman with Pip, Rosie and Tom.")
	return _snow_step


# --- Shared -----------------------------------------------------------------

## Notes the Saturday in the journal (once a day) and sets the fact.
func _note(line: String) -> void:
	WorldState.set_fact("play.saturday_day", Days.current_day)
	var ref := "saturday_%d" % Days.current_day
	if not Journal.has_entry("work", ref):
		Journal.add("work", tr(line), ref)


func _say(text: String, seconds := 4.0) -> void:
	get_tree().call_group("main", "show_caption", text, seconds)
