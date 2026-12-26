extends RoomRegion
## Up the ladder: the inside of the treehouse Mr. Amos built for the village
## children. The oak comes up through the floor, his drawing is pinned to the
## wall beside theirs, and the things they have collected are along the shelf.
## Made when the ladder is climbed and put away afterwards, like the rooms
## behind the painted doors, and it shares their walking map.

const Art := preload("res://scripts/world/soul/story_art.gd")
const ID := "visit_treehouse"
## Its own floor in the row of rooms off the map (see Visits): a slot no
## house number uses.
const PLACE := Vector3(2200.0, 0, 60 * 32.0)
const SIZE := Vector2(5.6, 4.4)
const TRUNK := Vector3(-1.55, 0, -1.15)

var ground: RID
var dress := "Autumn"
var birdhouse := false
var way_out: Interactable


## Whether `here` (in the world) is up in the treehouse.
static func holds(here: Vector3) -> bool:
	return absf(here.x - PLACE.x) < 6.0 and absf(here.z - PLACE.z) < 5.0


func add_discovery_zone(center: Vector3, size: Vector3) -> Zone:
	# A hideaway, not a place to travel to on the map.
	return add_place_zone(region_id, center, size)


func add_camera_zone(center: Vector3, size: Vector3, framing: Dictionary) -> Zone:
	framing.room_center = global_position + Vector3(0, 0.9, 0.1)
	framing.pitch = 40.0
	framing.distance = 8.4
	framing.fov = 43.0
	return super.add_camera_zone(center, size, framing)


func build() -> void:
	floor_color = "wood_light"
	wall_color = "wood"
	trim_color = "wood_dark"
	room(SIZE, "treehouse_foot", "Climb back down")
	for child in get_children():
		if child.is_in_group("room_exits"):
			way_out = child
			way_out.icon = "door"
	var art := Art.new()
	art.seeded(53)
	_boards(art)
	_oak(art)
	_window(art)
	_wall_things(art)
	_floor_things(art)
	if dress == "Winter":
		_winter(art)
	StaticBatch.mark_live(art.finish(self, "TreehouseInside"))
	MeshKit.solid(self, Vector3(0.95, 2.0, 0.95), TRUNK + Vector3.UP)
	MeshKit.solid(self, Vector3(1.5, 0.8, 0.5), Vector3(1.3, 0.4, -1.9))
	MeshKit.solid(self, Vector3(0.6, 0.8, 0.6), Vector3(2.2, 0.4, 0.9))
	MeshKit.solid(self, Vector3(0.56, 0.8, 0.96), Vector3(-2.3, 0.4, 0.1))
	RestSpots.furniture(self, "stool", Vector3(-0.2, 0, -0.9), 0.0)
	StaticBatch.merge(self, INF)
	# Only these four walls are read for the walking ground.
	var walk := NavigationMesh.new()
	walk.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	walk.geometry_collision_mask = MeshKit.LAYER_GROUND | MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE
	walk.agent_height = 1.25
	walk.agent_radius = 0.25
	walk.agent_max_climb = 0.25
	walk.filter_baking_aabb = AABB(Vector3(-SIZE.x / 2.0 + 0.3, -1, -SIZE.y / 2.0 + 0.3), Vector3(SIZE.x - 0.6, 5, SIZE.y - 0.6))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(walk, source, self)
	NavigationServer3D.bake_from_source_geometry_data(walk, source)
	var nav := NavigationRegion3D.new()
	nav.navigation_mesh = walk
	nav.set_navigation_map(ground)
	add_child(nav)


