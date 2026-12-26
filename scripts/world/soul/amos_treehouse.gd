extends VillageStory
## Mr. Amos and the treehouse.
##
## There is an old oak on the lawn east of the corner house, and Mr. Amos has
## a secret: he means to build the village children a house in it. In spring
## he looks it over, measures the trunk and pegs out the floor. Through the
## summer the timber arrives, then the beams and braces, the deck and ladder,
## the frame. By autumn it is finished and the ladder can be climbed. In
## winter there is snow on its roof, quilts over the rail and a robin in the
## nest box under the eave.
##
## His habits: a rule laid to whatever he is making, a pace back to look at
## it with his head on one side, and the pencil tucked behind his ear.

const Art := preload("res://scripts/world/soul/story_art.gd")
const Habits := preload("res://scripts/world/soul/habits.gd")
const Room := preload("res://scripts/world/soul/treehouse_room.gd")

## The foot of the oak, in the valley's own space, and how big it has grown.
const OAK := Vector3(23.4, 0, -33.4)
const OAK_SCALE := 2.5
const OAK_TURN := PI
## The same spot as the village counts it, for his walk there.
const FROM_VILLAGE := Vector3(17.4, 0, -6.4)
## The floor: how high, and its edges (x west to east, z north to south).
const DECK := 1.9
const X0 := -1.3
const X1 := 1.3
const Z0 := -1.55
const Z1 := 1.45
## The little house on it, with a porch left along the south.
const WALL := 1.3
const CX := 1.12
const CZ0 := -1.45
const CZ1 := 0.5
const RIDGE := 0.72
## The ladder comes up the south edge, in front of the door.
const LADDER_X := 0.55
const STACK := Vector3(-2.4, 0, 2.2)
const FOOT := "treehouse_foot"

const LOOKING := 0
const MEASURING := 1
const PEGGED := 2
const TIMBER := 3
const BEAMS := 4
const FLOOR := 5
const FRAME := 6
const DONE := 7

var way_up: Interactable
var room: RoomRegion
var _round: Round
var _ear: MeshInstance3D
var _posts: StaticBody3D
var _stack: StaticBody3D
var _ladder: StaticBody3D


func _init() -> void:
	who = "amos"
	friend = "Mr. Amos"


func prepare(region: Region) -> void:
	if region.region_id != "valley":
		return
	var here := site(region, "Treehouse", OAK)
	# The trunk, and the spread of its roots, are always in the way.
	MeshKit.solid(region, Vector3(1.1, 1.6, 1.15), OAK + Vector3(0, 0.8, -0.08))
	region.add_anchor(FOOT, OAK + Vector3(LADDER_X, 0, Z1 + 1.15), PI)
	# What is built later stands on the walking ground as it was: small
	# things, each solid only once it is there.
	_posts = _solids(here, [[Vector3(X0 + 0.08, 0.95, Z1 - 0.07), Vector3(0.16, 1.9, 0.16)], [Vector3(X1 - 0.08, 0.95, Z1 - 0.07), Vector3(0.16, 1.9, 0.16)]])
	_ladder = _solids(here, [[Vector3(LADDER_X, 0.95, Z1 + 0.25), Vector3(0.5, 1.9, 0.5)]])
	_stack = _solids(here, [[STACK + Vector3(0, 0.4, 0), Vector3(1.8, 0.8, 0.72)]])


