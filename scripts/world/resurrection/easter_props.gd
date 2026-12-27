extends RefCounted
## The few things the Easter story brings with it: a cross far away, a lamp, the
## jars of spices, dew, a blanket, the table for the breakfast. Plain geometry,
## made when a scene first needs it and taken away with the story.

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const Land := preload("res://scripts/world/resurrection/garden_land.gd")
const Plants := preload("res://scripts/world/resurrection/garden_plants.gd")

const WOOD := Color("8a6a4c")
const WOOD_DARK := Color("6b5140")
const CLAY := Color("c78f66")
const LINEN := Color("f4ecdc")
const MOURNING := Color("6d5a86")


static func _holder(parent: Node3D, called: String, at: Vector3, turn := 0.0) -> Node3D:
	var it := Node3D.new()
	it.name = called
	it.position = at
	it.rotation.y = turn
	parent.add_child(it)
	return it


## A squared beam from `a` to `b`, not quite even, as an adze leaves it.
static func _beam(work: Rock, a: Vector3, b: Vector3, thick: float, tint: Color) -> void:
	var way := (b - a).normalized()
	var side := way.cross(Vector3.BACK if absf(way.z) < 0.9 else Vector3.UP).normalized()
	var up := side.cross(way)
	var rows: Array[PackedVector3Array] = []
	for j in 6:
		var u: float = [0.0, 0.0, 0.33, 0.67, 1.0, 1.0][j]
		var r := 0.0 if j in [0, 5] else thick * (0.94 + 0.12 * Rock.chance(j, roundi(thick * 100.0)))
		var row := PackedVector3Array()
		for i in 9:
			var turn := TAU * (i % 8) / 8.0 + 0.39
			var square := 1.0 if i % 2 == 0 else 0.98
			row.append(a.lerp(b, u) + (side * cos(turn) + up * sin(turn)) * r * square)
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color: return tint.lightened(0.05 * Rock.chance(j, i)).darkened(0.08 * Rock.chance(i % 8, 3)))


## One small, empty cross on a low hill, a long way to the west. Far enough to
## be only a shape against the light.
const CROSS_HILL := Vector3(-58, -7.0, 4.5)

static func far_cross(parent: Node3D) -> Node3D:
	var it := _holder(parent, "FarCross", CROSS_HILL)
	var hill := Rock.new(true)
	var rows: Array[PackedVector3Array] = []
	for j in 7:
		var row := PackedVector3Array()
		var u := j / 6.0
		for i in 25:
			var a := -TAU * (i % 24) / 24.0
			var wide := cos(u * PI * 0.5) * (1.0 + 0.10 * Rock.grain(cos(a) * 1.4, u, sin(a) * 1.4))
			row.append(Vector3(cos(a) * 21.0 * wide, 11.6 * sin(u * PI * 0.5), sin(a) * 26.0 * wide))
		rows.append(row)
	hill.skin(rows, func(p: Vector3, j: int, i: int) -> Color:
		return Color("8d9a78").lerp(Color("a7a585"), 0.10 * j).darkened(0.08 * Rock.chance(j, i % 24)).lerp(Rock.LIME_SHADE, clampf(Rock.grain(p.x * 0.2, p.y * 0.4, p.z * 0.2) - 0.1, 0.0, 0.4)))
	Rock.show(it, hill.mesh(), "Hill", false)
	var work := Rock.new()
	_beam(work, Vector3(0, 11.2, 0), Vector3(0, 15.4, 0), 0.17, WOOD_DARK)
	_beam(work, Vector3(0, 14.35, -1.25), Vector3(0, 14.35, 1.25), 0.15, WOOD_DARK)
	Rock.show(it, work.mesh(), "Cross", false)
	return it


## The plain cross that stands in the chapel yard for these days: a dark cloth
## over it on Good Friday, a white one and lilies at its foot on Easter morning.
static func yard_cross(parent: Node3D, at: Vector3, turn: float, easter: bool) -> Node3D:
	var it := _holder(parent, "YardCross", at, turn)
	var work := Rock.new()
	_beam(work, Vector3(0, 0, 0), Vector3(0, 2.15, 0), 0.075, WOOD)
	_beam(work, Vector3(-0.62, 1.58, 0), Vector3(0.62, 1.58, 0), 0.07, WOOD)
	for i in 7:
		var a := TAU * i / 7.0
		work.pebble(Vector3(cos(a) * 0.27, 0.07, sin(a) * 0.25), Vector3(0.17, 0.12, 0.15), a, i + 3, Rock.LIME)
	work.pebble(Vector3(0, 0.12, 0), Vector3(0.24, 0.15, 0.22), 0.4, 11, Rock.LIME_PALE)
	Rock.show(it, work.mesh(), "Cross")
	Rock.show(it, _drape(LINEN if easter else MOURNING), "Cloth")
	if easter:
		var look := Rock.leaves("lily", {"sway": 5.0, "root_shade": 0.8, "wrap": 0.7})
		var spots: Array[Transform3D] = []
		for i in 13:
			var a := i * 2.4
			var r := 0.40 + 0.30 * Rock.chance(i, 4)
			var size := 0.85 + 0.3 * Rock.chance(i, 5)
			spots.append(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * size), Vector3(cos(a) * r * 1.25, 0, sin(a) * r)))
		Plants.plant(it, "Lilies", Plants.lily(), look, spots, true)
	return it


