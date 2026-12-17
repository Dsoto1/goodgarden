class_name BodyMesh
extends RefCounted
## Builds one continuous, skinned body per character: torso, legs, arms,
## hands and feet lofted as smooth tubes with tapering profiles, bound to a
## small skeleton. Near each joint the vertices blend between the two bones,
## so knees and elbows bend smoothly instead of hinging like separate parts.
## The sleeves, boots, vests and pinafores share the body mesh so they
## follow the same joints and render together in one draw.
## A skirt is a flared tube on the same skeleton whose hem is partly weighted
## to the thighs, so it sways with each step instead of staying rigid.

const SIDES := 14

enum Bone { HIPS, SPINE, CHEST, NECK, HEAD, L_THIGH, L_SHIN, L_FOOT, R_THIGH, R_SHIN, R_FOOT, L_ARM, L_FOREARM, L_HAND, R_ARM, R_FOREARM, R_HAND }

## Rest positions in model space (adult proportions; the root scales for height).
static func joints(w: float) -> Dictionary:
	var j := {
		Bone.HIPS: Vector3(0, 0.8, 0), Bone.SPINE: Vector3(0, 0.93, 0), Bone.CHEST: Vector3(0, 1.12, 0),
		Bone.NECK: Vector3(0, 1.34, 0), Bone.HEAD: Vector3(0, 1.44, 0),
	}
	for side: int in [-1, 1]:
		var leg := Bone.L_THIGH if side < 0 else Bone.R_THIGH
		j[leg] = Vector3(side * 0.095 * w, 0.8, 0)
		j[leg + 1] = Vector3(side * 0.095 * w, 0.44, 0)
		j[leg + 2] = Vector3(side * 0.095 * w, 0.08, 0)
		var arm := Bone.L_ARM if side < 0 else Bone.R_ARM
		j[arm] = Vector3(side * 0.205 * w, 1.29, 0)
		j[arm + 1] = Vector3(side * 0.225 * w, 1.02, 0)
		j[arm + 2] = Vector3(side * 0.235 * w, 0.78, 0)
	return j


static func parent_of(b: int) -> int:
	match b:
		Bone.HIPS: return -1
		Bone.SPINE, Bone.L_THIGH, Bone.R_THIGH: return Bone.HIPS
		Bone.CHEST: return Bone.SPINE
		Bone.NECK, Bone.L_ARM, Bone.R_ARM: return Bone.CHEST
		Bone.HEAD: return Bone.NECK
	return b - 1 # shin <- thigh, foot <- shin, forearm <- arm, hand <- forearm


## Creates the skeleton (identity bases; animation rotates about local axes).
static func make_skeleton(w: float) -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton"
	var j := joints(w)
	for b in Bone.size():
		sk.add_bone(Bone.keys()[b].to_lower())
	for b in Bone.size():
		var p := parent_of(b)
		sk.set_bone_parent(b, p)
		var rel: Vector3 = j[b] - (j[p] if p >= 0 else Vector3.ZERO)
		sk.set_bone_rest(b, Transform3D(Basis.IDENTITY, rel))
	sk.reset_bone_poses()
	return sk