func _solids(parent: Node3D, boxes: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	for box: Array in boxes:
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = box[1]
		shape.shape = form
		shape.position = box[0]
		body.add_child(shape)
	parent.add_child(body)
	return body


func setup() -> void:
	var here: Node3D = sites.valley
	way_up = Interactable.create(here, Vector3(LADDER_X, 0, Z1 + 0.95), "Climb up to the treehouse", enter, 0.7, 1.7)
	way_up.name = "TreehouseLadder"
	way_up.icon = "door"
	way_up.reach = 1.9
	way_up.conditions = [{"day_at_least": 71}]
	# The ladder itself, and the porch it leads to: easy for a small finger.
	way_up.round_thing(Vector3(LADDER_X, 1.0, Z1 + 0.3), Vector2(0.6, 2.0))
	way_up.tap_box(Vector3(LADDER_X, DECK + 0.55, Z1 - 0.3), Vector3(1.5, 1.3, 1.1))
	_restore()


func stage(day: int) -> int:
	if day < 3:
		return LOOKING
	if day < 21:
		return MEASURING
	if day < 43:
		return PEGGED
	if day < 50:
		return TIMBER
	if day < 57:
		return BEAMS
	if day < 64:
		return FLOOR
	if day < 71:
		return FRAME
	return DONE


func open(day := -1) -> bool:
	return stage(Days.current_day if day < 0 else day) == DONE


## How it is dressed once it is finished: by the season, and by the snow.
func dress() -> String:
	if stage(Days.current_day) != DONE:
		return ""
	return "Winter" if wintry() else season()


func look(day: int) -> String:
	return "%d %s %s" % [stage(day), dress(), WorldState.has_fact("workshop.birdhouse")]


# --- His day --------------------------------------------------------------------

func habits() -> Array[String]:
	return ["measure", "pencil", "step_back"]


func weave(round: Round, day: int) -> void:
	_round = round
	if is_instance_valid(_ear):
		_ear.show()
	var route := round.route
	# The rule laid along the plank on his bench, the pencil put away, and a
	# pace back to see how it sits.
	route.append(_stop(10.26, -9.27, 4.4, 0.0, "measure", 2, 0))
	route.append(_stop(10.26, -9.27, 2.3, 0.0, "pencil", 2, 0))
	route.append(_stop(10.26, -9.27, 3.8, 0.0, "step_back", 2, 1))
	# Round the corner of the house to the oak, and back to the yard.
	var now := stage(day)
	var out := [[11.9, -6.9], [13.45, -7.0], [15.2, -6.3]]
	var legs := []
	for p: Array in out:
		legs.append([p[0], p[1], 0.05, 0.0, ""])
	if now <= PEGGED:
		var at := FROM_VILLAGE + Vector3(-0.95, 0, 0.7)
		if now != LOOKING:
			legs.append([at.x, at.z, 5.6, -0.936, "measure"])
			legs.append([at.x, at.z, 2.3, -0.936, "pencil"])
		legs.append([at.x, at.z, 5.0, -0.936, "step_back"])
	elif now < DONE:
		var at := FROM_VILLAGE + Vector3(STACK.x, 0, STACK.z - 0.75)
		legs.append([at.x, at.z, 5.0, PI, "measure"])
		legs.append([at.x, at.z, 2.3, PI, "pencil"])
		legs.append([at.x, at.z, 5.4, -0.94, "step_back"])
	else:
		var at := FROM_VILLAGE + Vector3(-1.6, 0, 2.4)
		legs.append([at.x, at.z, 6.0, -0.535, "step_back"])
	for i in range(out.size() - 1, -1, -1):
		legs.append([out[i][0], out[i][1], 0.05, 0.0, ""])
	for leg: Array in legs:
		route.append(_stop(leg[0], leg[1], leg[2], leg[3], leg[4], 5 if now == DONE else 3, 2))


func _stop(x: float, z: float, seconds: float, yaw: float, work: String, often: int, turn: int) -> Round.Stop:
	var stop := Round.Stop.new(x, z, seconds, yaw, work)
	stop.often = often
	stop.turn = turn
	return stop


## With Less motion he is found at the oak one morning in three.
func quiet_station(round: Round, day: int) -> int:
	if day % 3 != 0:
		return 0
	for i in round.route.size():
		if round.route[i].work == "step_back" and round.route[i].often > 2:
			return i
	return 0


func _at_oak(round: Round) -> bool:
	return round.route[round.station].often > 2


func perform(round: Round, habit: String, duration: float, amount: float) -> void:
	var model := round.model
	var t := round.elapsed
	_wear_pencil(model)
	match habit:
		"measure":
			var rule := tool(round, "rule", _make_rule)
			var oak := _at_oak(round)
			var low := oak and stage(Days.current_day) > PEGGED
			Habits.measure(model, rule, t if oak and not low else minf(t, 2.3), amount, 0.74 if low else (1.14 if oak else 0.93), 0.56 if low else 0.5)
			_ear.hide()
			var pencil := tool(round, "pencil", _make_pencil)
			pencil.position = rule.position + Vector3(0.2, 0.03, 0.02)
			pencil.rotation = Vector3(-0.4, 0, 0.3)
			model.set_expression("thinking")
		"pencil":
			var lift := sin(clampf(t / duration, 0.0, 1.0) * PI)
			var rising := t < duration * 0.5
			var hand := Habits.tuck(model, lift, amount)
			var pencil := tool(round, "pencil", _make_pencil)
			pencil.visible = rising and lift < 0.93
			pencil.position = hand + Vector3(0.0, 0.05, -0.03)
			pencil.rotation = Vector3(-0.3 - lift, 0, 0)
			_ear.visible = not pencil.visible
		"step_back":
			var back := Vector3(sin(round.actor.rotation.y), 0, cos(round.actor.rotation.y))
			round.actor.global_position = round.route[round.station].at + back * 0.42 * amount
			Habits.step_back(model, t, amount)
			model.set_expression("gentle" if fposmod(t, 4.0) > 2.0 else "thinking")


func put_down() -> void:
	super.put_down()
	if is_instance_valid(_ear):
		_ear.show()
	if _round and is_instance_valid(_round.model):
		_round.model.set_expression("smile")


func gaze(at: Round, habit: String) -> Variant:
	match habit:
		"measure":
			return Vector3(0, 0.9, -0.6)
		"step_back":
			return Vector3(0, 2.6, -2.4) if _at_oak(at) else Vector3(0, 0.9, -1.1)
	return null


## A carpenter's pencil lives behind his right ear.
func _wear_pencil(model: CharacterModel) -> void:
	if is_instance_valid(_ear):
		return
	var art := Art.new()
	_pencil(art)
	_ear = art.finish(model._head, "EarPencil")
	_ear.position = Vector3(0.172, 0.168, -0.012)
	_ear.rotation = Vector3(-0.22, 0, 0)
	_ear.add_to_group(DrawAhead.GROUP)


func _pencil(art: Art) -> void:
	art.stick(Vector3(0, 0, 0.07), Vector3(0, 0, -0.06), 0.0085, Art.GOLD, 1.0, 0.0, 6)
	art.stick(Vector3(0, 0, -0.06), Vector3(0, 0, -0.085), 0.0085, Art.TIMBER_PALE, 0.25, 0.0, 6)
	art.stick(Vector3(0, 0, 0.07), Vector3(0, 0, 0.08), 0.009, Art.RED, 1.0, 0.0, 6)


func _make_pencil(holder: Node3D) -> void:
	var art := Art.new()
	_pencil(art)
	art.finish(holder, "Pencil")


func _make_rule(holder: Node3D) -> void:
	var art := Art.new()
	art.box(Vector3.ZERO, Vector3(0.56, 0.036, 0.012), Art.TIMBER_PALE)
	for k in 9:
		art.box(Vector3(-0.24 + k * 0.06, 0.008, 0.007), Vector3(0.005, 0.02 if k % 2 else 0.03, 0.003), Art.COAL)
	art.ball(Vector3(0, 0, 0.007), 0.013, Art.GOLD, Vector3(1, 1, 0.4), 0.0, Basis.IDENTITY, 6)
	art.finish(holder, "Rule")


# --- What he remembers -----------------------------------------------------------

func memories() -> Array[String]:
	var keys: Array[String] = []
	if open() and WorldState.has_fact("workshop.birdhouse"):
		keys.append("amos.birdhouse")
	return keys


func words(key: String) -> String:
	if key == "amos.birdhouse":
		return tr("The birdhouse we built gave me an idea. Look up under the roof of the treehouse!")
	return ""


# --- Going up ---------------------------------------------------------------------

func enter() -> void:
	if not open():
		return
	_build_room()
	world.move_player_to_anchor(room.region_id + "_arrive")
	SaveService.autosave()


## The inside is made when the ladder is climbed, and put away after.
func _build_room() -> void:
	if is_instance_valid(room):
		return
	room = Room.new()
	room.region_id = Room.ID
	room.display_name = tr("The Treehouse")
	room.position = Room.PLACE
	room.ground = world.visits.ground
	room.dress = dress()
	room.birdhouse = WorldState.has_fact("workshop.birdhouse")
	world.add_child(room)
	NavigationServer3D.map_force_update(world.visits.ground)
	world.regions[room.region_id] = room
	room.way_out.triggered.connect(func() -> void:
		SaveService.autosave.call_deferred()
		_put_away.call_deferred())


func _put_away() -> void:
	if not is_instance_valid(room) or Room.holds(world.player.global_position):
		return
	world.regions.erase(room.region_id)
	room.queue_free()
	room = null


## A garden saved up in the treehouse opens up there again.
func _restore() -> void:
	var saved: Dictionary = SaveService.loaded_player
	if not saved.has("position") or not open():
		return
	var p: Array = saved["position"]
	var here := Vector3(p[0], p[1], p[2])
	if not Room.holds(here):
		return
	_build_room()
	world.player.teleport(here, float(saved.get("facing", 0.0)))
	world.settle()
	world.rig.arrive(null)


# --- The oak and what is built in it -------------------------------------------------

## The middle of the trunk and how thick it is, `y` metres up: it leans a
## little to the north as it climbs.
static func trunk(y: float) -> Vector2:
	var table := [[0.0, 0.0, 0.7], [0.75, -0.03, 0.57], [1.45, -0.2, 0.47], [2.15, -0.31, 0.42], [2.85, -0.39, 0.34], [3.6, -0.44, 0.3]]
	for i in table.size() - 1:
		if y <= table[i + 1][0]:
			var t := clampf(inverse_lerp(table[i][0], table[i + 1][0], y), 0.0, 1.0)
			return Vector2(lerpf(table[i][1], table[i + 1][1], t), lerpf(table[i][2], table[i + 1][2], t))
	return Vector2(-0.44, 0.3)


func draw(day: int) -> void:
	var now := stage(day)
	var art := Art.new()
	art.seeded(41)
	if now >= MEASURING and now <= PEGGED:
		_measured(art)
	if now >= PEGGED and now <= FRAME:
		_pegged(art, now)
	if now >= TIMBER and now <= FRAME:
		_timber(art, now)
	if now >= BEAMS:
		_beams(art, now)
	if now >= FLOOR:
		_floor(art)
		_ladder_up(art)
	if now == FRAME:
		_frame(art)
	if now == DONE:
		_rail(art)
		_house(art)
		_dressing(art, dress())
	if not art.is_empty():
		show(art, "valley", "TreehouseWork", 90.0)
	_posts.collision_layer = MeshKit.LAYER_OBSTACLE if now >= BEAMS else 0
	_ladder.collision_layer = MeshKit.LAYER_OBSTACLE if now >= FLOOR else 0
	_stack.collision_layer = MeshKit.LAYER_OBSTACLE if now >= TIMBER and now <= FRAME else 0
	if is_instance_valid(room) and room.dress != dress() and not Room.holds(world.player.global_position):
		_put_away()


## A knotted string round the trunk, and a chalk cross where the floor will be.
func _measured(art: Art) -> void:
	var at := trunk(1.2)
	var last := Vector3.ZERO
	for i in 13:
		var a := i * TAU / 12.0
		var p := Vector3(sin(a) * (at.y + 0.02), 1.2 + 0.02 * sin(a * 2.0), at.x + cos(a) * (at.y + 0.02))
		if i > 0:
			art.stick(last, p, 0.008, Art.TWINE, 1.0, 0.0, 4)
		last = p
	var knot := Vector3(0.0, 1.2, at.x + at.y + 0.03)
	art.ball(knot, 0.022, Art.TWINE, Vector3.ONE, 0.0, Basis.IDENTITY, 5)
	art.stick(knot, knot + Vector3(0.06, -0.24, 0.02), 0.007, Art.TWINE, 1.0, 0.0, 4)
	art.box(knot + Vector3(0.065, -0.27, 0.02), Vector3(0.05, 0.07, 0.008), Art.CREAM, Basis(Vector3.BACK, 0.2))
	var mark := trunk(DECK)
	var bark := Vector3(-0.12, DECK, mark.x + mark.y + 0.005)
	for turn: float in [-0.7, 0.7]:
		art.box(bark, Vector3(0.02, 0.15, 0.012), Art.CHALK, Basis(Vector3.BACK, turn))


## Pegs at the four corners of the floor, and the drawing on its board.
func _pegged(art: Art, now: int) -> void:
	if now <= TIMBER:
		for x: float in [X0, X1]:
			for z: float in [Z0, Z1]:
				var foot := Vector3(x, 0, z)
				art.stick(foot, foot + Vector3(0.02, 0.3, 0), 0.022, Art.TIMBER_PALE, 0.8, 0.6, 5)
				art.box(foot + Vector3(0.03, 0.24, 0.02), Vector3(0.07, 0.05, 0.006), Art.RED, Basis(Vector3.BACK, 0.3))
				# A hand's length of line still tied to each.
				var inward := Vector3(-signf(x), 0, -signf(z)).normalized()
				art.rope(foot + Vector3(0.01, 0.27, 0), foot + Vector3(0.01, 0.04, 0) + inward * 0.34, 0.03, 0.006, Art.TWINE)
	# The drawing: a little house among leaves, pinned to a board on a stake.
	var board := Vector3(-1.35, 0, 1.95)
	var lean := Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -0.16)
	art.stick(board, board + lean * Vector3(0, 0.95, 0), 0.022, Art.TIMBER_OLD, 1.0, 0.5, 5)
	var face := board + lean * Vector3(0, 0.82, 0.03)
	art.box(face, Vector3(0.42, 0.34, 0.02), Art.TIMBER, lean, 0.4)
	art.box(face + lean * Vector3(0, 0, 0.012), Vector3(0.36, 0.28, 0.006), Art.CREAM, lean)
	for line: Array in [[-0.08, -0.07, 0.08, -0.07], [-0.08, -0.07, -0.08, 0.03], [0.08, -0.07, 0.08, 0.03], [-0.1, 0.03, 0.0, 0.1], [0.1, 0.03, 0.0, 0.1], [-0.1, 0.03, 0.1, 0.03], [0.0, -0.12, 0.0, -0.07]]:
		var a := face + lean * Vector3(line[0], line[1], 0.017)
		var b := face + lean * Vector3(line[2], line[3], 0.017)
		art.stick(a, b, 0.004, Art.COAL, 1.0, 0.0, 4)
	for k in 4:
		art.ball(face + lean * Vector3(-0.12 + k * 0.08, 0.1 + 0.02 * (k % 2), 0.017), 0.022, Art.PINE_LIGHT, Vector3(1, 1, 0.2), 0.0, lean, 5)


