class_name Waysides
extends Node3D
## Life along the roads between the valley and the places beyond it, as in
## the concept's painted map: farmsteads, windmills, a watermill, hamlets,
## a shepherd's hut, and a stone bridge where the monastery road crosses
## the river. Scenery only; the forest keeps clear (Terrain.WAYSIDES).
##
## For the wider-world map it also sets out big painted landmarks (each
## place's signature building, and the wayside buildings enlarged) on a
## render layer only the map's camera draws, so the map reads like the
## concept's at a glance while the world itself is unchanged.

const MAP_LAYER := 1 << 19
## Bellhaven's far towers have a layer of their own, so the map can leave them
## out until the city has opened.
const VISTA_LAYER := 1 << 18

## Each place's landmark on the map: world x/z, prop, yaw, scale, whether it
## floats on the sea or the lake, and the place, whose landmarks are painted
## once it has opened.
const LANDMARKS := [
	[Vector2(26, -138), "cathedral", 0.0, 2.6, "", "city"],
	[Vector2(12, -128), "tower_red", 0.3, 3.0, "", "city"],
	[Vector2(40, -128), "tower_blue", -0.3, 3.0, "", "city"],
	[Vector2(108, -72), "church_yellow", 0.0, 3.2, "", "monastery"],
	[Vector2(212, 30), "ship_large", 1.7, 2.6, "sea", "coast"],
	[Vector2(84, 44), "rowboat_small", 0.6, 3.5, "lake", "lake"],
	[Vector2(-8, 74), "barn_big", PI, 2.4, "", "farmlands"],
	[Vector2(2, 74), "silo", 0.0, 2.4, "", "farmlands"],
	[Vector2(122, -156), "mine", -0.8, 2.6, "", "mountains"],
	[Vector2(-80, 30), "grove_a_large", 0.0, 4.0, "", "wilderness"],
	[Vector2(-64, 26), "twisted_tree", 1.0, 3.5, "", "wilderness"],
]


## Reveal the watchtower, cottages beyond the village wall and Meadow Mill
## on the same morning their roads open.
const ON_THE_WAY := {Vector2(-2, -72): "city", Vector2(19, -64): "city", Vector2(15, -60): "city", Vector2(-19, 45): "farmlands"}


var _sails: Node3D
var _window: VisibleOnScreenNotifier3D
var _map_only: Node3D # the map's painted landmarks, kept apart from the merge
var _waiting := {} # place id -> the buildings that wait for its road


func build() -> void:
	set_process(false)
	_map_only = Node3D.new()
	_map_only.name = "MapLandmarks"
	StaticBatch.mark_live(_map_only)
	add_child(_map_only)
	for w: Array in Terrain.WAYSIDES:
		var at: Vector2 = w[0]
		var kind := str(w[1])
		var yaw: float = w[2]
		var pos := Vector3(at.x, _ground(at, 3.0), at.y)
		match kind:
			"cottage":
				CraftedProps.cottage(self, pos, yaw, int(at.x * 7 + at.y), Vector2(4.0, 4.6), "roof_thatch")
			"woodpile":
				CraftedProps.woodpile(self, pos, yaw)
			"haystack":
				CraftedProps.haystack(self, pos)
			"field":
				CraftedProps.grain_field(self, pos, Vector2(12, 7), yaw, int(at.x + at.y * 3))
			"bridge":
				var t := bridge_transform(w)
				var b := StoneBridge.build(self, t.origin, yaw)
				b.scale = Vector3.ONE * BRIDGE_SCALE
			_:
				var road := str(ON_THE_WAY.get(at, ""))
				var model := Props.place(self if road.is_empty() else _group_for(road), kind, pos, yaw, 1.25)
				if road == "farmlands":
					_meadow_mill(model)
				var mark := _landmark(kind, pos, yaw, 2.8)
				if not road.is_empty():
					mark.set_meta(&"place", road)
	for l: Array in LANDMARKS:
		var at: Vector2 = l[0]
		var y := _ground(at, 4.0)
		if l[4] == "sea":
			y = Terrain.SEA_LEVEL - 0.9 * float(l[3])
		elif l[4] == "lake":
			y = Terrain.LAKE_LEVEL - 0.2 * float(l[3])
		_landmark(str(l[1]), Vector3(at.x, y, at.y), l[2], l[3]).set_meta(&"place", l[5])
	preload("res://scripts/world/farm_directions.gd").pastures(_group_for("farmlands"))
	for road: String in _waiting:
		StaticBatch.merge(_waiting[road], 40.0)
	_bellflowers(_group_for("city"))
	sync_landmarks()


