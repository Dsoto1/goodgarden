class_name FarRegion
extends Region
## A place in the wider world beyond the valley (Bellhaven, the coast, the
## monastery...). It stands on one of Terrain.SITES, a level site cut into
## the hills, and is reached from the map once it has opened (regions.json
## "open_when"). It brings its own ground, gentle edges, an arrival spot,
## and the neighbours who live there. World bakes walking ground and grows
## grass for it from `area`.

## The walkable ground, in local x/z (the site's centre is the origin).
var area := Rect2(-12, -12, 24, 24)
## Which way the play camera looks here (radians, 0 = north).
var view_yaw := 0.0
var doorways: Array[Vector3] = []
var _arrive := Transform3D.IDENTITY


## Ground under the whole area, invisible walls round it, the place's name
## on arrival, and the spot travel arrives at. The camera looks the way the
## child arrives facing (radians, 0 = north), toward what the place is
## about: the sea, the peaks, the fields.
func lay_ground(arrive_at: Vector3, arrive_facing := 0.0) -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = MeshKit.LAYER_GROUND
	ground.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# Just past the edge (where its invisible wall stands), so a road passing
	# close by never meets a step of this place's ground.
	box.size = Vector3(area.size.x + 1, 1, area.size.y + 1)
	shape.shape = box
	shape.position = Vector3(area.get_center().x, -0.5, area.get_center().y)
	ground.add_child(shape)
	add_child(ground)
	var c := area.get_center()
	# The edge all round, open where a road comes in.
	var corners := [Vector3(area.position.x, 0, area.position.y), Vector3(area.end.x, 0, area.position.y), Vector3(area.end.x, 0, area.end.y), Vector3(area.position.x, 0, area.end.y)]
	for k in 4:
		Roads.edge(self, corners[k], corners[(k + 1) % 4])
	add_discovery_zone(Vector3(c.x, 1, c.y), Vector3(area.size.x, 4, area.size.y))
	view_yaw = arrive_facing
	_arrive = Transform3D(Basis(Vector3.UP, arrive_facing), arrive_at)
	if arrive_facing != 0.0:
		add_camera_zone(Vector3(c.x, 1, c.y), Vector3(area.size.x, 4, area.size.y), {"yaw": rad_to_deg(arrive_facing)})
	add_anchor(region_id + "_arrive", arrive_at, arrive_facing)


## Someone who lives here: potters about near `at` and talks when tapped
## (their dialogue file has the same id).
func neighbour(id: String, at: Vector3, wander := 0.8) -> Wanderer:
	var look := World.look_for(id)
	var w := Wanderer.new().setup(CharacterModel.new().build(look), id.hash())
	w.name = id.capitalize()
	w.position = at
	w.radius = wander
	w.speed = 0.5
	w.pause_range = Vector2(3, 7)
	w.talk_dialogue_id = id
	add_child(w)
	MeshKit.solid(w, Vector3(0.5, 1.6, 0.5), Vector3(0, 0.8, 0), 0.0, MeshKit.LAYER_CHARACTER)
	var talk := Interactable.create(w, Vector3.ZERO, "Talk to %s" % Dialogue.character_name(id), func() -> void: Dialogue.start(id), 0.7, 1.95 * float(look.get("height", 1.0)))
	talk.gift_name = Dialogue.character_name(id)
	talk.reach = 2.2
	return w


## Someone in the background (no conversation): townsfolk, sailors, monks.
func passerby(look: Dictionary, at: Vector3, seed_value: int, wander := 2.5) -> Wanderer:
	var w := Wanderer.new().setup(CharacterModel.new().build(look), seed_value)
	w.position = at
	w.radius = wander
	w.speed = 0.5
	w.pause_range = Vector2(2, 6)
	add_child(w)
	return w


## Trees round the edge of the area, so it sits in its landscape.
func ring_of_trees(kinds: Array, count: int, inset := 1.5, seed_value := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var t := float(i) / count
		var p := _on_edge(t, inset + rng.randf_range(0.0, 2.0))
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(0.9, 1.25)
		if Roads.distance(Vector2(position.x + p.x, position.z + p.z)) < 4.5:
			continue # the road comes in here
		Props.place(self, str(kinds[i % kinds.size()]), p, yaw, s)


## The camera looks over the child's shoulder, so a tree on the near edge
## can stand right between the lens and a pen or a job. Once every spot is
## built (job spots come after build()), slide such trees along their edge,
## or leave them out where no room is clear.
func _open_views() -> void:
	var spots: Array[Vector3] = doorways.duplicate()
	for it: Interactable in find_children("*", "Interactable", true, false):
		var holder: Node3D = it.get_parent() if it.get_parent() is Wanderer else it
		spots.append(Props.relative_transform(holder, self).origin)
	# Around the arrival spot, where the travelling seed patches appear.
	for x: float in [-3.5, 0.0, 3.5]:
		for z: float in [-1.5, 1.5]:
			spots.append(_arrive * Vector3(x, 0, z))
	for tree: Node3D in get_children():
		if not str(tree.get_meta(&"prop", "")) in Region.TREES:
			continue
		var at := tree.position
		var placed := false
		# Along the edge the tree stands on.
		var r := area.grow(-0.5)
		var along := Vector3.RIGHT if minf(absf(at.z - r.position.y), absf(at.z - r.end.y)) < minf(absf(at.x - r.position.x), absf(at.x - r.end.x)) else Vector3.BACK
		for step: float in [0.0, 3.0, -3.0, 1.5, -1.5, 6.0, -6.0, 9.0, -9.0]:
			var p := at + along * step
			var road := step != 0.0 and Roads.distance(Vector2(position.x + p.x, position.z + p.z)) < 4.5
			if area.grow(0.5).has_point(Vector2(p.x, p.z)) and not road and not _hides_any(p, spots):
				tree.position = p
				placed = true
				break
		if not placed:
			tree.free()


func _hides_any(p: Vector3, spots: Array[Vector3]) -> bool:
	for spot in spots:
		if Region.hides_view(p, spot, view_yaw):
			return true
	return false


## A point `inset` metres inside the area's edge, `t` (0..1) of the way round.
func _on_edge(t: float, inset: float) -> Vector3:
	var r := area.grow(-inset)
	var per := 2.0 * (r.size.x + r.size.y)
	var d := fmod(t, 1.0) * per
	if d < r.size.x:
		return Vector3(r.position.x + d, 0, r.position.y)
	d -= r.size.x
	if d < r.size.y:
		return Vector3(r.end.x, 0, r.position.y + d)
	d -= r.size.y
	if d < r.size.x:
		return Vector3(r.end.x - d, 0, r.end.y)
	d -= r.size.x
	return Vector3(r.position.x, 0, r.end.y - d)
