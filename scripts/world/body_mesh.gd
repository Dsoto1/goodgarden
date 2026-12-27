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
const CHILD_LENGTH := 0.89

## The corners and triangles of a body while it is being cut. A corner that
## many triangles share is written down once.
class Pattern:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array() # four to a corner, and as many weights
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()

enum Bone { HIPS, SPINE, CHEST, NECK, HEAD, L_THIGH, L_SHIN, L_FOOT, R_THIGH, R_SHIN, R_FOOT, L_ARM, L_FOREARM, L_HAND, R_ARM, R_FOREARM, R_HAND }

## The patterns and seams are cut in the same space for everyone. Shorten
## the child's limbs and trunk above the shoes, keeping their breadth. The
## wrists come up a little farther so the hands rest high on the thighs.
static func _child_y(y: float, arm: bool) -> float:
	var adjusted := y - maxf(0, y - 0.16) * (1.0 - CHILD_LENGTH)
	if arm:
		adjusted += clampf(1.29 - y, 0, 0.51) * 0.055
	return adjusted


## Rest positions in the original pattern, before the child's adjustments.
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
static func make_skeleton(w: float, child := false) -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton"
	var j := joints(w)
	for b in Bone.size():
		if child:
			j[b].y = _child_y(j[b].y, b >= Bone.L_ARM)
		sk.add_bone(Bone.keys()[b].to_lower())
	for b in Bone.size():
		var p := parent_of(b)
		sk.set_bone_parent(b, p)
		var rel: Vector3 = j[b] - (j[p] if p >= 0 else Vector3.ZERO)
		sk.set_bone_rest(b, Transform3D(Basis.IDENTITY, rel))
	sk.reset_bone_poses()
	return sk


## Bodies already sewn. Fifty-four people share some twenty-five looks (Tobias
## is in the village and at his oven), and each look is sewn once. Only so many
## are kept: on the family's page one can try on clothes all day.
const KEPT := 40
static var _sewn := {}
## The gardener's own, apart: the last two looks, for the child in the garden
## and the one in a portrait (the pause page, the scrapbook) are the same.
static var _own := {}


## The look decides colours; `w` widens the build.
static func build(look: Dictionary, w: float) -> ArrayMesh:
	var key := "%s %s" % [look, w]
	var own: bool = look.get("own_clothes", false)
	var kept := _own if own else _sewn
	if kept.has(key):
		return kept[key]
	var body := _sew(look, w)
	if own:
		if _own.size() > 1:
			_own.erase(_own.keys()[0])
		_own[key] = body
	elif _sewn.size() < KEPT and not look.has("gender"): # (the family's page)
		_sewn[key] = body
	return body


