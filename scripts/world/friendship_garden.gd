extends RefCounted
## Miriam's flower trough. The five planting places match the bouquet seen
## in the child's hand. Later flowers fill in around those original stems.

const FLOWERS := preload("res://scripts/world/character_props.gd").FLOWERS
const PLACES := [
	Vector3(-0.036, 0.89, -0.023), Vector3(0.231, 0.755, -0.078),
	Vector3(-0.29, 0.706, -0.064), Vector3(0.145, 0.628, 0.153),
	Vector3(-0.16, 0.57, 0.156),
]


static func plant(parent: Node3D, stage: int, count: int, watering := false, stems := []) -> void:
	var root := Node3D.new()
	root.name = "FriendshipGarden"
	parent.add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_trough(root, st)
	var growth := (stage - 1) * 0.5
	var tallest := Vector3.ZERO
	for i in PLACES.size():
		var p: Vector3 = PLACES[i]
		p.y = lerpf(0.346, p.y, 0.75 + growth * 0.25)
		if i == 0:
			tallest = p
		if i < count:
			var kind: String = stems[i] if i < stems.size() else ""
			var dye: String = Gifts.COLOURS.get(kind, FLOWERS[i])
			var r := (0.161 if i == 0 else 0.11) * (0.84 + 0.16 * growth)
			_daisy(root, st, p, dye, r, kind)
		else:
			_bud(root, st, p, FLOWERS[i], growth)
	for row in range(2, stage + 1):
		if not watering or row < stage:
			_new_blooms(root, st, row)
	# A spreading skirt of leaves at the foot of each plant.
	for i in 9:
		var crown := Vector3(0.31 * cos(2.4 * i), 0.332, 0.137 * sin(2.4 * i))
		for j in 3:
			var a := i * 0.7 + j * TAU / 3.0
			var span := Vector3(0.136 * cos(a), 0.052 + j * 0.032, 0.119 * sin(a))
			_blade(st, crown, span * (0.79 + growth * 0.21), Vector3.UP, "leaf" if j != 1 else "leaf_light", false)
	_bake(root, st)
	# Only the blooms opening under the watering can need a separate
	# pivot. On later days all the flowers share one mesh again.
	if watering:
		var opening := Node3D.new()
		root.add_child(opening)
		var extra := SurfaceTool.new()
		extra.begin(Mesh.PRIMITIVE_TRIANGLES)
		_new_blooms(opening, extra, stage)
		_bake(opening, extra)
		opening.scale.y = 0.01
		opening.position.y = 0.315
		var t := opening.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		t.tween_property(opening, "scale:y", 1.0, 0.78).set_delay(0.64)
		t.tween_property(opening, "position:y", 0.0, 0.78).set_delay(0.64)
	if stage == 3 and Days.snow() <= 0.0 and not Days.raining():
		add_bee(root, tallest + Vector3(0.157, 0.108, 0.125))


static func _new_blooms(root: Node3D, st: SurfaceTool, row: int) -> void:
	for s: int in [-1, 1]:
		if row == 2:
			var end := Vector3(s * 0.401, 0.517 + 0.014 * s, 0.109)
			_daisy(root, st, end, "flower_blue" if s < 0 else "flower_white", 0.078)
		else:
			_daisy(root, st, Vector3(s * 0.436, 0.845 - 0.047 * s, -0.136), "flower_yellow" if s < 0 else "cloth_red", 0.073)
	if row == 3:
		_daisy(root, st, Vector3(0.018, 0.5, 0.188), "flower_pink", 0.069)


static func _bake(root: Node3D, st: SurfaceTool) -> void:
	st.index()
	st.generate_normals()
	var pottery := MeshInstance3D.new()
	pottery.mesh = st.commit()
	pottery.material_override = Style.material("solid", {"use_vertex_color": true})
	root.add_child(pottery)
	StaticBatch.bake_accessories(root)
	StaticBatch.mark_live(root)