## Board walls with their battens, the plates and rafters of the roof, and
## floorboards running the length of the room.
func _boards(art: Art) -> void:
	var half := SIZE / 2.0
	for k in 15:
		var x := -half.x + 0.2 + k * (SIZE.x - 0.4) / 14.0
		art.box(Vector3(x, 1.25, -half.y + 0.012), Vector3(0.05, 2.5, 0.024), Art.WOOD_DARK)
	for k in 11:
		var z := -half.y + 0.25 + k * (SIZE.y - 0.5) / 10.0
		for s: float in [-1.0, 1.0]:
			art.box(Vector3(s * (half.x - 0.012), 1.25, z), Vector3(0.024, 2.5, 0.05), Art.WOOD_DARK)
	for k in 14:
		var z := -half.y + (k + 0.5) * SIZE.y / 14.0
		art.box(Vector3(0, 0.004, z), Vector3(SIZE.x - 0.04, 0.008, 0.012), Art.TIMBER_OLD)
	# The roof's shape along the back wall: two rafters meeting at the ridge.
	var peak := Vector3(0, 3.3, -half.y + 0.08)
	for s: float in [-1.0, 1.0]:
		art.beam(Vector3(s * half.x, 2.45, -half.y + 0.08), peak, 0.12, 0.12, Art.TIMBER)
		art.box(Vector3(s * (half.x - 0.07), 2.5, 0), Vector3(0.14, 0.12, SIZE.y), Art.TIMBER)
	art.box(Vector3(0, 2.5, -half.y + 0.07), Vector3(SIZE.x, 0.12, 0.14), Art.TIMBER)
	art.beam(Vector3(-1.0, 2.95, -half.y + 0.09), Vector3(1.0, 2.95, -half.y + 0.09), 0.08, 0.1, Art.TIMBER, 0.0, PI / 2.0)
	# A string of little flags the children cut out.
	var line := Trimmings.swag(Vector3(-half.x + 0.15, 2.3, -half.y + 0.1), Vector3(half.x - 0.15, 2.3, -half.y + 0.1), 0.07, 16)
	for i in line.size() - 1:
		art.stick(line[i], line[i + 1], 0.005, Art.TWINE, 1.0, 0.0, 4)
		if i % 2 == 0 and absf(line[i].x - TRUNK.x) > 0.6:
			art.box(line[i] + Vector3(0.0, -0.09, 0.005), Vector3(0.13, 0.16, 0.006), [Art.RED, Art.GOLD, Art.BLUE, Art.CREAM, Art.PINE_LIGHT][(i / 2) % 5], Basis(Vector3.BACK, 0.06 * (i % 3 - 1)))


## The oak itself, coming up through the floor and out through the roof.
func _oak(art: Art) -> void:
	var bark := Art.BARK
	art.stick(TRUNK, TRUNK + Vector3(0.05, 3.5, -0.12), 0.46, bark, 0.8, 0.0, 11)
	# Ridges of bark running up it, and a knot hole.
	for k in 11:
		var a := k * TAU / 11.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		art.stick(TRUNK + out * 0.45, TRUNK + out * 0.36 + Vector3(0.05, 3.5, -0.12), 0.07, bark.darkened(0.14) if k % 2 else bark.lightened(0.07), 0.7, 0.0, 5)
	art.ball(TRUNK + Vector3(0.2, 1.55, 0.38), 0.09, bark.darkened(0.45), Vector3(0.8, 1.2, 0.35), 0.0, Basis(Vector3.UP, 0.5), 7)
	for k in 7:
		var a := k * TAU / 7.0 + 0.3
		var foot := TRUNK + Vector3(cos(a), 0, sin(a)) * 0.4
		art.stick(foot + Vector3(cos(a), 0, sin(a)) * 0.12, foot + Vector3(0, 0.55, 0), 0.1, bark.darkened(0.06), 0.5, 0.0, 6)
	art.stick(TRUNK + Vector3(0.2, 2.0, 0.1), TRUNK + Vector3(1.35, 3.3, 0.3), 0.15, bark, 0.6, 0.0, 8)
	# The floor is cut round it, with a collar of short boards.
	for k in 12:
		var a := k * TAU / 12.0
		art.box(TRUNK + Vector3(cos(a), 0, sin(a)) * 0.6 + Vector3.UP * 0.012, Vector3(0.3, 0.024, 0.16), Art.TIMBER if k % 2 else Art.TIMBER_PALE, Basis(Vector3.UP, -a + PI / 2.0))
	# How tall each of them was the day it was finished: three chalk lines
	# and a ribbon apiece.
	var marks := [[0.92, Art.BLUE], [1.02, Art.GOLD], [1.1, Art.RED]]
	for k in marks.size():
		var a := 0.9 + k * 0.42
		var at := TRUNK + Vector3(sin(a), 0, cos(a)) * 0.44 + Vector3.UP * float(marks[k][0])
		art.box(at, Vector3(0.14, 0.014, 0.01), Art.CHALK, Basis(Vector3.UP, a))
		art.bow(at + Vector3(sin(a), 0, cos(a)) * 0.02 + Vector3(0, 0.05, 0), 0.08, Basis(Vector3.UP, a), marks[k][1])


