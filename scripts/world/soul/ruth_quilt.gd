extends VillageStory
## Mrs. Ruth and the patchwork quilt.
##
## By her cottage door, on the days it does not rain, she sews a quilt on a
## wooden frame: a patch or two more every few days, from the first week of
## spring until the end of summer. What she and the child have done together
## has a patch of its own. In autumn it lies folded with a ribbon round it, and
## when the snow comes it hangs over the rail of the treehouse, where the
## children can wrap up in it. By then she has begun the next one.
##
## Mondays and Thursdays she sets a basket on the step of the blue house. The
## morning after, a jug of flowers stands on her pantry shelf: that is how the
## musician says thank you.

const Art := preload("res://scripts/world/soul/story_art.gd")
const Habits := preload("res://scripts/world/soul/habits.gd")
const Tools := preload("res://scripts/world/work_props.gd")

## The frame, in the village's own space, and which way the quilt looks.
const AT := Vector3(7.75, 0, 8.35)
const TURN := -0.62
const STAND := Vector3(-0.46, 0, 0.58) # from the frame, turned with it
const COLUMNS := 6
const ROWS := 5
const PATCH := 0.155
const LOW := 0.42 # the lower edge of the quilt
const STEP_OF := Vector3(11.0, 0.0, -0.72) # beside the door of the blue house
const SHELF := Vector3(8.7, 1.405, 4.3) # the top of her pantry shelf
const YEAR := 140 # from one first patch to the next

const SCRAPS := 0
const SEWING := 1 # to 1 + number of rows
const READY := 7
const GIVEN := 8
const LAID := 9 # the first row of the next one

const CLOTHS := [Color("4f79b8"), Color("fdf5e6"), Color("c5503f"), Color("ecbb4a"), Color("7fae83"), Color("d79ab0"), Color("89a8d6"), Color("e6c9a0")]

var _basket: Node3D
var _set_down := false


func _init() -> void:
	who = "ruth"
	friend = "Mrs. Ruth"


func prepare(region: Region) -> void:
	if region.region_id != "village":
		return
	var here := site(region, "QuiltCorner", AT)
	here.rotation.y = TURN
	MeshKit.solid(region, Vector3(1.2, 1.3, 0.42), AT + Vector3(0, 0.65, 0), TURN)
	region.add_clearing(AT, Vector2(1.5, 1.2))


static func _cycle(day: int) -> int:
	return posmod(day - 8, YEAR)


func stage(day: int) -> int:
	if day < 8:
		return SCRAPS
	var d := _cycle(day)
	if d < 63:
		return SEWING + mini(5, d / 11)
	if d < 77:
		return READY
	return GIVEN if d < 102 else LAID


## How many patches are sewn by `day`.
func patches(day: int) -> int:
	if day < 8:
		return 0
	var d := _cycle(day)
	if d >= 77:
		return 0 if d < 102 else COLUMNS
	return clampi(2 + int(d * (COLUMNS * ROWS - 2) / 62.0), 2 if day < YEAR else COLUMNS, COLUMNS * ROWS)


func look(day: int) -> String:
	return "%d %d %s %s %s %s" % [stage(day), patches(day), kept_patches(), day > 84, _thanked(day), Days.raining(day)]


## What the child has done with her, in the order it goes into the quilt.
func kept_patches() -> Array[String]:
	var out: Array[String] = []
	for each: Array in [["village.pantry_labels", "label"], ["workshop.window", "window"], ["home.eggs_day", "egg"], ["home.hens_fed_day", "hen"]]:
		if WorldState.has_fact(each[0]):
			out.append(each[1])
	return out


static func basket_day(day: int) -> bool:
	return Days.weekday(day) in ["monday", "thursday"] and not Days.raining(day)


static func _thanked(day: int) -> bool:
	return day > 1 and (basket_day(day - 1) or day > 2 and basket_day(day - 2))


# --- Her day --------------------------------------------------------------------

func habits() -> Array[String]:
	return ["stitch", "choose", "doorstep"]