## A rounded, flaring blue bowl with a rolled cream rim on timber runners.
static func _trough(root: Node3D, st: SurfaceTool) -> void:
	for s: int in [-1, 1]:
		MeshKit.box(root, Vector3(0.113, 0.074, 0.385), Vector3(s * 0.314, 0.037, 0), "wood_dark")
		MeshKit.box(root, Vector3(0.149, 0.031, 0.411), Vector3(s * 0.314, 0.070, 0), "wood")
	var old := PackedVector3Array()
	var tint := Color.WHITE
	# Height, half-width and depth, corner radius and glaze. Continue
	# round the lip, down the inside and across the soil.
	for level: Array in [
		[0.07, 0.423, 0.204, 0.075, "leather"], [0.104, 0.455, 0.23, 0.08, "felt_blue"],
		[0.114, 0.459, 0.232, 0.08, "gold"], [0.126, 0.461, 0.235, 0.08, "gold"],
		[0.13, 0.462, 0.236, 0.08, "felt_blue"], [0.26, 0.488, 0.262, 0.093, "felt_blue"],
		[0.279, 0.49, 0.266, 0.094, "roof_blue"], [0.287, 0.517, 0.286, 0.102, "gold"],
		[0.30, 0.526, 0.294, 0.107, "gold"], [0.31, 0.53, 0.296, 0.11, "cloth_cream"],
		[0.334, 0.528, 0.294, 0.109, "cloth_cream"], [0.35, 0.509, 0.28, 0.106, "flower_white"],
		[0.35, 0.46, 0.231, 0.083, "cloth_cream"], [0.334, 0.447, 0.22, 0.08, "roof_blue"],
		[0.317, 0.447, 0.22, 0.08, "soil_dark"], [0.335, 0.331, 0.133, 0.072, "soil"],
		[0.337, 0.0, 0.0, 0.0, "soil"],
	]:
		var row := PackedVector3Array()
		var r: float = level[3]
		for i in 4:
			var corner := Vector3((1 if i in [0, 3] else -1) * (level[1] - r), level[0], (1 if i < 2 else -1) * (level[2] - r))
			for j in 5:
				var angle := (i + j * 0.25) * PI / 2
				row.append(corner + Vector3(cos(angle), 0, sin(angle)) * r)
		var color := Palette.color(level[4])
		if not old.is_empty():
			_join(st, old, row, tint, color)
		old = row
		tint = color
	# The sprig on Miriam's apron, repeated either side of a little heart.
	var mark := Node3D.new()
	root.add_child(mark)
	mark.position = Vector3(0, 0.201, 0.251)
	mark.rotation.x = 0.197
	for side: int in [-1, 1]:
		MeshKit.sphere(mark, 0.06, Vector3(side * 0.022, 0, 0), "cloth_red", Vector3(0.57, 1.0, 0.22), 9, 5).rotation.z = -side * 0.648
		MeshKit.sphere(mark, 0.017, Vector3(side * 0.349, 0, 0), "gold", Vector3.ONE, 7, 3)
		for k in 3:
			var x := side * (0.123 + 0.073 * k)
			MeshKit.sphere(mark, 0.043, Vector3(x, 0.014 if k % 2 == 0 else -0.014, 0), "cloth_cream", Vector3(1, 0.4, 0.17), 7, 3).rotation.z = side * (0.59 if k % 2 == 0 else -0.59)


static func _bud(root: Node3D, st: SurfaceTool, at: Vector3, color: String, growth: float) -> void:
	at.y = lerpf(0.343, at.y, 0.26 + 0.61 * growth)
	if growth >= 1.0:
		_daisy(root, st, at, color, 0.061)
		return
	_stem(root, st, at)
	if growth > 0.0:
		MeshKit.sphere(root, 0.038, at, color, Vector3(1, 1.22, 1), 7, 4)
		MeshKit.sphere(root, 0.041, at - Vector3.UP * 0.022, "pine", Vector3(1, 0.76, 1), 7, 4)


static func _daisy(root: Node3D, st: SurfaceTool, at: Vector3, color: String, radius: float, kind := "") -> void:
	_stem(root, st, at)
	var normal := Vector3(at.x * 1.17, 0.75 + at.z * 1.8, 1.0).normalized()
	var up := normal.cross(Vector3.RIGHT).normalized()
	if kind == "lavender":
		for j in 6:
			var offset := Vector3(0.13 if j % 2 else -0.13, j * 0.23 - 0.54, 0) * radius
			MeshKit.sphere(root, radius * (0.33 - j * 0.02), at + offset, color, Vector3(1, 1.4, 1), 6, 3)
		return
	var petals := 5 if color == "flower_pink" else 7
	if kind == "sunflower":
		petals = 10
	elif kind == "poppy":
		petals = 4
	for k in petals:
		var dir := up.rotated(normal, TAU * k / petals + 0.23 + at.x)
		_blade(st, at, dir * radius, normal, color, true)
	var heart := "bread" if color == "flower_yellow" else "gold"
	if kind in ["sunflower", "poppy"]:
		heart = "wood_dark"
	var disc := MeshKit.sphere(root, radius * 0.32, at + normal * radius * 0.11, heart, Vector3(1, 1, 0.68), 9, 4)
	disc.quaternion = Quaternion(Vector3.BACK, normal)
	if radius > 0.12:
		for i in 6:
			var dot := at + (up.rotated(normal, i * TAU / 6.0) * 0.185 + normal * 0.274) * radius
			MeshKit.sphere(root, 0.007, dot, "bread", Vector3.ONE, 5, 3)


