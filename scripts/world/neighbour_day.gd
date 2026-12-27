extends Node
## One short, local round per neighbour. Only the person already in the
## world goes to work. Invitations, visits, the Sunday gathering, gifts and
## conversations all take precedence. Never move a tap-to-walk destination.

const Poses := preload("res://scripts/world/work_poses.gd")
const Tools := preload("res://scripts/world/work_props.gd")
const WATCH := preload("res://scripts/ui/watch_neighbour.gd")
const WalkHome := preload("res://scripts/world/walk_home.gd")

class Stop:
	var at: Vector3
	var seconds: float
	var yaw: float
	var work: String
	## A stop of the neighbour's own story (VillageStory) is made on one lap
	## in so many, and only while `free` allows.
	var often := 1
	var turn := 0
	var free := Callable()
	func _init(x: float, z: float, duration: float, facing: float, action := "") -> void:
		at = Vector3(x, 0, z)
		seconds = duration
		yaw = facing
		work = action
	func due(lap: int) -> bool:
		return (often <= 1 or lap % often == turn) and (free.is_null() or free.call())


# Two local errand routes on either side of the fountain, a pair of
# little market visitors and a walk to see the shop windows.
const STROLLS := [
	[Vector2(-3.37, 2.36), Vector2(-2.73, 0.62), Vector2(-3.32, -2.54)],
	[Vector2(3.21, -2.37), Vector2(2.52, -0.43), Vector2(3.19, 2.08)],
	[Vector2(-1.6, -3.1), Vector2(-1.12, -2.6), Vector2(1.58, -2.67)],
	[Vector2(-7.49, 1.33), Vector2(-8.37, -0.58), Vector2(-7.44, -3.16)],
	[Vector2(7.37, -2.79), Vector2(7.98, -0.95), Vector2(7.22, 0.51)],
]
const SHELTER := [
	Vector2(-3.90, 2.45), Vector2(3.9, -2.32), Vector2(-3.9, -2.57),
	Vector2(-3.90, 1.8), Vector2(3.9, 2.23),
]

var world: World
var actor: Node3D
var model: CharacterModel
var talk: Interactable
var who: String
var shopper := -1
var route: Array[Stop] = []
var station := 0
var lap := 0 # times round today
var elapsed := 0.0
var working := ""
var watching := false
## Another neighbour is sharing this movement. Dialogue and gifts still
## use the original actor, collider and tap target.
var visiting := false
## In the evening (VillageEvening): on the way home, and behind the own door.
var homeward: WalkHome
var gone := false
var _rain := false
var _special := false
var _arrived := true
var _wave_time := -1.0
var _greeted := false
var _tools := {}
var _prop: Node3D
var _drops: MultiMeshInstance3D
var _dough: MeshInstance3D
var _loaf: Node3D
var _view_yaw := 0.0
var _pace := 1.04


func attach(garden: World, person: Node3D, id: String, index := -1) -> void:
	world = garden
	actor = person
	who = id
	shopper = index
	name = "DailyRound"
	model = actor.model
	if who == "tobias":
		_dough = world.regions.village.dough
		_loaf = world.regions.village.fresh_bread
	if not who.is_empty():
		for child in actor.get_children():
			if child is Interactable and not child.gift_name.is_empty():
				talk = child
	actor.routine = self
	actor.add_child(self)
	Days.day_started.connect(_morning)
	_morning(Days.current_day)


## What their stories know them by.
func id() -> String:
	return who if shopper < 0 else "shopper_%d" % shopper


