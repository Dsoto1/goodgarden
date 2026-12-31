extends VillageStory
## Miss Miriam and the old wildflower border.
##
## Along her north fence is a strip nobody has tended for years. Through the
## first spring she clears it and sows it; by summer it is in flower, in autumn
## she saves its seed, and in winter she leaves the seed heads standing for the
## birds. After that it comes round with the year, a little fuller each time.
##
## Her habits: a quiet word for her plants, a leaf turned to the light, and
## soil brushed from her apron. Now and then she stops to admire what the
## child has grown. Flowers the child really gave her are sown at the border's
## east end, the morning after.

const Art := preload("res://scripts/world/soul/story_art.gd")
const Habits := preload("res://scripts/world/soul/habits.gd")
const Delivery := preload("res://scripts/world/bread_delivery.gd")

## The middle of the border, in the garden's own space, and its size.
const AT := Vector3(2.8, 0, -6.9)
const LENGTH := 3.5
const DEPTH := 0.8
## Where she stands to tend it, facing the fence.
const TEND := [Vector2(3.75, -5.65), Vector2(1.52, -5.65)]
const NEGLECTED := 0
const CLEARING := 1
const SOWN := 2
const YOUNG := 3
const BLOOM := 4
const SEED := 5
const WINTER := 6
const RETURN := 7

var _round: Round


func _init() -> void:
	who = "miriam"
	friend = "Miss Miriam"


func prepare(region: Region) -> void:
	if region.region_id != "garden":
		return
	site(region, "WildflowerBorder", AT)
	# There from the first day, overgrown: the way round it never changes.
	MeshKit.solid(region, Vector3(LENGTH, 0.8, DEPTH - 0.12), AT + Vector3(0, 0.4, 0))
	region.add_clearing(AT, Vector2(LENGTH + 0.3, DEPTH + 0.5))


func stage(day: int) -> int:
	if day < 8:
		return NEGLECTED
	if day < 22:
		return CLEARING
	if day < 43:
		return SOWN
	if day < 57:
		return YOUNG
	if day < 71:
		return BLOOM
	if day < 85:
		return SEED
	match season(day):
		"Winter": return WINTER
		"Summer": return BLOOM
		"Autumn": return SEED
	return RETURN


func look(day: int) -> String:
	return "%d %s %s" % [stage(day), day > 126, ",".join(_given())]


## The kinds of flower the child has given her, oldest first, each once.
func _given() -> PackedStringArray:
	var kinds := PackedStringArray()
	var ref := Gifts.journal_key(friend)
	for entry in Journal.entries():
		if str(entry.get("ref", "")).begins_with(ref) and int(entry.get("day", 0)) < Days.current_day:
			for kind: String in Gifts.blooms(entry):
				if not kinds.has(kind) and kinds.size() < 5:
					kinds.append(kind)
	return kinds


# --- Her day --------------------------------------------------------------------

func habits() -> Array[String]:
	return ["apron", "leaf", "whisper", "regard", "pull", "grown"]


func weave(round: Round, day: int) -> void:
	_round = round
	var now := stage(day)
	# Soil brushed from her apron where she has just been watering.
	_stop(round, -4.18, 2.3, 3.6, -1.07, "apron", 2, 1)
	# A leaf of the flower row turned to the light.
	_stop(round, -.24, -0.3, 4.6, -PI / 2.0, "leaf", 3, 0)
	# The child's bean row, once there is something growing in it.
	if WorldState.has_fact("garden.bed_1"):
		_stop(round, -.34, 3.05, 4.4, -1.92, "grown", 4, 1)
	# Up the west side to the border, a while there, and back the same way.
	var at: Vector2 = TEND[pick(day, 3, TEND.size())]
	var work: String = {NEGLECTED: "regard", CLEARING: "pull", SOWN: "whisper", WINTER: "regard"}.get(now, "whisper")
	var trip := [
		[-.75, 1.2, 0.05, 0.0, ""], [-.75, -5.43, 0.05, 0.0, ""],
		[at.x, at.y, 7.5, 0.0, work],
	]
	if now in [YOUNG, BLOOM, SEED, RETURN]:
		trip.append([at.x - 0.55, at.y, 4.4, 0.0, "leaf"])
	trip.append_array([[-.75, -5.43, 0.05, 0.0, ""], [-.75, 1.2, 0.05, 0.0, ""]])
	for leg: Array in trip:
		_stop(round, leg[0], leg[1], leg[2], leg[3], leg[4], 4, 2).free = _free_to_go