static func _sew(look: Dictionary, w: float) -> ArrayMesh:
	var col := func(key: String, fallback: String) -> Color:
		return Palette.color(str(look.get(key, fallback)))
	var skin: Color = col.call("skin", "skin_1")
	var shirt: Color = col.call("shirt", "cloth_cream")
	var pants: Color = col.call("pants", "cloth_blue")
	var shoes: Color = col.call("shoes", "shoe")
	var belt: Color = col.call("belt", "leather")
	var child := float(look.get("height", 1.0)) < 0.92 or look.has("gender")
	var outfit: String = look.get("outfit", "")
	var player := look.has("gender")
	var pinafore := player and outfit == "dress"
	var dungarees := player and outfit == "overalls"
	var jersey := player and outfit == "play"
	var under_skirt: bool = look.has("skirt") or look.get("shirt") == "monk_brown"
	var seat := Palette.color(look.get("skirt", "monk_brown")) if under_skirt else pants
	var edge := shoes.lerp(Palette.color("cloth_tan"), 0.38)
	var sole := shoes.darkened(0.45)
	var sock := Palette.color("cloth_cream")
	if player:
		edge = shoes.lerp(sock, 0.54)
		sole = shoes.lerp(Palette.color("shoe"), 0.64).darkened(0.28)
		if pinafore:
			belt = shirt
		elif dungarees:
			belt = pants
	var j := joints(w)
	var st := Pattern.new()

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
		elif jersey:
			# Two contrasting knitted bands, all the way round the jersey.
			if (y > 0.927 and y < 0.949) or (y > 0.972 and y < 0.998):
				c = shirt.lerp(Palette.color("felt_blue") if shirt == sock else sock, 0.85)
		rings.append({"c": Vector3(0, y, cz), "rx": rx, "rz": rz, "bones": bones, "color": c})
		y += 0.005 if jersey and y > 0.89 and y < 1.01 else 0.025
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
		if player:
			boot_top = 0.186 if outfit in ["play", "dress"] else 0.23
			hem = 0.33 if dungarees else 0.38
		var leg_rings: Array = []
		for y_leg: float in [0.83, 0.78, 0.7, 0.61, 0.55, 0.51, 0.47, 0.44, 0.41, 0.38, 0.34, 0.29, 0.25]:
			if y_leg <= hem + 0.025:
				break
			var r := _profile(y_leg, [[0.25, 0.066], [0.44, 0.071], [0.61, 0.092], [0.728, 0.093], [0.83, 0.066]]) * w
			if under_skirt:
				# Stockings are slimmer than trousers under the pleats.
				r *= 0.9 - 0.25 * smoothstep(0.48, 0.7, y_leg)
			_leg_row(leg_rings, hip.x, y_leg, r, pants, thigh)
		var cuff := pants.lerp(sock, 0.27) if dungarees else pants.darkened(0.26)
		_leg_row(leg_rings, hip.x, hem + 0.024, 0.08 * w, pants, thigh)
		_leg_row(leg_rings, hip.x, hem, 0.069 * w, cuff, thigh)
		if child:
			_leg_row(leg_rings, hip.x, hem - 0.026, 0.069 * w, cuff, thigh)
			_leg_row(leg_rings, hip.x, hem - 0.029, 0.057 * w, sock, thigh)
			if player:
				_leg_row(leg_rings, hip.x, hem - 0.054, 0.059 * w, sock, thigh)
				_leg_row(leg_rings, hip.x, hem - 0.058, 0.059 * w, shoes, thigh)
				_leg_row(leg_rings, hip.x, hem - 0.07, 0.059 * w, shoes, thigh)
				_leg_row(leg_rings, hip.x, hem - 0.074, 0.059 * w, sock, thigh)
			else:
				_leg_row(leg_rings, hip.x, 0.29, 0.059 * w, sock, thigh)
			_leg_row(leg_rings, hip.x, boot_top, 0.052 * w, sock, thigh)
		_leg_row(leg_rings, hip.x, boot_top - 0.005, 0.081 * w, edge, thigh)
		_leg_row(leg_rings, hip.x, boot_top - 0.04, 0.078 * w, edge, thigh)
		_leg_row(leg_rings, hip.x, boot_top - 0.045, 0.071 * w, shoes, thigh)
		_leg_row(leg_rings, hip.x, 0.135, 0.059 * w, shoes, thigh)
		_leg_row(leg_rings, hip.x, 0.08, 0.057 * w, shoes, thigh)
		_tube(st, leg_rings, false, false)
		if dungarees and side == -1:
			_knee_patch(st, leg_rings, pants)
		# Rounded toe and instep, welt and a flat sole on the foot bone.
		var foot_rings: Array = []
		for row: Array in [
			[0.13, 0.0, 0.042, 0.043, shoes], [0.096, -0.022, 0.067, 0.081, shoes],
			[0.083, -0.064, 0.074, 0.12, shoes], [0.048, -0.06, 0.081, 0.133, shoes],
			[0.031, -0.06, 0.082, 0.134, edge], [0.025, -0.06, 0.082, 0.134, sole],
			[0.002, -0.06, 0.079, 0.13, sole]
		]:
			# Plump shoe toes on the little ones. Keep the sole and ankle
			# level and the heels narrow enough to clear the other shoe.
			var toe := 1.0 + 0.13 * smoothstep(0.0, 0.065, -row[1]) if child else 1.0
			foot_rings.append({"c": Vector3(hip.x, row[0], row[1]), "rx": row[2] * w * toe,
				"rz": row[3] * toe, "bones": [[thigh + 2, 1.0]], "color": row[4]})
		_tube(st, foot_rings, true, true)
		if player:
			# Crosswise laces, carried by the shoe rather than the shin.
			for lace in 2:
				var at := Vector3(hip.x, 0.114 - lace * 0.022, -0.067 - lace * 0.05)
				var tie := []
				for rise: float in [-0.008, 0, 0.007]:
					var radius := 0.048 if rise == 0 else 0.031
					tie.append({"c": at + Vector3.UP * rise, "rx": radius * w, "rz": 0.012,
						"bones": [[thigh + 2, 1.0]], "color": sock})
				_tube(st, tie, true, true)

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
		if player:
			sleeve_end = upper - 0.023 if dungarees else 0.18
		var cuff := shirt.lightened(0.3)
		if outfit == "captain":
			cuff = Palette.color("cloth_gold")
		elif outfit in ["gardener", "farmer", "baker", "carpenter"]:
			cuff = Palette.color("cloth_cream").darkened(0.12)
		elif child or outfit == "scribe":
			cuff = shirt.darkened(0.24)
		if player:
			cuff = sock if outfit in ["play", "dress"] else shirt.lerp(sock, 0.46)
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
			if child:
				# Gather the tops of the sleeves. A round shoulder, a little
				# space inside the cuff and a soft wrist above each mitten.
				var fullness := 1.0 - smoothstep(0.01, 0.105, absf(s - 0.055))
				r *= 1.11 if s > sleeve_end else 1.0 + fullness * (0.08 if pinafore else 0.23)
			if pinafore and s < sleeve_end - 0.042:
				r *= 1.0 + 0.31 * smoothstep(-0.03, 0.054, s)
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
			var curl := smoothstep(0.45, 1.0, t)
			var p := wrist + Vector3(side * (0.004 - 0.018 * curl), 0.01 - 0.14 * t, -0.013 * t)
			var r := 0.038 + sin(PI * clampf(t * 1.1, 0.0, 1.0)) * 0.016
			if child:
				r *= 1.18 - 0.95 * smoothstep(0.7, 1.03, t)
			elif t > 0.85:
				r *= 1.0 - (t - 0.85) / 0.15 * 0.8
			hand_rings.append({"c": p, "rx": r * 0.67 * w, "rz": r * 1.05, "bones": _blend([[arm + 1, -1.0], [arm + 2, 0.02]], t * 0.14, 0.02), "color": skin})
		_tube(st, hand_rings, true, true)
		# Thumb: a short tube on the front edge of the hand, angled forward.
		var thumb_rings: Array = []
		for i in 6:
			var t := i / 5.0
			var p := wrist + Vector3(-side * 0.012 * t, -0.024 - 0.063 * t, -0.029 - 0.039 * sin(t * 1.98))
			var r := lerpf(0.021, 0.015, t) if child else lerpf(0.017, 0.012, t)
			thumb_rings.append({"c": p, "rx": r, "rz": r, "bones": [[arm + 2, 1.0]], "color": skin})
		_tube(st, thumb_rings, true, true)

	# The pigment is laid down as the cloth is cut, so it moves with each sleeve.
	var paint := PackedVector2Array()
	paint.resize(st.points.size())
	for i in paint.size():
		var at := st.points[i]
		paint[i] = Vector2(at.x + 0.57 * at.z, at.y - 0.23 * at.z) * 1.78
	if child:
		# Adjust each corner once, including embroidery and laces.
		# The rest joints above use the same mapping, so weights still fit.
		for i in st.points.size():
			var arm := st.bones[4 * i] >= Bone.L_ARM or st.bones[4 * i + 1] >= Bone.L_ARM
			st.points[i].y = _child_y(st.points[i].y, arm)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = st.points
	arrays[Mesh.ARRAY_TEX_UV] = paint
	arrays[Mesh.ARRAY_COLOR] = st.colors
	arrays[Mesh.ARRAY_BONES] = st.bones
	arrays[Mesh.ARRAY_WEIGHTS] = st.weights
	arrays[Mesh.ARRAY_INDEX] = st.index
	# Normals are smooth across the whole body, wherever corners meet.
	var sewn := SurfaceTool.new()
	sewn.create_from_arrays(arrays)
	sewn.generate_normals()
	return sewn.commit()