## Sawn boards and beams stacked on bearers, fewer each week as they go up,
## and the trestles he cuts on.
func _timber(art: Art, now: int) -> void:
	var o := STACK
	for e: float in [-0.55, 0.55]:
		art.box(o + Vector3(e, 0.05, 0), Vector3(0.1, 0.1, 0.7), Art.TIMBER_OLD, Basis.IDENTITY, 0.6)
	var layers: int = {TIMBER: 5, BEAMS: 4, FLOOR: 2, FRAME: 1}[now]
	for layer in layers:
		var y := 0.1 + layer * 0.075 + 0.0375
		var boards := 4 if layer < 2 else 5
		var top := layer == layers - 1
		for k in boards:
			if layer < 2:
				# Beams and joists underneath.
				art.box(o + Vector3(art.rand(-0.04, 0.04), y, -0.24 + k * 0.16), Vector3(1.7, 0.07, 0.11), Art.TIMBER if k % 2 else Art.TIMBER_PALE, Basis.IDENTITY, 0.8 if top else 0.0)
			else:
				art.box(o + Vector3(art.rand(-0.06, 0.06), y, -0.27 + k * 0.135), Vector3(1.62, 0.035, 0.125), Art.TIMBER_PALE if (k + layer) % 2 else Art.TIMBER, Basis(Vector3.UP, art.rand(-0.02, 0.02)), 0.8 if top else 0.0)
	if now >= BEAMS:
		# Sawdust, and an offcut or two.
		for k in 9:
			art.ball(o + Vector3(art.rand(-0.7, 0.7), 0.012, -0.55 + art.rand(-0.12, 0.1)), art.rand(0.03, 0.06), Art.TIMBER_PALE, Vector3(1.0, 0.18, 1.0), 0.6, Basis.IDENTITY, 5)
		art.box(o + Vector3(0.95, 0.04, -0.5), Vector3(0.26, 0.07, 0.11), Art.TIMBER, Basis(Vector3.UP, 0.5), 0.7)
		art.box(o + Vector3(-1.0, 0.04, -0.46), Vector3(0.2, 0.035, 0.125), Art.TIMBER_PALE, Basis(Vector3.UP, -0.3), 0.7)


