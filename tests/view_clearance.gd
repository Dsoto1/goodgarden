extends RefCounted
## Keep trees out of the play camera's way. From where the camera follows a
## child standing at each job, animal and thing to tap outdoors, the line of
## sight to it must not pass through a tree's crown, and no trunk may stand
## on the straight walk in from the camera's side. Nor may a crown fill much
## of the screen from any of those spots, or from the valley's paths and the
## pets' pen. Placement data that regresses fails here, naming the tree and
## the spot. Behind a house the camera stops short of its roof.

const PITCH := 16.5
const DISTANCE := 8.35
const HEIGHT := 1.85
const FOV := 55.0
## The most of the screen one tree may cover while the child walks a path or
## stands at something to do.
const CROWDED := 0.10
## The most of it a tree beside the child may cover as they come up to one.
const NEARBY := 0.22


static func run(suite: Node, world: World) -> void:
	# Each kind's size, from its model alone (as Props.place scales it).
	var crowns := {}
	for id: String in Region.TREES:
		var model := (load(Props.scene_path(id)) as PackedScene).instantiate() as Node3D
		var holder := Node3D.new()
		holder.add_child(model)
		model.scale = Vector3.ONE * float(Props.catalog()["props"][id].get("scale", 1.0))
		crowns[id] = Props.bounds(holder)
		holder.free()
	var trees: Array[Node3D] = []
	for n in world.find_children("*", "Node3D", true, false):
		if str(n.get_meta(&"prop", "")) in Region.TREES:
			trees.append(n)
	suite.check(trees.size() > 150, "the world's trees are marked for the sightline check (%d)" % trees.size())
	var rooms: Array[AABB] = []
	for region: Region in world.regions.values():
		for zone in region.interiors:
			for shape in zone.get_children():
				if shape is CollisionShape3D and shape.shape is BoxShape3D:
					var size: Vector3 = (shape.shape as BoxShape3D).size
					rooms.append(AABB(shape.global_position - size / 2.0, size).grow(0.5))
	var near := _near(trees, crowns)
	var crowded := {}
	var around := {}
	var checked := 0
	var hidden: Array[String] = []
	var blocked: Array[String] = []
	for it: Interactable in world.find_children("*", "Interactable", true, false):
		var holder: Node3D = it.get_parent() if it.get_parent() is Wanderer else it
		var spot: Vector3 = holder.get_parent().to_global((holder as Wanderer).home) if holder is Wanderer else it.global_position
		if rooms.any(func(r: AABB) -> bool: return r.has_point(spot + Vector3.UP * 0.5)):
			continue
		checked += 1
		var yaw := _view_yaw(world, spot)
		var turned := near.map(func(t: Array) -> Array: return [t[0], spot + ((t[1] as Vector3) - spot).rotated(Vector3.UP, -yaw), t[2]])
		for t: Array in turned:
			_note(crowded, t, _covers(spot, t[1], t[2]), it.prompt)
			for k in 8:
				_note(around, t, _covers(spot + Vector3(3, 0, 0).rotated(Vector3.UP, TAU * k / 8.0), t[1], t[2]), it.prompt, NEARBY)
		var look := spot + Vector3(0, HEIGHT, 0)
		var camera := look + (Vector3(0, sin(deg_to_rad(PITCH)), cos(deg_to_rad(PITCH))) * DISTANCE).rotated(Vector3.UP, yaw)
		var ends := [spot + Vector3.UP * 0.5, spot + Vector3.UP * 0.9]
		for tree in trees:
			var box: AABB = crowns[tree.get_meta(&"prop")]
			var s := tree.global_basis.get_scale().x
			var centre := tree.global_transform * box.get_center()
			var radius := 0.42 * maxf(box.size.x, box.size.z) * s
			var low := tree.global_position.y + box.size.y * s * 0.35
			var high := tree.global_position.y + box.size.y * s
			var name := "%s %s at %s" % [it.prompt, tree.get_meta(&"prop"), Vector2(tree.global_position.x, tree.global_position.z).snapped(Vector2.ONE * 0.1)]
			if _through_crown(camera, ends, centre, radius, low, high):
				hidden.append(name)
			var trunk := Vector2(tree.global_position.x, tree.global_position.z)
			var at := Vector2(spot.x, spot.z)
			var toward := Vector2(camera.x - spot.x, camera.z - spot.z).normalized() * 4.0
			if Geometry2D.get_closest_point_to_segment(trunk, at, at + toward).distance_to(trunk) < 0.6:
				blocked.append(name)
	suite.check(checked > 200, "every outdoor spot is checked for a clear view (%d)" % checked)
	suite.check(hidden.is_empty(), "no tree crown hides a job, animal or thing to tap from the play camera %s" % str(hidden))
	suite.check(blocked.is_empty(), "no tree trunk stands on the walk in from the camera's side %s" % str(blocked))
	suite.check(crowded.is_empty(), "no tree fills the view at something to do %s" % [crowded])
	suite.check(around.is_empty(), "nor from three metres off on any side of it %s" % [around])
	_stepping_aside(suite, trees)
	_paths(suite, world, near)
	_crossings(suite)
	_sky_bench(suite, world)
	_behind_houses(suite, world)
	_feeding(suite, world)
	_skipping(suite, world)
	# The rule the regions use to move trees agrees with the camera.
	suite.check(Region.hides_view(Vector3(0, 0, 6), Vector3.ZERO) and not Region.hides_view(Vector3(0, 0, -3), Vector3.ZERO), "a tree south of a spot hides it, one north of it does not")
	suite.check(Region.hides_view(Vector3(6, 0, 0), Vector3.ZERO, PI / 2.0) and not Region.hides_view(Vector3(0, 0, 6), Vector3.ZERO, PI / 2.0), "a turned camera turns the rule with it")