static func _stem(root: Node3D, st: SurfaceTool, at: Vector3) -> void:
	var base := Vector3(at.x * 0.78, 0.318, at.z * 0.77)
	var span := at - base
	var bend := base + span * 0.54 + Vector3(sin(at.x * 13.5 + 1.28), 0, -0.4) * (span.length() * 0.12)
	var a := base
	for b: Vector3 in [bend, at]:
		var stem := MeshKit.cylinder(root, 0.009, 0.013, a.distance_to(b) + 0.003, (a + b) * 0.5, "pine", 6)
		stem.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
		for i in 2:
			var angle := at.x * 6.5 + i * 2.76 + (1.6 if a == base else 0.48)
			var size := 0.146 if a == base else clampf(span.length() * 0.33, 0.066, 0.158)
			if absf(at.x) > 0.38:
				size *= 0.60
			var dir := Vector3(cos(angle) * size, size * (0.43 + 0.1 * i), sin(angle) * size)
			_blade(st, a.lerp(b, 0.12 + i * 0.21), dir, Vector3.UP, "leaf_light" if i == 0 else "leaf", false)
		a = b


## A petal cups up at the edges. A leaf arches the other way, with a
## raised midrib. The tint changes continuously from the base to the tip.
static func _blade(st: SurfaceTool, at: Vector3, span: Vector3, front: Vector3, paint: String, petal: bool) -> void:
	var right := span.cross(front).normalized()
	var face := right.cross(span.normalized())
	var length := span.length()
	var sides := 6 if petal else 4
	var tint := Palette.color(paint)
	var last := PackedVector3Array()
	var old := tint.darkened(0.32)
	for i in 5:
		var t: float = [0.0, 0.31, 0.65, 0.9, 1.0][i]
		var width: float = [0.0, 0.22, 0.347, 0.224, 0.0][i] if petal else [0.0, 0.35, 0.3, 0.11, 0.0][i]
		var curve := 0.145 * t * t if petal else sin(t * PI) * 0.147
		var row := PackedVector3Array()
		for k in sides:
			var a := k * TAU / sides
			var lift := 0.24 * absf(cos(a)) if petal else -0.25 * absf(cos(a))
			var h := curve + width * (0.23 * sin(a) + lift)
			row.append(at + span * t + (right * width * cos(a) + face * h) * length)
		var c := tint.darkened(0.35 * (1.0 - t)).lightened(t * 0.13)
		if i > 0:
			_join(st, last, row, old, c)
		old = c
		last = row


static func _join(st: SurfaceTool, lower: PackedVector3Array, upper: PackedVector3Array, a: Color, b: Color) -> void:
	for i in lower.size():
		var j := (i + 1) % lower.size()
		if lower[i] != lower[j]:
			st.set_color(a)
			st.add_vertex(lower[i])
			st.add_vertex(lower[j])
			st.set_color(b)
			st.add_vertex(upper[j])
		if upper[i] != upper[j]:
			st.set_color(b)
			st.add_vertex(upper[j])
			st.add_vertex(upper[i])
			st.set_color(a)
			st.add_vertex(lower[i])


## A single visitor for the mature garden. The wings share a pivot and
## the body has its own batch, so the pot and blossoms never need updating.
class Visitor:
	extends Node3D

	var rest: Vector3
	var wings := Node3D.new()
	var time := 0.0

	func _ready() -> void:
		rest = position
		Settings.changed.connect(_motion)
		visibility_changed.connect(_motion)
		_motion()

	func _motion(key := "reduced_motion") -> void:
		if key == "reduced_motion":
			set_process(is_visible_in_tree() and not Settings.get_value(key))

	func _process(delta: float) -> void:
		time += delta
		position = rest + Vector3(0.009 * cos(time * 2.4), 0.014 * sin(time * 3.1), 0)
		wings.scale = Vector3(1, 1 + 0.32 * sin(time * 33), 1 - 0.23 * sin(time * 33))