## Two beams bolted either side of the trunk, braced back to it, and a post
## under each corner of the porch.
func _beams(art: Art, now: int) -> void:
	var fresh := Art.TIMBER if now < DONE else Art.TIMBER.lerp(Art.TIMBER_OLD, 0.25)
	for z: float in [-0.82, 0.2]:
		art.beam(Vector3(X0, DECK - 0.2, z), Vector3(X1, DECK - 0.2, z), 0.12, 0.16, fresh, 0.0, PI / 2.0)
		# A coach bolt where each crosses the trunk.
		art.ball(Vector3(0, DECK - 0.2, z + signf(z + 0.3) * 0.07), 0.028, Art.COAL, Vector3(1, 1, 0.5), 0.0, Basis.IDENTITY, 6)
		for s: float in [-1.0, 1.0]:
			var low := trunk(0.95)
			var foot := Vector3(s * low.y * 0.78, 0.95, clampf(z, low.x - low.y * 0.62, low.x + low.y * 0.62))
			art.beam(Vector3(s * 1.12, DECK - 0.28, z), foot, 0.09, 0.09, fresh)
	for s: float in [-1.0, 1.0]:
		var x := s * (X1 - 0.08)
		var top := DECK + 0.64 if now >= DONE else DECK - 0.04
		art.box(Vector3(x, top / 2.0, Z1 - 0.07), Vector3(0.11, top, 0.11), fresh, Basis.IDENTITY, 0.9)
		art.beam(Vector3(x, DECK - 0.62, Z1 - 0.07), Vector3(x - s * 0.5, DECK - 0.13, Z1 - 0.07), 0.07, 0.07, fresh)
		# A flat stone under each post keeps its foot dry.
		art.stone(Vector3(x, 0.0, Z1 - 0.07), 0.16, Vector3(1.0, 0.35, 1.0), 0.4)
	if now == BEAMS:
		# The first two joists laid across, to try the span.
		for x: float in [-0.6, 0.6]:
			art.beam(Vector3(x, DECK - 0.07, Z0), Vector3(x, DECK - 0.07, Z1), 0.07, 0.1, Art.TIMBER_PALE, 0.8)
		# And a plank propped from the ground to climb by.
		art.plank(Vector3(LADDER_X, 0.02, Z1 + 1.1), Vector3(LADDER_X, DECK - 0.12, 0.26), 0.2, 0.04, Art.TIMBER, 0.5)
		for k in 5:
			var up := Vector3(LADDER_X, 0.02, Z1 + 1.1).lerp(Vector3(LADDER_X, DECK - 0.12, 0.26), (k + 1.0) / 6.5)
			art.box(up + Vector3(0, 0.03, 0), Vector3(0.2, 0.02, 0.03), Art.TIMBER_OLD, Basis(Vector3.RIGHT, 0.75))