func weave(round: Round, day: int) -> void:
	_set_down = false
	var route := round.route
	var stand := AT + STAND.rotated(Vector3.UP, TURN)
	var yaw := TURN - 0.42
	var legs := [[8.1, 6.1, 0.05, 0.0, ""], [7.9, 7.1, 0.05, 0.0, ""], [6.7, 7.5, 0.05, 0.0, ""]] # past the well, round the frame
	if stage(day) not in [SCRAPS, READY, GIVEN]:
		legs.append([stand.x, stand.z, 9.0, yaw, "stitch"])
	legs.append([stand.x, stand.z, 5.2, yaw, "choose"])
	for k: int in [2, 1, 0]:
		legs.append(legs[k])
	for leg: Array in legs:
		route.append(stop_at(leg[0], leg[1], leg[2], leg[3], leg[4], 2, 1))
	if basket_day(day):
		for leg: Array in [[7.4, 3.4, 0.05, 0.0, ""], [8.55, 3.0, 0.05, 0.0, ""], [8.6, 0.4, 0.05, 0.0, ""], [9.1, -0.85, 0.05, 0.0, ""], [10.45, -0.95, 4.4, -1.9, "doorstep"],
				[9.1, -0.85, 0.05, 0.0, ""], [8.6, 0.4, 0.05, 0.0, ""], [8.55, 3.0, 0.05, 0.0, ""], [7.4, 3.4, 0.05, 0.0, ""]]:
			route.append(stop_at(leg[0], leg[1], leg[2], leg[3], leg[4], 4, 2))


func quiet_station(round: Round, day: int) -> int:
	if is_instance_valid(_basket) and basket_day(day):
		_leave_basket()
	if day % 3 != 1:
		return 0
	for i in round.route.size():
		if round.route[i].work in ["stitch", "choose"]:
			return i
	return 0


func perform(round: Round, habit: String, duration: float, amount: float) -> void:
	var model := round.model
	var t := round.elapsed
	match habit:
		"stitch":
			# In with the needle, and out with a long thread.
			var beat := fposmod(t / 2.1, 1.0)
			var pull := smoothstep(0.35, 0.85, beat) * (1.0 - smoothstep(0.9, 1.0, beat))
			var where := Vector3(-0.1 + 0.07 * sin(floorf(t / 2.1) * 1.9), 0.86, -0.5)
			Habits.Poses.lean(model, 0.16 * amount)
			Habits.Poses.reach(model, true, where + Vector3(0.16, 0.13, 0.2) * pull, amount)
			Habits.Poses.reach(model, false, where + Vector3(-0.13, -0.05, 0.02), amount)
			model._pose(Habits.B.HEAD, Vector3(-0.22 * amount, 0.08 * pull, 0.05))
			var needle := tool(round, "thread", _make_thread)
			var hand := where + Vector3(0.16, 0.13, 0.2) * pull
			var way := hand - where
			needle.visible = pull > 0.06 and amount > 0.6
			if needle.visible:
				needle.transform = Transform3D(Trimmings.along(way) * Basis.from_scale(Vector3(1, way.length(), 1)), where)
			model.set_expression("gentle")
		"choose":
			# Two scraps held up side by side: this one, or that one?
			var weigh := sin(t * 1.4)
			for s: float in [-1.0, 1.0]:
				var held := tool(round, "scrap" + ("a" if s < 0 else "b"), _make_scrap.bind(CLOTHS[2] if s < 0 else CLOTHS[4]))
				var at := Vector3(s * 0.15, 1.02 + 0.07 * weigh * s, -0.4)
				Habits.Poses.reach(model, s > 0, at, amount)
				held.position = at + Vector3(0, 0.05, -0.03)
				held.rotation = Vector3(-0.35, 0, 0.08 * weigh)
				held.visible = amount > 0.35
			model._pose(Habits.B.HEAD, Vector3(-0.1 * amount, -0.1 * weigh * amount, 0.12 * weigh * amount))
			model.set_expression("thinking" if t < duration * 0.6 else "smile")
		"doorstep":
			if not is_instance_valid(_basket):
				return
			var put := smoothstep(1.0, 2.4, t)
			if put >= 1.0:
				_leave_basket()
				Habits.Poses.lean(model, 0.4 * amount * (1.0 - smoothstep(2.4, 3.2, t)))
				return
			if _basket.get_parent() != round.actor:
				_basket.reparent(round.actor, false)
				_basket.rotation = Vector3.ZERO
			_basket.show()
			Habits.set_down(model, _basket, put, Vector3(0, 0.2, -0.55), amount)


func _leave_basket() -> void:
	_set_down = true
	if _basket.get_parent() != sites.village:
		_basket.reparent(sites.village, false)
	_basket.global_transform = Transform3D(Basis(Vector3.UP, 0.4), (sites.village.get_parent() as Node3D).to_global(STEP_OF))
	_basket.show()


func put_down() -> void:
	super.put_down()
	if is_instance_valid(_basket) and not _set_down:
		_basket.hide()


func gaze(_at: Round, habit: String) -> Variant:
	return Vector3(0, 0.3, -0.7) if habit == "doorstep" else Vector3(0, 0.95, -0.5)


# --- What she remembers -----------------------------------------------------------

