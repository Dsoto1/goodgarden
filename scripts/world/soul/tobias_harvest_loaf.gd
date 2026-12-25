extends VillageStory
## Mr. Tobias and the harvest loaf.
##
## Beside his oven he keeps a box of wheat of his own and a little rack of
## trial loaves. He sows in spring, and the first tries come out flat or
## burnt; through the summer the wheat ripens and the loaves get better; at
## harvest the sheaf-shaped loaf is finally right. In winter the last sheaf is
## tied up for the birds and the rack holds loaves wrapped for neighbours.
##
## His habits: a knuckle on a fresh crust to hear it, flour clapped from his
## hands, and the crooked loaf of every batch put out on the bird table.
## Flour the child has really sent from the mill has its sack kept on the rack.

const Art := preload("res://scripts/world/soul/story_art.gd")
const Habits := preload("res://scripts/world/soul/habits.gd")
const Tools := preload("res://scripts/world/work_props.gd")

## The wheat box, in the village's own space; the rest is placed from it.
const AT := Vector3(-2.1, 0, -9.75)
const RACK := Vector3(0, 0, 1.2) # open to the south
const TABLE := Vector3(0, 0, -1.02) # the bird table
## A clear spot on Mr. Amos's workbench, in the village's own space.
const BENCH := Vector3(10.58, 0.84, -9.7)
const SHELVES := [0.56, 0.96]
## Where the newest loaf sits on the rack, and the crooked one on the table.
const NEWEST := RACK + Vector3(-0.22, 0.975, 0.0)
const CRUMBS := TABLE + Vector3(0, 0.935, 0)
const REST := 0
const SOWN := 1
const BLADE := 2
const EAR := 3
const GOLD := 4
const HARVEST := 5
const KEEP := 6

var _round: Round
var _newest: Node3D
var _crooked: Node3D
var _birds: Array[Wanderer] = []
var _fed := -1 # the lap the crooked loaf last went out on


func _init() -> void:
	who = "tobias"
	friend = "Mr. Tobias"


func prepare(region: Region) -> void:
	if region.region_id != "village":
		return
	site(region, "HarvestLoafCorner", AT)
	MeshKit.solid(region, Vector3(0.7, 0.8, 1.56), AT + Vector3(0, 0.4, 0))
	MeshKit.solid(region, Vector3(0.96, 1.3, 0.46), AT + RACK + Vector3(0, 0.65, 0))
	MeshKit.solid(region, Vector3(0.3, 0.9, 0.3), AT + TABLE + Vector3(0, 0.45, 0))
	region.add_clearing(AT + Vector3(0, 0, 0.1), Vector2(1.3, 3.3))


func setup() -> void:
	_birds = world.regions.village.birds
	# Indoors the same experiment has a shelf of its own.
	var room: Region = world.regions.get("village_bakery")
	if room:
		var shelf := Node3D.new()
		shelf.name = "HarvestLoafShelf"
		room.add_child(shelf)
		sites["village_bakery"] = shelf


func stage(day: int) -> int:
	if day < 8:
		return REST
	if day < 22:
		return SOWN
	if day < 43:
		return BLADE
	if day < 57:
		return EAR
	if day < 71:
		return GOLD
	if day < 85:
		return HARVEST
	match season(day):
		"Winter": return KEEP
		"Summer": return GOLD
		"Autumn": return HARVEST
	return BLADE


## How far through its stage the wheat is, a week at a time.
func _grown(day: int) -> float:
	var spans := {SOWN: [8, 22], BLADE: [22, 43], EAR: [43, 57], GOLD: [57, 71]}
	var now := stage(day)
	if not spans.has(now) or day > 126:
		return 1.0 if now != BLADE else 0.5
	var span: Array = spans[now]
	return clampf(floorf((day - span[0]) / 7.0) * 7.0 / (span[1] - span[0] - 7.0), 0.0, 1.0)


func look(day: int) -> String:
	return "%d %.2f %s %s %s" % [stage(day), _grown(day), day > 126, _has_flour(), _shares(day)]


## Some mornings one of the tries goes to a neighbour: on Tuesdays and
## Fridays there is a loaf in a cloth on the end of Mr. Amos's workbench.
## (Miss Miriam's comes to her gate: see BreadDelivery.)
func _shares(day: int) -> bool:
	return stage(day) >= SOWN and Days.weekday(day) in ["tuesday", "friday"] and not Days.raining(day)