func _morning(day: int) -> void:
	visiting = false
	homeward = null
	if gone:
		_be_out(true)
	if actor is Wanderer:
		# Don't carry a pause for yesterday's gift over to a new errand.
		actor._face_player = 0.0
	_special = not who.is_empty() and Days.npc_anchor(who) != ("garden_miriam" if who == "miriam" else "")
	_rain = Days.raining()
	station = 0
	lap = 0
	_arrived = true
	_greeted = false
	_wave_time = -1.0
	elapsed = 0
	_set_tool("")
	route.clear()
	if _loaf:
		_loaf.show()
	if _special:
		return
	var area: Node3D = world.regions.garden if who == "miriam" else world.regions.village
	if shopper >= 0:
		if _rain:
			var seat: Vector2 = SHELTER[shopper]
			route.append(Stop.new(seat.x, seat.y, 8, signf(seat.x) * 1.58))
		else:
			var trail: Array = STROLLS[shopper]
			for k in [0, 1, 2, 1]:
				var p: Vector2 = trail[k]
				# Make room for Miriam's seat when the long table is in use.
				if shopper == 2 and k == 0 and (Days.is_sunday() or Days.npc_anchor("miriam") == "supper_miriam"):
					p.x = -2.42
				route.append(Stop.new(p.x, p.y, 0.25 if k == 1 else 2.7 + (shopper + day) % 3, signf(p.x) * 1.5))
			_pace = 0.65 + 0.062 * shopper
			station = (shopper + day) % route.size()
	elif _rain:
		# Stand beside the usual work spot under a bright umbrella. Leave
		# the market counters, the well and both shop doorways accessible.
		match who:
			"miriam": route.append(Stop.new(-4.3, 3.6, 6, -PI / 2))
			"tobias": route.append(Stop.new(-9.05, -8.63, 6, -2.61))
			"amos": route.append(Stop.new(10.04, -8.6, 6, 2.6))
			"ruth": route.append(Stop.new(7.26, 5.15, 6, 1.85))
	elif who == "miriam":
		# Water the child's own flower box when there is one. Otherwise
		# visit the blue and pink row, keeping clear of the bean plots.
		var own := is_instance_valid(world.friendships.flowers)
		route = [
			Stop.new(-4.3, 3.6, 4.4, 1.49 if own else -1.49, "butterfly" if Days.snow() <= 0.0 and Days.season() != "Winter" else "admire"),
			Stop.new(-4.39, 2.02 if own else 1.06, 0.05, 0),
			Stop.new(-4.47 if own else -3.54, 1.75 if own else 0.30, 6.9, 1.65 if own else -1.43, "water"),
			Stop.new(-4.18, 2.3, 1.8, -1.07, "admire"),
		]
	elif who == "tobias":
		route = [
			Stop.new(-9.38, -9.29, 7.8, 0, "knead"),
			Stop.new(-9.16, -8.57, 0.1, -1.57),
			Stop.new(-3.28, -8.57, 0.1, 0),
			Stop.new(-3.24, -10.97, 2.3, 0, "oven"),
			Stop.new(-3.28, -8.87, 0.05, PI / 2, "bread"),
			Stop.new(-4.79, -9.12, 2.45, -0.2, "serve"),
			Stop.new(-5.8, -8.67, 1.7, 0.05, "supply"),
			Stop.new(-9.31, -8.57, 0.25, 0, "flour"),
			Stop.new(-9.38, -9.29, 1.55, 0, "empty"),
		]
	elif who == "amos":
		route = [
			Stop.new(10.26, -9.27, 6.4, 0, "plane"),
			Stop.new(10.15, -8.69, 1.7, 1.4),
			Stop.new(11.32, -8.95, 3.5, 0, "admire"),
			Stop.new(10.31, -8.82, 0.5, 0),
		]
	elif who == "ruth":
		route = [
			Stop.new(7.14, 5.19, 3.8, 2.42, "bucket"),
			Stop.new(7.48, 4.61, 0.32, -1.24, "bucket"),
			Stop.new(8.22, 4.86, 5.0, -0.42, "admire"),
			Stop.new(7.52, 4.72, 1.0, 2.2, "bucket"),
		]
	if not _rain and not route.is_empty():
		# Their own habits and stories, after the work everyone knows them by.
		world.stories.weave(self, day)
		if Settings.get_value("reduced_motion"):
			station = world.stories.quiet_station(self, day)
	for stop in route:
		stop.at += area.global_position
	_view_yaw = {"tobias":82.0, "amos":-82.0, "ruth":-158.0}.get(who, 0.0)
	if who == "miriam":
		_view_yaw = -146.0 if is_instance_valid(world.friendships.flowers) else 143.0
	if not route.is_empty():
		actor.global_position = route[station].at
		actor.rotation.y = route[station].yaw
		if actor is Wanderer:
			actor.home = actor.position
			actor._target = actor.position
		if _rain and not who.is_empty():
			_set_tool("umbrella")


func _set_tool(kind: String) -> void:
	if working == kind:
		return
	world.stories.put_down(self)
	if _prop:
		_prop.hide()
	_prop = null
	if _drops:
		_drops.hide()
	if working == "knead" and _dough:
		_dough.scale = Vector3(1.12, 0.5, 0.6)
		_dough.position.z = 0.0
	working = kind
	if kind not in ["water", "bucket", "flour", "bread", "plane", "umbrella", "butterfly", "basket", "washing"]:
		return
	if not _tools.has(kind):
		if kind == "butterfly":
			var visitor := AnimalModel.make("butterfly")
			actor.add_child(visitor)
			_tools[kind] = visitor
		else:
			_tools[kind] = Tools.make(actor, kind)
	_prop = _tools[kind]
	_prop.show()