func _stop(round: Round, x: float, z: float, seconds: float, yaw: float, work: String, often: int, turn: int) -> Round.Stop:
	var stop := Round.Stop.new(x, z, seconds, yaw, work)
	stop.often = often
	stop.turn = turn
	round.route.append(stop)
	return stop


## Mr. Tobias brings her a loaf to the gate some mornings, and walks her
## straight there from wherever she is: she stays near it until he has been.
func _free_to_go() -> bool:
	var delivery := world.get_node_or_null("BreadDelivery")
	if delivery == null or delivery.phase == Delivery.Phase.DONE:
		return true
	var today := Days.current_day
	return not (Days.weekday() in ["monday", "wednesday", "saturday"] or Days.after_rain() \
		or WorldState.get_fact("village.bread_day") == today or WorldState.get_fact("village.baked_day") == today)


## With Less motion she is found at the border one morning in three.
func quiet_station(round: Round, day: int) -> int:
	if day % 3 != 1:
		return 0
	for i in round.route.size():
		if round.route[i].seconds > 7.0 and round.route[i].often == 4:
			return i
	return 0


func perform(round: Round, habit: String, _duration: float, amount: float) -> void:
	var model := round.model
	var t := round.elapsed
	match habit:
		"apron":
			Habits.apron(model, t, amount)
		"leaf":
			Habits.leaf(model, t, amount)
			model.set_expression("thinking")
		"whisper":
			Habits.whisper(model, t, amount)
			model.set_expression("gentle")
			# A few soft words, with pauses to listen.
			model.set_talking(0.42 * amount * smoothstep(-0.2, 0.3, sin(t * 1.4)))
		"regard":
			Habits.admire(model, t, amount)
			model.set_expression("thinking" if stage(Days.current_day) == NEGLECTED else "gentle")
		"pull":
			Habits.pull(model, t, amount)
		"grown":
			Habits.admire(model, t, amount)
			model.set_expression("delighted")


func put_down() -> void:
	super.put_down()
	if _round and is_instance_valid(_round.model):
		_round.model.set_talking(0.0)
		_round.model.set_expression("smile")


func gaze(_at: Round, habit: String) -> Variant:
	match habit:
		"whisper", "pull", "leaf":
			return Vector3(0, 0.55, -0.7)
		"regard":
			return Vector3(0, 0.5, -1.3)
		"grown":
			return Vector3(0, 0.55, -1.7)
	return null


# --- What she remembers -------------------------------------------------------

func memories() -> Array[String]:
	var now := stage(Days.current_day)
	var keys: Array[String] = []
	if now >= CLEARING and WorldState.has_fact("garden.weeded_day"):
		keys.append("miriam.weeding")
	if now >= SOWN and not _given().is_empty():
		keys.append("miriam.flowers")
	if now >= SOWN and WorldState.has_fact("garden.border"):
		keys.append("miriam.border")
	return keys


func words(key: String) -> String:
	match key:
		"miriam.weeding":
			return tr("You pulled my weeds so kindly. It made me brave enough to clear my old flower patch!")
		"miriam.flowers":
			return tr("I kept seeds from the flowers you gave me. They are growing by my north fence!")
		"miriam.border":
			return tr("Your flower border made me want one too. Mine is the wild one by the fence!")
	return ""


# --- The border -----------------------------------------------------------------

func draw(day: int) -> void:
	var now := stage(day)
	var art := Art.new()
	art.seeded(11)
	_edging(art, now)
	match now:
		NEGLECTED:
			_overgrown(art, -1.75, 1.75)
			_survivors(art, false)
		CLEARING:
			_soil(art, -1.75, -0.35)
			_overgrown(art, -0.3, 1.75)
			_cleared_heap(art)
			_survivors(art, true)
		_:
			_soil(art, -1.75, 1.75)
			if now == WINTER:
				# Tucked up under straw till spring.
				art.box(Vector3(0, 0.085, 0), Vector3(3.44, 0.03, 0.72), Art.STRAW.lerp(Art.DRY, 0.35), Basis.IDENTITY, 0.75)
				for k in 26:
					var at := Vector3(art.rand(-1.68, 1.68), 0.1, art.rand(-0.33, 0.33))
					art.stick(at, at + Vector3(art.rand(-0.1, 0.1), 0.012, art.rand(-0.07, 0.07)), 0.008, Art.DRY if k % 2 else Art.STRAW, 1.0, 0.3, 4)
			_planted(art, now, day > 126)
	show(art, "garden", "Wildflowers", 46.0, true)