static func _leg_row(rows: Array, x: float, y: float, r: float, color: Color, thigh: int) -> void:
	var bones := _blend([[Bone.HIPS, 0.0], [thigh, -0.76], [thigh + 1, -0.44]], -y, 0.06)
	rows.append({"c": Vector3(x, y, 0), "rx": r, "rz": r, "color": color, "bones": bones})


## A scrap of lighter fabric mends the gardener's left knee. Follow the
## trouser profile and its skinning weights so the patch bends over the joint.
static func _knee_patch(st: Pattern, rings: Array, fabric: Color) -> void:
	var previous := []
	for ring: Dictionary in rings:
		var y: float = ring.c.y
		if y > 0.511 or y < 0.379:
			continue
		var ends := y > 0.5 or y < 0.39
		var row := []
		for i in 9:
			var angle := (i - 4) * (0.17 if ends else 0.246) - 0.18
			var n := Vector3(sin(angle), 0, -cos(angle))
			var seam := ends or i == 0 or i == 8
			var tint := fabric.lightened(0.14 if seam else 0.31)
			var v := {"p": ring.c + n * (ring.rx + 0.005), "color": tint, "bones": ring.bones}
			row.append(v)
			if i and not previous.is_empty():
				_tri(st, previous[i - 1], previous[i], v, n)
				_tri(st, previous[i - 1], v, row[i - 1], n)
				if i % 2 and (y > 0.46 or y < 0.39):
					_stitch(st, previous, row, i, n, 0.15 if y > 0.46 else 0.63)
		previous = row