static func add_bee(root: Node3D, at: Vector3) -> void:
	var bee := Visitor.new()
	bee.name = "Bumblebee"
	bee.position = at
	bee.rotation = Vector3(0.0, 0.42, 0.31)
	var body := Node3D.new()
	bee.add_child(body)
	MeshKit.sphere(body, 0.063, Vector3(0.013, 0, 0), "flower_yellow", Vector3(1.16, 0.8, 0.82), 10, 6)
	for x: float in [-0.012, 0.039]:
		MeshKit.cylinder(body, 0.05, 0.05, 0.02, Vector3(x, 0, 0), "hair_dark", 10).rotation.z = PI / 2
	MeshKit.sphere(body, 0.044, Vector3(-0.049, 0.005, 0), "hair_dark", Vector3.ONE, 9, 5)
	for s: int in [-1, 1]:
		MeshKit.sphere(body, 0.009, Vector3(-0.073, 0.017, s * 0.033), "white", Vector3.ONE, 6, 3)
		MeshKit.cylinder(body, 0.003, 0.004, 0.046, Vector3(-0.078, 0.047, s * 0.016), "hair_dark", 5).rotation.z = 0.46
		MeshKit.sphere(body, 0.007, Vector3(-0.089, 0.068, s * 0.016), "hair_dark", Vector3.ONE, 5, 3)
		MeshKit.sphere(body, 0.018, Vector3(-0.028, -0.038, s * 0.021), "hair_dark", Vector3(0.57, 1, 0.58), 6, 3).rotation.z = -0.36
		var wing := MeshKit.sphere(bee.wings, 0.061, Vector3(0.008, 0.036, s * 0.034), "flower_white", Vector3(0.58, 1, 0.25), 8, 4)
		wing.rotation = Vector3(s * 0.72, 0, -0.26)
	bee.wings.position = Vector3(0, 0.035, 0)
	bee.add_child(bee.wings)
	StaticBatch.bake_accessories(body)
	StaticBatch.bake_accessories(bee.wings)
	# A small moving shadow across a blossom hides the pollen at play distance.
	for part in bee.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bee)


## A small pour with a fixed spout during the stream. Drops travel in arcs
## into the soil. Closing the note removes the whole effect at once.
static func sprinkle(bed: Node3D, closed: Signal = Signal(), small_pot := false) -> void:
	var pour := Node3D.new()
	bed.add_child(pour)
	var soil := 0.08 if closed.is_null() else 0.34
	if not closed.is_null():
		closed.connect(pour.queue_free)
	var spout := Vector3(0.67, 0.72, 0.02) if small_pot else Vector3(0.8, 0.88, 0.16)
	var can := CraftedProps.watering_can(pour, spout, PI / 2)
	can.scale = Vector3.ONE * 0.84
	can.rotation_order = EULER_ORDER_ZXY
	var tilt := 0.98
	var tip := can.position + CraftedProps.CAN_TIP.rotated(Vector3.UP, PI / 2).rotated(Vector3.BACK, tilt) * can.scale
	var t := pour.create_tween().set_parallel()
	t.tween_property(can, "position:y", can.position.y, 0.32).from(1.56)
	t.tween_property(can, "rotation:z", tilt, 0.32).set_trans(Tween.TRANS_SINE)
	var count := 14 if closed.is_null() else 30
	for i in count:
		var drop := MeshKit.sphere(pour, 0.015, tip, "glass_blue", Vector3(0.86, 1.5, 0.86), 6, 3)
		drop.hide()
		var delay := 0.32 + float(i) * 0.87 / count
		var fall := Vector3(-0.13 - 0.12 * sin(i * 1.7), 0, 0.078 * cos(i * 2.3))
		if small_pot:
			fall.x = -0.18 - 0.07 * sin(i * 1.7)
		t.tween_callback(drop.show).set_delay(delay)
		t.tween_method(func(u: float) -> void:
			drop.position = tip + fall * u + Vector3.DOWN * (tip.y - soil) * u * u,
			0.0, 1.0, 0.37).set_delay(delay)
		t.tween_callback(drop.hide).set_delay(delay + 0.37)
	t.tween_property(can, "rotation:z", 0.0, 0.32).set_delay(1.22)
	t.tween_property(can, "position:y", 1.85, 0.48).set_delay(1.38)
	t.chain().tween_callback(pour.queue_free)
