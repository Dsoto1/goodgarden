extends RefCounted
## Farm furniture. Face down the lane towards arriving children (-Z).
## Nothing here runs each frame. The wood, cloth, metal and flowers share
## the neighbouring scenery's painted batches.

const Art := preload("res://scripts/world/kept_art.gd")
const Pattern := preload("res://scripts/world/kept_pattern.gd")
const Vine := preload("res://scripts/world/flowering_vine.gd")


static func _paint(parent: Node3D, mesh: ArrayMesh, at: Vector3, turn := PI) -> void:
	var picture := MeshInstance3D.new()
	picture.mesh = mesh
	picture.material_override = StaticBatch.baked_material(true)
	picture.position = at
	picture.rotation.y = turn
	parent.add_child(picture)


## The flower cart is parked on the left of the lane, away from the
## farmhouse steps and from the pumpkin seed's little patch at the bend.
## The pennants are tied to their own posts, never across the play camera.
static func welcome(farm: Region, cottage: Node3D) -> void:
	# Short drifts at the kitchen window and outer fence corners only.
	# Keep all four gates, the snack baskets and the whole road clear.
	var daisies := Art.flower_border(["flower_blue", "flower_yellow", "flower_red", "flower_yellow", "flower_blue"],
			[Vector3(-.98, 0, 0), Vector3(-.48, 0, .13), Vector3.ZERO, Vector3(.46, 0, .23), Vector3(.9, 0, .04)], Pattern.winter())
	for bed: Vector3 in [Vector3(-5.38, 0, -20.66), Vector3(-16, 0, 3.04),
			Vector3(19.98, 0, 2.61), Vector3(14.6, 0, 14.26)]:
		var blooms := MeshInstance3D.new()
		blooms.mesh = daisies
		blooms.position = bed
		blooms.rotation.y = PI
		blooms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		farm.add_child(blooms)
	var cart := CraftedProps.hand_cart(farm, Vector3(3.5, 0, -16.24), -1.73, false)
	var flags := Art.fair_bunting(["flag_red", "flag_yellow", "flag_blue", "flag_yellow", "flag_red"],
			[[Vector3(-1.83, 2.66, 0), Vector3(1.83, 2.66, 0)]])
	_paint(farm, flags, Vector3(4.1, 0, -15.38))
	for x: float in [2.27, 5.93]:
		MeshKit.solid(farm, Vector3(.16, 2.6, .16), Vector3(x, 1.3, -15.38))
	# Wrapped bouquets in the cart bed, facing the road.
	for i in 3:
		var z := .42 * (i - 1)
		var dye: String = ["flower_pink", "flower_yellow", "flower_blue"][i]
		CraftedProps.flower_pot(cart, Vector3(0, .58, z), dye, .94)
		var hue: Color = [Color("f58948"), Color("ef6572"), Color("6c82e1")][i]
		_paint(cart, Vine.new().spray(hue, [], "Spring", 0), Vector3(-.21, .95 + .15 * (i % 2), z), -1.47 + .48 * (i - 1))
	# A climbing rose runs up the corner timber, around the kitchen
	# window and under the eaves. Keep the door and its lantern clear.
	Vine.new().grow(cottage, PackedVector3Array([Vector3(2.28, .14, 2.31), Vector3(2.34, 1.3, 2.3),
			Vector3(2.19, 2.32, 2.3), Vector3(1.34, 2.46, 2.3), Vector3(.31, 2.4, 2.3)]), Color("f78276"), 238)
	CraftedProps.flower_pot(cottage, Vector3(-2.06, 0, 2.54), "flower_yellow", 1.24)
	# Bright inset boards and brass nail heads on Hannah's front door.
	for i in 5:
		MeshKit.box(cottage, Vector3(.139, 1.54, .027), Vector3(-1.2 + i * .15, 1.146, 2.29), "way_pine" if i % 2 else "enamel_dark")
	for y: float in [.58, 1.7]:
		MeshKit.box(cottage, Vector3(.29, .068, .04), Vector3(-1.15, y, 2.322), "wood_dark")
		MeshKit.sphere(cottage, .03, Vector3(-1.074, y, 2.346), "gold", Vector3.ONE, 6, 3)


## Two churns and a daisy box help a child spot the milk meadow.
static func churns(farm: Region, at: Vector3) -> void:
	for i in 2:
		var p := at + Vector3(.52 * i, 0, .09 * i)
		var paint := "enamel" if i == 0 else "stone"
		MeshKit.cylinder(farm, .178, .205, .51, p + Vector3.UP * .255, paint, 10)
		MeshKit.cylinder(farm, .11, .178, .1, p + Vector3.UP * .56, paint, 10)
		MeshKit.cylinder(farm, .131, .131, .06, p + Vector3.UP * .636, "enamel_dark", 10)
		for side: float in [-1, 1]:
			MeshKit.box(farm, Vector3(.07, .095, .04), p + Vector3(.2 * side, .441, 0), "enamel_dark")
	MeshKit.box(farm, Vector3(1.13, .21, .31), at + Vector3(1.53, .76, .29), "wood_light")
	_paint(farm, Vine.new().spray(Color("91a4f3"), [], "Spring", 0), at + Vector3(1.53, .8, .3))