static func _stitch(st: Pattern, upper: Array, lower: Array, i: int, n: Vector3, start: float) -> void:
	var thread := []
	for t: float in [start, start + 0.19]:
		for k: int in [i - 1, i]:
			var p: Vector3 = upper[k].p.lerp(lower[k].p, t)
			thread.append({"p": p + n * 0.002, "color": Palette.color("cloth_cream"),
				"bones": upper[k].bones if t < 0.5 else lower[k].bones})
	_tri(st, thread[0], thread[1], thread[2], n)
	_tri(st, thread[2], thread[1], thread[3], n)


## Layered garments share the same loft as the body. Each row gives its
## height, two radii, angular coverage on each side of the centre and tint.
static func _clothes(st: Pattern, look: Dictionary, w: float, child: bool) -> void:
	var outfit: String = look.get("outfit", "")
	var person: String = look.get("person", "")
	var cream := Palette.color("cloth_cream")
	var gold := Palette.color("cloth_gold")
	var robe: bool = look.get("shirt") == "monk_brown"
	var skirt := look.has("skirt") or robe
	if look.has("gender"):
		var fabric := Palette.color(look.get("pants", "cloth_blue"))
		if outfit == "dress":
			_pinafore(st, w, fabric, Palette.color(look.get("shirt", "cloth_cream")))
			return
		if outfit == "explorer":
			# Brass buckle, just below the open points of the waistcoat.
			_panel(st, [
				[0.91, 0.172, 0.142, 0.24, gold],
				[0.907, 0.179, 0.151, 0.26, gold.lightened(0.29)],
				[0.864, 0.179, 0.151, 0.26, gold],
				[0.86, 0.172, 0.139, 0.24, gold.darkened(0.26)],
			], w)
			_panel(st, [
				[0.895, 0.179, 0.154, 0.165, Palette.color("leather")],
				[0.875, 0.179, 0.154, 0.165, Palette.color("leather")],
			], w)
		if outfit == "overalls":
			# Deep bib tapers to the fasteners. A higher back yoke joins
			# the straps, leaving the shirt visible at the sides.
			for back: bool in [false, true]:
				var top := 1.222 if back else 1.187
				_panel(st, [
					[top, 0.21, 0.147, 0.568, fabric.darkened(0.32)],
					[top - 0.01, 0.21, 0.151, 0.576, fabric.lightened(0.15)],
					[top - 0.019, 0.21, 0.152, 0.588, fabric],
					[1.11, 0.203, 0.156, 0.66, fabric],
					[1.01, 0.185, 0.142, 0.765, fabric],
					[0.949, 0.186, 0.14, 1.15, fabric],
					[0.894, 0.183, 0.14, 1.59, fabric],
				], w, back)
			_panel(st, [
				[0.925, 0.171, 0.139, PI, fabric.darkened(0.22)],
				[0.918, 0.182, 0.151, PI, fabric.lightened(0.11)],
				[0.884, 0.187, 0.151, PI, fabric],
				[0.877, 0.17, 0.122, PI, fabric.darkened(0.28)],
			], w)
			return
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
			[0.72, 0.235, 0.215, PI, color], [0.59, 0.261, 0.233, PI, color, "ruth" if person == "ruth" else ""],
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
	match person:
		"miriam", "hannah": trim = Palette.color("pine")
		"tobias": trim = Palette.color("roof_red")
		"amos": trim = Palette.color("cloth_tan")
	var panel := [
		[1.166, 0.208, 0.157, 0.55, trim], [1.142, 0.21, 0.161, 0.55, trim],
		[1.138, 0.21, 0.161, 0.55, apron], [1.09, 0.208, 0.161, 0.57, apron],
		[1.0, 0.19, 0.15, 0.7, apron], [0.91, 0.182, 0.151, 1.12, apron],
		[0.84, 0.214, 0.183, 1.0, apron], [0.72, 0.251, 0.235, 0.92, apron],
	]
	var hem := 0.49 if skirt else 0.54
	panel.append_array([
		[0.605 if skirt else 0.645, 0.279, 0.253, 0.83, apron, person], [hem + 0.045, 0.291, 0.278, 0.8, apron],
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


## An inset yoke, a gathered waist and an embroidered skirt. The inside
## fold hides the reverse of the stitching when a knee lifts the hem.
static func _pinafore(st: Pattern, w: float, cloth: Color, sash: Color) -> void:
	var lace := Palette.color("cloth_cream")
	var shade := cloth.darkened(0.23)
	_panel(st, [
		[1.209, 0.207, 0.146, PI, shade],
		[1.198, 0.208, 0.149, PI, lace],
		[1.19, 0.209, 0.149, PI, cloth],
		[1.114, 0.205, 0.154, PI, cloth],
		[1.0, 0.181, 0.14, PI, cloth],
		[0.905, 0.178, 0.141, PI, cloth],
	], w)
	_panel(st, [
		[0.929, 0.171, 0.132, PI, shade],
		[0.914, 0.194, 0.16, PI, cloth],
		[0.823, 0.218, 0.19, PI, cloth],
		[0.697, 0.246, 0.218, PI, cloth],
		[0.61, 0.277, 0.245, PI, cloth, "daisies"],
		[0.538, 0.294, 0.263, PI, cloth],
		[0.534, 0.295, 0.264, PI, lace],
		[0.521, 0.3, 0.266, PI, lace],
		[0.517, 0.3, 0.266, PI, cloth],
		[0.476, 0.312, 0.278, PI, cloth],
		[0.472, 0.313, 0.279, PI, sash],
		[0.452, 0.317, 0.282, PI, sash],
		[0.448, 0.318, 0.283, PI, lace],
		[0.438, 0.32, 0.287, PI, lace],
		[0.442, 0.31, 0.273, PI, shade],
		[0.573, 0.245, 0.213, PI, cloth.darkened(0.5)],
		[0.741, 0.206, 0.157, PI, cloth.darkened(0.66)],
	], w, false, true)
	_panel(st, [
		[0.969, 0.174, 0.138, PI, sash.darkened(0.22)],
		[0.961, 0.19, 0.154, PI, sash.lightened(0.1)],
		[0.905, 0.2, 0.168, PI, sash],
		[0.894, 0.202, 0.169, PI, sash.darkened(0.18)],
		[0.888, 0.187, 0.14, PI, shade],
	], w)


## Vest openings face forward, so the panel wraps around from the back.
## On a long garment, pleats and thigh weights grow towards the hem.
static func _panel(st: Pattern, profile: Array, w: float, back := false, scalloped := false) -> void:
	var previous: Array = []
	var steps := 24 if profile[0][3] > 1.2 else 10
	if scalloped:
		steps = 64
	var depth := 0.076 if scalloped else 0.044
	for ring: Array in profile:
		var y: float = ring[0]
		var flare := smoothstep(0.89, 0.37, y)
		var motif: String = ring[5] if ring.size() > 5 else ""
		var row: Array = []
		var trunk := _blend([[Bone.HIPS, 0.0], [Bone.SPINE, 0.9], [Bone.CHEST, 1.06], [Bone.NECK, 1.33]], y, 0.06)
		for i in steps + 1:
			var a: float = (2.0 * i / steps - 1.0) * ring[3]
			var fold := cos(a * 8.0) * flare
			var x := sin(a)
			var z := cos(a) * (1.0 if back else -1.0)
			var point := Vector3(x * ring[1] * w, y, z * ring[2] * w)
			point.x *= 1.0 + fold * depth
			point.z *= 1.0 + fold * depth
			if scalloped:
				point.y -= cos(a * 16) * 0.01 * smoothstep(0.61, 0.464, y)
			var color: Color = ring[4]
			var bones: Array
			if y < 0.86:
				var follow := 0.78 * smoothstep(0.878, 0.63, y)
				# Lift the front over the knees when sitting. Back folds
				# stay nearer the hips, so they do not turn inside out.
				follow *= 0.42 + smoothstep(-0.11, 0.53, -z) * 0.58
				if scalloped:
					# Let the last few centimetres fall over the knees when seated.
					follow *= 1.0 - 0.13 * smoothstep(0.54, 0.43, y)
				var side := smoothstep(-0.58, 0.58, x)
				bones = [[Bone.HIPS, 1.0 - follow], [Bone.L_THIGH, follow * (1.0 - side)], [Bone.R_THIGH, follow * side]]
				color = color.darkened((1.0 - fold) * flare * 0.092)
				# This mesh is opaque. Mark just the hanging cloth and its
				# embroidery in the unused alpha channel for seated folds.
				color.a = 0.0
			else:
				bones = trunk
			var v := {"p": point, "bones": bones, "color": color}
			row.append(v)
			if not previous.is_empty() and i > 0:
				var outward := Vector3(x, 0, z)
				if previous[i]["p"].y < point.y:
					outward = -outward + Vector3.DOWN * 0.5
				_tri(st, previous[i - 1], previous[i], v, outward)
				_tri(st, previous[i - 1], v, row[i - 1], outward)
			if motif == "daisies" and i < steps and i % 8 == 0:
				_daisy(st, point, Vector3(x, 0.31, z).normalized(), bones)
			elif not motif.is_empty() and motif != "daisies" and i < steps:
				_embroidery(st, motif, i, point, Vector3(x, 0.31, z).normalized(), bones)
		previous = row


## Little woven marks follow the folds with each step. The apron spans ten
## panels, with the centre at five. Ruth's pattern continues all the way round.
static func _embroidery(st: Pattern, person: String, i: int, point: Vector3, n: Vector3, bones: Array) -> void:
	if i == 0 and person != "ruth":
		return
	var x := n.cross(Vector3.UP).normalized()
	var y := x.cross(n)
	var at := point + n * 0.007
	match person:
		"miriam":
			if i == 5:
				_daisy(st, point, n, bones, "flower_pink")
			elif i in [2, 3, 4, 6, 7, 8]:
				var tilt := 0.68 if i % 2 else -0.68
				_stitch_mark(st, at, x.rotated(n, tilt) * 0.015, y.rotated(n, tilt) * 0.032, bones, "pine" if i % 2 else "leaf_light")
		"tobias":
			# Offset checks from the baker's red tea towel.
			at += y * (0.015 if i % 2 else -0.015)
			_stitch_mark(st, at, (y + x) * 0.017, (y - x) * 0.017, bones, "roof_red")
		"ruth", "greta":
			var size := 0.013 if i % 2 else 0.024
			_stitch_mark(st, at, x * size, y * size * 1.32, bones, "gold")
			if i % 2 == 0:
				_stitch_mark(st, at + n * 0.003, x * 0.01, y * 0.015, bones, "felt_blue")
		"amos":
			_stitch_mark(st, at, x * 0.014, y * (0.014 if i in [1, 9] else 0.005), bones, "gold" if i in [1, 9] else "cloth_tan")
		"hannah":
			if i in [2, 5, 8]:
				_stitch_mark(st, at, x * 0.005, y * 0.054, bones, "pine")
				for side: float in [-1, 1]:
					for k in 3:
						var grain := at + x * side * 0.013 + y * (0.022 * k - 0.016)
						_stitch_mark(st, grain, x * 0.01, x * side * 0.012 + y * 0.017, bones, "cloth_gold")


static func _stitch_mark(st: Pattern, at: Vector3, across: Vector3, up: Vector3, bones: Array, dye: String) -> void:
	var row := []
	var thread := Palette.color(dye)
	thread.a = 0.0
	for offset: Vector3 in [across, up, -across, -up]:
		row.append({"p": at + offset, "bones": bones, "color": thread})
	var outward := up.cross(across)
	_tri(st, row[0], row[1], row[2], outward)
	_tri(st, row[0], row[2], row[3], outward)


## Small daisies set into the crests of the pleats. Give each flower
## the weights of the fold beneath it so it can never float off the skirt.
static func _daisy(st: Pattern, point: Vector3, normal: Vector3, bones: Array, petals := "cloth_cream") -> void:
	var across := normal.cross(Vector3.UP).normalized()
	var up := across.cross(normal)
	var center := point + normal * 0.006
	for k in 7:
		var a := k * TAU / 6.0
		var axis := up * cos(a) + across * sin(a)
		var tint := Palette.color("gold" if k == 6 else petals)
		tint.a = 0.0
		var p := center + (normal * 0.002 if k == 6 else axis * 0.019)
		var heart := {"p": p + normal * 0.002, "bones": bones, "color": tint}
		var prev: Dictionary
		for j in 7:
			var b := j * TAU / 6.0
			var edge := p + axis * cos(b) * (0.011 if k == 6 else 0.016) + axis.cross(normal) * sin(b) * 0.011
			var v := {"p": edge, "bones": bones, "color": tint}
			if j:
				_tri(st, heart, prev, v, normal)
			prev = v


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


const FOLD := Color("845773")
static var _round := _circle()


## The corners of a ring with radius 1, one after the other: where each lies,
## and how much of the fold's shade it has.
static func _circle() -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for i in SIDES:
		var a := TAU * i / SIDES
		out.append(cos(a))
		out.append(sin(a))
		out.append(clampf(0.18 + 0.15 * cos(a * 2.0) + 0.08 * cos(a * 7.0), 0.0, 0.4))
	return out


## Written straight into the pattern: sixty people have a quarter of a
## million triangles between them, nearly all of them here.
static func _tube(st: Pattern, rings: Array, cap_start: bool, cap_end: bool) -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	var first := st.points.size()
	for ring: Dictionary in rings:
		var c: Vector3 = ring["c"]
		var rx: float = ring["rx"]
		var rz: float = ring["rz"]
		# Paint the folds before skinning. Each sleeve has a shaded seam
		# and warm highlights that follow the cloth when the arms swing.
		var cloth: Color = ring["color"]
		var shaded := cloth * FOLD
		var held := _held_by(ring["bones"])
		for i in SIDES:
			points.append(c + Vector3(_round[3 * i] * rx, 0, _round[3 * i + 1] * rz))
			colors.append(cloth.lerp(shaded, _round[3 * i + 2]))
			bones.append_array(held[0])
			weights.append_array(held[1])
	for r in rings.size() - 1:
		var mid: Vector3 = (rings[r]["c"] + rings[r + 1]["c"]) * 0.5
		var low := r * SIDES
		for i in SIDES:
			var a := low + i
			var b := low + (i + 1) % SIDES
			var c := a + SIDES
			var d := b + SIDES
			var pa := points[a]
			var pb := points[b]
			var pc := points[c]
			var pd := points[d]
			var outward := (pa + pd) * 0.5 - mid
			index.append(first + a)
			if (pc - pa).cross(pb - pa).dot(outward) > 0.0:
				index.append(first + b)
				index.append(first + c)
			else:
				index.append(first + c)
				index.append(first + b)
			index.append(first + b)
			if (pc - pb).cross(pd - pb).dot(outward) > 0.0:
				index.append(first + d)
				index.append(first + c)
			else:
				index.append(first + c)
				index.append(first + d)
	st.points.append_array(points)
	st.colors.append_array(colors)
	st.bones.append_array(bones)
	st.weights.append_array(weights)
	st.index.append_array(index)
	var axis: Vector3 = rings.back()["c"] - rings[0]["c"]
	if cap_start:
		_cap(st, first, rings[0], -axis)
	if cap_end:
		_cap(st, first + points.size() - SIDES, rings.back(), axis)


## Closes the ring whose corners start at `row`.
static func _cap(st: Pattern, row: int, ring: Dictionary, outward: Vector3) -> void:
	var center := {"p": ring["c"], "color": ring["color"], "bones": ring["bones"]}
	for i in SIDES:
		var b := row + i
		var c := row + (i + 1) % SIDES
		_tri(st, center, {"p": st.points[b], "at": b}, {"p": st.points[c], "at": c}, outward)


## Adds a triangle wound so its front face points along `outward`
## (Godot treats clockwise winding as the front).
static func _tri(st: Pattern, a: Dictionary, b: Dictionary, c: Dictionary, outward: Vector3) -> void:
	var n: Vector3 = (b["p"] - a["p"]).cross(c["p"] - a["p"])
	st.index.append(_add(st, a))
	if n.dot(outward) > 0.0:
		st.index.append(_add(st, c))
		st.index.append(_add(st, b))
	else:
		st.index.append(_add(st, b))
		st.index.append(_add(st, c))


## The number of a corner, written down when a triangle first needs it.
static func _add(st: Pattern, v: Dictionary) -> int:
	if v.has("at"):
		return v["at"]
	var at := st.points.size()
	v["at"] = at
	var held := _held_by(v["bones"])
	# Same colour space as palette uniforms in this renderer, so skin on the
	# body matches the face exactly.
	st.points.append(v["p"])
	st.colors.append(v["color"])
	st.bones.append_array(held[0])
	st.weights.append_array(held[1])
	return at


## The four bones that carry a corner, and how much each does.
static func _held_by(list: Array) -> Array:
	var bones := PackedInt32Array([0, 0, 0, 0])
	var weights := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	for k in mini(list.size(), 4):
		bones[k] = list[k][0]
		weights[k] = list[k][1]
	return [bones, weights]
