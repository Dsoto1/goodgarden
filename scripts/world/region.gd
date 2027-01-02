class_name Region
extends Node3D
## Base for an independently loadable world region (Home, Garden, Village...).
##
## Each region is its own scene, built in local coordinates and placed by
## World from content/world/regions.json. Regions keep their visible state in
## sync with WorldState facts, so the world remembers the child's work across
## days and reloads. Future regions (Bellhaven, the Abbey) follow the same
## contract and can be streamed in and out by distance.

const RestSpots := preload("res://scripts/world/rest_spots.gd")

var region_id := ""
var display_name := ""
## Areas (world space) where ground cover must not grow: floors, paths, beds.
## Each is {"rect": Rect2} in x/z, or {"a": Vector2, "b": Vector2, "width": float}.
var clearings: Array[Dictionary] = []
var interiors: Array[Zone] = [] # rooms indoors (no snow falls in them)


func _ready() -> void:
	build()
	_build_job_spots()
	_open_views()
	WorldState.fact_changed.connect(_on_fact_changed)
	Days.day_started.connect(func(_d: int) -> void: sync_with_world())
	Days.day_started.connect(func(_d: int) -> void: _sync_job_spots())
	ActivityRunner.activity_finished.connect(func(_def: ActivityDefinition, _done: bool) -> void: _sync_job_spots())
	sync_with_world()
	_sync_job_spots()


## Props with a full crown, which the play camera can't see through.
const TREES := ["tree_a", "tree_b", "grove_a_small", "grove_a_medium", "grove_a_large", "grove_b_small", "grove_b_medium", "pine_wide", "twisted_tree", "twisted_tree_b"]


## Moves scenery that would hide the child's work from the play camera.
func _open_views() -> void:
	pass


## Whether a tree at `tree` (local x/z) stands between the play camera and
## `spot`. The camera follows from behind the child (from the south, +z,
## unless the place turns it by `yaw` radians), about 8 m back and 4 m up,
## so the risk is a crown up to ~9.5 m on that side of the spot.
static func hides_view(tree: Vector3, spot: Vector3, yaw := 0.0) -> bool:
	var d := (tree - spot).rotated(Vector3.UP, -yaw)
	return d.z > -1.0 and d.z < 9.5 and absf(d.x) < 2.8


## How far a tree standing at `foot`, its crown `reach` metres wide each way,
## has stepped out of the picture while the camera at `lens` follows a child
## at `child`: 0 is whole, 1 gone. (The rule in see_through.gdshaderinc.)
static func steps_aside(foot: Vector3, reach: float, child: Vector3, lens: Vector3) -> float:
	var ahead := Vector2(child.x - lens.x, child.z - lens.z)
	var dist := ahead.length()
	if dist < 1.0:
		return 0.0
	ahead /= dist
	var at := Vector2(foot.x - lens.x, foot.z - lens.z)
	var t := at.dot(ahead) / dist
	var room := absf(at.cross(ahead)) - reach - 0.6 - 1.2 * t
	return (1.0 - smoothstep(0.0, 0.4, room)) * smoothstep(-0.12, 0.0, t) * (1.0 - smoothstep(0.88, 0.95, t))


## Job spots (content/world/job_spots.json): places in this region where a
## day's work is started, each with a little sign of the work waiting (a
## crate, a basket, a table). The thing shows from its first day until the
## end of that week ("until_day"); the prompt only while the activity can be
## started.
##   {"region", "at": [x, y, z], "prompt", "activity", "from_day", "until_day"?,
##    "look": "crate"|"basket"|"table"|"manger"|"stook"|"nest"|"none", "conditions"?: [...]}
var _job_spots := {} # local position -> jobs sharing the same spot
## Each look's width and height. With nothing to show, the light lies low on
## the ground like a patch of sun.
const FarmWork := preload("res://scripts/world/farm_work.gd")
const JOB_LOOKS := {"manger": Vector2(1.32, 1.18), "stook": Vector2(1.08, .95), "nest": Vector2(.95, 1.06), "crate": Vector2(0.6, 0.43), "basket": Vector2(0.48, 0.26), "table": Vector2(1.0, 0.73), "none": Vector2(1.1, 0.24)}