## Sets out for home, with something to put away first or without. False while
## somebody else needs this neighbour: they go a little later.
func go_home(door: Dictionary, stall := {}) -> bool:
	if not can_go_home() or _special or route.is_empty():
		return false
	_wave_time = -1.0
	_set_tool("")
	homeward = WalkHome.new(self, door, stall)
	return true


## Not in the middle of a talk, a visit, a lunch or a parade.
func can_go_home() -> bool:
	return not visiting and not busy() and _wave_time < 0.0 and actor.is_processing() and (not aloft() or Settings.get_value("reduced_motion"))


## Up a ladder: first they come down.
func aloft() -> bool:
	return actor.position.y > 0.4


## Indoors for the night. They are up again with the next day.
func be_home() -> void:
	homeward = null
	_set_tool("")
	_be_out(false)


func _be_out(out: bool) -> void:
	gone = not out
	actor.visible = out
	actor.process_mode = Node.PROCESS_MODE_INHERIT if out else Node.PROCESS_MODE_DISABLED
	for child in actor.get_children():
		if child is StaticBody3D:
			(child as StaticBody3D).collision_layer = MeshKit.LAYER_CHARACTER if out else 0
	if talk:
		talk.enabled = out
	if out and who == "miriam":
		world.place_npcs()


func can_watch() -> bool:
	return homeward == null and not visiting and not _special and not _rain and not who.is_empty() and not route.is_empty()


func busy() -> bool:
	return watching or (actor is Wanderer and actor._face_player > 0.0) or (talk and (
		Dialogue.active_id == who or world.player._pending_use == talk or talk.get_node("NeighbourReaction").is_processing()))


func visit() -> void:
	visiting = true
	_wave_time = -1.0
	_set_tool("")
	model.look_at_point(null)


func _climbing() -> bool:
	return _arrived and route[station].work.begins_with("climb")


## If Less motion is enabled during a trip, settle at a regular work
## station in the settings screen. Never put someone on top of the child.
func settle() -> void:
	if not visiting:
		return
	visiting = false
	for i in route.size():
		var stop := route[i]
		if stop.often <= 1 and stop.at.distance_squared_to(world.player.global_position) > 0.85 * 0.85:
			station = i
			actor.global_position = stop.at
			actor.rotation.y = stop.yaw
			elapsed = 0.0
			_arrived = true
			break
	model.look_at_point(null)
	model.animate(0.0, 0.0, true)


func watch() -> void:
	if not can_watch() or not GameState.is_exploring():
		return
	watching = true
	_wave_time = -1.0
	var view := WATCH.new()
	view.subject = self
	get_tree().call_group("main", "add_overlay", view)


## Called by the existing NPC or Wanderer in place of random wandering.
## Return control to the ordinary conversation and scheduling code on demand.
func step(delta: float) -> bool:
	if _special or route.is_empty() or not actor.is_visible_in_tree():
		return false
	# Lunch can change an anchor in the middle of Sunday.
	if Days.current_day % 7 == 0 and not who.is_empty() and not Days.npc_anchor(who).is_empty():
		_special = true
		_set_tool("")
		return false
	var child := world.player
	var to := child.global_position - actor.global_position
	var d := to.length_squared()
	if visiting:
		# Yield to the normal speaker animation during a conversation or a
		# thank-you. The visit itself waits for both neighbours to be free.
		return not busy() or (talk != null and child._pending_use == talk)
	# Keep the oven working while the child is at the far garden fence.
	var radius := 54.0 if who == "tobias" else 42.0
	if d > radius * radius and not watching:
		return true
	if (not who.is_empty() and Dialogue.active_id == who) or (not watching and actor is Wanderer and actor._face_player > 0):
		_set_tool("")
		return false
	if not GameState.is_exploring() and not (watching and GameState.mode() == GameState.Mode.REFLECTION):
		return true
	var still: bool = Settings.get_value("reduced_motion")
	var reacting: bool = talk and talk.get_node("NeighbourReaction").is_processing()
	if watching:
		reacting = false
	if d > 7.0 * 7.0:
		_greeted = false
	var wave_range := 4.6 if talk else (7.0 if aloft() else 3.0)
	if d < wave_range * wave_range and not _greeted and not watching and not reacting and not still and not _rain:
		_greeted = true
		_wave_time = 0.0
		model.greet()
		if talk:
			child.wave_back()
	if still or reacting or watching:
		_wave_time = -1.0
	var listening: bool = not watching and (reacting or _wave_time >= 0 or (talk and (child._pending_use == talk or d < 1.82 * 1.82)))
	if listening and not (aloft() and _climbing()):
		_set_tool("umbrella" if _rain else "")
		_face(atan2(-to.x, -to.z), delta, still)
		model.look_at_point(child.global_position + Vector3.UP * child.model.eye_height())
		model.animate(delta, 0.0, still)
		if _wave_time >= 0.0:
			_wave_time += delta
			if _wave_time >= 1.63:
				_wave_time = -1.0
		if _rain:
			_umbrella()
		return true
	if still:
		# A quiet pose at the current spot, without pacing, swaying or waving.
		model.look_at_point(null)
		model.animate(delta, 0.0, true)
		if _rain and talk:
			_set_tool("umbrella")
			_umbrella()
		elif _arrived and talk:
			_face(route[station].yaw, delta, true)
			var progress := elapsed
			elapsed = minf(1.65, route[station].seconds * 0.5)
			_work(route[station].work, route[station].seconds)
			if _drops:
				_drops.hide()
			elapsed = progress
		else:
			_set_tool("")
		if watching:
			_frame()
		return true
	if homeward:
		homeward.step(delta, to)
		if homeward.part == WalkHome.Part.HOME:
			be_home()
		return true
	_advance(delta, to)
	if watching:
		_frame()
	return true