## Signs, the story manger and the planted orchard are built by hand.
## They are absent from the list of imported trees above.
static func _crossings(suite: Node) -> void:
	var piano := Vector2(FloorPiano.KEY_W * FloorPiano.WHITE.size(), FloorPiano.KEY_L)
	var centre := Vector2(FloorPiano.PLACE.x, FloorPiano.PLACE.z)
	var keep_free := Rect2(centre - piano * .5, piano).grow(.85)
	var clear := func(p: Vector3) -> bool: return not keep_free.has_point(Vector2(p.x, p.z))
	suite.check(ValleyRegion.ORCHARD.all(clear), "even the grown apple trees leave every walking key clear")
	var manger: Vector3 = preload("res://scripts/world/discoveries/waterside.gd").SPOTS.nativity.pos
	suite.check(clear.call(manger), "the manger stays beside the piano and out of the keys")
	suite.check(not Region.hides_view(ValleyRegion.GARDEN_POST, Vector3(7.47, 0, 3)), "a child walking through Miriam's gate stays in view")
	suite.check(not Region.hides_view(ValleyRegion.CHAPEL_POST, Vector3(.6, 0, -21.4)), "the chapel sign leaves the fork in view")


## A tree between the lens and the child leaves the picture; one beside or
## behind the child, or off to the side, stays. (Region.steps_aside is what
## these checks go by, the leaf shader what the child sees.)
static func _stepping_aside(suite: Node, trees: Array[Node3D]) -> void:
	var lens := Vector3(0, 4.2, 8)
	var gone := func(x: float, z: float) -> float: return Region.steps_aside(Vector3(x, 0, z), 1.7, Vector3.ZERO, lens)
	suite.check(gone.call(0, 4) == 1.0 and gone.call(-2.2, 5) == 1.0 and gone.call(1.5, 1.2) == 1.0, "a tree in front of the child steps out of the picture")
	suite.check(gone.call(0, -2) == 0.0 and gone.call(1.5, 0.1) == 0.0 and gone.call(-4.5, 4) == 0.0, "a tree behind, beside or well to the side of the child stays")
	var turned := Region.steps_aside(Vector3(4, 0, 0), 1.7, Vector3.ZERO, Vector3(8, 4.2, 0))
	suite.check(turned == 1.0, "whichever way the camera looks")
	var plain := {}
	for tree in trees:
		for mi: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			for s in mi.get_surface_override_material_count():
				var m := mi.get_surface_override_material(s) as ShaderMaterial
				if m and not (m.shader == Style.shader("foliage") and float(m.get_shader_parameter("crown_reach")) > 0.3):
					plain[tree.get_meta(&"prop")] = true
	suite.check(plain.is_empty() and Style.shader("foliage").code.contains("steps_aside("), "every kind of tree is drawn that way %s" % [plain.keys()])