## Where each plant stands: [x, z, row (0 back, 2 front), which].
func _slots() -> Array:
	var art := Art.new()
	art.seeded(5)
	var slots := []
	for row in 3:
		var n: int = [8, 9, 10][row]
		for i in n:
			var x := -1.58 + i * 3.16 / (n - 1.0) + art.rand(-0.06, 0.06)
			slots.append([x, [-0.25, -0.01, 0.2][row] + art.rand(-0.04, 0.04), row, i])
	return slots


func _edging(art: Art, now: int) -> void:
	var neat := now >= SOWN
	for i in 13:
		var x := -1.74 + i * 0.29
		var r := 0.085 + 0.02 * ((i * 5) % 3)
		if neat:
			art.stone(Vector3(x, 0.03, 0.41), r, Vector3(1.25, 0.62, 0.8), 0.2 * (i % 3), Art.STONE if i % 3 else Art.STONE_DARK)
		elif (i * 7) % 5 != 0:
			# Sunk, tipped and mossed over; a few are missing altogether.
			art.stone(Vector3(x + art.rand(-0.05, 0.05), 0.0, 0.41 + art.rand(-0.07, 0.08)), r * 0.9, Vector3(1.2, 0.5, 0.8), art.rand(0, 3.0), Art.STONE_DARK if i % 2 else Art.MOSS)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			art.stone(Vector3(s * 1.78, 0.02 if neat else 0.0, 0.14 - k * 0.3), 0.09, Vector3(0.8, 0.6, 1.2), k * 0.6, Art.STONE if neat else Art.MOSS)


func _soil(art: Art, from: float, to: float) -> void:
	var mid := (from + to) / 2.0
	art.box(Vector3(mid, 0.035, 0.0), Vector3(to - from, 0.07, 0.76), Art.SOIL, Basis.IDENTITY, 0.9)
	# Raked in three lines.
	for k in 3:
		art.box(Vector3(mid, 0.074, -0.24 + k * 0.23), Vector3(to - from - 0.1, 0.012, 0.05), Art.SOIL_DARK, Basis.IDENTITY, 0.9)


## Years of grass, bramble and last summer's stalks.
func _overgrown(art: Art, from: float, to: float) -> void:
	var length := to - from
	for i in int(length * 7.0):
		var at := Vector3(from + art.rand(0.05, length - 0.05), 0, art.rand(-0.32, 0.34))
		art.ball(at, art.rand(0.09, 0.14), Art.DRY_DARK.lerp(Art.DRY, art.rand()), Vector3(1.0, 0.5, 1.0), 0.7, Basis.IDENTITY, 6)
		art.tuft(at, art.rand(0.26, 0.5), Art.DRY if i % 3 else Art.DRY_DARK, 6, 0.09, 0.6)
	for i in int(length * 2.6):
		var at := Vector3(from + art.rand(0.1, length - 0.1), 0, art.rand(-0.3, 0.3))
		art.mound(at, art.rand(0.08, 0.13), Art.LEAF_DARK.lerp(Art.MOSS, art.rand(0.0, 0.5)), 0.7)
	# Brambles arching over it all.
	for i in int(length * 1.4):
		var a := Vector3(from + art.rand(0.1, length - 0.3), 0, art.rand(-0.3, 0.1))
		var reach := Vector3(art.rand(0.25, 0.5) * (1.0 if i % 2 else -1.0), 0, art.rand(0.05, 0.3))
		var top := a + reach * 0.5 + Vector3.UP * art.rand(0.28, 0.42)
		var end := a + reach + Vector3.UP * 0.06
		end.x = clampf(end.x, from, to)
		art.stick(a, top, 0.012, Art.BRAMBLE, 0.8, 0.5, 4)
		art.stick(top, end, 0.0096, Art.BRAMBLE, 0.6, 0.5, 4)
		art.ball(top.lerp(end, 0.5) + Vector3.UP * 0.02, 0.035, Art.LEAF_DARK, Vector3(1.0, 0.3, 0.6), 0.5, Basis(Vector3.UP, i), 6)
	for i in int(length * 2.2):
		art.seed_head(Vector3(from + art.rand(0.1, length - 0.1), 0, art.rand(-0.33, 0.05)), art.rand(0.4, 0.75))
	if to > 1.5:
		art.pot(Vector3(1.28, 0.0, 0.2), 0.1, true)
		art.marker(Vector3(0.7, 0, 0.18), 0.2, Art.DRY, 0.07)


