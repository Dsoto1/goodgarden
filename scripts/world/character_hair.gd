extends RefCounted
## Hair is sculpted in locks, tapered from a soft part to a fine tip.
## Coordinates below are millimetres in the character's head space.

const SIDES := 8
const STEPS := 7


static func style(head: Node3D, look: Dictionary) -> void:
	if look.has("gender"):
		preload("res://scripts/world/child_hair.gd").new().style(head, look)
		return
	var key: String = look.get("hair", "hair_brown")
	var kind: String = look.get("hair_style", "short")
	var hat: String = look.get("hat", "")
	var hair := Palette.color(key)
	var light := hair.lerp(Color("fbcda2"), 0.105)
	var shade := hair.darkened(0.13)
	var covered := hat in ["straw", "cap", "scarf", "hood"]
	if kind == "bald":
		MeshKit.sphere(head, 0.172, Vector3(0, 0.10, 0.06), key, Vector3(1.04, 0.56, 0.86), 14, 7)
	else:
		MeshKit.sphere(head, 0.182, Vector3(0, 0.16, 0.041), key, Vector3(1.02, 0.86, 0.96), 18, 10)
		for s: int in [-1, 1]:
			_lock(head, Vector3(116*s,259,-42), Vector3(178*s,200,-57), Vector3(144*s,111,-82), 33, 36, shade)
			_lock(head, Vector3(88*s,258,92), Vector3(185*s,186,124), Vector3(127*s,73,108), 39, 32, hair)
	# A scarf or cap holds the fringe back. Keep the side locks and braid.
	if hat in ["cap","scarf","hood"] and kind == "tousled":
		kind = "short"
	match kind:
		"short", "cropped":
			_lock(head, Vector3(-90,244,-73), Vector3(12,310,-159), Vector3(146,207,-76), 41, 39, hair)
			_lock(head, Vector3(-67,266,-75), Vector3(-137,247,-121), Vector3(-155,183,-67), 33, 42, light)
			if kind == "short" and not covered:
				_lock(head, Vector3(-86,253,-105), Vector3(2,245,-186), Vector3(96,226,-134), 24, 26, light)
		"tousled":
			_lock(head, Vector3(-94,257,-73), Vector3(44,341,-108), Vector3(159,202,-83), 57, 61, hair)
			_lock(head, Vector3(-78,261,-107), Vector3(-15,287,-175), Vector3(106,210,-140), 40, 37, light)
			_lock(head, Vector3(-103,253,-116), Vector3(-59,258,-176), Vector3(-6,191,-159), 32, 26, hair)
			_lock(head, Vector3(-74,262,-96), Vector3(-157,267,-103), Vector3(-170,173,-63), 38, 45, light)
			_lock(head, Vector3(69,271,-118), Vector3(141,252,-117), Vector3(169,166,-50), 34, 39, shade)
			for s: int in [-1, 1]:
				_lock(head, Vector3(129*s,245,47), Vector3(193*s,181,70), Vector3(203*s,101,48), 33, 49, hair)
				_lock(head, Vector3(31*s,174,166), Vector3(109*s,125,172), Vector3(128*s,37,103), 42, 34, light)
			if not covered:
				_lock(head, Vector3(-61,287,37), Vector3(-15,384,54), Vector3(56,361,22), 24, 22, hair)
				_lock(head, Vector3(29,288,-10), Vector3(15,360,-16), Vector3(-59,349,-41), 19, 16, light)
		"curly":
			for i in 14:
				var a := TAU*i/14.0
				var y := 0.217 + 0.048 * maxf(0, -sin(a)) + 0.012 * sin(i*1.7)
				var curl := MeshKit.sphere(head, 0.067, Vector3(cos(a)*0.149, y, sin(a)*0.153+0.018), key, Vector3(1, 0.94, 1), 9, 5)
				curl.material_override = Style.flat([hair, light, shade][i % 3])
		"bun", "braid", "long":
			for s: int in [-1, 1]:
				_lock(head, Vector3(19,271,-93), Vector3(96*s,275,-144), Vector3(164*s,166,-53), 40, 34, hair)
				_lock(head, Vector3(11,258,-131), Vector3(84*s,226,-163), Vector3(142*s,192,-78), 19, 23, light)
				_lock(head, Vector3(138*s,198,-56), Vector3(167*s,144,-49), Vector3(132*s,94,-82), 18, 20, light)
			if kind == "bun" and not covered:
				MeshKit.sphere(head, 0.086, Vector3(0, 0.326, 0.106), key, Vector3(1.18, 1, 1), 14, 8)
				MeshKit.cylinder(head, 0.092, 0.084, 0.028, Vector3(0, 0.294, 0.10), "cloth_red", 14)
				MeshKit.sphere(head, 0.021, Vector3(0.079, 0.298, 0.056), "gold")
			elif kind == "braid":
				for i in 6:
					var at := Vector3(0.014 if i % 2 else -0.014, 0.069 - i * 0.046, 0.181)
					var twist := MeshKit.sphere(head, 0.053 - i * 0.003, at, key, Vector3(0.82, 1.17, 0.91))
					twist.rotation.z = 0.61 if i % 2 else -0.61
				MeshKit.cylinder(head, 0.034, 0.036, 0.027, Vector3(0, -0.20, 0.18), "cloth_red")
				_lock(head, Vector3(0,-198,180), Vector3(0,-245,186), Vector3(24,-273,191), 29, 27, light)
			elif kind == "long":
				for i in range(-2, 3):
					_lock(head, Vector3(i*52,215,98), Vector3(i*82,-63,207-i*i*24), Vector3(i*77,-213+i*i*12,126-i*i*12), 67, 60, hair if i % 2 else light)
	if look.has("beard"):
		_beard(head, look["beard"])


static func _beard(head: Node3D, key: String) -> void:
	var hair := Palette.color(key)
	# Wrap around the jaw, leaving a window for the animated mouth.
	MeshKit.sphere(head, 0.108, Vector3(0, -0.038, -0.063), key, Vector3(1.0, 0.61, 0.74), 14, 8)
	for s: int in [-1, 1]:
		_lock(head, Vector3(153*s,122,-66), Vector3(128*s,-17,-128), Vector3(8*s,-66,-111), 38, 35, hair)
		_lock(head, Vector3(113*s,61,-108), Vector3(103*s,-14,-149), Vector3(12*s,-79,-122), 31, 33, hair.lightened(0.055))
		_lock(head, Vector3(4*s,76,-153), Vector3(57*s,76,-181), Vector3(84*s,45,-115), 12, 17, hair.darkened(0.12))


## Elliptical sections normal to a quadratic sweep in the XY plane.
static func _lock(head: Node3D, a: Vector3, b: Vector3, c: Vector3, radius: float, depth: float, tint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS + 1:
		var t := float(i)/STEPS
		var start := a.lerp(b,t)
		var end := b.lerp(c,t)
		var cross_axis := (end-start).cross(Vector3.BACK).normalized()
		var centre := start.lerp(end,t)
		var taper := pow(maxf(0.0, sin(PI * (0.04 + t * 0.96))), 0.68) * (1.12-0.39*t)
		for j in SIDES:
			var angle := TAU*j/SIDES
			var offset := cross_axis * cos(angle) * radius + Vector3.BACK * sin(angle) * depth
			st.add_vertex((centre + offset * maxf(0.01, taper)) * 0.001)
			if i > 0:
				var v := i * SIDES + j
				var next := i * SIDES + (j + 1) % SIDES
				for k: int in [v-SIDES, next-SIDES, v, next-SIDES, next, v]:
					st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Style.flat(tint)
	head.add_child(mi)