func _floor(art: Art) -> void:
	for x: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
		art.beam(Vector3(x, DECK - 0.085, Z0 + 0.02), Vector3(x, DECK - 0.085, Z1 - 0.02), 0.07, 0.1, Art.TIMBER)
	var boards := 20
	var width := (Z1 - Z0) / boards
	for k in boards:
		var z := Z0 + (k + 0.5) * width
		var tone: Color = [Art.TIMBER_PALE, Art.TIMBER, Art.TIMBER_PALE.darkened(0.06)][(k * 7) % 3]
		art.box(Vector3(art.rand(-0.015, 0.015), DECK - 0.0175, z), Vector3(X1 - X0 + 0.06, 0.035, width - 0.012), tone, Basis.IDENTITY, 0.9)
	# A board on edge round the rim.
	art.box(Vector3(0, DECK - 0.08, Z0 - 0.015), Vector3(X1 - X0 + 0.09, 0.15, 0.03), Art.TIMBER)
	art.box(Vector3(0, DECK - 0.08, Z1 + 0.015), Vector3(X1 - X0 + 0.09, 0.15, 0.03), Art.TIMBER)
	for s: float in [-1.0, 1.0]:
		art.box(Vector3(s * (X1 + 0.03), DECK - 0.08, (Z0 + Z1) / 2.0), Vector3(0.03, 0.15, Z1 - Z0), Art.TIMBER)


func _ladder_up(art: Art) -> void:
	var foot := Vector3(LADDER_X, 0, Z1 + 0.5)
	var head := Vector3(LADDER_X, DECK + 0.56, Z1 - 0.07)
	for s: float in [-1.0, 1.0]:
		art.beam(foot + Vector3(s * 0.2, 0, 0), head + Vector3(s * 0.2, 0, 0), 0.055, 0.075, Art.TIMBER, 0.3)
	var rungs := 7
	for k in rungs:
		var t := (k + 0.7) / (rungs + 2.2)
		art.stick(foot.lerp(head, t) + Vector3(-0.22, 0, 0), foot.lerp(head, t) + Vector3(0.22, 0, 0), 0.022, Art.TIMBER_PALE, 1.0, 0.6, 6)


## The bones of the house: studs, plates and rafters, with nothing on them yet.
func _frame(art: Art) -> void:
	var eave := DECK + WALL
	var mid := (CZ0 + CZ1) / 2.0
	for x: float in [-CX, CX]:
		for z: float in [CZ0, mid, CZ1]:
			art.box(Vector3(x, DECK + WALL / 2.0, z), Vector3(0.07, WALL, 0.07), Art.TIMBER_PALE)
		art.beam(Vector3(x, eave, CZ0), Vector3(x, eave, CZ1), 0.07, 0.07, Art.TIMBER_PALE, 0.8)
		art.beam(Vector3(x, DECK + 0.1, CZ0), Vector3(x, DECK + 1.2, mid), 0.045, 0.045, Art.TIMBER)
	for z: float in [CZ0, CZ1]:
		art.beam(Vector3(-CX, eave, z), Vector3(CX, eave, z), 0.07, 0.07, Art.TIMBER_PALE, 0.8, PI / 2.0)
		for x: float in [-0.25, 0.25, 0.85] if z == CZ1 else [-0.4, 0.4]:
			art.box(Vector3(x, DECK + WALL / 2.0, z), Vector3(0.06, WALL, 0.06), Art.TIMBER_PALE)
	# The door's head, and the window's sill and head.
	art.box(Vector3(0.55, DECK + 1.07, CZ1), Vector3(0.6, 0.06, 0.06), Art.TIMBER_PALE)
	for y: float in [0.5, 1.02]:
		art.box(Vector3(-0.56, DECK + y, CZ1), Vector3(0.62, 0.05, 0.06), Art.TIMBER_PALE)
	for k in 5:
		var x := -CX + k * CX / 2.0
		for s: float in [-1.0, 1.0]:
			art.beam(Vector3(x, eave, mid + s * (CZ1 - mid + 0.16)), Vector3(x, eave + RIDGE, mid), 0.05, 0.08, Art.TIMBER_PALE, 0.8)
	art.beam(Vector3(-CX - 0.1, eave + RIDGE, mid), Vector3(CX + 0.1, eave + RIDGE, mid), 0.06, 0.1, Art.TIMBER, 0.9, PI / 2.0)
	# His trestle is up on the floor now, with a board across it.
	for s: float in [-1.0, 1.0]:
		art.beam(Vector3(-0.5 + s * 0.2, DECK, 1.0), Vector3(-0.5 + s * 0.08, DECK + 0.4, 1.0), 0.04, 0.04, Art.TIMBER_OLD)
		art.beam(Vector3(-0.5 + s * 0.2, DECK, 0.78), Vector3(-0.5 + s * 0.08, DECK + 0.4, 0.78), 0.04, 0.04, Art.TIMBER_OLD)
	art.box(Vector3(-0.5, DECK + 0.42, 0.89), Vector3(0.2, 0.04, 0.5), Art.TIMBER_OLD)