## From in front of the bench at the end of the village the camera keeps its
## distance. (The bread oven's chimney used to pull it in to two metres.)
static func _sky_bench(suite: Node, world: World) -> void:
	var bench: Vector3 = (world.regions["village"].get("overlook") as Interactable).global_position
	var pitch := deg_to_rad(11.0)
	var arm := Vector3(0, sin(pitch), cos(pitch)) * 8.8
	var space := world.get_world_3d().direct_space_state
	var stopped := 0
	for x: float in [-0.6, 0.0, 0.6, 1.2]:
		var look := bench + Vector3(x, 1.25, 1.1)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(look, look + arm, MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_ROOF)).is_empty():
			stopped += 1
	suite.check(stopped == 0, "nothing pulls the camera in at the sky bench (%d)" % stopped)
	var behind := bench + Vector3(-4.5, 1.25, 0.6)
	suite.check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(behind, behind + arm, MeshKit.LAYER_OBSTACLE)).is_empty(), "while the bakery's wall still does")


## Whichever side the child comes to the grain bin from, the hens gather in
## the picture. (From the path they used to peck off the bottom of the screen.)
static func _feeding(suite: Node, world: World) -> void:
	var home: Region = world.regions["home"]
	var grain: Vector3 = (home.get_node("Grain") as Node3D).global_position
	var bins := home.find_children("*", "Interactable", true, false).filter(func(it: Interactable) -> bool: return it.prompt == "Scatter grain for the hens")
	suite.check(bins.size() == 1, "the grain bin is by the coop")
	var lowest := 0.0
	for k in 8:
		var bin: Interactable = bins[0]
		var child := bin.global_position + Vector3.BACK.rotated(Vector3.UP, TAU * k / 8.0) * bin.reach
		var pitch := deg_to_rad(PITCH)
		var ahead := cos(pitch) * DISTANCE - (grain.z - child.z)
		var below := atan2(HEIGHT + sin(pitch) * DISTANCE, ahead) - pitch
		lowest = maxf(lowest, 0.5 + 0.5 * tan(below) / tan(deg_to_rad(FOV / 2.0)))
	suite.check(lowest < 0.86, "the hens come to their grain above the bottom buttons (%.2f of the way down)" % lowest)


## A skipping stone flies toward the camera. The view rises over the water, so
## all seven skips and the child are in the picture, and comes back with them.
static func _skipping(suite: Node, world: World) -> void:
	var spot := world.find_children("StoneSkipping", "", true, false)[0] as StoneSkipping
	var child := world.player
	var was := child.global_transform
	var zones := world.rig._zones
	world.rig._zones = []
	child.global_position = spot.to_global(StoneSkipping.SPOT + Vector3(-0.5, 0, -1.8))
	suite.check(spot._watch(child) and world.rig._zones.has(StoneSkipping.WATCH), "the view turns to the water as the stone flies")
	world.rig.snap()
	var camera := world.rig.camera
	var lost: Array[String] = []
	var hop := 2.4
	var z := child.global_position.z
	for skip in 8:
		var at := Vector3(child.global_position.x, 0.6, z) if skip == 0 else Vector3(child.global_position.x, Terrain.RIVER_LEVEL, z)
		var seen := camera.global_transform.affine_inverse() * at
		var up := seen.y / -seen.z / tan(deg_to_rad(camera.fov / 2.0))
		if seen.z >= 0.0 or absf(up) > 0.8:
			lost.append("%d at %.2f" % [skip, up])
		z += hop
		hop *= 0.68
	suite.check(lost.is_empty(), "the child and every skip are in the picture %s" % [lost])
	child.global_position += Vector3(-1.0, 0, 0)
	spot._process(0.01)
	suite.check(not world.rig._zones.has(StoneSkipping.WATCH) and not spot.is_processing(), "and the view follows the child again as soon as they walk off")
	child.global_transform = was
	world.rig._zones = zones
	world.rig.snap()