## The look decides colours; `w` widens the build.
static func build(look: Dictionary, w: float) -> ArrayMesh:
	var col := func(key: String, fallback: String) -> Color:
		return Palette.color(str(look.get(key, fallback)))
	var skin: Color = col.call("skin", "skin_1")
	var shirt: Color = col.call("shirt", "cloth_cream")
	var pants: Color = col.call("pants", "cloth_blue")
	var shoes: Color = col.call("shoes", "shoe")
	var belt: Color = col.call("belt", "leather")
	var child := float(look.get("height", 1.0)) < 0.92
	var outfit: String = look.get("outfit", "")
	var under_skirt: bool = look.has("skirt") or look.get("shirt") == "monk_brown"
	var seat := Palette.color(look.get("skirt", "monk_brown")) if under_skirt else pants
	var edge := shoes.lerp(Palette.color("cloth_tan"), 0.38)
	var sole := shoes.darkened(0.45)
	var sock := Palette.color("cloth_cream")
	var j := joints(w)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Torso: elliptical cross-sections from the seat to the top of the neck.
	var profile := [
		[0.7, 0.15, 0.115, 0.012], [0.78, 0.185, 0.135, 0.012], [0.88, 0.172, 0.125, 0.0],
		[0.98, 0.165, 0.12, -0.005], [1.1, 0.19, 0.13, -0.012], [1.22, 0.2, 0.125, -0.01],
		[1.29, 0.18, 0.11, 0.0], [1.33, 0.1, 0.075, 0.0], [1.37, 0.062, 0.058, 0.0], [1.47, 0.055, 0.052, 0.0],
	]
	var rings: Array = []
	var y := 0.7
	while y <= 1.47:
		var a := 0
		while a < profile.size() - 2 and profile[a + 1][0] < y:
			a += 1
		var p0: Array = profile[a]
		var p1: Array = profile[a + 1]
		var t := smoothstep(p0[0], p1[0], y)
		var rx := lerpf(p0[1], p1[1], t) * w
		var rz := lerpf(p0[2], p1[2], t) * w
		var cz := lerpf(p0[3], p1[3], t)
		var bones := _blend([[Bone.HIPS, 0.0], [Bone.SPINE, 0.9], [Bone.CHEST, 1.06], [Bone.NECK, 1.33]], y, 0.06)
		var c := shirt
		if y < 0.86:
			c = seat
		elif y < 0.915:
			c = belt
		elif y > 1.335:
			c = skin
		rings.append({"c": Vector3(0, y, cz), "rx": rx, "rz": rz, "bones": bones, "color": c})
		y += 0.025
	_tube(st, rings, true, true)
	_clothes(st, look, w, child)

	# Legs: hip -> knee -> ankle, then a foot.
	for side: int in [-1, 1]:
		var thigh := Bone.L_THIGH if side < 0 else Bone.R_THIGH
		var hip: Vector3 = j[thigh]
		# Trousers tuck into cuffed boots. For children the breeches
		# end below the knee, with a stocking between cuff and boot.
		var boot_top := 0.36 if outfit in ["captain", "angler"] else 0.23
		var hem := 0.38 if child else boot_top
		var leg_rings: Array = []
		for y_leg: float in [0.83, 0.78, 0.7, 0.61, 0.55, 0.51, 0.47, 0.44, 0.41, 0.38, 0.34, 0.29, 0.25]:
			if y_leg <= hem + 0.025:
				break
			var r := _profile(y_leg, [[0.25, 0.066], [0.44, 0.071], [0.61, 0.092], [0.728, 0.093], [0.83, 0.066]]) * w
			if under_skirt:
				# Stockings are slimmer than trousers under the pleats.
				r *= 0.9 - 0.25 * smoothstep(0.48, 0.7, y_leg)
			_leg_row(leg_rings, hip.x, y_leg, r, pants, thigh)
		var cuff := pants.darkened(0.26)
		_leg_row(leg_rings, hip.x, hem + 0.024, 0.08 * w, pants, thigh)
		_leg_row(leg_rings, hip.x, hem, 0.069 * w, cuff, thigh)
		if child:
			_leg_row(leg_rings, hip.x, hem - 0.026, 0.069 * w, cuff, thigh)
			_leg_row(leg_rings, hip.x, hem - 0.029, 0.057 * w, sock, thigh)
			_leg_row(leg_rings, hip.x, 0.29, 0.059 * w, sock, thigh)
			_leg_row(leg_rings, hip.x, boot_top, 0.052 * w, sock, thigh)
		_leg_row(leg_rings, hip.x, boot_top - 0.005, 0.081 * w, edge, thigh)
		_leg_row(leg_rings, hip.x, boot_top - 0.04, 0.078 * w, edge, thigh)
		_leg_row(leg_rings, hip.x, boot_top - 0.045, 0.071 * w, shoes, thigh)
		_leg_row(leg_rings, hip.x, 0.135, 0.059 * w, shoes, thigh)
		_leg_row(leg_rings, hip.x, 0.08, 0.057 * w, shoes, thigh)
		_tube(st, leg_rings, false, false)
		# Rounded toe and instep, welt and a flat sole on the foot bone.
		var foot_rings: Array = []
		for row: Array in [
			[0.13, 0.0, 0.042, 0.043, shoes], [0.096, -0.022, 0.067, 0.081, shoes],
			[0.083, -0.064, 0.074, 0.12, shoes], [0.048, -0.06, 0.081, 0.133, shoes],
			[0.031, -0.06, 0.082, 0.134, edge], [0.025, -0.06, 0.082, 0.134, sole],
			[0.002, -0.06, 0.079, 0.13, sole]
		]:
			foot_rings.append({"c": Vector3(hip.x, row[0], row[1]), "rx": row[2] * w,
				"rz": row[3], "bones": [[thigh + 2, 1.0]], "color": row[4]})
		_tube(st, foot_rings, true, true)

	# Arms: shoulder -> elbow -> wrist, then a soft mitten hand.
	for side: int in [-1, 1]:
		var arm := Bone.L_ARM if side < 0 else Bone.R_ARM
		var shoulder: Vector3 = j[arm] + Vector3(-side * 0.044, 0.009, 0)
		var elbow: Vector3 = j[arm + 1]
		var wrist: Vector3 = j[arm + 2]
		var arm_rings: Array = []
		var upper := shoulder.distance_to(elbow)
		var total := upper + elbow.distance_to(wrist)
		# A rounded shoulder cap, then a gathered sleeve and a turned
		# hem. The two sides of each material seam sit a few mm apart.
		var sleeve_end := total - 0.028
		if look.get("sleeves") == "short":
			sleeve_end = 0.17
		elif look.get("sleeves") == "rolled":
			sleeve_end = upper - 0.02
		var cuff := shirt.lightened(0.3)
		if outfit == "captain":
			cuff = Palette.color("cloth_gold")
		elif outfit in ["gardener", "farmer", "baker", "carpenter"]:
			cuff = Palette.color("cloth_cream").darkened(0.12)
		elif child or outfit == "scribe":
			cuff = shirt.darkened(0.24)
		var sleeve := Palette.color("felt_blue") if outfit == "captain" else shirt
		var rows := [-0.037, -0.028, -0.006, 0.033, 0.072, 0.12, 0.17, 0.23, 0.267, upper, 0.32, 0.38, 0.43, 0.47, 0.51, total]
		rows = rows.filter(func(v: float) -> bool: return v < sleeve_end - 0.065 or v > sleeve_end + 0.022)
		for d: float in [-0.061, -0.047, -0.041, -0.006, 0.0, 0.007]:
			rows.append(sleeve_end + d)
		rows.sort()
		for s: float in rows:
			var p := shoulder.lerp(elbow, s / upper) if s <= upper else elbow.lerp(wrist, (s - upper) / (total - upper))
			var r := _profile(s, [[-0.037, 0.016], [-0.028, 0.048], [0.033, 0.082], [0.17, 0.074], [0.29, 0.06], [0.39, 0.064], [0.52, 0.05]])
			var bones := _blend([[Bone.CHEST, -1.0], [arm, 0.05], [arm + 1, upper]], s, 0.05)
			var c := sleeve
			if s > sleeve_end:
				c = skin
				r = _profile(s, [[0.0, 0.06], [upper, 0.049], [0.35, 0.053], [total, 0.034]])
			elif s >= sleeve_end - 0.042:
				c = cuff
				r *= 1.12
			elif s >= sleeve_end - 0.048:
				r *= 0.98
			if outfit == "scribe":
				r += smoothstep(0.18, 0.47, s) * 0.042
			# The wrist flattens into the palm inside the cuff.
			var palm := smoothstep(sleeve_end, total, s)
			arm_rings.append({"c": p, "rx": r * w * (1.0 - 0.21 * palm), "rz": r * w, "bones": bones, "color": c})
		_tube(st, arm_rings, true, false)
		# Hand: a soft palm-shaped mitten, flat toward the thigh like a relaxed hand,
		# starting inside the cuff so the wrist blends without a seam.
		var hand_rings: Array = []
		for i in 11:
			var t := i / 10.0
			var p := wrist + Vector3(side * 0.004, 0.01 - 0.14 * t, -0.01 * t)
			var r := 0.038 + sin(PI * clampf(t * 1.1, 0.0, 1.0)) * 0.016
			if t > 0.85:
				r *= 1.0 - (t - 0.85) / 0.15 * 0.8
			hand_rings.append({"c": p, "rx": r * 0.67 * w, "rz": r * 1.05, "bones": _blend([[arm + 1, -1.0], [arm + 2, 0.02]], t * 0.14, 0.02), "color": skin})
		_tube(st, hand_rings, true, true)
		# Thumb: a short tube on the front edge of the hand, angled forward.
		var thumb_rings: Array = []
		for i in 6:
			var t := i / 5.0
			var p := wrist + Vector3(-side * 0.004 * t, -0.035 - 0.06 * t, -0.03 - 0.03 * t)
			var r := lerpf(0.017, 0.012, t)
			thumb_rings.append({"c": p, "rx": r, "rz": r, "bones": [[arm + 2, 1.0]], "color": skin})
		_tube(st, thumb_rings, true, true)

	# Weld shared vertices first so normals are smooth across the whole body.
	st.index()
	st.generate_normals()
	return st.commit()