## An open hay shelter, with the horse's lucky shoe on the gable.
static func stable(farm: Region, at: Vector3) -> void:
	for x: float in [-1.45, 1.45]:
		for z: float in [-1.03, 1.03]:
			MeshKit.box(farm, Vector3(.15, 1.92, .15), at + Vector3(x, .96, z), "wood_dark", true)
		MeshKit.box(farm, Vector3(.13, .84, .12), at + Vector3(.83 * x, 1.59, -1.03), "wood", false).rotation.z = .77 * signf(x)
	for i in 6:
		MeshKit.box(farm, Vector3(2.85, .25, .08), at + Vector3(0, .2 + i * .28, 1.04), "roof_red")
	MeshKit.box(farm, Vector3(3.28, .16, 2.38), at + Vector3(0, 1.9, 0), "plaster_warm")
	MeshKit.roof(farm, 3.6, .9, 2.56, at + Vector3(0, 2.38, 0), "roof_blue")
	MeshKit.roof(farm, 2.98, .73, .16, at + Vector3(0, 2.28, -1.26), "way_blue")
	for i in 9:
		var a := lerpf(-1.93, 1.93, i / 8.)
		MeshKit.box(farm, Vector3(.112, .064, .05), at + Vector3(.19 * sin(a), 2.29 - .19 * cos(a), -1.36), "gold").rotation.z = a
	_paint(farm, Art.paper_flags(["flag_yellow", "flag_blue", "flag_yellow", "flag_blue", "flag_yellow"],
			Vector3(-1.43, 1.81, 0), Vector3(1.43, 1.81, 0)), at + Vector3(0, 0, -1.12))


## Hoof marks lead from a splash of mud to the straw beside it.
static func wallow(farm: Region, at: Vector3) -> void:
	MeshKit.sphere(farm, 1., at, "soil", Vector3(1.74, .054, 1.13), 14, 3)
	MeshKit.sphere(farm, 1., at + Vector3(.19, .029, -.03), "soil_dark", Vector3(1.23, .05, .86), 12, 3)
	for i in 6:
		var p := at + Vector3(-1.45 - i * .39, 0, .22 * sin(i * 1.05) + (.125 if i % 2 else -.125))
		for side: float in [-1, 1]:
			MeshKit.sphere(farm, .102, p + Vector3(0, .006, .059 * side), "soil_dark", Vector3(1, .12, .42), 7, 3).rotation.y = .22 * side
	for i in 2:
		CraftedProps.hay_bale(farm, at + Vector3(-5.5 + i * 1.13, 0, 1.06), .08 * (1-i))


## From the crossing you can see two gates, but the pigs are around
## the bend. Repeat the actual mending-board pictures for non-readers.
static func fork(farm: Region, at: Vector3) -> void:
	var post := Node3D.new()
	post.name = "PastureFork"
	post.position = at
	post.rotation.y = PI
	farm.add_child(post)
	MeshKit.box(post, Vector3(.145, 2.23, .15), Vector3.UP * 1.115, "wood_dark", true)
	MeshKit.cylinder(post, .16, .22, .23, Vector3.UP * .12, "stone", 7)
	MeshKit.cone(post, .16, .26, Vector3.UP * 2.3, "roof_red", 7)
	for i in 3:
		var side: float = [-1., 1., 0.][i]
		var ink: String = ["way_pine", "way_blue", "way_russet"][i]
		var p := Vector3(.25 * side, .67 + i * .56, .12)
		MeshKit.box(post, Vector3(1.32, .52, .11), p, ink)
		var picture := MeshInstance3D.new()
		picture.mesh = SignShapes.mesh(["cow", "horse", "pig"][i])
		picture.material_override = StaticBatch.baked_material(true)
		picture.scale = Vector3.ONE * .385
		picture.position = p + Vector3(.15 if i == 0 else -.15, -.197, .066)
		post.add_child(picture)
		var arrow := Node3D.new()
		arrow.position = p + Vector3(-.45 if i == 0 else .45, 0, .071)
		arrow.rotation.z = -PI * side / 2.
		post.add_child(arrow)
		MeshKit.box(arrow, Vector3(.063, .235, .021), Vector3.ZERO, "flower_yellow")
		for d: int in [-1, 1]:
			MeshKit.box(arrow, Vector3(.065, .16, .021), Vector3(.05 * d, .07, .002), "flower_yellow").rotation.z = .79 * d