## The child's flour has come from the mill at least once.
func _has_flour() -> bool:
	return WorldState.has_fact("discovery.flour.deliveries") or WorldState.has_fact("village.flour_day")


# --- His day --------------------------------------------------------------------

func habits() -> Array[String]:
	return ["knock", "dust", "crooked", "birds", "wheat", "trial"]


func weave(round: Round, day: int) -> void:
	_round = round
	_fed = -1
	var route := round.route
	# A knock on the loaf he has just set out, to hear that it is done.
	for i in route.size():
		if route[i].work == "serve":
			route.insert(i + 1, _stop(route[i].at.x, route[i].at.z, 3.8, route[i].yaw, "knock", 2, 0))
			break
	# Flour clapped from his hands when the sack is down.
	route.append(_stop(-9.38, -9.29, 2.8, 0.5, "dust", 2, 1))
	# The crooked loaf goes out for the birds, and he stays to see them come.
	for leg: Array in [
		[-9.16, -8.57, 0.05, -1.57, ""], [-3.28, -8.57, 0.05, 0.0, ""], [-3.1, -10.2, 0.05, 0.0, ""],
		[-2.7, -10.72, 5.6, -1.5, "crooked"], [-3.05, -10.3, 4.2, -1.12, "birds"],
		[-3.28, -8.57, 0.05, 0.0, ""], [-9.16, -8.57, 0.05, 0.0, ""],
	]:
		route.append(_stop(leg[0], leg[1], leg[2], leg[3], leg[4], 3, 1))
	# A look at the wheat, and at how the newest loaf has turned out.
	for leg: Array in [
		[-9.16, -8.57, 0.05, -1.57, ""], [-3.28, -8.57, 0.05, 0.0, ""],
		[-2.8, -9.75, 5.2, -PI / 2.0, "wheat"], [-3.0, -8.9, 0.05, 0.0, ""],
		[-2.94, -8.5, 6.4, -PI / 2.0, "trial"],
		[-9.16, -8.57, 0.05, 0.0, ""],
	]:
		if leg[4] == "trial" and stage(day) == REST:
			continue
		route.append(_stop(leg[0], leg[1], leg[2], leg[3], leg[4], 3, 2))


func _stop(x: float, z: float, seconds: float, yaw: float, work: String, often: int, turn: int) -> Round.Stop:
	var stop := Round.Stop.new(x, z, seconds, yaw, work)
	stop.often = often
	stop.turn = turn
	return stop


func quiet_station(round: Round, day: int) -> int:
	if day % 3 != 2:
		return 0
	for i in round.route.size():
		if round.route[i].work == "wheat":
			return i
	return 0


func perform(round: Round, habit: String, duration: float, amount: float) -> void:
	var model := round.model
	var t := round.elapsed
	var still: bool = Settings.get_value("reduced_motion")
	match habit:
		"knock":
			Habits.knock(model, t, amount, 0.8)
			model.set_expression("thinking")
		"dust":
			var puff := Habits.dust(model, t, amount)
			var specks: Node3D = tool(round, "dust", func(art: Node3D) -> void: Tools.particles(art, "dough", 8))
			_puff(specks.get_child(0), t, puff, still)
		"crooked":
			_feed(round, t, amount, still)
		"birds":
			Habits.step_back(model, t, amount)
			model.set_expression("gentle")
		"wheat":
			if stage(Days.current_day) in [REST, KEEP, HARVEST]:
				Habits.admire(model, t, amount)
			else:
				Habits.brush_over(model, t, amount, clampf(0.36 + _wheat_height(Days.current_day), 0.5, 0.95))
			model.set_expression("gentle")
		"trial":
			_weigh(round, t, duration, amount)