func memories() -> Array[String]:
	var keys: Array[String] = []
	var kept := kept_patches()
	var sewn := patches(Days.current_day)
	if "label" in kept and sewn > 8:
		keys.append("ruth.labels")
	if "window" in kept and sewn > 13:
		keys.append("ruth.window")
	if not kept.is_empty() and stage(Days.current_day) == GIVEN: # the winter it went there
		keys.append("ruth.given")
	return keys


func words(key: String) -> String:
	match key:
		"ruth.labels":
			return tr("Look at my quilt, dear. The patch with the little label is for you!")
		"ruth.window":
			return tr("The light through our window is so pretty, I sewed it into my quilt!")
		"ruth.given":
			return tr("My quilt is up in the treehouse now, with your patch in it. Wrap up warm!")
	return ""


# --- The frame ------------------------------------------------------------------

func draw(day: int) -> void:
	var now := stage(day)
	var art := Art.new()
	art.seeded(57)
	if not Days.raining(day):
		_frame(art)
		if now == READY:
			_folded(art)
		elif patches(day) > 0:
			_quilt(art, patches(day), day > 84)
		_scraps(art, now)
	if _thanked(day):
		_jug(art)
	if art.is_empty():
		_jug(art, false)
	show(art, "village", "PatchworkQuilt", 44.0, true)
	var basket := Art.new()
	_make_basket(basket)
	_basket = keep(basket.finish(sites.village, "NeighbourBasket"))
	_basket.hide()
	if basket_day(day) and Settings.get_value("reduced_motion"):
		_leave_basket()


## Two uprights on feet, a roller above and a rail below.
func _frame(art: Art) -> void:
	for s: float in [-1.0, 1.0]:
		var x := s * 0.55
		art.box(Vector3(x, 0.68, 0), Vector3(0.05, 1.3, 0.05), Art.TIMBER, Basis.IDENTITY, 0.5)
		art.box(Vector3(x, 0.03, 0), Vector3(0.07, 0.06, 0.46), Art.TIMBER_OLD, Basis.IDENTITY, 0.6)
		art.beam(Vector3(x, 0.3, 0), Vector3(x, 0.05, 0.19), 0.03, 0.03, Art.TIMBER_OLD)
		art.ball(Vector3(x, 1.35, 0), 0.04, Art.TIMBER_PALE, Vector3.ONE, 0.0, Basis.IDENTITY, 7)
	art.stick(Vector3(-0.62, 1.24, 0), Vector3(0.62, 1.24, 0), 0.028, Art.TIMBER_PALE, 1.0, 0.4, 8)
	art.stick(Vector3(-0.55, 0.3, 0), Vector3(0.55, 0.3, 0), 0.02, Art.TIMBER_OLD, 1.0, 0.0, 6)


## Where a patch goes: along the top first, then row by row down.
static func place_of(k: int) -> Vector3:
	return Vector3((k % COLUMNS - (COLUMNS - 1) / 2.0) * PATCH, LOW + (ROWS - 0.5 - k / COLUMNS) * PATCH, 0.0)


func _quilt(art: Art, sewn: int, second: bool) -> void:
	var width := COLUMNS * PATCH
	# The backing hangs from the roller all the way down.
	art.box(Vector3(0, LOW + (1.24 - LOW) / 2.0, -0.012), Vector3(width, 1.24 - LOW, 0.012), Art.CREAM.darkened(0.06))
	for y: float in [LOW + 0.02, 0.9]:
		for s: float in [-1.0, 1.0]:
			art.stick(Vector3(s * width / 2.0, y, 0), Vector3(s * 0.55, y + 0.03, 0), 0.005, Art.TWINE, 1.0, 0.0, 4)
	var kept := kept_patches()
	var spots := {7: 0, 14: 1, 20: 2, 25: 3} # the places for what they did together
	for k in sewn:
		var at := place_of(k)
		var cloth: Color = CLOTHS[(k * 3 + k / COLUMNS + (4 if second else 0)) % CLOTHS.size()]
		var mark: String = kept[spots[k]] if spots.has(k) and spots[k] < kept.size() else ""
		if not mark.is_empty():
			cloth = Art.CREAM
		var loose := k == sewn - 1 and sewn < COLUMNS * ROWS
		var turn := Basis(Vector3.BACK, 0.12 if loose else 0.0)
		art.box(at + Vector3(0, 0, 0.004 if not loose else 0.012), Vector3(PATCH - 0.012, PATCH - 0.012, 0.012), cloth, turn)
		if mark.is_empty():
			_pattern(art, at + Vector3(0, 0, 0.013), k, cloth)
		else:
			_mark(art, at + Vector3(0, 0, 0.014), mark)
	if sewn == COLUMNS * ROWS:
		for s: float in [-1.0, 1.0]:
			art.box(Vector3(s * (width / 2.0 + 0.012), LOW + ROWS * PATCH / 2.0, 0.004), Vector3(0.028, ROWS * PATCH + 0.05, 0.02), Art.BLUE.darkened(0.15))
		art.box(Vector3(0, LOW - 0.012, 0.004), Vector3(width + 0.05, 0.028, 0.02), Art.BLUE.darkened(0.15))