## A window in the back wall, with the crown of the oak outside it.
func _window(art: Art) -> void:
	var at := Vector3(1.3, 1.55, -SIZE.y / 2.0 + 0.03)
	var snow := dress == "Winter"
	art.box(at, Vector3(1.2, 0.95, 0.03), Color("bfe3ee") if not snow else Color("dfe9f2"))
	var leaf := {"Autumn": Art.RUSSET, "Winter": Art.SNOW}.get(dress, Art.LEAF) as Color
	for k in 9:
		var p := at + Vector3(art.rand(-0.5, 0.5), art.rand(-0.1, 0.4), 0.018)
		if snow and k % 2:
			art.stick(p + Vector3(-0.2, -0.05, 0), p + Vector3(0.2, 0.06, 0), 0.016, Art.BARK, 0.6, 0.0, 4)
		else:
			art.ball(p, art.rand(0.1, 0.17), leaf.lerp(Art.LEAF_DARK if not snow else Art.SNOW, art.rand(0.0, 0.4)), Vector3(1, 0.9, 0.08), 0.0, Basis.IDENTITY, 7)
	for s: float in [-1.0, 1.0]:
		art.box(at + Vector3(s * 0.63, 0, 0.03), Vector3(0.08, 1.08, 0.06), Art.WOOD)
		art.box(at + Vector3(0, s * 0.5, 0.03), Vector3(1.34, 0.08, 0.06), Art.WOOD)
		# Gingham curtains tied back.
		art.box(at + Vector3(s * 0.5, 0.05, 0.05), Vector3(0.2, 0.86, 0.02), Art.RED)
		for k in 4:
			art.box(at + Vector3(s * 0.5, 0.36 - k * 0.22, 0.062), Vector3(0.2, 0.05, 0.004), Art.CREAM)
		art.box(at + Vector3(s * 0.5, -0.12, 0.065), Vector3(0.22, 0.035, 0.01), Art.GOLD)
	art.box(at + Vector3(0, 0, 0.035), Vector3(0.035, 0.95, 0.03), Art.WOOD)
	art.box(at + Vector3(0, -0.56, 0.12), Vector3(1.4, 0.05, 0.22), Art.TIMBER)
	# A spyglass on the sill for watching the sheep.
	art.stick(at + Vector3(-0.3, -0.5, 0.14), at + Vector3(0.02, -0.5, 0.2), 0.03, Art.WOOD, 0.75, 0.0, 7)
	art.stick(at + Vector3(-0.3, -0.5, 0.14), at + Vector3(-0.26, -0.5, 0.147), 0.034, Art.GOLD, 1.0, 0.0, 7)
	art.stick(at + Vector3(-0.02, -0.5, 0.19), at + Vector3(0.02, -0.5, 0.2), 0.026, Art.GOLD, 1.0, 0.0, 7)
	if snow and birdhouse:
		# The robin from the nest box, come round to look in.
		var bird := at + Vector3(0.38, -0.42, 0.03)
		art.ball(bird, 0.06, Art.WOOD, Vector3(1.0, 0.95, 0.5), 0.0, Basis.IDENTITY, 7)
		art.ball(bird + Vector3(0, -0.005, 0.02), 0.045, Art.CARROT.lerp(Art.RED, 0.4), Vector3(1.0, 0.95, 0.4), 0.0, Basis.IDENTITY, 6)
		art.ball(bird + Vector3(0, 0.05, 0.02), 0.035, Art.WOOD, Vector3(1, 1, 0.6), 0.0, Basis.IDENTITY, 6)