## Out of the apron pocket, a rueful look, and onto the bird table.
func _feed(round: Round, t: float, amount: float, still: bool) -> void:
	if not is_instance_valid(_crooked):
		return
	var put := smoothstep(1.5, 2.9, t)
	if put >= 1.0 or still:
		if _crooked.get_parent() != sites.village:
			_crooked.reparent(sites.village, false)
		_crooked.position = CRUMBS
		_crooked.rotation = Vector3(0, 0.5, 0)
		_crooked.show()
		if _fed != round.lap and not still:
			_fed = round.lap
			for i in mini(2, _birds.size()):
				if not _birds[i].is_processing():
					continue # gone up to roost (VillageEvening)
				_birds[i].visit(sites.village.to_global(TABLE) + Vector3(0.6 + i * 0.2, 0, 0.4 - i * 0.55), 18.0, 0.25, 3.0)
		Habits.Poses.lean(round.model, 0.2 * amount * (1.0 - smoothstep(2.9, 3.8, t)))
		return
	if _crooked.get_parent() != round.actor:
		_crooked.reparent(round.actor, false)
		_crooked.rotation = Vector3.ZERO
	_crooked.show()
	var out := smoothstep(0.0, 0.7, t)
	Habits.set_down(round.model, _crooked, put, Vector3(0, 0.95, -0.6), amount)
	_crooked.position = Vector3(0.1, 0.8, -0.2).lerp(_crooked.position, out)
	round.model.set_expression("gentle" if t > 0.8 else "thinking")


## The newest loaf lifted from the rack, turned over, and put back.
func _weigh(round: Round, t: float, duration: float, amount: float) -> void:
	if not is_instance_valid(_newest):
		return
	var lift := smoothstep(0.5, 1.5, t) * (1.0 - smoothstep(duration - 1.6, duration - 0.6, t))
	if lift <= 0.0:
		_shelve()
		Habits.Poses.reach(round.model, true, Vector3(0.05, 1.0, -0.56), amount)
		return
	if _newest.get_parent() != round.actor:
		_newest.reparent(round.actor, false)
	var rest := round.actor.to_local(sites.village.to_global(NEWEST))
	Habits.set_down(round.model, _newest, 1.0 - lift, rest, amount)
	_newest.rotation = Vector3(0.5 * lift * sin(t * 1.3), PI / 2.0 + lift * sin(t * 0.9) * 0.9, 0)
	round.model.set_expression("thinking" if fposmod(t, 3.0) < 1.8 else "gentle")
	round.model._pose(Habits.B.HEAD, Vector3(-0.22 * lift, 0, 0.06 * sin(t * 1.3)))


func _shelve() -> void:
	if is_instance_valid(_newest) and _newest.get_parent() != sites.village:
		_newest.reparent(sites.village, false)
	if is_instance_valid(_newest):
		_newest.position = NEWEST
		_newest.rotation = Vector3.ZERO


## Flour hanging in the air for a moment where the hands met.
func _puff(specks: MultiMeshInstance3D, t: float, strength: float, still: bool) -> void:
	specks.visible = strength > 0.05 and not still
	if not specks.visible:
		return
	var phase := fposmod(t * 6.5 / TAU, 1.0)
	for i in specks.multimesh.instance_count:
		var a := i * 2.4
		var out := Vector3(cos(a) * 0.09, 0.05 + 0.1 * phase + 0.03 * sin(a * 1.7), sin(a) * 0.06) * (0.4 + phase)
		var r := 0.012 * strength * (1.0 - 0.5 * phase)
		specks.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(r, 0.0001)), Vector3(0.1, 0.96, -0.3) + out))


func put_down() -> void:
	super.put_down()
	_shelve()
	# Still in his hands when something called him away: back in the pocket.
	if is_instance_valid(_crooked) and _round and _crooked.get_parent() == _round.actor:
		_crooked.hide()
	if _round and is_instance_valid(_round.model):
		_round.model.set_expression("smile")


func gaze(at: Round, habit: String) -> Variant:
	match habit:
		"knock":
			return Vector3(0.1, 0.75, -0.55)
		"crooked":
			return Vector3(0, 0.95, -0.4) if at.elapsed < 2.9 else Vector3(0, 0.9, -0.7)
		"birds":
			return Vector3(0.3, 0.4, -1.0)
		"wheat":
			return Vector3(0, 0.6, -0.6)
		"trial":
			return Vector3(0, 0.95, -0.4)
	return null


# --- What he remembers -----------------------------------------------------------

func memories() -> Array[String]:
	var keys: Array[String] = []
	if not _has_flour():
		return keys
	var now := stage(Days.current_day)
	if now >= SOWN:
		keys.append("tobias.flour")
	if now == HARVEST or (now == KEEP and Days.current_day > 84):
		keys.append("tobias.harvest_loaf")
	return keys


func words(key: String) -> String:
	match key:
		"tobias.flour":
			return tr("I baked a trial loaf with your flour. It rose better than any before!")
		"tobias.harvest_loaf":
			return tr("Your flour is in my harvest loaf. I kept the sack to remember!")
	return ""


