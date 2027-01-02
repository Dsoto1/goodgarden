extends RefCounted
## Two painted fingerposts. The lane starts behind the camera at either end,
## so a down arrow on the near face points back along the wheel tracks.
const WIDTH := 2.24
const BOARD := 1.49


static func place(holder: Node3D, at: Vector3, barn: bool) -> Node3D:
	var post := Node3D.new()
	holder.add_child(post)
	post.name = "Signpost_farmlands" if barn else "WayHome"
	post.position = at
	post.rotation.y = -.26 if barn else PI - .2
	_carve(post, barn)
	StaticBatch.bake_accessories(post, true)
	for side: float in [-1, 1]:
		var label := Label3D.new()
		label.text = TranslationServer.translate("Farm" if barn else "Home")
		label.font = UiStyle.font()
		label.font_size = 80
		var width := label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x
		label.pixel_size = minf(.0056, 1.00 / maxf(width, 1))
		label.modulate = Color("fff4ce")
		label.outline_size = 0
		label.double_sided = false
		label.visibility_range_end = 28
		label.position = Vector3(.106 * side, BOARD + .018, .15 * side)
		label.rotation.y = PI if side < 0 else 0.0
		post.add_child(label)
	var prompt := "Walk to the farm" if barn else "Walk home"
	var it := Interactable.create(post, Vector3.ZERO, prompt, func() -> void:
		var world := holder.get_parent() as World
		if world and Roads.place_open("farmlands"):
			var lane := route(world, barn)
			# The sign stands beyond the beds. Join at the foot of
			# the hill, without doubling back to the cottage.
			world.player.walk_along(lane.slice(Roads.CART_TURN.size()) if barn else lane)
	, .21, 1.68)
	it.leaves_room = true
	it.icon = "cow" if barn else "home"
	it.reach = 2.0
	it.round_thing(Vector3.UP * BOARD, Vector2(WIDTH, .65), false)
	it.tap_box(Vector3.UP * BOARD, Vector3(WIDTH, .68, .54))
	return post


## Follow the wheel tracks rather than cutting through a vegetable bed
## or walking straight to the next bend along the very edge of the verge.
static func route(world: World, to_farm: bool) -> PackedVector3Array:
	var lane := PackedVector3Array([world.anchor("home_door").global_position])
	for p: Vector2 in Roads.CART_TURN + Terrain.ROADS[Roadside.FARM]:
		lane.append(Vector3(p.x, Terrain.height(p.x, p.y), p.y))
	lane.append(world.anchor("farmlands_arrive").global_position)
	if not to_farm:
		lane.reverse()
	# Omit the starting doorstep. The letter leads there first.
	return lane.slice(1)


## Whitewashed pasture rails behind the haystack flowers and on the mill
## bank, then two open wings framing the barn. Distances on the walking line,
## side, bays. Leave the nest (20), cottage (24), drover and ewe (30),
## mill (36) and ladybird (46) clear on both the outward and return trips.
const RAILS := [[11., -1., 4], [38.5, 1., 3], [50., -1., 5], [54., 1., 4]]


static func pastures(parent: Node3D) -> void:
	var field := Node3D.new()
	field.name = "PastureRails"
	parent.add_child(field)
	for row: Array in RAILS:
		var bays: int = row[2]
		var previous := Vector3.ZERO
		for i in bays + 1:
			var along: float = row[0] + 1.83 * i
			# Pull the end posts back in a little towards the yard.
			var offset := 3.95 - .68 * smoothstep(51., 61., along)
			var site := Roadside.spot(Roadside.FARM, along, row[1] * offset)
			var foot: Vector3 = site.pos
			var end := i == 0 or i == bays
			var width := .21 if end else .154
			var top := .88 if end else .76
			MeshKit.box(field, Vector3(width, top + .18, width), foot + Vector3.UP * (top - .18) * .5, "wood", false, site.yaw)
			if end:
				MeshKit.box(field, Vector3(.284, .073, .284), foot + Vector3.UP * top, "plaster_warm", false, site.yaw)
				MeshKit.roof(field, .31, .16, .3, foot + Vector3.UP * (top + .103), "roof_red", site.yaw)
				MeshKit.cylinder(field, .159, .213, .24, foot + Vector3.UP * .064, "stone_dark", 7)
			if i > 0:
				# Span the actual post heights on the hill. No colliders, scripts,
				# or shadows. The entire verge becomes one static mesh.
				var span := foot - previous
				for h: float in [.29, .614]:
					var rail := MeshKit.box(field, Vector3(.082, .129, span.length()), (foot + previous) * .5 + Vector3.UP * h, "plaster_warm")
					rail.rotation = Vector3(-asin(span.y / span.length()), atan2(span.x, span.z), 0)
			previous = foot
	StaticBatch.bake_accessories(field, true)
	var batch: MeshInstance3D = field.get_node("Batched")
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.visibility_range_end = 44.