## Mr. Amos's drawing, the children's own, and a shelf of treasures.
func _wall_things(art: Art) -> void:
	var wall := -SIZE.y / 2.0 + 0.03
	# His plan of the house, a little dog-eared now.
	var plan := Vector3(-0.35, 1.6, wall)
	art.box(plan, Vector3(0.62, 0.48, 0.008), Art.CREAM, Basis(Vector3.BACK, 0.04))
	for line: Array in [[-0.14, -0.12, 0.14, -0.12], [-0.14, -0.12, -0.14, 0.04], [0.14, -0.12, 0.14, 0.04], [-0.18, 0.04, 0.0, 0.16], [0.18, 0.04, 0.0, 0.16], [-0.18, 0.04, 0.18, 0.04], [0.0, -0.2, 0.0, -0.12]]:
		art.stick(plan + Vector3(line[0], line[1], 0.008), plan + Vector3(line[2], line[3], 0.008), 0.006, Art.COAL, 1.0, 0.0, 4)
	for k in 5:
		art.ball(plan + Vector3(-0.2 + k * 0.1, 0.16 + 0.03 * (k % 2), 0.008), 0.035, Art.PINE_LIGHT, Vector3(1, 1, 0.15), 0.0, Basis.IDENTITY, 6)
	for x: float in [-0.27, 0.27]:
		art.ball(plan + Vector3(x, 0.2, 0.008), 0.014, Art.RED, Vector3(1, 1, 0.5), 0.0, Basis.IDENTITY, 5)
	# Three drawings of the children's own: a sun, a flower and the oak.
	var sheet := Vector3(0.25, 1.15, wall)
	for k in 3:
		var at := sheet + Vector3(-0.72 + k * 0.33, 0.02 * (k % 2), 0)
		art.box(at, Vector3(0.26, 0.3, 0.006), Art.CREAM, Basis(Vector3.BACK, 0.07 * (k - 1)))
		match k:
			0:
				art.ball(at + Vector3(0, 0.02, 0.006), 0.07, Art.GOLD, Vector3(1, 1, 0.1), 0.0, Basis.IDENTITY, 8)
			1:
				art.stick(at + Vector3(0, -0.11, 0.006), at + Vector3(0, 0.02, 0.006), 0.008, Art.STEM, 1.0, 0.0, 4)
				art.ball(at + Vector3(0, 0.05, 0.006), 0.055, Art.PETAL.pink, Vector3(1, 1, 0.1), 0.0, Basis.IDENTITY, 7)
			2:
				art.stick(at + Vector3(0, -0.11, 0.006), at + Vector3(0, 0.0, 0.006), 0.016, Art.BARK, 1.0, 0.0, 4)
				art.ball(at + Vector3(0, 0.05, 0.006), 0.075, Art.LEAF, Vector3(1, 0.9, 0.1), 0.0, Basis.IDENTITY, 7)
				art.box(at + Vector3(0, -0.01, 0.009), Vector3(0.07, 0.05, 0.004), Art.TIMBER)
	# The treasure shelf under the window: a low bench of offcuts.
	var bench := Vector3(1.3, 0, -1.9)
	art.box(bench + Vector3(0, 0.42, 0), Vector3(1.5, 0.05, 0.46), Art.TIMBER)
	for e: float in [-0.65, 0.65]:
		art.box(bench + Vector3(e, 0.2, 0), Vector3(0.06, 0.4, 0.42), Art.TIMBER_OLD)
	art.box(bench + Vector3(0, 0.12, 0), Vector3(1.26, 0.04, 0.4), Art.TIMBER_OLD)
	var top := bench + Vector3(0, 0.445, 0)
	# A jar of acorns, a feather in a pot, three smooth stones, a pine cone
	# and a little boat.
	art.stick(top + Vector3(-0.55, 0, 0), top + Vector3(-0.55, 0.2, 0), 0.075, Color("cfe6e6"), 1.0, 0.0, 9)
	for k in 6:
		art.ball(top + Vector3(-0.55 + cos(k * 1.2) * 0.035, 0.04 + (k / 3) * 0.05, sin(k * 1.2) * 0.035), 0.03, Art.SEED, Vector3(1, 1.2, 1), 0.0, Basis.IDENTITY, 5)
	art.pot(top + Vector3(-0.25, 0, 0.04), 0.06)
	art.stick(top + Vector3(-0.25, 0.08, 0.04), top + Vector3(-0.2, 0.4, 0.02), 0.005, Art.CREAM, 1.0, 0.0, 4)
	art.ball(top + Vector3(-0.21, 0.31, 0.025), 0.05, Art.BLUE.lightened(0.3), Vector3(0.45, 2.0, 0.1), 0.0, Basis(Vector3.BACK, -0.15), 6)
	for k in 3:
		art.stone(top + Vector3(0.02 + k * 0.1, 0.02, 0.06 - (k % 2) * 0.08), 0.04 - k * 0.006, Vector3(1.0, 0.55, 0.8), k * 1.1, [Art.STONE, Art.STONE_DARK, Art.CREAM][k], 0.0)
	for k in 4:
		art.ball(top + Vector3(0.36, 0.03 + k * 0.03, 0), 0.045 - k * 0.008, Art.BRAMBLE, Vector3(1, 0.8, 1), 0.0, Basis(Vector3.UP, k), 6)
	art.box(top + Vector3(0.58, 0.03, 0.02), Vector3(0.2, 0.05, 0.08), Art.RED, Basis(Vector3.UP, 0.3))
	art.stick(top + Vector3(0.58, 0.05, 0.02), top + Vector3(0.58, 0.24, 0.02), 0.006, Art.TIMBER_PALE, 1.0, 0.0, 4)
	art.box(top + Vector3(0.6, 0.16, 0.03), Vector3(0.1, 0.12, 0.004), Art.CREAM, Basis(Vector3.UP, 0.3))
	# Below, apples hauled up in the bucket (in the cold, a tin of biscuits).
	if dress == "Winter":
		art.stick(bench + Vector3(-0.3, 0.14, 0), bench + Vector3(-0.3, 0.28, 0), 0.12, Art.RED, 1.0, 0.0, 10)
		art.stick(bench + Vector3(-0.3, 0.28, 0), bench + Vector3(-0.3, 0.3, 0), 0.125, Art.GOLD, 1.0, 0.0, 10)
	else:
		for k in 5:
			art.ball(bench + Vector3(-0.42 + k * 0.11, 0.19, 0.02 * (k % 2)), 0.05, Art.RED if k % 2 else Art.PINE_LIGHT, Vector3.ONE, 0.0, Basis.IDENTITY, 7)
	# A lantern on a nail, for dusk.
	var nail := Vector3(-2.3, 2.0, wall + 0.04)
	art.stick(nail, nail + Vector3(0, -0.12, 0.05), 0.005, Art.COAL, 1.0, 0.0, 4)
	art.box(nail + Vector3(0, -0.25, 0.06), Vector3(0.13, 0.2, 0.13), Art.GOLD.lightened(0.3))
	for s: float in [-1.0, 1.0]:
		art.box(nail + Vector3(0, -0.25 + s * 0.11, 0.06), Vector3(0.16, 0.025, 0.16), Art.COAL)
		for e: float in [-1.0, 1.0]:
			art.box(nail + Vector3(s * 0.065, -0.25, 0.06 + e * 0.065), Vector3(0.015, 0.2, 0.015), Art.COAL)