# --- The corner by the oven -------------------------------------------------------

func draw(day: int) -> void:
	var now := stage(day)
	var art := Art.new()
	art.seeded(23)
	_box(art, now, day)
	_rack(art, now, day > 126)
	_table(art, now)
	if _shares(day):
		_parcel(art, BENCH - AT, Art.RED if Days.weekday(day) == "tuesday" else Art.PINE)
	show(art, "village", "HarvestLoaf", 52.0)
	_loaves(now, day > 126)
	if sites.has("village_bakery"):
		var shelf := Art.new()
		shelf.seeded(29)
		_indoors(shelf, now, day > 126)
		show(shelf, "village_bakery", "HarvestLoafShelf", 0.0, true)


func _wheat_height(day: int) -> float:
	var grown := _grown(day)
	match stage(day):
		SOWN: return lerpf(0.05, 0.13, grown)
		BLADE: return lerpf(0.17, 0.36, grown)
		EAR: return lerpf(0.44, 0.58, grown)
		GOLD: return lerpf(0.6, 0.66, grown)
	return 0.0


func _box(art: Art, now: int, day: int) -> void:
	# Four boards and corner pegs, filled with good dark earth.
	for s: float in [-1.0, 1.0]:
		art.box(Vector3(s * 0.3, 0.15, 0), Vector3(0.035, 0.3, 1.5), Art.TIMBER_OLD, Basis.IDENTITY, 0.8)
		art.box(Vector3(0, 0.15, s * 0.735), Vector3(0.635, 0.3, 0.035), Art.TIMBER_OLD, Basis.IDENTITY, 0.8)
		for e: float in [-1.0, 1.0]:
			art.box(Vector3(s * 0.31, 0.17, e * 0.745), Vector3(0.06, 0.36, 0.06), Art.WOOD_DARK, Basis.IDENTITY, 0.8)
	art.box(Vector3(0, 0.13, 0), Vector3(0.57, 0.26, 1.44), Art.SOIL, Basis.IDENTITY, 0.9)
	var h := _wheat_height(day)
	var ripe := 0.0
	if now == EAR:
		ripe = 0.2 * _grown(day)
	elif now == GOLD:
		ripe = lerpf(0.45, 1.0, _grown(day))
	for row in 12:
		for column in 4:
			var at := Vector3(-0.2 + column * 0.133 + art.rand(-0.02, 0.02), 0.26, -0.63 + row * 0.115 + art.rand(-0.02, 0.02))
			match now:
				REST:
					pass
				HARVEST:
					art.stick(at, at + Vector3(art.rand(-0.01, 0.01), 0.06, 0), 0.008, Art.WHEAT_GOLD, 1.0, 0.0, 4)
				KEEP:
					pass
				_:
					art.wheat(at, h * art.rand(0.88, 1.08), ripe, now >= EAR)
	match now:
		REST:
			# Drills drawn with a finger, and the seed in a twist of paper.
			for column in 4:
				art.box(Vector3(-0.2 + column * 0.133, 0.262, 0), Vector3(0.03, 0.01, 1.36), Art.SOIL_DARK)
			art.marker(Vector3(0.2, 0.26, 0.62), 0.22, Art.CREAM)
		SOWN, BLADE:
			art.marker(Vector3(0.2, 0.26, 0.62), 0.22, Art.WHEAT_GOLD)
		EAR, GOLD:
			# A wooden spoon in a neckerchief keeps watch over the ears.
			var foot := Vector3(0.18, 0.26, 0.6)
			art.stick(foot, foot + Vector3.UP * 0.74, 0.013, Art.TIMBER_PALE, 1.0, 0.0, 5)
			art.ball(foot + Vector3.UP * 0.8, 0.065, Art.TIMBER_PALE, Vector3(0.82, 1.15, 0.35), 0.0, Basis.IDENTITY, 8)
			art.stick(foot + Vector3(-0.15, 0.58, 0), foot + Vector3(0.15, 0.58, 0), 0.009, Art.TIMBER_PALE, 1.0, 0.0, 4)
			art.bow(foot + Vector3(0, 0.66, 0.025), 0.15, Basis.IDENTITY, Art.RED)
		HARVEST:
			# Cut and bound: two sheaves propped together in the stubble.
			art.sheaf(Vector3(-0.05, 0.26, -0.3), 0.52, Basis(Vector3.BACK, 0.14))
			art.sheaf(Vector3(0.09, 0.26, -0.22), 0.5, Basis(Vector3.BACK, -0.16) * Basis(Vector3.UP, 1.0))
		KEEP:
			# Tucked up under straw until the spring sowing.
			for k in 5:
				art.ball(Vector3(art.rand(-0.1, 0.1), 0.27, -0.58 + k * 0.29), art.rand(0.2, 0.26), Art.STRAW, Vector3(1.0, 0.28, 1.0), 0.8, Basis(Vector3.UP, k), 8)