func _face(angle: float, delta: float, still := false) -> void:
	actor.rotation.y = lerp_angle(actor.rotation.y, angle, 1.0 if still else 1.0 - exp(-delta * 6.4))


func _advance(delta: float, to_child: Vector3) -> void:
	var stop := route[station]
	var speed := 0.0
	model.look_at_point(null)
	if not _arrived:
		var diff := stop.at - actor.global_position
		if diff.length() > 0.025:
			_face(atan2(-diff.x, -diff.z), delta)
			# Let the child cross first. A spectator is out of the shot.
			if watching or to_child.length_squared() > 0.84 or diff.dot(to_child) <= 0.0:
				speed = _pace * clampf(diff.length() / 0.4, 0.3, 1.0)
				actor.global_position = actor.global_position.move_toward(stop.at, delta * speed)
		else:
			_arrived = true
			actor.global_position = stop.at
	if _arrived:
		_face(stop.yaw, delta)
		if absf(angle_difference(actor.rotation.y, stop.yaw)) < 0.24:
			elapsed += delta
		if stop.work in ["water", "knead", "plane", "admire", "oven", "serve"]:
			model.look_at_point(actor.to_global(Vector3(0, 0.64, -0.62)))
		if stop.work == "butterfly":
			model.look_at_point(actor.to_global(Vector3(-0.27, 1.28, -0.44)))
		var gaze: Variant = world.stories.gaze(self, stop.work)
		if gaze != null:
			model.look_at_point(actor.to_global(gaze))
	model.animate(delta, speed, false)
	if _rain:
		_set_tool("umbrella" if talk else "")
		if _prop:
			_umbrella()
		return
	var task := stop.work
	if not _arrived:
		task = {"serve":"bread", "empty":"flour", "bread":"bread", "flour":"flour", "bucket":"bucket"}.get(task, "")
	elif elapsed <= 0.0 and task not in ["serve", "empty", "bread", "flour"]:
		task = ""
	_work(task, stop.seconds)
	if elapsed >= stop.seconds:
		_next()
		_arrived = false
		elapsed = 0.0


## On to the next stop that is made on this lap.
func _next() -> void:
	for i in route.size():
		station += 1
		if station >= route.size():
			station = 0
			lap += 1
		if route[station].due(lap):
			return


func _umbrella() -> void:
	var side := -1.0 if model._carrying else 1.0
	_prop.position = Vector3(0.23 * side, 1.125 * model._height, -0.217)
	_prop.rotation.z = side * 0.205
	Poses.reach(model, side > 0, _prop.position)