## Little pools of blue and gold appear with the road. Keep them off the
## walking surface and clear of the cottages. The whole verge is one draw.
func _bellflowers(parent: Node3D) -> void:
	var row := MultiMesh.new()
	row.transform_format = MultiMesh.TRANSFORM_3D
	row.mesh = GroundCover.flower_drift("flower_b")
	var sites: Array[Transform3D] = []
	for i in 27:
		var side := -1.0 if i%5 < 3 else 1.0
		var s := Roadside.spot(Roadside.CITY, 10.+i*1.35, side*(3.55+.43*sin(i*2.19)))
		var at: Vector3 = s.pos
		if Terrain.near_wayside(at.x,at.z,3.5) or Terrain.road_distance(at.x,at.z) < Roads.VERGE+.74:
			continue
		var size := 1.08+.25*cos(i*2.4)
		sites.append(Transform3D(Basis(Vector3.UP, i*1.74).scaled(Vector3.ONE*size),at))
	row.instance_count = sites.size()
	for i in sites.size():
		row.set_instance_transform(i,sites[i])
	var drift := MultiMeshInstance3D.new()
	drift.name = "Bellflowers"
	drift.multimesh = row
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drift.visibility_range_end = 42.
	parent.add_child(drift)


## The imported sails turn around their own hub. Their blades are the
## only moving part. Offscreen, indoors or with less motion, no tick.
func _meadow_mill(model: Node3D) -> void:
	_sails = model.find_child("*windmill_top_fan*", true, false)
	if not _sails:
		return
	StaticBatch.mark_live(_sails)
	_window = VisibleOnScreenNotifier3D.new()
	model.add_child(_window)
	_window.position = model.to_local(_sails.global_position)
	_window.aabb = AABB(Vector3(-3,-3,-3),Vector3(6,6,6))
	_window.screen_entered.connect(_wind)
	_window.screen_exited.connect(_wind)
	Settings.changed.connect(func(key: String) -> void:
		if key == "reduced_motion":
			_wind())


func _wind() -> void:
	set_process(_window.is_on_screen() and not Settings.get_value("reduced_motion"))


func _process(delta: float) -> void:
	_sails.rotation.z -= delta * .38


func _group_for(road: String) -> Node3D:
	if not _waiting.has(road):
		var group := Node3D.new()
		group.name = "Waiting_" + road
		StaticBatch.mark_live(group)
		add_child(group)
		_waiting[road] = group
	return _waiting[road]


## Shows the buildings and paints the landmarks of the places that have
## opened. `wait` seconds let the mist close in before a building appears.
func sync_landmarks(wait := 0.0) -> void:
	for road: String in _waiting:
		var group: Node3D = _waiting[road]
		if wait > 0.0 and Roads.place_open(road) and not group.visible:
			get_tree().create_timer(wait, false).timeout.connect(group.show)
		else:
			group.visible = Roads.place_open(road)
	for mark in _map_only.get_children():
		if mark.has_meta(&"place"):
			(mark as Node3D).visible = Roads.place_open(str(mark.get_meta(&"place")))


## Where a road bridge stands (a WAYSIDES entry): on the lower bank, scaled.
const BRIDGE_SCALE := 1.5
static func bridge_transform(w: Array) -> Transform3D:
	var at: Vector2 = w[0]
	var end := StoneBridge.LENGTH * BRIDGE_SCALE / 2.0 + 0.1
	var bank := minf(Terrain.height(at.x, at.y - end), Terrain.height(at.x, at.y + end))
	return Transform3D(Basis(Vector3.UP, w[2]).scaled(Vector3.ONE * BRIDGE_SCALE), Vector3(at.x, bank - 0.1, at.y))


## A map-only copy of a prop, enlarged: no collision, no shadow, drawn only
## by the map's camera.
func _landmark(kind: String, pos: Vector3, yaw: float, scale_mul: float) -> Node3D:
	var root := Props.place(_map_only, kind, pos, yaw, scale_mul)
	for body in root.find_children("*", "CollisionObject3D", true, false):
		body.queue_free()
	for vi in root.find_children("*", "VisualInstance3D", true, false):
		(vi as VisualInstance3D).layers = MAP_LAYER
		if vi is GeometryInstance3D:
			(vi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## The lowest ground under a building's footprint, so it never floats.
static func _ground(at: Vector2, r: float) -> float:
	var h := Terrain.height(at.x, at.y)
	for k in 6:
		var a := k * TAU / 6.0
		h = minf(h, Terrain.height(at.x + cos(a) * r, at.y + sin(a) * r))
	return h - 0.1