## Two shelves under a little shingled roof, and the slate he keeps count on.
func _rack(art: Art, now: int, again: bool) -> void:
	var o := RACK
	for s: float in [-1.0, 1.0]:
		art.box(o + Vector3(s * 0.42, 0.67, 0.17), Vector3(0.06, 1.34, 0.06), Art.WOOD, Basis.IDENTITY, 0.5)
		art.box(o + Vector3(s * 0.42, 0.74, -0.17), Vector3(0.06, 1.48, 0.06), Art.WOOD, Basis.IDENTITY, 0.5)
		art.beam(o + Vector3(s * 0.42, 0.3, -0.17), o + Vector3(s * 0.42, 0.3, 0.17), 0.04, 0.05, Art.WOOD_DARK)
	for y: float in SHELVES:
		art.box(o + Vector3(0, y, 0), Vector3(0.9, 0.03, 0.38), Art.TIMBER, Basis.IDENTITY, 0.0)
		art.box(o + Vector3(0, y + 0.06, -0.185), Vector3(0.84, 0.09, 0.02), Art.WOOD)
	for k in 5:
		art.box(o + Vector3(-0.32 + k * 0.16, 1.2, -0.185), Vector3(0.1, 0.34, 0.018), Art.TIMBER_OLD if k % 2 else Art.TIMBER)
	# The roof leans forward to keep the rain off.
	art.box(o + Vector3(0, 1.43, 0.02), Vector3(1.04, 0.03, 0.56), Art.WOOD_DARK, Basis(Vector3.RIGHT, 0.3), 0.6)
	art.shingles(o + Vector3(0, 1.365, 0.29), Vector3(0, 0.165, -0.535), Vector3.RIGHT, 1.06, 3)
	# The slate: one chalk stroke for each try.
	var slate := o + Vector3(0.42, 1.08, 0.215)
	art.box(slate, Vector3(0.2, 0.27, 0.02), Art.WOOD_DARK)
	art.box(slate + Vector3(0, 0, 0.008), Vector3(0.16, 0.23, 0.012), Art.SLATE)
	var tries: int = [0, 1, 3, 4, 6, 7, 7][now] if not again else 7
	for k in tries:
		var at := slate + Vector3(-0.05 + (k % 5) * 0.022, 0.05 - (k / 5) * 0.09, 0.016)
		if k % 5 == 4:
			art.box(slate + Vector3(-0.02, 0.05 - (k / 5) * 0.09, 0.017), Vector3(0.11, 0.008, 0.004), Art.CHALK, Basis(Vector3.BACK, 0.5))
		else:
			art.box(at, Vector3(0.008, 0.055, 0.004), Art.CHALK)
	if now >= HARVEST or again:
		# And when it came right at last, a little chalk star.
		art.star(slate + Vector3(0.045, -0.07, 0.018), 0.03, Basis.IDENTITY, Art.CHALK)
	_tries(art, o, now, again)
	if _has_flour():
		# The sack the child's flour came in, kept.
		art.sack(o + Vector3(0.3, SHELVES[0] + 0.015, 0.02), 0.26, Art.FLOUR, Art.PINE)