func _work(action: String, duration: float) -> void:
	var amount := smoothstep(0, 0.55, elapsed) * smoothstep(0, 0.62, duration - elapsed)
	match action:
		"knead":
			_set_tool(action)
			Poses.knead(model, _dough, elapsed, amount)
			_scatter(false, amount)
		"plane":
			_set_tool(action)
			Poses.plane(model, _prop, elapsed, amount)
			_scatter(true, amount)
		"butterfly":
			_set_tool(action)
			Poses.offer_hand(model, _prop, elapsed, duration)
		"water":
			_set_tool(action)
			var pour := smoothstep(0.45, 1.45, elapsed) * smoothstep(0.6, 1.4, duration - elapsed)
			Poses.sprinkle(model, _prop, pour, elapsed)
			_water(pour)
		"bucket":
			_set_tool(action)
			var lift := sin(elapsed * 2.4) * amount
			_prop.position = Vector3(0.264, 0.82 + 0.10 * lift, -0.228 - 0.1 * lift)
			Poses.reach(model, true, _prop.position)
		"oven", "bread", "serve", "supply", "flour", "empty":
			var pick := action in ["oven", "supply"]
			var put := action in ["serve", "empty"]
			var progress := smoothstep(0.28, 1.21, elapsed)
			var bag := action in ["supply", "flour", "empty"]
			var load_kind := "flour" if bag else "bread"
			if action == "oven":
				_loaf.hide()
			elif action == "serve" and progress >= 1.0:
				_loaf.show()
			_set_tool("" if (pick and progress <= 0.0) or (put and progress >= 1.0) else load_kind)
			if _prop:
				var lift := (progress if pick else 1.0 - progress) if pick or put else 1.0
				Poses.lean(model, (0.5 if bag else 0.78) * (1.0 - lift))
				var lower := Vector3(0, -0.15, -0.115) if bag else Vector3(0, -0.36, -0.17)
				Poses.carry(model, _prop, load_kind, lower * (1.0 - lift) + Vector3.UP * 0.012 * sin(model._phase))
		_:
			if world.stories.perform(self, action, duration, amount):
				return
			_set_tool("")
			if action == "admire":
				Poses.lean(model, 0.16 * amount)


func _water(pour: float) -> void:
	if not _drops:
		_drops = Tools.particles(actor, "glass_blue", 15)
	_drops.visible = pour > 0.81
	if not _drops.visible:
		return
	var tip := _prop.transform * CraftedProps.CAN_TIP
	var shape := Basis.from_scale(Vector3(0.013, 0.026, 0.013))
	for i in _drops.multimesh.instance_count:
		var t := fposmod(elapsed * 2.85 + i * 0.267, 1.0)
		var p := tip + Vector3(sin(i * 3.4) * 0.095, -t * (tip.y - 0.31), -0.17 + cos(i * 2.1) * 0.075) * t
		_drops.multimesh.set_instance_transform(i, Transform3D(shape, p))


## A little puff at the downward press, a shaving at the end of a stroke.
## Use the pose clock so pausing a close-up stops both together.
func _scatter(wood: bool, amount: float) -> void:
	if not _drops:
		_drops = Tools.particles(actor, "wood_light" if wood else "dough", 5 if wood else 12)
	var phase := fposmod(elapsed * (4.8 if wood else 4.4) - 0.82, TAU) / TAU
	_drops.visible = phase < 0.53 and amount > 0.63 and (watching or world.player.global_position.distance_squared_to(actor.global_position) < 81)
	if not _drops.visible:
		return
	for i in _drops.multimesh.instance_count:
		var t := clampf((phase - (i % 4) * 0.024) / 0.44, 0.0, 1.0)
		var r := maxf(0.0001, sin(t * PI)) * (0.008 + (i % 3) * 0.003)
		var p := Vector3(cos(i * 2.4) * (0.12 + t * 0.21), 0.97 + 0.23 * t, -0.56 + sin(i * 2.4) * 0.15)
		var scale := Vector3.ONE * r
		if wood:
			p = Vector3(-0.03 + t * 0.12 * sin(i * 2.1), 0.91 + 0.45 * t * (1.0 - t), -0.73 - t * 0.17)
			scale *= Vector3(2.1, 0.34, 0.8)
		var spin := Basis(Vector3.FORWARD, i + t * 4.6) * Basis.from_scale(scale)
		_drops.multimesh.set_instance_transform(i, Transform3D(spin, p))


func _frame() -> void:
	# Follow the craftsperson across the yard, staying on the same side
	# of the action. The free hand, tool and face share the frame.
	var yaw := _view_yaw
	if who == "tobias":
		yaw -= 25.0 * smoothstep(-9.2, -8.54, actor.position.z)
	var centre := actor.global_position + Vector3.UP * 0.95
	var front := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw))
	world.rig.focus_on(centre, 2.8, 12.0, yaw, centre + front * 0.86)