## The rail round the porch, open where the ladder comes up.
func _rail(art: Art) -> void:
	var top := DECK + 0.6
	var gap := [LADDER_X - 0.27, LADDER_X + 0.27]
	var z := Z1 - 0.07
	for x: float in gap:
		art.box(Vector3(x, DECK + 0.32, z), Vector3(0.07, 0.64, 0.07), Art.TIMBER, Basis.IDENTITY, 0.9)
	for run: Array in [[X0 + 0.08, gap[0]], [gap[1], X1 - 0.08]]:
		art.beam(Vector3(run[0], top, z), Vector3(run[1], top, z), 0.06, 0.05, Art.TIMBER, 0.9, PI / 2.0)
		var n := int((run[1] - run[0]) / 0.17)
		for k in n:
			var x: float = lerpf(run[0], run[1], (k + 0.5) / n)
			art.stick(Vector3(x, DECK, z), Vector3(x, top, z), 0.016, Art.TIMBER_PALE, 1.0, 0.0, 5)
	for s: float in [-1.0, 1.0]:
		var x := s * (X1 - 0.08)
		art.beam(Vector3(x, top, CZ1), Vector3(x, top, z), 0.06, 0.05, Art.TIMBER, 0.9)
		for k in 4:
			var at := lerpf(CZ1, z, (k + 0.6) / 4.6)
			art.stick(Vector3(x, DECK, at), Vector3(x, top, at), 0.016, Art.TIMBER_PALE, 1.0, 0.0, 5)


## Board walls, a door that stands open, a window with shutters, and a
## shingled roof the boughs come up through.
func _house(art: Art) -> void:
	var eave := DECK + WALL
	var mid := (CZ0 + CZ1) / 2.0
	var tones := [Art.TIMBER, Art.TIMBER.darkened(0.07), Art.TIMBER_PALE.darkened(0.08)]
	# The walls, board by board, with gaps for door and window on the south.
	var across := int(2.0 * CX / 0.16)
	for k in across:
		var x := -CX + (k + 0.5) * 2.0 * CX / across
		var tone: Color = tones[(k * 5) % 3]
		art.box(Vector3(x, DECK + WALL / 2.0, CZ0), Vector3(0.152, WALL, 0.035), tone)
		if x > 0.25 and x < 0.85:
			art.box(Vector3(x, DECK + 1.19, CZ1), Vector3(0.152, 0.22, 0.035), tone)
		elif x > -0.85 and x < -0.28:
			art.box(Vector3(x, DECK + 0.25, CZ1), Vector3(0.152, 0.5, 0.035), tone)
			art.box(Vector3(x, DECK + 1.16, CZ1), Vector3(0.152, 0.28, 0.035), tone)
		else:
			art.box(Vector3(x, DECK + WALL / 2.0, CZ1), Vector3(0.152, WALL, 0.035), tone)
	var along := int((CZ1 - CZ0) / 0.16)
	for k in along:
		var z := CZ0 + (k + 0.5) * (CZ1 - CZ0) / along
		for s: float in [-1.0, 1.0]:
			art.box(Vector3(s * CX, DECK + WALL / 2.0, z), Vector3(0.035, WALL, 0.152), tones[(k * 5 + int(s)) % 3])
	for x: float in [-CX, CX]:
		for z: float in [CZ0, CZ1]:
			art.box(Vector3(x, DECK + WALL / 2.0, z), Vector3(0.09, WALL + 0.02, 0.09), Art.WOOD)
		# The gable above each end wall, in shorter and shorter boards.
		for k in 5:
			var half := (CZ1 - mid) * (1.0 - (k + 0.5) / 5.0)
			art.box(Vector3(x, eave + (k + 0.5) * RIDGE / 5.0, mid), Vector3(0.035, RIDGE / 5.0 + 0.004, half * 2.0), tones[k % 3])
	# The dark of the room behind door and window.
	art.box(Vector3(0.55, DECK + 0.54, CZ1 - 0.05), Vector3(0.6, 1.08, 0.02), Art.COAL.lightened(0.08))
	art.box(Vector3(-0.565, DECK + 0.76, CZ1 - 0.05), Vector3(0.57, 0.52, 0.02), Art.COAL.lightened(0.16))
	# Door frame, and the door swung back against the wall.
	for x: float in [0.23, 0.87]:
		art.box(Vector3(x, DECK + 0.55, CZ1 + 0.02), Vector3(0.06, 1.1, 0.05), Art.WOOD)
	art.box(Vector3(0.55, DECK + 1.11, CZ1 + 0.02), Vector3(0.7, 0.06, 0.05), Art.WOOD)
	var hinge := Vector3(0.9, DECK + 0.54, CZ1 + 0.05)
	var swing := Basis(Vector3.UP, -1.9)
	art.box(hinge + swing * Vector3(-0.29, 0, 0), Vector3(0.58, 1.04, 0.035), Art.BLUE.darkened(0.12), swing)
	for y: float in [-0.34, 0.34]:
		art.box(hinge + swing * Vector3(-0.29, y, 0.022), Vector3(0.56, 0.07, 0.012), Art.BLUE.darkened(0.3), swing)
	art.ball(hinge + swing * Vector3(-0.5, 0, 0.04), 0.025, Art.GOLD, Vector3.ONE, 0.0, Basis.IDENTITY, 6)
	# Window: frame, a cross of glazing bars, two shutters and a sill.
	var pane := Vector3(-0.565, DECK + 0.76, CZ1 + 0.02)
	art.box(pane + Vector3(0, 0.29, 0), Vector3(0.66, 0.055, 0.05), Art.WOOD)
	art.box(pane + Vector3(0, -0.29, 0.02), Vector3(0.7, 0.05, 0.1), Art.WOOD, Basis.IDENTITY, 0.8)
	for s: float in [-1.0, 1.0]:
		art.box(pane + Vector3(s * 0.3, 0, 0), Vector3(0.05, 0.56, 0.05), Art.WOOD)
		art.box(pane + Vector3(s * 0.46, 0, 0.012), Vector3(0.24, 0.54, 0.025), Art.RED.darkened(0.08))
		art.box(pane + Vector3(s * 0.46, 0, 0.027), Vector3(0.18, 0.05, 0.01), Art.DEEP_RED)
	art.box(pane, Vector3(0.025, 0.54, 0.03), Art.CREAM)
	art.box(pane, Vector3(0.56, 0.025, 0.03), Art.CREAM)
	# The roof: boards under shingles, a ridge board and barge boards.
	var over := 0.2
	for s: float in [-1.0, 1.0]:
		var low := Vector3(0, eave - over * RIDGE / (CZ1 - mid), mid + s * (CZ1 - mid + over))
		var high := Vector3(0, eave + RIDGE, mid)
		var slope := high - low
		art.box((low + high) / 2.0 - Vector3(0, 0.03, 0), Vector3(2.0 * CX + 0.36, 0.03, slope.length()), Art.WOOD_DARK, Basis(Vector3.RIGHT, atan2(slope.y, -s * absf(slope.z)) if s > 0 else -atan2(slope.y, absf(slope.z))))
		art.shingles(low, slope, Vector3.RIGHT, 2.0 * CX + 0.4, 6)
		for x: float in [-CX - 0.18, CX + 0.18]:
			art.beam(low + Vector3(x, 0, 0), high + Vector3(x, 0, 0), 0.03, 0.11, Art.WOOD, 0.6)
	art.beam(Vector3(-CX - 0.2, eave + RIDGE + 0.035, mid), Vector3(CX + 0.2, eave + RIDGE + 0.035, mid), 0.09, 0.07, Art.SHINGLE_DARK, 0.9, PI / 2.0)
	# A beam out of the east gable, a rope over it, and a bucket for hauling
	# up apples and treasures.
	var arm := Vector3(CX, eave + RIDGE - 0.12, mid)
	art.beam(arm, arm + Vector3(0.62, 0, 0), 0.06, 0.07, Art.WOOD, 0.8, PI / 2.0)
	art.stick(arm + Vector3(0.5, -0.07, -0.03), arm + Vector3(0.5, -0.07, 0.03), 0.045, Art.TIMBER_OLD, 1.0, 0.0, 8)
	var hook := arm + Vector3(0.5, -0.1, 0)
	art.stick(hook, Vector3(hook.x, 1.02, hook.z), 0.01, Art.ROPE, 1.0, 0.0, 4)
	art.stick(Vector3(hook.x, 0.72, hook.z), Vector3(hook.x, 0.92, hook.z), 0.11, Art.TIMBER, 1.2, 0.0, 9)
	art.stick(Vector3(hook.x, 0.85, hook.z), Vector3(hook.x, 0.88, hook.z), 0.135, Art.COAL, 1.0, 0.0, 9)
	for s: float in [-1.0, 1.0]:
		art.stick(Vector3(hook.x + s * 0.12, 0.92, hook.z), Vector3(hook.x, 1.02, hook.z), 0.006, Art.ROPE, 1.0, 0.0, 4)
	# A pennant on the west gable.
	var staff := Vector3(-CX - 0.05, eave + RIDGE, mid)
	art.stick(staff, staff + Vector3(0, 0.62, 0), 0.014, Art.TIMBER_PALE, 1.0, 0.0, 5)
	for k in 4:
		art.box(staff + Vector3(-0.05 - k * 0.075, 0.54 - k * 0.006, 0), Vector3(0.075, 0.15 - k * 0.036, 0.008), Art.GOLD if k % 2 else Art.RED)
	# What the children have left about: a red cap on a rail post, a gold
	# ribbon tied to the rail, and a wooden sword against the wall.
	art.ball(Vector3(X0 + 0.08, DECK + 0.67, Z1 - 0.07), 0.075, Art.RED, Vector3(1.0, 0.7, 1.0), 0.0, Basis.IDENTITY, 8)
	art.box(Vector3(X0 + 0.08, DECK + 0.65, Z1 + 0.0), Vector3(0.1, 0.014, 0.07), Art.DEEP_RED)
	art.bow(Vector3(X1 - 0.08, DECK + 0.6, 1.0), 0.13, Basis(Vector3.UP, PI / 2.0), Art.GOLD)
	art.beam(Vector3(-0.98, DECK, CZ1 + 0.1), Vector3(-1.02, DECK + 0.52, CZ1 + 0.04), 0.035, 0.012, Art.TIMBER_PALE)
	art.box(Vector3(-0.99, DECK + 0.12, CZ1 + 0.09), Vector3(0.12, 0.025, 0.02), Art.TIMBER_OLD)