## What stands on the rack besides the newest loaf.
func _tries(art: Art, o: Vector3, now: int, again: bool) -> void:
	var low := o + Vector3(0, SHELVES[0] + 0.015, 0.02)
	var high := o + Vector3(0, SHELVES[1] + 0.015, 0.02)
	var cloth := Art.PINE_LIGHT if _has_flour() else Art.CREAM
	art.box(high + Vector3(-0.22, 0.004, 0), Vector3(0.3, 0.008, 0.3), cloth)
	match now:
		REST:
			art.box(low + Vector3(-0.2, 0.02, 0), Vector3(0.26, 0.04, 0.2), Art.CREAM)
		SOWN:
			pass
		BLADE:
			art.loaf(low + Vector3(-0.24, 0, 0), 0.12, 0.3, false, Art.CRUST_PALE, 0.5)
			art.loaf(high + Vector3(0.2, 0, 0), 0.11, 0.2, false, Art.CRUST_DARK.darkened(0.25), 0.95, 0.12)
		EAR:
			art.loaf(low + Vector3(-0.26, 0, 0), 0.11, 0.3, false, Art.CRUST_PALE, 0.5)
			art.loaf(low + Vector3(0.0, 0, 0.02), 0.1, 0.2, false, Art.CRUST_DARK.darkened(0.25), 0.95, 0.12)
			art.plait(high + Vector3(0.18, 0, 0), 0.34, 0.5, Art.CRUST)
		GOLD:
			art.plait(low + Vector3(-0.16, 0, 0), 0.34, 0.5, Art.CRUST)
			art.plait(high + Vector3(0.2, 0, 0), 0.38, 0.0, Art.CRUST)
		HARVEST:
			art.plait(low + Vector3(-0.16, 0, 0), 0.38, 0.0, Art.CRUST)
			art.sheaf(high + Vector3(0.28, 0.0, -0.04), 0.3)
		KEEP:
			# Wrapped and tied, one for each neighbour's door.
			for k in 3:
				_parcel(art, low + Vector3(-0.3 + k * 0.2, 0, 0.02 * (k % 2)), [Art.RED, Art.PINE, Art.GOLD][k])
			_parcel(art, high + Vector3(0.24, 0, 0), Art.RED)
	if again and now != KEEP and now != HARVEST:
		art.harvest_loaf(low + Vector3(0.0 if _has_flour() else 0.22, 0.012, 0.0), 0.26, PI / 2.0)


func _parcel(art: Art, at: Vector3, ribbon: Color) -> void:
	art.ball(at + Vector3.UP * 0.07, 0.1, Color("e6d3ae"), Vector3(1.0, 0.72, 1.0), 0.0, Basis.IDENTITY, 8)
	art.box(at + Vector3.UP * 0.075, Vector3(0.205, 0.022, 0.022), ribbon)
	art.box(at + Vector3.UP * 0.075, Vector3(0.022, 0.022, 0.205), ribbon)
	art.bow(at + Vector3.UP * 0.15, 0.07, Basis(Vector3.RIGHT, -PI / 2.0), ribbon)


## A post with a tray on top, and whatever the birds have left.
func _table(art: Art, now: int) -> void:
	var o := TABLE
	art.stick(o, o + Vector3.UP * 0.88, 0.04, Art.WOOD, 0.85, 0.0, 7)
	art.box(o + Vector3.UP * 0.9, Vector3(0.36, 0.03, 0.36), Art.TIMBER, Basis.IDENTITY, 0.7)
	for s: float in [-1.0, 1.0]:
		art.box(o + Vector3(s * 0.172, 0.925, 0), Vector3(0.02, 0.04, 0.36), Art.WOOD, Basis.IDENTITY, 0.7)
		art.box(o + Vector3(0, 0.925, s * 0.172), Vector3(0.36, 0.04, 0.02), Art.WOOD, Basis.IDENTITY, 0.7)
		art.beam(o + Vector3(s * 0.03, 0.7, 0), o + Vector3(s * 0.15, 0.89, 0), 0.025, 0.025, Art.WOOD_DARK)
	for k in 6:
		art.ball(o + Vector3(art.rand(-0.12, 0.12), 0.922, art.rand(-0.12, 0.12)), 0.012, Art.CRUST_PALE, Vector3.ONE, 0.0, Basis.IDENTITY, 4)
	if now == KEEP:
		# The last sheaf of the harvest, tied up high for the birds' winter.
		art.stick(o + Vector3(0.15, 0.9, -0.15), o + Vector3(0.15, 1.5, -0.15), 0.014, Art.WOOD, 1.0, 0.0, 5)
		art.sheaf(o + Vector3(0.15, 1.18, -0.15), 0.46, Basis.IDENTITY, Art.WHEAT_GOLD, 0.7)
		art.bow(o + Vector3(0.15, 1.39, -0.11), 0.12, Basis.IDENTITY, Art.RED)