## A rag rug with cushions round it, and a crate for a table.
func _floor_things(art: Art) -> void:
	var rug := Vector3(0.45, 0.01, 0.35)
	var rings := [[1.05, Art.QUILT_RED], [0.86, Art.CREAM], [0.66, Art.QUILT_BLUE], [0.44, Art.GOLD], [0.22, Art.QUILT_RED]]
	for k in rings.size():
		var r: float = rings[k][0]
		art.ball(rug + Vector3.UP * k * 0.004, r, rings[k][1], Vector3(1.0, 0.006 / r, 0.8), 0.0, Basis.IDENTITY, 18)
	var cushions := [[Vector3(-0.55, 0, 0.75), Art.RED], [Vector3(0.5, 0, 1.15), Art.GOLD], [Vector3(1.35, 0, 0.1), Art.BLUE]]
	for k in cushions.size():
		var at: Vector3 = cushions[k][0]
		art.ball(at + Vector3.UP * 0.09, 0.26, cushions[k][1], Vector3(1.0, 0.36, 1.0), 0.0, Basis(Vector3.UP, k * 0.7), 10)
		art.ball(at + Vector3.UP * 0.18, 0.03, Art.CREAM, Vector3(1, 0.5, 1), 0.0, Basis.IDENTITY, 6)
	# The crate table: a tin mug, and a book left open face down.
	var crate := Vector3(2.2, 0, 0.9)
	art.box(crate + Vector3(0, 0.22, 0), Vector3(0.56, 0.44, 0.56), Art.TIMBER_OLD)
	for y: float in [0.08, 0.36]:
		art.box(crate + Vector3(0, y, 0.285), Vector3(0.6, 0.08, 0.02), Art.TIMBER)
	art.stick(crate + Vector3(-0.12, 0.44, 0.05), crate + Vector3(-0.12, 0.54, 0.05), 0.045, Color("c9d4dc"), 1.0, 0.0, 8)
	for s: float in [-1.0, 1.0]:
		art.box(crate + Vector3(0.12, 0.465, -0.04), Vector3(0.2, 0.012, 0.15), Art.PINE, Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, s * 0.22))
	# The hoist's rope, coiled where it comes in.
	var coil := Vector3(-2.3, 0, 1.3)
	for k in 3:
		var r := 0.2 - k * 0.02
		for i in 12:
			var a := i * TAU / 12.0 + k * 0.3
			var b := a + TAU / 12.0
			art.stick(coil + Vector3(cos(a) * r, 0.025 + k * 0.045, sin(a) * r), coil + Vector3(cos(b) * r, 0.025 + k * 0.045, sin(b) * r), 0.026, Art.ROPE if (i + k) % 2 else Art.ROPE.darkened(0.08), 1.0, 0.0, 5)
	# A chest for dressing up, a shelf of books above it, and a game of
	# noughts and crosses chalked on a slate.
	var chest := Vector3(-2.3, 0, 0.1)
	art.box(chest + Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.9), Art.BLUE.darkened(0.2))
	art.box(chest + Vector3(0, 0.43, 0), Vector3(0.54, 0.07, 0.94), Art.BLUE.darkened(0.32))
	for z: float in [-0.3, 0.3]:
		art.box(chest + Vector3(0.0, 0.22, z), Vector3(0.52, 0.47, 0.06), Art.GOLD.darkened(0.2))
	art.box(chest + Vector3(0.262, 0.3, 0), Vector3(0.02, 0.09, 0.08), Art.GOLD)
	art.box(chest + Vector3(0.02, 0.5, -0.1), Vector3(0.4, 0.07, 0.5), Art.QUILT_RED, Basis(Vector3.UP, 0.12))
	art.box(chest + Vector3(0.02, 0.56, -0.08), Vector3(0.36, 0.05, 0.44), Art.CREAM, Basis(Vector3.UP, 0.05))
	var shelf := Vector3(-SIZE.x / 2.0 + 0.13, 1.35, 0.1)
	art.box(shelf, Vector3(0.24, 0.035, 1.0), Art.TIMBER)
	for z: float in [-0.4, 0.4]:
		art.beam(shelf + Vector3(-0.1, -0.2, z), shelf + Vector3(0.1, -0.02, z), 0.03, 0.03, Art.TIMBER_OLD)
	var spine := -0.42
	for k in 8:
		var thick := 0.05 + 0.02 * ((k * 3) % 3)
		var tall := 0.2 + 0.03 * ((k * 5) % 4)
		art.box(shelf + Vector3(0.0, 0.018 + tall / 2.0, spine + thick / 2.0), Vector3(0.17, tall, thick - 0.006), [Art.RED, Art.PINE, Art.GOLD, Art.BLUE, Art.DEEP_RED, Art.CREAM][k % 6], Basis(Vector3.RIGHT, 0.0 if k < 7 else -0.3))
		spine += thick
	art.pot(shelf + Vector3(0.0, 0.018, 0.36), 0.055)
	art.daisy(shelf + Vector3(0.0, 0.08, 0.36), 0.16, Art.PETAL.white, Art.GOLD, 0.05)
	art.daisy(shelf + Vector3(0.02, 0.08, 0.39), 0.12, Art.PETAL.pink, Art.GOLD, 0.045)
	var slate := Vector3(SIZE.x / 2.0 - 0.02, 1.45, -0.5)
	var flat := Basis(Vector3.UP, -PI / 2.0)
	art.box(slate, Vector3(0.62, 0.5, 0.03), Art.TIMBER_OLD, flat)
	art.box(slate - Vector3(0.012, 0, 0), Vector3(0.54, 0.42, 0.03), Art.SLATE, flat)
	for k in 2:
		art.box(slate + Vector3(-0.03, 0, -0.06 + k * 0.12), Vector3(0.008, 0.34, 0.01), Art.CHALK)
		art.box(slate + Vector3(-0.03, -0.06 + k * 0.12, 0), Vector3(0.008, 0.01, 0.34), Art.CHALK)
	for mark: Array in [[-1, 1, true], [0, 0, true], [1, 1, false], [1, -1, true], [-1, -1, false], [0, 1, false]]:
		var at := slate + Vector3(-0.032, float(mark[1]) * 0.12, float(mark[0]) * 0.12)
		if mark[2]:
			for turn: float in [-0.78, 0.78]:
				art.box(at, Vector3(0.008, 0.09, 0.012), Art.CHALK, Basis(Vector3.RIGHT, turn))
		else:
			for i in 8:
				var a := i * TAU / 8.0
				var b := a + TAU / 8.0
				art.stick(at + Vector3(0, sin(a), cos(a)) * 0.035, at + Vector3(0, sin(b), cos(b)) * 0.035, 0.005, Art.CHALK, 1.0, 0.0, 4)
	art.box(slate + Vector3(-0.05, -0.27, 0), Vector3(0.07, 0.02, 0.6), Art.TIMBER_OLD)
	art.stick(slate + Vector3(-0.06, -0.25, 0.1), slate + Vector3(-0.06, -0.25, 0.17), 0.011, Art.CHALK, 1.0, 0.0, 5)