## Plain, a diamond, a cross or a four-patch: simple shapes a child can name.
func _pattern(art: Art, at: Vector3, k: int, cloth: Color) -> void:
	var other: Color = Art.CREAM if cloth.get_luminance() < 0.72 else Art.BLUE
	match (k * 5 + k / COLUMNS) % 4:
		1:
			art.box(at, Vector3(0.075, 0.075, 0.006), other, Basis(Vector3.BACK, PI / 4.0))
		2:
			art.box(at, Vector3(0.11, 0.026, 0.006), other)
			art.box(at, Vector3(0.026, 0.11, 0.006), other)
		3:
			for s: float in [-1.0, 1.0]:
				art.box(at + Vector3(s * 0.035, s * 0.035, 0), Vector3(0.066, 0.066, 0.006), other)


func _mark(art: Art, at: Vector3, what: String) -> void:
	match what:
		"label":
			art.box(at, Vector3(0.1, 0.05, 0.006), Art.STRAW)
			for k in 3:
				art.box(at + Vector3(-0.028 + k * 0.028, 0, 0.004), Vector3(0.014, 0.022, 0.004), Art.COAL)
		"window":
			art.box(at, Vector3(0.1, 0.1, 0.006), Art.WOOD)
			for x: float in [-1.0, 1.0]:
				for y: float in [-1.0, 1.0]:
					art.box(at + Vector3(x * 0.022, y * 0.022, 0.004), Vector3(0.036, 0.036, 0.004), [Art.BLUE, Art.GOLD, Art.RED, Art.PINE_LIGHT][int(x + 1 + (y + 1) / 2.0)])
		"egg":
			for k in 3:
				art.ball(at + Vector3(-0.03 + k * 0.03, -0.012 + 0.024 * (k % 2), 0), 0.02, [Art.CRUST_PALE, Art.CHALK, Art.QUILT_BLUE.lightened(0.4)][k], Vector3(1, 1.3, 0.35), 0.0, Basis.IDENTITY, 7)
		"hen":
			art.ball(at + Vector3(0.004, -0.012, 0), 0.036, Art.CHALK.darkened(0.08), Vector3(1.2, 0.95, 0.25), 0.0, Basis.IDENTITY, 9)
			art.ball(at + Vector3(-0.034, 0.022, 0), 0.019, Art.CHALK.darkened(0.08), Vector3(1, 1, 0.4), 0.0, Basis.IDENTITY, 7)
			art.ball(at + Vector3(-0.032, 0.043, 0), 0.01, Art.RED, Vector3(1.3, 1, 0.5), 0.0, Basis.IDENTITY, 5)
			art.box(at + Vector3(-0.057, 0.02, 0), Vector3(0.014, 0.01, 0.005), Art.GOLD)


## Finished: folded over the roller with a ribbon round it.
func _folded(art: Art) -> void:
	for side: float in [-1.0, 1.0]:
		art.box(Vector3(0, 1.08, side * 0.045), Vector3(0.62, 0.36, 0.03), Art.BLUE.darkened(0.15))
		for k in 8:
			art.box(Vector3((k % 4 - 1.5) * 0.145, 1.17 - (k / 4) * 0.155, side * 0.063), Vector3(0.135, 0.145, 0.01), CLOTHS[(k * 3 + k / 4) % CLOTHS.size()])
	art.box(Vector3(0, 1.265, 0), Vector3(0.62, 0.03, 0.12), Art.BLUE.darkened(0.15))
	art.box(Vector3(0, 1.08, 0.072), Vector3(0.045, 0.37, 0.008), Art.GOLD)
	art.bow(Vector3(0, 1.1, 0.085), 0.19, Basis.IDENTITY, Art.GOLD)