static func _leg_row(rows: Array, x: float, y: float, r: float, color: Color, thigh: int) -> void:
	var bones := _blend([[Bone.HIPS, 0.0], [thigh, -0.76], [thigh + 1, -0.44]], -y, 0.06)
	rows.append({"c": Vector3(x, y, 0), "rx": r, "rz": r, "color": color, "bones": bones})


## Layered garments share the same loft as the body. Each row gives its
## height, two radii, angular coverage on each side of the centre and tint.
static func _clothes(st: SurfaceTool, look: Dictionary, w: float, child: bool) -> void:
	var outfit: String = look.get("outfit", "")
	var cream := Palette.color("cloth_cream")
	var gold := Palette.color("cloth_gold")
	var robe: bool = look.get("shirt") == "monk_brown"
	var skirt := look.has("skirt") or robe
	if look.has("vest"):
		var vest := Palette.color(look.vest)
		var edge := gold if outfit == "captain" else vest.darkened(0.22)
		# Open down the front, with a V at the neck and turned points at the hem.
		_panel(st, [
			[1.333, 0.147, 0.096, 2.38, vest], [1.285, 0.19, 0.127, 2.59, vest],
			[1.218, 0.213, 0.151, 2.73, vest], [1.106, 0.205, 0.158, 2.87, vest],
			[1.0, 0.18, 0.142, 2.87, vest], [0.921, 0.18, 0.141, 2.81, vest],
			[0.917, 0.181, 0.143, 2.80, edge], [0.891, 0.183, 0.146, 2.69, edge],
		], w, true)
	if skirt:
		var color := Palette.color(look.get("skirt", "monk_brown"))
		var hem := 0.47 if child else (0.305 if robe else 0.365)
		var trim := color.darkened(0.24) if robe else cream.darkened(0.18)
		if outfit in ["shawl", "merchant"]:
			trim = gold
		_panel(st, [
			[0.898, 0.173, 0.123, PI, color.darkened(0.14)], [0.84, 0.203, 0.162, PI, color],
			[0.72, 0.235, 0.215, PI, color], [0.59, 0.261, 0.233, PI, color],
			[hem + 0.066, 0.292, 0.272, PI, color], [hem + 0.063, 0.292, 0.272, PI, trim],
			[hem + 0.043, 0.298, 0.277, PI, trim], [hem + 0.04, 0.298, 0.277, PI, color],
			[hem, 0.309, 0.285, PI, color.darkened(0.17)],
			# Fold the cloth back on the inside. A low view of a walking
			# or seated character sees the lining through the open hem.
			[hem + 0.009, 0.296, 0.266, PI, color.darkened(0.48)],
			[0.57, 0.247, 0.21, PI, color.darkened(0.58)], [0.74, 0.21, 0.16, PI, color.darkened(0.65)],
		], w)
	if robe or not look.has("apron"):
		return
	var apron := Palette.color(look.apron)
	var trim := gold if outfit == "merchant" else apron.darkened(0.23)
	var panel := [
		[1.166, 0.208, 0.157, 0.55, trim], [1.142, 0.21, 0.161, 0.55, trim],
		[1.138, 0.21, 0.161, 0.55, apron], [1.09, 0.208, 0.161, 0.57, apron],
		[1.0, 0.19, 0.15, 0.7, apron], [0.91, 0.182, 0.151, 1.12, apron],
		[0.84, 0.214, 0.183, 1.0, apron], [0.72, 0.251, 0.235, 0.92, apron],
	]
	var hem := 0.49 if skirt else 0.54
	panel.append_array([
		[0.605, 0.279, 0.253, 0.83, apron], [hem + 0.045, 0.291, 0.278, 0.8, apron],
		[hem + 0.04, 0.292, 0.279, 0.8, trim], [hem + 0.022, 0.294, 0.28, 0.78, trim],
		[hem + 0.018, 0.294, 0.281, 0.77, apron], [hem, 0.295, 0.282, 0.72, apron],
	])
	if not skirt:
		for r: Array in panel:
			if r[0] < 0.87:
				r[1] *= 0.87
				r[2] *= 0.91
		# The back of the apron is visible above the trousers when
		# the wearer sits or takes a long stride.
		panel.append_array([
			[hem + 0.011, 0.242, 0.248, 0.73, apron.darkened(0.36)],
			[0.71, 0.204, 0.197, 0.89, apron.darkened(0.42)],
			[0.835, 0.176, 0.153, 1.0, apron.darkened(0.47)],
		])
	_panel(st, panel, w)
	_panel(st, [
		[0.94, 0.167, 0.132, PI, trim],
		[0.933, 0.179, 0.156, PI, trim], [0.893, 0.19, 0.17, PI, trim],
		[0.885, 0.176, 0.135, PI, trim],
	], w)