## Loose drifts at the foot of the rails and on the ewe's bank. Keep the
## total number of bunches and the warm-weather MultiMesh unchanged.
static func flowers(parent: Node3D) -> void:
	var bunches := MultiMesh.new()
	bunches.transform_format = MultiMesh.TRANSFORM_3D
	bunches.mesh = GroundCover.flower_drift("flower_a")
	var roots: Array[Transform3D] = []
	for bank: Vector3 in [Vector3(11,-1,6), Vector3(26,1,7), Vector3(39,1,5), Vector3(51,-1,7), Vector3(55,1,7)]:
		for i in int(bank.z):
			var t := float(i) + bank.x
			var at: Vector3 = Roadside.spot(Roadside.FARM, bank.x + .68*i, bank.y*(3.08+.41*sin(t*2.14))).pos
			roots.append(Transform3D(Basis(Vector3.UP,t*2.47).scaled(Vector3.ONE*(1.23+.24*cos(t*2.27))),at))
	bunches.instance_count = roots.size()
	for i in roots.size():
		bunches.set_instance_transform(i, roots[i])
	var blossoms := MultiMeshInstance3D.new()
	blossoms.name = "RoadFlowers"
	blossoms.multimesh = bunches
	blossoms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blossoms.visibility_range_end = 38.
	parent.add_child(blossoms)


static func _carve(post: Node3D, barn: bool) -> void:
	MeshKit.cylinder(post, .17, .265, .39, Vector3(0, .115, 0), "stone_dark", 7)
	MeshKit.box(post, Vector3(.19, 1.83, .17), Vector3(0, .935, 0), "wood_dark")
	for y: float in [.35, 1.83]:
		MeshKit.box(post, Vector3(.275, .083, .254), Vector3(0, y, 0), "wood_light")
	# Paired ears of ripe wheat above a little brass ferrule.
	MeshKit.cylinder(post, .085, .108, .16, Vector3(0, 1.92, 0), "way_pine", 8)
	for d: float in [-1, 1]:
		MeshKit.box(post, Vector3(.036, .324, .034), Vector3(.08 * d, 2.095, 0), "gold").rotation.z = -.45 * d
		for n in 3:
			for s: float in [-1, 1]:
				var pos := Vector3(d * (.089 + .044 * n + s * .048), 2.114 + .084 * n - .024 * s, 0)
				MeshKit.sphere(post, .068, pos, "glass_gold", Vector3(.62, 1.24, .76), 6, 3).rotation.z = -d * (.45 + s * .78)
	MeshKit.box(post, Vector3(WIDTH, .62, .19), Vector3(0, BOARD, 0), "wood_dark")
	for side: float in [-1, 1]:
		var face := Node3D.new()
		post.add_child(face)
		face.position.y = BOARD
		face.rotation.y = PI if side < 0 else 0.0
		MeshKit.box(face, Vector3(WIDTH - .042, .58, .03), Vector3(0, 0, .105), "wood_light")
		MeshKit.box(face, Vector3(WIDTH - .11, .511, .023), Vector3(0, 0, .127), "way_pine" if barn else "way_blue")
		var up := -side
		MeshKit.box(face, Vector3(.078, .343, .028), Vector3(.868, -.018 * up, .153), "glass_gold")
		for d: float in [-1, 1]:
			MeshKit.box(face, Vector3(.072, .223, .038), Vector3(.868 + d * .068, .092*up, .159), "glass_gold").rotation.z = d*up*.758
		var badge := Node3D.new()
		face.add_child(badge)
		badge.position = Vector3(-.747, 0, .15)
		MeshKit.cylinder(badge, .346, .346, .049, Vector3.ZERO, "way_honey", 14).rotation.x = PI / 2
		MeshKit.cylinder(badge, .318, .318, .023, Vector3(0, 0, .033), "gold", 14).rotation.x = PI / 2
		MeshKit.cylinder(badge, .29, .29, .018, Vector3(0, 0, .051), "cloth_cream", 14).rotation.x = PI / 2
		if barn:
			_barn(badge)
		else:
			_home(badge)


static func _barn(p: Node3D) -> void:
	MeshKit.box(p, Vector3(.351, .238, .024), Vector3(0, -.055, .069), "roof_red")
	MeshKit.roof(p, .374, .142, .026, Vector3(0, .128, .069), "roof_red")
	for d: float in [-1, 1]:
		MeshKit.box(p, Vector3(.049, .253, .038), Vector3(.093 * d, .135, .084), "way_honey").rotation.z = d * .96
		MeshKit.box(p, Vector3(.034, .246, .025), Vector3(0, -.072, .091 + d * .002), "white").rotation.z = d * .796
		MeshKit.box(p, Vector3(.031, .204, .026), Vector3(.108 * d, -.076, .09), "white")
	MeshKit.box(p, Vector3(.238, .032, .027), Vector3(0, .028, .089), "white")
	MeshKit.box(p, Vector3(.071, .062, .025), Vector3(0, .102, .09), "way_honey")


static func _home(p: Node3D) -> void:
	MeshKit.box(p, Vector3(.351, .232, .024), Vector3(0, -.047, .069), "cloth_blue")
	MeshKit.box(p, Vector3(.068, .161, .028), Vector3(.118, .103, .07), "way_russet")
	MeshKit.roof(p, .447, .177, .046, Vector3(0, .131, .084), "bird_wing")
	MeshKit.box(p, Vector3(.091, .177, .028), Vector3(0, -.077, .089), "way_blue")
	for d: float in [-1, 1]:
		MeshKit.box(p, Vector3(.065, .087, .026), Vector3(.111 * d, -.02, .089), "lantern")