## From the path behind the cottage and the grove behind the chapel, the
## camera stops short of the roof and never slips in among the rafters. The
## way to the bridge runs clear of the eaves, so there it keeps its distance.
static func _behind_houses(suite: Node, world: World) -> void:
	var pitch := deg_to_rad(PITCH)
	var arm := Vector3(0, sin(pitch), cos(pitch)) * DISTANCE
	var space := world.get_world_3d().direct_space_state
	var inside: Array[String] = []
	var chapel: Vector3 = (world.regions["chapel"] as Node3D).global_position
	for wall: Array in [[Vector3.ZERO, -3.05, [-4.0, -2.0, 0.0, 2.0, 4.0], [-5.0, -7.5]], [chapel, -4.4, [-4.5, -2.0, 0.0, 2.0, 4.5], [-8.0, -10.0]]]:
		for x: float in wall[2]:
			for z: float in wall[3]:
				var look: Vector3 = wall[0] + Vector3(x, HEIGHT, z)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(look, look + arm, MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_ROOF))
				if hit.is_empty() or hit.position.z > wall[0].z + wall[1]:
					inside.append(str(look))
	suite.check(inside.is_empty(), "behind the cottage and the chapel the camera stays out of the roof %s" % [inside])
	var stopped: Array[String] = []
	for z in range(-10, 6):
		var look := Vector3(5.5, HEIGHT, z)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(look, look + arm, MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_ROOF)).is_empty():
			stopped.append(str(z))
	suite.check(stopped.is_empty(), "nothing pulls the camera in on the way to the bridge %s" % [stopped])
	# The view leans toward where the child is going, but less from close by:
	# behind the chapel the child stays well inside the picture.
	var child := world.player
	var rig := world.rig
	var was := child.global_transform
	var zones := rig._zones
	rig._zones = []
	child._walk_target = chapel + Vector3(-9.0, 0, -8.5)
	child.global_position = chapel + Vector3(9.0, 0, -8.5)
	rig.snap()
	var furthest := 0.0
	var closest := INF
	for k in 100:
		child.global_position = chapel + Vector3(9.0 - k * 0.15, 0, -8.5)
		rig._update(1.0 / 20.0, false)
		var middle := child.global_position + Vector3.UP * 0.6
		closest = minf(closest, rig.camera.global_position.distance_to(middle))
		furthest = maxf(furthest, absf(rig.camera.unproject_position(middle).x / rig.get_viewport().get_visible_rect().size.x - 0.5))
	rig._zones = zones
	child.stop()
	child.global_transform = was
	rig.snap()
	suite.check(closest < 4.0 and furthest < 0.38, "on the walk behind the chapel the child stays in the picture (%.2f of the way out, %.1f m away)" % [furthest * 2.0, closest])


## Every tree with the middle and half-size of its crown.
static func _near(trees: Array[Node3D], crowns: Dictionary) -> Array:
	var out: Array = []
	for tree in trees:
		var box: AABB = crowns[tree.get_meta(&"prop")]
		var own: float = (tree.get_child(0) as Node3D).scale.x / float(Props.catalog()["props"][str(tree.get_meta(&"prop"))].get("scale", 1.0))
		var wide := 0.44 * maxf(box.size.x, box.size.z) * own
		out.append([tree, tree.global_position + Vector3.UP * box.size.y * own * 0.64, Vector3(wide, 0.36 * box.size.y * own, wide)])
	return out


## Keeps the worst view each tree spoils, if it is worse than CROWDED.
static func _note(crowded: Dictionary, t: Array, share: float, from: String, most := CROWDED) -> void:
	if share <= most:
		return
	var tree: Node3D = t[0]
	var name := "%s at %s" % [tree.get_meta(&"prop"), Vector2(tree.global_position.x, tree.global_position.z).snapped(Vector2.ONE * 0.1)]
	if share > crowded.get(name, [0.0])[0]:
		crowded[name] = [share, "%d%% from %s" % [roundi(share * 100.0), from]]