## Vest openings face forward, so the panel wraps around from the back.
## On a long garment, pleats and thigh weights grow towards the hem.
static func _panel(st: SurfaceTool, profile: Array, w: float, back := false) -> void:
	var previous: Array = []
	var steps := 24 if profile[0][3] > 1.2 else 10
	for ring: Array in profile:
		var y: float = ring[0]
		var flare := smoothstep(0.89, 0.37, y)
		var row: Array = []
		for i in steps + 1:
			var a: float = (2.0 * i / steps - 1.0) * ring[3]
			var fold := cos(a * 8.0) * flare
			var x := sin(a)
			var z := cos(a) * (1.0 if back else -1.0)
			var point := Vector3(x * ring[1] * w, y, z * ring[2] * w)
			point.x *= 1.0 + fold * 0.044
			point.z *= 1.0 + fold * 0.044
			var color: Color = ring[4]
			var bones: Array
			if y < 0.86:
				var follow := 0.78 * smoothstep(0.878, 0.63, y)
				# Lift the front over the knees when sitting. Back folds
				# stay nearer the hips, so they do not turn inside out.
				follow *= 0.42 + smoothstep(-0.11, 0.53, -z) * 0.58
				var side := smoothstep(-0.58, 0.58, x)
				bones = [[Bone.HIPS, 1.0 - follow], [Bone.L_THIGH, follow * (1.0 - side)], [Bone.R_THIGH, follow * side]]
				color = color.darkened((1.0 - fold) * flare * 0.092)
			else:
				bones = _blend([[Bone.HIPS, 0.0], [Bone.SPINE, 0.9], [Bone.CHEST, 1.06], [Bone.NECK, 1.33]], y, 0.06)
			var v := {"p": point, "bones": bones, "color": color}
			row.append(v)
			if not previous.is_empty() and i > 0:
				var outward := Vector3(x, 0, z)
				if previous[i]["p"].y < y:
					outward = -outward + Vector3.DOWN * 0.5
				_tri(st, previous[i - 1], previous[i], v, outward)
				_tri(st, previous[i - 1], v, row[i - 1], outward)
		previous = row