## A long cloth laid over both arms of the cross, its ends hanging in front.
static func _drape(tint: Color) -> ArrayMesh:
	var work := Rock.new(true)
	var line: Array[Vector3] = [
		Vector3(-0.47, 0.72, 0.12), Vector3(-0.48, 1.1, 0.12), Vector3(-0.46, 1.5, 0.115), Vector3(-0.42, 1.665, 0.03), Vector3(-0.30, 1.62, -0.09),
		Vector3(0.0, 1.46, -0.13), Vector3(0.30, 1.62, -0.09), Vector3(0.42, 1.665, 0.03), Vector3(0.46, 1.5, 0.115), Vector3(0.48, 1.05, 0.12), Vector3(0.47, 0.56, 0.12)]
	var way := Rock.flow(line, 0.12)
	for side: float in [1.0, -1.0]: # seen from both sides
		var rows: Array[PackedVector3Array] = []
		for j in way.size():
			var row := PackedVector3Array()
			var along := way[mini(j + 1, way.size() - 1)] - way[maxi(j - 1, 0)]
			# Across the cloth: sideways where it hangs, forward and down behind.
			var flat := clampf(1.0 - absf(along.normalized().y), 0.0, 1.0)
			var across := Vector3(1, 0, 0).lerp(Vector3(0, 0.75, 0.25), flat).normalized()
			for i in 6:
				var u := i / 5.0 - 0.5
				row.append(way[j] + across * u * 0.20 + Vector3(0, 0, 0.018 * sin(i * 2.4 + j * 0.15) + 0.004 * side))
			rows.append(row)
		work.skin(rows, func(_p: Vector3, _j: int, i: int) -> Color: return tint.darkened(0.10 * absf(sin(i * 2.4))), side < 0.0)
	return work.mesh()


## A little clay oil lamp. Its light throws no shadow.
static func lamp(parent: Node3D, at: Vector3, reach := 2.6, power := 0.7) -> Node3D:
	var it := _holder(parent, "ClayLamp", at)
	var work := Rock.new(true)
	var rows: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.085, 0.03), Vector2(0.08, 0.055), Vector2(0.03, 0.062), Vector2(0.0, 0.058)]:
		var row := PackedVector3Array()
		for i in 13:
			var a := TAU * (i % 12) / 12.0
			var lip := 1.0 + 0.55 * pow(maxf(0.0, cos(a)), 6.0)
			row.append(Vector3(cos(a) * step.x * lip, step.y, -sin(a) * step.x))
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, _i: int) -> Color: return CLAY.darkened(0.25 if j > 3 else 0.0))
	Rock.show(it, work.mesh(), "Clay", false)
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var drop := SphereMesh.new()
	drop.radius = 0.017
	drop.height = 0.072
	drop.radial_segments = 8
	drop.rings = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffe6a3")
	drop.material = glow
	flame.mesh = drop
	flame.position = Vector3(0.11, 0.085, 0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.add_child(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0.1, 0.32, 0)
	light.light_color = Color("ffcf8a")
	light.light_energy = power
	light.omni_range = reach
	light.shadow_enabled = false
	it.add_child(light)
	return it


## Two jars of spices, a folded cloth and a shallow basket, made ready for the
## morning (Mark 16:1).
static func spices(parent: Node3D, at: Vector3, turn := 0.0) -> Node3D:
	var it := _holder(parent, "Spices", at, turn)
	var work := Rock.new(true)
	jar(work, Vector3(-0.16, 0.05, 0.02), 1.0, CLAY)
	jar(work, Vector3(0.10, 0.05, -0.09), 0.8, Color("d8c2a0"))
	jar(work, Vector3(0.05, 0.05, 0.14), 0.62, Color("a9785c"))
	var rows: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(0.0, 0.015), Vector2(0.28, 0.0), Vector2(0.34, 0.10), Vector2(0.355, 0.125), Vector2(0.325, 0.12), Vector2(0.27, 0.035), Vector2(0.0, 0.045)]:
		var row := PackedVector3Array()
		for i in 21:
			var a := TAU * (i % 20) / 20.0
			row.append(Vector3(cos(a) * step.x, step.y, -sin(a) * step.x * 0.82))
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color: return Color("c9a878").darkened(0.12 if (i + j) % 2 else 0.0))
	Rock.show(it, work.mesh(), "Basket")
	var cloth := Rock.new()
	for k in 3:
		cloth.pebble(Vector3(0.62, 0.025 + 0.035 * k, 0.03), Vector3(0.19 - 0.01 * k, 0.022, 0.13), 0.12 * k, 9 + k, LINEN)
	Rock.show(it, cloth.mesh(), "Cloth")
	return it