## Quilts, and a nest of pillows by the trunk.
func _winter(art: Art) -> void:
	var pile := Vector3(2.3, 0, -0.45)
	for k in 3:
		art.box(pile + Vector3(0, 0.05 + k * 0.09, 0), Vector3(0.6, 0.085, 0.46), [Art.QUILT_BLUE, Art.CREAM, Art.QUILT_RED][k], Basis(Vector3.UP, 0.1 * (k - 1)))
	var spread := Vector3(-0.6, 0.022, -0.2)
	art.box(spread, Vector3(1.1, 0.02, 0.8), Art.QUILT_BLUE, Basis(Vector3.UP, 0.25))
	for k in 12:
		var at := Vector3(-0.38 + (k % 4) * 0.25, 0.012, -0.26 + (k / 4) * 0.25)
		art.box(spread + Basis(Vector3.UP, 0.25) * at, Vector3(0.2, 0.006, 0.2), Art.CREAM if (k + k / 4) % 2 else Art.QUILT_RED, Basis(Vector3.UP, 0.25))
	art.ball(Vector3(-0.95, 0.12, -0.6), 0.2, Art.CREAM, Vector3(1.3, 0.5, 0.9), 0.0, Basis(Vector3.UP, 0.5), 9)
	# Paper snowflakes on the window glass.
	var glass := Vector3(1.3, 1.55, -SIZE.y / 2.0 + 0.05)
	for k in 3:
		art.star(glass + Vector3(-0.3 + k * 0.3, 0.22 - 0.1 * (k % 2), 0), 0.07, Basis(Vector3.BACK, k * 0.4), Art.SNOW)