func _build_job_spots() -> void:
	for spot: Dictionary in Content.get_world("job_spots").get("spots", []):
		if str(spot.get("region", "")) != region_id:
			continue
		var a: Array = spot["at"]
		var at := Vector3(a[0], a[1], a[2])
		var activity := str(spot["activity"])
		var from_day := int(spot.get("from_day", 1))
		var until_day := int(spot.get("until_day", from_day + 5 - (from_day - 1) % 7))
		var holder := group_node("JobSpot_" + activity)
		match str(spot.get("look", "crate")):
			"manger", "stook", "nest":
				FarmWork.place(holder, at, activity)
			"crate":
				MeshKit.box(holder, Vector3(0.6, 0.4, 0.45), at + Vector3(0, 0.2, 0), "wood")
				MeshKit.box(holder, Vector3(0.5, 0.04, 0.35), at + Vector3(0, 0.41, 0), "wood_light")
			"basket":
				MeshKit.cylinder(holder, 0.24, 0.18, 0.26, at + Vector3(0, 0.13, 0), "wood_light", 10)
			"table":
				MeshKit.box(holder, Vector3(1.0, 0.06, 0.6), at + Vector3(0, 0.7, 0), "wood_light")
				for x: float in [-0.42, 0.42]:
					MeshKit.box(holder, Vector3(0.06, 0.7, 0.5), at + Vector3(x, 0.35, 0), "wood_dark")
		var focus := position + at + Vector3(0, 0.8, 0)
		var farm := region_id == "farmlands"
		var it := Interactable.create(self, at + Vector3(0, 0, -0.7 if farm else 0.7), str(spot["prompt"]), func() -> void:
			get_tree().call_group("main", "start_activity_here", activity, focus, 180.0 if farm else 0.0), 0.7, 1.3)
		it.set_meta(&"activity", activity) # so the guide bird can find it
		var size: Vector2 = JOB_LOOKS.get(str(spot.get("look", "crate")), JOB_LOOKS["none"])
		it.round_thing(at + Vector3(0, size.y / 2.0, 0), size)
		it.conditions = [{"can_start": activity}] + spot.get("conditions", [])
		if not _job_spots.has(at):
			_job_spots[at] = []
		_job_spots[at].append({"prop": holder, "use": it, "from_day": from_day, "until_day": until_day,
			"returns_after": from_day + 5 - (from_day - 1) % 7 if spot.get("comes_back", false) else until_day})


func _sync_job_spots() -> void:
	# Several letters reuse one workbench. Show one prop and offer the newest
	# available job first, so today's letter wins over repeatable free work.
	# When the child finishes it, the previous work is in reach again.
	for jobs: Array in _job_spots.values():
		var pick: Dictionary = {}
		var prop: Node3D
		for job: Dictionary in jobs:
			if Days.current_day < job.from_day or Days.current_day > job.until_day:
				continue
			# After its own week the bench only comes out for a day when the
			# work can be done again, and stays until that day is over.
			var offered := WorldState.matches(job.use.conditions)
			if Days.current_day > job.returns_after and not offered and int(WorldState.get_fact("activity.%s.last_day" % job.use.get_meta(&"activity"), 0)) != Days.current_day:
				continue
			if job.prop.get_child_count() > 0:
				prop = job.prop # a shared basket stays if the new job has no prop
			if (pick.is_empty() or job.from_day > pick.from_day) and offered:
				pick = job
		if not pick.is_empty() and pick.prop.get_child_count() > 0:
			prop = pick.prop
		for job: Dictionary in jobs:
			job.prop.visible = job.prop == prop
			var it: Interactable = job.use
			var active: bool = not pick.is_empty() and it == pick.use
			if it.enabled != active:
				it.enabled = active
				it.collision_layer = MeshKit.LAYER_INTERACTABLE if active else 0


## Construct static geometry, interactables and zones. Override.
func build() -> void:
	pass


## Make visible state match WorldState. Called on load, on new days and when
## facts change. Must be idempotent. Override.
func sync_with_world() -> void:
	pass


## For what is built from facts, piece by piece. True the first time and when
## `made_of` isn't what it was: then the old pieces go and new ones are due.
## Every fact of every job comes past here, and few have to do with an orchard.
func due(holder: Node3D, made_of: Array) -> bool:
	if holder.has_meta(&"made_of") and holder.get_meta(&"made_of") == made_of:
		return false
	holder.set_meta(&"made_of", made_of.duplicate(true))
	for c in holder.get_children():
		c.queue_free()
	return true


func _on_fact_changed(key: String, _value: Variant) -> void:
	# These record the time of a visit. No scenery or workbench depends on
	# them. A smile should never rebuild the orchard and the child's beds.
	if key.begins_with("bond.") or key.begins_with("friendship.heard.") or key.begins_with(VillageStories.SAID) or key == "valley.free_play":
		return
	# SeedGarden draws its own beds after the last fact in a planting
	# or watering. None of the regions or jobs use these private keys.
	if key.begins_with("garden.plot"):
		return
	# Activity counters and personal history can unlock jobs, but only
	# the associated world effects (a bed, a sign, etc.) change scenery.
	if key.get_slice(".", 0) not in ["activity", "npc", "player", "play", "discovery", "stars", "invitation"]:
		sync_with_world()
	# can_start is false for all jobs until the current board closes.
	if not ActivityRunner.is_running():
		_sync_job_spots()