## The flowers that never gave up. Once she has found them she props them up.
func _survivors(art: Art, found: bool) -> void:
	for flower: Array in [[0.18, 0.2, "blue"], [0.42, 0.26, "white"], [1.0, 0.12, "pink"]]:
		var at := Vector3(flower[0], 0.0, flower[1])
		if found:
			art.mound(at, 0.07, Art.LEAF)
		art.daisy(at, 0.27 if found else 0.2, Art.PETAL[flower[2]], Art.GOLD, 0.05)
	if found:
		art.stick(Vector3(0.3, 0, 0.14), Vector3(0.31, 0.4, 0.14), 0.011, Art.TIMBER_PALE, 1.0, 0.0, 4)
		art.rope(Vector3(0.2, 0.2, 0.2), Vector3(0.31, 0.3, 0.14), 0.01, 0.005, Art.TWINE)


## The first third is bare soil, with what came out of it heaped at the end
## and her hand fork left standing where she stopped.
func _cleared_heap(art: Art) -> void:
	art.ball(Vector3(-1.45, 0.1, -0.12), 0.24, Art.DRY, Vector3(1.0, 0.55, 0.9), 0.7, Basis.IDENTITY, 8)
	for i in 6:
		var a := i * 1.1
		art.stick(Vector3(-1.45 + cos(a) * 0.2, 0.08, -0.12 + sin(a) * 0.16), Vector3(-1.45 - cos(a) * 0.14, 0.24, -0.12 - sin(a) * 0.1), 0.011, Art.BRAMBLE if i % 2 else Art.DRY_DARK, 0.7, 0.5, 4)
	var fork := Vector3(-0.52, 0.07, 0.1)
	var lean := Vector3(0.05, 0.3, -0.04)
	art.stick(fork + lean * 0.45, fork + lean, 0.017, Art.TIMBER, 1.0, 0.0, 6)
	for k in 3:
		art.stick(fork + Vector3((k - 1) * 0.022, -0.05, 0), fork + lean * 0.45 + Vector3((k - 1) * 0.012, 0, 0), 0.006, Art.COAL, 1.0, 0.0, 4)
	# A few clods turned up dark.
	for i in 7:
		art.ball(Vector3(art.rand(-1.1, -0.45), 0.08, art.rand(-0.3, 0.3)), art.rand(0.03, 0.05), Art.SOIL_DARK, Vector3(1.0, 0.6, 1.0), 0.8, Basis.IDENTITY, 6)