static func jar(work: Rock, at: Vector3, size: float, tint: Color) -> void:
	var rows: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.098, 0.07), Vector2(0.105, 0.13), Vector2(0.075, 0.20), Vector2(0.038, 0.235), Vector2(0.036, 0.265), Vector2(0.056, 0.285), Vector2(0.03, 0.285), Vector2(0.0, 0.27)]:
		var row := PackedVector3Array()
		for i in 13:
			var a := TAU * (i % 12) / 12.0
			row.append(at + Vector3(cos(a) * step.x, step.y, -sin(a) * step.x) * size)
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, _i: int) -> Color: return tint.lightened(0.10 if j == 3 else 0.0).darkened(0.35 if j > 8 else 0.0))


## A woven blanket under the olive tree, big enough for a family.
static func blanket(parent: Node3D, at: Vector3, turn: float) -> Node3D:
	var it := _holder(parent, "Blanket", at, turn)
	var work := Rock.new(true)
	var rows: Array[PackedVector3Array] = []
	const LONG := 15
	const WIDE := 11
	for j in LONG:
		var row := PackedVector3Array()
		for i in WIDE:
			var p := Vector3((i / float(WIDE - 1) - 0.5) * 2.0, 0, -(j / float(LONG - 1) - 0.5) * 2.7)
			var there := p.rotated(Vector3.UP, turn) + at
			p.y = Land.floor_at(there.x, there.z) - at.y + 0.035 + 0.012 * Rock.grain(p.x * 2.0, 3.0, p.z * 2.0)
			if i in [0, WIDE - 1] or j in [0, LONG - 1]:
				p.y -= 0.02
			row.append(p)
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color:
		if j in [0, LONG - 1]:
			return LINEN
		return [Color("b8795f"), LINEN.darkened(0.06), Color("7f96b0"), LINEN.darkened(0.06)][(j / 2) % 4].darkened(0.04 * (i % 2)))
	Rock.show(it, work.mesh(), "Wool", false)
	return it


## Dew on the grass beside the paths: small bright beads, all in one piece.
static func dew(parent: Node3D) -> Node3D:
	var work := Rock.new(true)
	var spots: Array[Transform3D] = []
	var rows: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(0, -1), Vector2(0.87, -0.4), Vector2(0.87, 0.4), Vector2(0, 1)]:
		var row := PackedVector3Array()
		for i in 6:
			var a := TAU * (i % 5) / 5.0
			row.append(Vector3(cos(a) * step.x, step.y, -sin(a) * step.x) * 0.013)
		rows.append(row)
	work.skin(rows, func(_p: Vector3, _j: int, _i: int) -> Color: return Color.WHITE)
	var want := roundi(520 * {"high": 1.0, "medium": 0.7, "low": 0.45}[Quality.tier()])
	for i in want * 3:
		if spots.size() >= want:
			break
		var x := -11.0 + 22.0 * Rock.chance(i, 21)
		var z := -7.6 + 16.0 * Rock.chance(i, 22)
		if not Plants._open(x, z, 0.0):
			continue
		var size := 0.5 + 0.7 * Rock.chance(i, 23)
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(x, Land.floor_at(x, z) + 0.05 + 0.17 * Rock.chance(i, 24), z)))
	var bead := StandardMaterial3D.new()
	bead.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bead.albedo_color = Color("f6fbff")
	var it := _holder(parent, "Dew", Vector3.ZERO)
	for mi in Plants.plant(it, "Beads", work.mesh(), null, spots):
		mi.material_override = bead
	return it