## Where the camera looks when work is started from a conversation nearby
## (the bean row, the bread table, the troughs).
func add_activity_focus(local_pos: Vector3) -> void:
	var focus := Marker3D.new()
	focus.position = local_pos
	focus.add_to_group("activity_focus")
	add_child(focus)


## Named spot used for spawning and NPC placement ("garden_beds", "home_bed").
func add_anchor(anchor_id: String, local_pos: Vector3, facing_y := 0.0) -> Marker3D:
	var m := Marker3D.new()
	m.name = "Anchor_%s" % anchor_id
	m.position = local_pos
	m.rotation.y = facing_y
	m.set_meta("anchor_id", anchor_id)
	m.add_to_group("anchors")
	add_child(m)
	return m


## Walking into this volume discovers the region for the map.
func add_discovery_zone(center: Vector3, size: Vector3) -> Zone:
	var z := Zone.create(self, center, size)
	z.player_entered.connect(func() -> void: Discovery.enter(region_id))
	z.player_exited.connect(func() -> void: Discovery.leave(region_id))
	return z


## A smaller named spot within a region (e.g. "The River"): it labels the HUD
## while the child is there but is not a map destination.
func add_place_zone(place_id: String, center: Vector3, size: Vector3) -> Zone:
	var z := Zone.create(self, center, size)
	z.player_entered.connect(func() -> void: Discovery.enter(place_id, false))
	z.player_exited.connect(func() -> void: Discovery.leave(place_id))
	return z


## An interior: hides the roof/front wall while the child is inside and tells
## World which mood to use ("home" or "chapel").
func add_interior(mood: String, center: Vector3, size: Vector3, cutaway: Array[Node3D]) -> Zone:
	var z := Zone.create(self, center, size)
	interiors.append(z)
	z.player_entered.connect(func() -> void:
		for n in cutaway:
			n.visible = false
		get_tree().call_group("mood_listeners", "on_mood_entered", mood))
	z.player_exited.connect(func() -> void:
		for n in cutaway:
			n.visible = true
		get_tree().call_group("mood_listeners", "on_mood_exited", mood))
	return z


## Changes camera framing while inside, e.g. a vista toward Bellhaven.
func add_camera_zone(center: Vector3, size: Vector3, framing: Dictionary) -> Zone:
	var z := Zone.create(self, center, size)
	z.player_entered.connect(func() -> void: get_tree().call_group("camera_rig", "push_zone", framing))
	z.player_exited.connect(func() -> void: get_tree().call_group("camera_rig", "pop_zone", framing))
	return z


## Keeps grass and flowers off a rectangle (local centre and x/z size).
func add_clearing(center: Vector3, size: Vector2) -> void:
	var c := position + center
	clearings.append({"rect": Rect2(c.x - size.x / 2.0, c.z - size.y / 2.0, size.x, size.y)})


## A path strip that also keeps ground cover off itself.
func road(a: Vector3, b: Vector3, width := 1.6, material := "path") -> void:
	path([a, b], width, material)


## A footpath flowing through `points` (see PathKit), kept clear of grass.
func path(points: Array, width := 1.6, material := "path") -> void:
	var laid := PathKit.lay(self, points, width, material, hash(points))
	var line: Array[Vector3] = laid["line"]
	var stride := 4
	for i in range(0, line.size() - 1, stride):
		var a := line[i]
		var b := line[mini(i + stride, line.size() - 1)]
		clearings.append({"a": Vector2(position.x + a.x, position.z + a.z), "b": Vector2(position.x + b.x, position.z + b.z), "width": width + 0.3})


## Group node that can be shown/hidden together (roofs, crops, table settings).
func group_node(node_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	StaticBatch.mark_live(n) # shown and hidden by the story, so never merged
	add_child(n)
	# What the story hides must not block the way either (the feast table on
	# an ordinary day): its colliders switch off with it.
	n.visibility_changed.connect(func() -> void: _sync_group_collision(n))
	return n


static func _sync_group_collision(n: Node3D) -> void:
	for body in n.find_children("*", "StaticBody3D", true, false):
		var b := body as StaticBody3D
		if not b.has_meta(&"shown_layer"):
			b.set_meta(&"shown_layer", b.collision_layer)
		b.collision_layer = int(b.get_meta(&"shown_layer")) if n.visible else 0