## The two loaves he picks up: the newest try, and the crooked one.
func _loaves(now: int, again: bool) -> void:
	var newest := Art.new()
	match now:
		REST:
			pass
		SOWN:
			newest.loaf(Vector3.ZERO, 0.12, 0.0, false, Art.CRUST_PALE, 0.5)
		BLADE:
			newest.loaf(Vector3.ZERO, 0.12, 0.0, false, Art.CRUST, 0.9, 0.1)
		EAR:
			newest.loaf(Vector3.ZERO, 0.125, 0.0, false, Art.CRUST)
		GOLD:
			newest.plait(Vector3.ZERO, 0.36, 0.0, Art.CRUST)
		_:
			newest.harvest_loaf(Vector3(0, 0.012, 0), 0.3 if now == HARVEST else 0.26, PI)
	if again and now in [BLADE, EAR]:
		newest = Art.new()
		newest.plait(Vector3.ZERO, 0.36, 0.0, Art.CRUST)
	_newest = keep(newest.finish(sites.village, "NewestLoaf"))
	_newest.position = NEWEST
	var crooked := Art.new()
	crooked.loaf(Vector3.ZERO, 0.085, 0.4, true, Art.CRUST, 0.9, 0.22)
	crooked.ball(Vector3(0.1, 0.07, 0.02), 0.05, Art.CRUST.lightened(0.05), Vector3(1.0, 0.8, 1.0), 0.0, Basis.IDENTITY, 7)
	_crooked = keep(crooked.finish(sites.village, "CrookedLoaf"))
	_crooked.position = CRUMBS
	_crooked.hide()
	_crooked.add_to_group(DrawAhead.GROUP)


## On the bakery's own wall: a plank of the same tries, the slate's twin,
## and at harvest a sheaf hung up to dry.
func _indoors(art: Art, now: int, again: bool) -> void:
	var wall := 4.84
	var plank := Vector3(wall - 0.16, 0.92, -0.95)
	art.box(plank, Vector3(0.3, 0.03, 1.1), Art.TIMBER)
	for e: float in [-1.0, 1.0]:
		art.beam(plank + Vector3(0.13, -0.02, e * 0.42), plank + Vector3(0.13, -0.24, e * 0.42), 0.03, 0.03, Art.WOOD_DARK)
		art.beam(plank + Vector3(0.12, -0.22, e * 0.42), plank + Vector3(-0.1, -0.03, e * 0.42), 0.025, 0.025, Art.WOOD_DARK)
	var top := plank + Vector3(0, 0.016, 0)
	match now:
		REST:
			art.box(top + Vector3(0, 0.02, 0.3), Vector3(0.2, 0.04, 0.26), Art.CREAM)
		SOWN:
			art.loaf(top + Vector3(0, 0, 0.3), 0.12, PI / 2.0, false, Art.CRUST_PALE, 0.5)
		BLADE:
			art.loaf(top + Vector3(0, 0, 0.34), 0.12, PI / 2.0, false, Art.CRUST_PALE, 0.5)
			art.loaf(top + Vector3(0, 0, 0.04), 0.11, PI / 2.0, false, Art.CRUST_DARK.darkened(0.25), 0.95, 0.12)
		EAR:
			art.loaf(top + Vector3(0, 0, 0.36), 0.11, PI / 2.0, false, Art.CRUST_DARK.darkened(0.25), 0.95, 0.12)
			art.plait(top + Vector3(0, 0, 0.0), 0.34, PI / 2.0, Art.CRUST)
		GOLD:
			art.plait(top + Vector3(0, 0, 0.3), 0.34, PI / 2.0, Art.CRUST)
			art.plait(top + Vector3(0, 0, -0.14), 0.38, PI / 2.0, Art.CRUST)
		_:
			art.box(top + Vector3(0, 0.004, 0.1), Vector3(0.28, 0.008, 0.5), Art.CREAM)
			art.harvest_loaf(top + Vector3(0, 0.018, 0.1), 0.42, -PI / 2.0)
	if again and now < HARVEST:
		art.harvest_loaf(top + Vector3(0, 0.018, -0.34), 0.26, -PI / 2.0)
	if now >= HARVEST or again:
		art.sheaf(Vector3(wall - 0.09, 1.52, 0.02), 0.5, Basis(Vector3.BACK, PI), Art.WHEAT_GOLD)
		art.stick(Vector3(wall - 0.02, 1.56, 0.02), Vector3(wall - 0.12, 1.56, 0.02), 0.012, Art.WOOD_DARK, 1.0, 0.0, 5)
	if _has_flour():
		art.sack(top + Vector3(0, 0, -0.4 if not again else -0.5), 0.24, Art.FLOUR, Art.PINE)