## The long table for the Easter breakfast: bread, a jug and a jar of lilies.
static func table(parent: Node3D, at: Vector3, turn: float) -> Node3D:
	var it := _holder(parent, "BreakfastTable", at, turn)
	var work := Rock.new()
	for x: float in [-1.05, 1.05]:
		for z: float in [-0.3, 0.3]:
			_beam(work, Vector3(x, 0, z), Vector3(x * 0.96, 0.68, z * 0.9), 0.05, WOOD)
	Rock.show(it, work.mesh(), "Legs")
	var cloth := Rock.new(true)
	var rows: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(-0.55, 0.42), Vector2(-0.53, 0.70), Vector2(-0.48, 0.725), Vector2(0.0, 0.728), Vector2(0.48, 0.725), Vector2(0.53, 0.70), Vector2(0.56, 0.42)]:
		var row := PackedVector3Array()
		for i in 25:
			var u := i / 24.0 * 2.0 - 1.0
			var hang := step.y < 0.6
			row.append(Vector3(u * 1.32, step.y + (0.02 * sin(i * 1.3) if hang else 0.0), step.x * -1.0 + (0.022 * sin(i * 1.7) if hang else 0.0)))
		rows.append(row)
	var paint := func(_p: Vector3, j: int, i: int) -> Color: return LINEN.darkened((0.06 if i % 2 else 0.0) if j in [0, 6] else 0.0)
	cloth.skin(rows, paint)
	Rock.show(it, cloth.mesh(), "TableCloth")
	var under := Rock.new(true)
	under.skin(rows, func(_p: Vector3, _j: int, _i: int) -> Color: return LINEN.darkened(0.25), true)
	Rock.show(it, under.mesh(), "ClothUnder", false)
	var food := Rock.new(true)
	for loaf: Array in [[-0.72, 0.05, 0.4], [-0.46, -0.10, 1.2], [0.62, 0.08, 2.0]]:
		food.pebble(Vector3(loaf[0], 0.79, loaf[1]), Vector3(0.15, 0.085, 0.11), loaf[2], roundi(loaf[2] * 10.0), Color("d39a5c"))
	jar(food, Vector3(0.95, 0.73, -0.08), 0.95, Color("9fb4c8"))
	jar(food, Vector3(0.02, 0.73, 0.0), 0.75, Color("e6dcc6"))
	for i in 5:
		food.pebble(Vector3(0.24 + 0.09 * (i % 3), 0.755 + (0.05 if i > 2 else 0.0), -0.16 + 0.08 * (i / 3)), Vector3.ONE * 0.042, i, i + 70, [Color("c9584a"), Color("e0b04c"), Color("a4bf62")][i % 3])
	Rock.show(it, food.mesh(), "Food")
	var look := Rock.leaves("lily", {"sway": 5.0, "root_shade": 0.8, "wrap": 0.7})
	var spots: Array[Transform3D] = []
	for i in 3:
		spots.append(Transform3D((Basis(Vector3.UP, i * 2.1) * Basis(Vector3.RIGHT, 0.2)).scaled(Vector3.ONE * 0.62), Vector3(0.02, 0.82, 0)))
	Plants.plant(it, "Lilies", Plants.lily(), look, spots)
	return it


## The angel's place until the final art: a tall, soft white light with no face
## and no outline. NEVER used for the risen Jesus (docs/review/EASTER_STORYBOARD.md).
static func angel_light(parent: Node3D) -> Node3D:
	var it := _holder(parent, "AngelLight", Vector3.ZERO)
	for layer: Array in [[Vector2(2.6, 3.4), 0.34, Color("fff0cf")], [Vector2(1.05, 2.0), 0.85, Color("fffaf0")]]:
		var soft := GradientTexture2D.new()
		soft.width = 64
		soft.height = 64
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		soft.gradient = Gradient.new()
		soft.gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = soft
		m.albedo_color = Color(layer[2], layer[1])
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.billboard_keep_scale = true
		m.disable_fog = true
		m.no_depth_test = false
		var quad := QuadMesh.new()
		quad.size = layer[0]
		quad.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.add_child(mi)
	var light := OmniLight3D.new()
	light.name = "Shine"
	light.light_color = Color("fff3da")
	light.omni_range = 7.5
	light.omni_attenuation = 0.9
	light.light_energy = 1.5
	light.position.z = 0.7
	it.add_child(light)
	return it


## One star over the hill before the sun is up, as in the painting of the dawn.
static func morning_star(parent: Node3D) -> Node3D:
	var it := _holder(parent, "MorningStar", Vector3(13.0, 27.0, -70.0))
	for turn in 2:
		var soft := GradientTexture2D.new()
		soft.width = 32
		soft.height = 32
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		soft.gradient = Gradient.new()
		soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = soft
		m.albedo_color = Color("fff6e0")
		m.disable_fog = true
		var quad := QuadMesh.new()
		quad.size = Vector2(0.28, 2.6) if turn == 0 else Vector2(2.0, 0.28)
		quad.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.add_child(mi)
	return it


## A name over a kept place, for whoever stages the story. The game shows none.
static func label(parent: Node3D, at: Vector3, words: String) -> Label3D:
	var it := Label3D.new()
	it.name = "StagingMark"
	it.text = words
	it.position = at
	it.font_size = 40
	it.pixel_size = 0.0038
	it.outline_size = 12
	it.modulate = Color("fffaf0")
	it.outline_modulate = Color("4a4258")
	it.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	it.add_to_group("easter_marks")
	parent.add_child(it)
	return it