## What the season adds once it is lived in.
func _dressing(art: Art, season_now: String) -> void:
	var eave := DECK + WALL
	var sill := Vector3(-0.565, DECK + 0.43, CZ1 + 0.1)
	# A box under the window all year; what grows in it changes.
	art.box(sill, Vector3(0.62, 0.1, 0.13), Art.TIMBER_OLD, Basis.IDENTITY, 0.8)
	match season_now:
		"Winter":
			for k in 4:
				art.ball(sill + Vector3(-0.22 + k * 0.15, 0.09, 0), 0.07, Art.PINE, Vector3(1.0, 0.8, 1.0), 0.8, Basis.IDENTITY, 6)
			art.ball(sill + Vector3(-0.07, 0.13, 0.03), 0.022, Art.RED, Vector3.ONE, 0.0, Basis.IDENTITY, 5)
			art.ball(sill + Vector3(0.1, 0.12, 0.04), 0.022, Art.RED, Vector3.ONE, 0.0, Basis.IDENTITY, 5)
			# Quilts airing over the rail, for wrapping up in.
			_quilt(art, Vector3(-0.5, DECK + 0.6, Z1 - 0.07), Art.QUILT_BLUE, Art.CREAM)
			_quilt(art, Vector3(1.05, DECK + 0.6, Z1 - 0.07), Art.QUILT_RED, Art.GOLD)
			art.wreath(Vector3(0.55, DECK + 1.3, CZ1 + 0.06), 0.15)
			_nest(art, eave, true)
		"Autumn":
			for k in 4:
				art.daisy(sill + Vector3(-0.22 + k * 0.15, 0.04, 0), 0.12, Art.PETAL["orange" if k % 2 else "gold"], Art.SEED, 0.05)
			# Leaves come down on the porch, and somebody has been collecting acorns.
			for k in 9:
				art.box(Vector3(art.rand(X0 + 0.2, X1 - 0.2), DECK + 0.006, art.rand(CZ1 + 0.12, Z1 - 0.15)), Vector3(0.07, 0.006, 0.05), [Art.RUSSET, Art.GOLD, Art.CARROT][k % 3], Basis(Vector3.UP, art.rand(0, 3.0)))
			art.stick(Vector3(-1.0, DECK, 1.1), Vector3(-1.0, DECK + 0.11, 1.1), 0.1, Art.TIMBER_PALE, 1.15, 0.0, 8)
			for k in 5:
				art.ball(Vector3(-1.0 + cos(k * 1.3) * 0.045, DECK + 0.13, 1.1 + sin(k * 1.3) * 0.045), 0.028, Art.SEED, Vector3(1.0, 1.25, 1.0), 0.0, Basis.IDENTITY, 5)
			_nest(art, eave, false)
		_:
			var summer := season_now == "Summer"
			for k in 4:
				art.daisy(sill + Vector3(-0.22 + k * 0.15, 0.04, 0), 0.14 if summer else 0.1, Art.PETAL[["pink", "white", "blue", "gold"][k]], Art.GOLD if k != 3 else Art.SEED, 0.05)
			_nest(art, eave, false)
			if summer:
				# A kite hung up by its bridle between flights.
				var kite := Vector3(-CX - 0.03, DECK + 0.78, -0.3)
				art.box(kite, Vector3(0.012, 0.42, 0.3), Art.RED, Basis(Vector3.RIGHT, PI / 4.0))
				art.box(kite - Vector3(0.008, 0, 0), Vector3(0.012, 0.2, 0.14), Art.GOLD, Basis(Vector3.RIGHT, PI / 4.0))
				art.rope(kite + Vector3(0, -0.28, 0), kite + Vector3(0, -0.62, 0.16), 0.05, 0.006, Art.TWINE)
				art.bow(kite + Vector3(-0.01, -0.44, 0.06), 0.07, Basis(Vector3.UP, -PI / 2.0), Art.BLUE)