## Walk every path in the valley a metre at a time, and stand all over the
## pets' pen, and look for a tree in the way. (Far places turn the camera,
## and slide their own trees.)
static func _paths(suite: Node, world: World, near: Array) -> void:
	var walked := 0
	var crowded := {}
	for id: String in ["valley", "home", "garden", "village", "chapel"]:
		for strip: Dictionary in (world.regions[id] as Region).clearings:
			if not strip.has("a"):
				continue
			var steps := maxi(1, int((strip["a"] as Vector2).distance_to(strip["b"])))
			for k in steps:
				var at: Vector2 = (strip["a"] as Vector2).lerp(strip["b"], float(k) / steps)
				walked += 1
				for t: Array in near:
					_note(crowded, t, _covers(Vector3(at.x, 0, at.y), t[1], t[2]), str(at.snapped(Vector2.ONE)))
	var pen: Vector3 = (world.regions["home"] as Region).PEN_AT
	for x in range(-2, 3):
		for z in range(-2, 3):
			for t: Array in near:
				_note(crowded, t, _covers(pen + Vector3(x, 0, z), t[1], t[2]), "the pets' pen")
	suite.check(walked > 150, "the valley's paths are walked from end to end (%d m)" % walked)
	suite.check(crowded.is_empty(), "no tree fills the view from a path or the pets' pen %s" % [crowded])
	# On the hills the roads are kept as clear: a tree close to the south of
	# one would fill the view of a walk there, so none is planted.
	suite.check(_covers(Vector3.ZERO, Vector3(0, 2.6, 5), Vector3(2.0, 1.6, 2.0), true) > CROWDED, "a hill tree just south of a road would fill the view")
	var road: Vector2 = Terrain.ROADS[0][0]
	suite.check(Forest.fills_road_view(road + Vector2(0, 5)), "so the forest leaves that ground open")


## The share of the screen a crown (an ellipsoid round `centre`) covers while
## the camera follows a child at `spot`. The hills' trees never step aside.
static func _covers(spot: Vector3, centre: Vector3, reach: Vector3, hill := false) -> float:
	var back := Vector3(0, sin(deg_to_rad(PITCH)), cos(deg_to_rad(PITCH)))
	var camera := spot + Vector3(0, HEIGHT, 0) + back * DISTANCE
	if centre.z + reach.z < spot.z or centre.z - reach.z > camera.z - 0.7 or absf(centre.x - spot.x) > 7.0 + reach.x:
		return 0.0
	if not hill and Region.steps_aside(centre, reach.x, spot, camera) == 1.0:
		return 0.0
	var squash := Vector3.ONE / reach
	var from := (camera - centre) * squash
	var half := tan(deg_to_rad(FOV / 2.0))
	var up := Vector3.RIGHT.cross(-back)
	var hits := 0
	for ix in 16:
		for iy in 12:
			var ray := (-back + Vector3.RIGHT * lerpf(-1.333, 1.333, (ix + 0.5) / 16.0) * half + up * lerpf(-1.0, 1.0, (iy + 0.5) / 12.0) * half) * squash
			var a := ray.dot(ray)
			var b := 2.0 * from.dot(ray)
			var inside := b * b - 4.0 * a * (from.dot(from) - 1.0)
			# In front of the near plane, and nearer than the child.
			if inside > 0.0 and (-b + sqrt(inside)) / (2.0 * a) > 0.8 and (-b - sqrt(inside)) / (2.0 * a) < DISTANCE:
				hits += 1
	return hits / 192.0


static func _through_crown(camera: Vector3, ends: Array, centre: Vector3, radius: float, low: float, high: float) -> bool:
	for end: Vector3 in ends:
		for k in 48:
			var p := camera.lerp(end, k / 48.0)
			if p.y > low and p.y < high and Vector2(p.x - centre.x, p.z - centre.z).length() < radius:
				return true
	return false


## Which way the camera looks at `spot`: some far places turn it.
static func _view_yaw(world: World, spot: Vector3) -> float:
	for region: Region in world.regions.values():
		if region is FarRegion and (region as FarRegion).area.has_point(Vector2(spot.x - region.global_position.x, spot.z - region.global_position.z)):
			return (region as FarRegion).view_yaw
	return 0.0