## Piecewise-smooth radius along a limb: points are [t, radius].
static func _profile(t: float, points: Array) -> float:
	for i in points.size() - 1:
		if t <= points[i + 1][0]:
			return lerpf(points[i][1], points[i + 1][1], smoothstep(points[i][0], points[i + 1][0], t))
	return points.back()[1]


## Bone weights along a chain: each entry is [bone, start]; near each start
## the weight cross-fades over `blend` from the previous bone to this one.
static func _blend(chain: Array, s: float, blend: float) -> Array:
	var weights := {}
	for i in chain.size():
		weights[chain[i][0]] = 0.0
	weights[chain[0][0]] = 1.0
	for i in range(1, chain.size()):
		var f := smoothstep(float(chain[i][1]) - blend, float(chain[i][1]) + blend, s)
		var prev: int = chain[i - 1][0]
		var moved: float = weights[prev] * f
		weights[prev] -= moved
		weights[chain[i][0]] += moved
	var out := []
	for b: int in weights:
		if weights[b] > 0.001:
			out.append([b, weights[b]])
	return out


static func _tube(st: SurfaceTool, rings: Array, cap_start: bool, cap_end: bool) -> void:
	var verts: Array = []
	for ring: Dictionary in rings:
		var row: Array = []
		for i in SIDES:
			var a := TAU * i / SIDES
			var off := Vector3(cos(a) * ring["rx"], 0, sin(a) * ring["rz"])
			row.append({"p": ring["c"] + off, "color": ring["color"], "bones": ring["bones"]})
		verts.append(row)
	for r in verts.size() - 1:
		var mid: Vector3 = (rings[r]["c"] + rings[r + 1]["c"]) * 0.5
		for i in SIDES:
			var a: Dictionary = verts[r][i]
			var b: Dictionary = verts[r][(i + 1) % SIDES]
			var c: Dictionary = verts[r + 1][i]
			var d: Dictionary = verts[r + 1][(i + 1) % SIDES]
			_tri(st, a, c, b, (a["p"] + d["p"]) * 0.5 - mid)
			_tri(st, b, c, d, (a["p"] + d["p"]) * 0.5 - mid)
	var axis: Vector3 = rings.back()["c"] - rings[0]["c"]
	if cap_start:
		_cap(st, verts[0], rings[0], -axis)
	if cap_end:
		_cap(st, verts.back(), rings.back(), axis)