func _planted(art: Art, now: int, lush: bool) -> void:
	var given := _given()
	var back := ["pink", "purple", "gold", "white"]
	var middle := ["white", "blue", "red", "gold"]
	var front := ["pink", "gold", "blue", "white"]
	for slot: Array in _slots():
		var at := Vector3(slot[0], 0.07, slot[1])
		var row: int = slot[2]
		var i: int = slot[3]
		var mine := not given.is_empty() and at.x > 1.02
		var petal: Color = Art.PETAL[[back, middle, front][row][i % 4]]
		if mine:
			petal = Palette.color(Gifts.COLOURS[given[(i + row) % given.size()]])
		match now:
			SOWN:
				if (i + row) % 3 != 0 or mine:
					art.sprout(at, 1.25 if mine else 1.0)
				if row == 0 and i % 2 == 0:
					art.marker(at + Vector3(0.0, 0, -0.1), 0.2, [Art.CREAM, Art.PETAL.blue, Art.PETAL.pink][i % 3])
			YOUNG:
				art.mound(at, 0.07 + 0.02 * (2 - row), Art.LEAF if (i + row) % 2 else Art.LEAF_PALE)
				if row == 0:
					art.tuft(at, 0.34, Art.STEM, 3, 0.03)
				elif (i * 3 + row) % 3 == 0 or mine:
					_flower(art, at, row, petal, 0.6)
			BLOOM:
				art.mound(at, 0.08 + 0.02 * (2 - row), Art.LEAF if (i + row) % 2 else Art.LEAF_DARK)
				_flower(art, at, row, petal, 1.0)
				if lush and row == 1:
					_flower(art, at + Vector3(0.11, 0, 0.07), 2, petal, 1.1)
			SEED:
				art.mound(at, 0.08 + 0.02 * (2 - row), Art.LEAF_DARK.lerp(Art.RUSSET, 0.35 if (i + row) % 2 else 0.1))
				if row == 0 and i % 2 == 0:
					art.seed_head(at, art.rand(0.6, 0.85), 0.5)
				elif row == 0:
					art.umbel(at, 0.62, Art.PETAL.gold.lerp(Art.DRY, 0.45))
				elif row == 1:
					for k in 3:
						art.daisy(at + Vector3((k - 1) * 0.09, 0, (k % 2) * 0.06), art.rand(0.26, 0.42), Art.PETAL.purple if i % 2 else Art.PETAL.gold, Art.SEED if i % 2 == 0 else Art.GOLD, 0.08)
				elif mine or i % 3 == 0:
					_flower(art, at, 2, petal, 0.9)
			WINTER:
				# Tucked up in straw, with the seed heads left for the birds.
				if i % 2 == row % 2:
					art.tuft(at + Vector3(0.05, 0.06, 0), 0.07, Art.STRAW, 4, 0.09, 0.4)
				if row == 0 or (row == 1 and i % 3 == 0):
					art.seed_head(at, art.rand(0.5, 0.8) if row == 0 else art.rand(0.3, 0.42))
					art.seed_head(at + Vector3(0.07, 0, 0.03), art.rand(0.36, 0.56))
				elif row == 2 and i % 2 == 0:
					art.mound(at, 0.08, Art.LEAF_DARK, 0.75)
				else:
					art.stick(at, at + Vector3(0, 0.1, 0), 0.01, Art.DRY_DARK, 1.0, 0.0, 4)
			RETURN:
				art.mound(at, 0.07 + 0.015 * (2 - row), Art.LEAF_PALE if (i + row) % 2 else Art.LEAF)
				if row == 0:
					art.tuft(at, 0.28, Art.STEM, 3, 0.03)
				elif row == 2 or i % 2 == 0:
					if (i + row) % 3 == 0:
						art.cup(at, 0.13, Art.PETAL[["purple", "white", "gold"][i % 3]], 0.04)
					else:
						art.daisy(at, 0.14, Art.PETAL[["gold", "blue", "white"][i % 3]], Art.GOLD if i % 3 else Art.CREAM, 0.045)
	_keepsakes(art, now, lush, not given.is_empty())


func _flower(art: Art, at: Vector3, row: int, petal: Color, grown: float) -> void:
	match row:
		0:
			if petal == Art.PETAL.gold or petal == Art.PETAL.white:
				art.umbel(at, art.rand(0.5, 0.64) * grown, petal)
				art.umbel(at + Vector3(0.1, 0, 0.03), art.rand(0.4, 0.5) * grown, petal)
			else:
				art.spire(at, art.rand(0.7, 0.94) * grown, petal, 0.4)
				art.spire(at + Vector3(-0.1, 0, 0.04), art.rand(0.5, 0.62) * grown, petal.lightened(0.1), 0.4)
		1:
			for k in 3 if grown >= 1.0 else 1:
				var by := at + Vector3((k - 1) * 0.085, 0, (k % 2) * 0.06 - 0.02)
				if petal == Art.PETAL.red:
					art.cup(by, art.rand(0.3, 0.44) * grown, petal, 0.062)
				else:
					art.daisy(by, art.rand(0.28, 0.44) * grown, petal, Art.GOLD if petal != Art.PETAL.gold else Art.SEED, 0.085)
		_:
			for k in 3 if grown >= 0.9 else 1:
				var by := at + Vector3((k - 1) * 0.075, 0, (k % 2) * 0.07 - 0.03)
				art.daisy(by, art.rand(0.13, 0.21) * grown, petal, Art.GOLD if petal != Art.PETAL.gold else Art.CREAM, 0.062)