## A basket of scraps at the foot, fuller before there is a quilt.
func _scraps(art: Art, now: int) -> void:
	var o := Vector3(0.74, 0, 0.24)
	art.stick(o, o + Vector3.UP * 0.17, 0.13, Art.STRAW.darkened(0.12), 1.2, 0.0, 10)
	art.stick(o + Vector3.UP * 0.15, o + Vector3.UP * 0.185, 0.162, Art.STRAW, 1.0, 0.0, 10)
	for k in 7 if now == SCRAPS or now == GIVEN else 4:
		art.box(o + Vector3(art.rand(-0.08, 0.08), 0.19 + 0.012 * k, art.rand(-0.08, 0.08)), Vector3(0.11, 0.022, 0.09), CLOTHS[(k * 3) % CLOTHS.size()], Basis(Vector3.UP, k * 1.1) * Basis(Vector3.RIGHT, art.rand(-0.3, 0.3)))
	# A reel of thread on the foot of the frame.
	art.stick(Vector3(-0.55, 0.06, 0.17), Vector3(-0.55, 0.13, 0.17), 0.028, Art.RED, 1.0, 0.0, 8)


## The thank-you from the blue house, on top of the pantry shelf.
func _jug(art: Art, flowers := true) -> void:
	var o: Vector3 = (sites.village as Node3D).transform.affine_inverse() * SHELF
	art.stick(o, o + Vector3.UP * 0.13, 0.062, Art.QUILT_BLUE.lightened(0.25), 0.8, 0.0, 9)
	art.stick(o + Vector3.UP * 0.13, o + Vector3.UP * 0.17, 0.05, Art.QUILT_BLUE.lightened(0.25), 1.25, 0.0, 9)
	if not flowers:
		return
	var winter := wintry()
	for k in 6:
		var a := k * TAU / 6.0
		var foot := o + Vector3(cos(a) * 0.03, 0.13, sin(a) * 0.03)
		if winter:
			art.stick(foot, foot + Vector3(cos(a) * 0.05, 0.2, sin(a) * 0.05), 0.008, Art.PINE, 0.6, 0.0, 4)
			art.ball(foot + Vector3(cos(a) * 0.05, 0.2, sin(a) * 0.05), 0.02, Art.RED, Vector3.ONE, 0.0, Basis.IDENTITY, 5)
		else:
			art.daisy(foot + Vector3(cos(a) * 0.03, 0, sin(a) * 0.03), 0.13 + 0.03 * (k % 2), Art.PETAL[["pink", "white", "gold", "blue", "white", "purple"][k]], Art.GOLD, 0.045)


func _make_basket(art: Art) -> void:
	art.stick(Vector3.ZERO, Vector3.UP * 0.13, 0.12, Art.STRAW.darkened(0.15), 1.25, 0.0, 10)
	art.stick(Vector3.UP * 0.115, Vector3.UP * 0.15, 0.158, Art.STRAW, 1.0, 0.0, 10)
	var last := Vector3(-0.145, 0.14, 0)
	for k in range(1, 9):
		var a := PI - k * PI / 8.0
		var next := Vector3(cos(a) * 0.145, 0.14 + sin(a) * 0.17, 0)
		art.stick(last, next, 0.012, Art.STRAW.darkened(0.2), 1.0, 0.0, 5)
		last = next
	# A checked cloth, with the crust of a loaf and two eggs peeping out.
	art.ball(Vector3(0, 0.15, 0), 0.13, Art.CREAM, Vector3(1.0, 0.32, 1.0), 0.0, Basis.IDENTITY, 10)
	for s: float in [-1.0, 1.0]:
		art.box(Vector3(s * 0.05, 0.176, 0.03), Vector3(0.02, 0.02, 0.17), Art.RED, Basis(Vector3.BACK, -s * 0.12))
	art.ball(Vector3(0.0, 0.18, -0.05), 0.07, Art.CRUST, Vector3(1.35, 0.7, 0.8), 0.0, Basis.IDENTITY, 9)
	for s: float in [-1.0, 1.0]:
		art.ball(Vector3(s * 0.04, 0.19, 0.075), 0.026, Art.CRUST_PALE, Vector3(1, 1, 1.25), 0.0, Basis.IDENTITY, 7)


func _make_thread(holder: Node3D) -> void:
	var art := Art.new()
	art.stick(Vector3.ZERO, Vector3.UP, 0.0035, Art.RED, 1.0, 0.0, 4)
	art.finish(holder, "Thread")


func _make_scrap(holder: Node3D, cloth: Color) -> void:
	var art := Art.new()
	art.box(Vector3.ZERO, Vector3(0.15, 0.15, 0.008), cloth)
	art.box(Vector3(0, 0, 0.005), Vector3(0.07, 0.07, 0.004), Art.CREAM, Basis(Vector3.BACK, PI / 4.0))
	art.box(Vector3(0, 0, -0.005), Vector3(0.07, 0.07, 0.004), Art.CREAM, Basis(Vector3.BACK, PI / 4.0))
	art.finish(holder, "Scrap")