static func _cap(st: SurfaceTool, row: Array, ring: Dictionary, outward: Vector3) -> void:
	var center := {"p": ring["c"], "color": ring["color"], "bones": ring["bones"]}
	for i in SIDES:
		_tri(st, center, row[i], row[(i + 1) % SIDES], outward)


## Emits a triangle wound so its front face points along `outward`
## (Godot treats clockwise winding as the front).
static func _tri(st: SurfaceTool, a: Dictionary, b: Dictionary, c: Dictionary, outward: Vector3) -> void:
	var n: Vector3 = (b["p"] - a["p"]).cross(c["p"] - a["p"])
	if n.dot(outward) > 0.0:
		_add(st, a)
		_add(st, c)
		_add(st, b)
	else:
		_add(st, a)
		_add(st, b)
		_add(st, c)


static func _add(st: SurfaceTool, v: Dictionary) -> void:
	var bones := PackedInt32Array([0, 0, 0, 0])
	var weights := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var list: Array = v["bones"]
	for k in mini(list.size(), 4):
		bones[k] = list[k][0]
		weights[k] = list[k][1]
	# Same colour space as palette uniforms in this renderer, so skin on the
	# body matches the face exactly.
	st.set_color(v["color"])
	st.set_bones(bones)
	st.set_weights(weights)
	st.add_vertex(v["p"])