## What she leaves about the border as the year goes on.
func _keepsakes(art: Art, now: int, lush: bool, given: bool) -> void:
	# The old pot, righted and planted.
	art.pot(Vector3(-1.56, 0.07, 0.24), 0.1)
	if now == WINTER:
		art.ball(Vector3(-1.56, 0.24, 0.24), 0.09, Art.STRAW, Vector3(1.0, 0.5, 1.0), 0.9, Basis.IDENTITY, 7)
	elif now != SOWN:
		art.mound(Vector3(-1.56, 0.2, 0.24), 0.09, Art.LEAF)
		art.daisy(Vector3(-1.56, 0.22, 0.24), 0.14, Art.PETAL.red, Art.GOLD, 0.045)
	else:
		art.sprout(Vector3(-1.56, 0.22, 0.24), 1.2)
	# The corner sown with the child's own flowers has a ribbon on its stake.
	if given:
		var stake := Vector3(1.6, 0.07, 0.26)
		art.stick(stake, stake + Vector3.UP * 0.3, 0.012, Art.TIMBER_PALE, 1.0, 0.0, 5)
		art.bow(stake + Vector3(0, 0.27, 0.02), 0.12, Basis.IDENTITY, Art.GOLD)
	match now:
		SOWN:
			# Twiggy sticks ready for the tall ones.
			for x: float in [-1.1, -0.2, 0.7]:
				var foot := Vector3(x, 0.07, -0.33)
				art.stick(foot, foot + Vector3(0.03, 0.5, 0), 0.009, Art.BRAMBLE, 0.6, 0.0, 4)
				art.stick(foot + Vector3(0.015, 0.25, 0), foot + Vector3(0.12, 0.42, 0.02), 0.006, Art.BRAMBLE, 0.6, 0.0, 4)
				art.stick(foot + Vector3(0.02, 0.32, 0), foot + Vector3(-0.08, 0.47, 0.02), 0.006, Art.BRAMBLE, 0.6, 0.0, 4)
		SEED:
			# Seed drying in paper twists on a line, and a trug to carry it.
			var a := Vector3(-0.95, 0.07, -0.33)
			var b := Vector3(0.25, 0.07, -0.33)
			art.stick(a, a + Vector3.UP * 0.62, 0.012, Art.TIMBER_PALE, 1.0, 0.0, 5)
			art.stick(b, b + Vector3.UP * 0.62, 0.012, Art.TIMBER_PALE, 1.0, 0.0, 5)
			art.rope(a + Vector3.UP * 0.6, b + Vector3.UP * 0.6, 0.03, 0.005, Art.TWINE)
			for k in 5:
				var x := lerpf(a.x, b.x, (k + 0.6) / 5.6)
				art.box(Vector3(x, 0.61, -0.325), Vector3(0.07, 0.09, 0.008), [Art.CREAM, Art.PETAL.pink.lightened(0.5), Art.PETAL.blue.lightened(0.55)][k % 3], Basis(Vector3.BACK, 0.12 * (k % 2 * 2 - 1)))
			art.stick(Vector3(0.95, 0.07, 0.27), Vector3(0.95, 0.17, 0.27), 0.14, Art.TIMBER_PALE, 1.15, 0.0, 9)
			for k in 4:
				art.ball(Vector3(0.9 + k * 0.035, 0.18, 0.25 + (k % 2) * 0.04), 0.035, Art.SEED, Vector3.ONE, 0.0, Basis.IDENTITY, 6)
		WINTER:
			# The sticks tied in a bundle against the fence till spring.
			for k in 5:
				art.stick(Vector3(0.85 + k * 0.03, 0.07, -0.3), Vector3(0.9 + k * 0.012, 0.62, -0.42), 0.008, Art.BRAMBLE, 0.7, 0.6, 4)
			art.stick(Vector3(0.87, 0.32, -0.36), Vector3(0.95, 0.33, -0.36), 0.03, Art.TWINE, 1.0, 0.0, 6)
		RETURN, BLOOM:
			if lush:
				# In its second year it has begun to seed itself past the stones.
				for k in 5:
					var out := Vector3(-1.2 + k * 0.62 + art.rand(-0.1, 0.1), 0.0, 0.56 + art.rand(-0.03, 0.05))
					if now == BLOOM:
						art.daisy(out, 0.16, Art.PETAL[["white", "gold", "blue"][k % 3]], Art.GOLD if k % 3 != 1 else Art.SEED, 0.045)
					else:
						art.sprout(out, 1.1)