func _quilt(art: Art, over: Vector3, cloth: Color, patch: Color) -> void:
	# Patchwork squares, a darker binding, and one corner hanging lower.
	var squares := [cloth, patch, cloth.lightened(0.28), patch.darkened(0.12)]
	for side: float in [-1.0, 1.0]:
		var drop := 0.44 if side > 0 else 0.3
		art.box(over + Vector3(0, -drop / 2.0, side * 0.04), Vector3(0.5, drop, 0.02), cloth.darkened(0.2), Basis.IDENTITY, 0.3)
		var rows := int(drop / 0.1)
		for k in rows * 5:
			var col := k % 5
			var row := k / 5
			art.box(over + Vector3(-0.19 + col * 0.095, -0.065 - row * 0.097, side * 0.052), Vector3(0.085, 0.087, 0.008), squares[(col + row * 2) % 4])
	art.box(over + Vector3(0, 0.025, 0), Vector3(0.5, 0.035, 0.11), cloth.darkened(0.2), Basis.IDENTITY, 0.8)


## An open-fronted box under the south eave, the way the birdhouse taught
## him. In winter a robin sits out the snow in it.
func _nest(art: Art, eave: float, winter: bool) -> void:
	var at := Vector3(-CX + 0.28, eave - 0.2, CZ1 + 0.11)
	art.box(at + Vector3(0, -0.08, 0), Vector3(0.24, 0.02, 0.18), Art.TIMBER_OLD)
	for s: float in [-1.0, 1.0]:
		art.box(at + Vector3(s * 0.12, 0, 0), Vector3(0.02, 0.17, 0.18), Art.TIMBER_OLD)
	art.box(at + Vector3(0, 0.09, 0.02), Vector3(0.3, 0.02, 0.24), Art.WOOD_DARK, Basis(Vector3.RIGHT, 0.25), 0.9)
	art.ball(at + Vector3(0, -0.045, 0.01), 0.085, Art.STRAW, Vector3(1.0, 0.5, 0.85), 0.0, Basis.IDENTITY, 7)
	for k in 5:
		art.stick(at + Vector3(-0.08 + k * 0.04, -0.05, 0.06), at + Vector3(-0.1 + k * 0.05, -0.02 - 0.01 * (k % 2), 0.1), 0.004, Art.DRY, 1.0, 0.0, 4)
	if winter:
		var bird := at + Vector3(0.01, 0.0, 0.02)
		art.ball(bird, 0.045, Art.WOOD, Vector3(1.0, 0.95, 1.15), 0.0, Basis.IDENTITY, 7)
		art.ball(bird + Vector3(0, -0.005, 0.022), 0.034, Art.CARROT.lerp(Art.RED, 0.4), Vector3(1.0, 0.95, 0.8), 0.0, Basis.IDENTITY, 6)
		art.ball(bird + Vector3(0, 0.035, 0.022), 0.028, Art.WOOD, Vector3.ONE, 0.0, Basis.IDENTITY, 6)
		art.stick(bird + Vector3(0, 0.035, 0.045), bird + Vector3(0, 0.03, 0.066), 0.006, Art.COAL, 0.2, 0.0, 4)
		for s: float in [-1.0, 1.0]:
			art.ball(bird + Vector3(s * 0.012, 0.043, 0.044), 0.005, Art.COAL, Vector3.ONE, 0.0, Basis.IDENTITY, 4)
