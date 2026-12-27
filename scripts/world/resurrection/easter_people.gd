extends Node3D
## Somebody in the Easter story, until the final art is made: one of the game's
## own people in a long robe, a mantle and a veil. They have a face, they can
## walk, stand, sit, kneel and bow, and their feelings show.
##
## ONLY those the story can show with a person like any other are made this way:
## Mary Magdalene, the other Mary and Joseph of Arimathea. The angel and the
## risen Jesus are NOT. Their places are kept free, and easter_story.gd (take_part) says how.

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const B := BodyMesh.Bone
const Hands := preload("res://scripts/world/work_poses.gd")

## Their clothes follow Astra's paintings (tools/easter_painted): Mary Magdalene
## in plum, the other Mary, who is older, in indigo with an ivory veil, Joseph
## in rust with a brown cloak. The colours are ours, not the Bible's.
const WHO := {
	"mary_magdalene": {"look": {"skin": "skin_4", "hair": "hair_dark", "hair_style": "long", "eyes": "iris_brown", "shirt": "cloth_green", "pants": "cloth_green", "shoes": "cloth_green", "sleeves": "long", "height": 0.97},
		"robe": Color("a9708f"), "mantle": Color("b98aa2"), "sash": Color("8f5c78")},
	"other_mary": {"look": {"skin": "skin_1", "hair": "hair_grey", "hair_style": "long", "eyes": "iris_hazel", "shirt": "cloth_green", "pants": "cloth_green", "shoes": "cloth_green", "sleeves": "long", "height": 0.93},
		"robe": Color("868db2"), "mantle": Color("f3e8d0"), "sash": Color("737a9e")},
	"joseph": {"look": {"skin": "skin_2", "hair": "hair_grey", "beard": "hair_grey", "hair_style": "short", "eyes": "iris_brown", "shirt": "cloth_green", "pants": "cloth_green", "shoes": "cloth_green", "sleeves": "long", "height": 1.02},
		"robe": Color("c4785a"), "mantle": Color("a5805f"), "sash": Color("8a5f45")},
}
const PACE := 0.95 # metres a second: nobody hurries to a tomb
const STEP := 0.3 # how much of an ordinary stride a long robe allows
const SETTLING := 1.7 # seconds to kneel, sit or rise

const Land := preload("res://scripts/world/resurrection/garden_land.gd")

## What their hands do: where the right hand is, in metres before a person who
## stands; the left hand mirrors it.
const HANDS := {
	"folded": Vector3(0.035, 1.07, -0.25),
	"heart": Vector3(0.05, 1.17, -0.215),
	"open": Vector3(0.25, 1.02, -0.33),
	"feet": Vector3(0.09, 0.44, -0.50), # held out low, to somebody's feet
	"push": Vector3(0.16, 1.15, -0.47),
}
## The robe: height, half its width and depth, and how far back its middle is,
## from the sash to the hem.
const STANDING := [[1.0, 0.186, 0.146, 0.0], [0.9, 0.194, 0.156, 0.0], [0.76, 0.218, 0.186, 0.0], [0.55, 0.243, 0.215, 0.005], [0.32, 0.268, 0.243, 0.01], [0.13, 0.288, 0.268, 0.015], [0.015, 0.300, 0.285, 0.02]]
const KNEELING := [[0.62, 0.176, 0.133, 0.0], [0.53, 0.190, 0.158, 0.01], [0.42, 0.222, 0.215, 0.045], [0.30, 0.250, 0.285, 0.10], [0.17, 0.278, 0.345, 0.15], [0.07, 0.298, 0.385, 0.18], [0.012, 0.312, 0.405, 0.195]]
const SITTING := [[0.47, 0.176, 0.133, 0.0], [0.39, 0.200, 0.175, -0.015], [0.31, 0.240, 0.265, -0.065], [0.22, 0.272, 0.325, -0.085], [0.12, 0.296, 0.360, -0.085], [0.05, 0.310, 0.378, -0.08], [0.012, 0.320, 0.388, -0.075]]
const HIP := [0.8, 0.42, 0.27] # standing, kneeling, sitting

var who := ""
var model: CharacterModel
var still := false # Less motion

var _robe: MeshInstance3D
var _colours := [Color.WHITE, Color.WHITE]
var _way := PackedVector3Array()
var _gone := 0.0
var _long := 0.0
var _pace := PACE
var _speed := 0.0
var _down := 0.0 # 0 standing, 1 on their knees or seated
var _down_to := 0.0
var _low := KNEELING
var _bow := 0.0
var _bow_to := 0.0
var _hands := 0.0
var _hands_to := 0.0
var _hold: Vector3 = HANDS.folded
var _hold_to: Vector3 = HANDS.folded
var _worn := -1.0 # how far down the robe was cut for last
var _turn: Variant = null


func _init(id: String) -> void:
	who = id
	name = id.to_pascal_case()
	var made: Dictionary = WHO[id]
	model = CharacterModel.new().build(made.look)
	add_child(model)
	_dress_in(made.robe)
	_colours = [made.robe, made.sash]
	_robe = MeshInstance3D.new()
	_robe.name = "Robe"
	model._skeleton.add_child(_robe)
	Rock.show(model._attach("chest"), _mantle(made.mantle), "Mantle")
	model._wear.hide() # collars and pins of our own day
	if not made.look.has("beard"):
		Rock.show(model._head, _veil(made.mantle), "Veil")
		model._crown.hide() # the hair would come through it
		Rock.show(model._head, _parting(Palette.color(made.look.hair)), "Hair", false)
	model.set_expression("gentle")


# --- What the story asks of them -------------------------------------------------

## Puts them down at `at` (in the garden), facing `yaw` radians, standing.
func place(at: Vector3, yaw: float) -> void:
	_way.clear()
	_speed = 0.0
	position = Vector3(at.x, _ground(at), at.z)
	rotation.y = yaw
	_turn = null
	stand(true)
	bow(0.0, true)
	hands("", true)


## Walks along `points`; with Less motion they are simply there.
func walk(points: Array, pace := PACE) -> void:
	_way = PackedVector3Array([position])
	for p: Vector3 in points:
		_way.append(p)
	_long = 0.0
	for i in _way.size() - 1:
		_long += _flat(_way[i]).distance_to(_flat(_way[i + 1]))
	_gone = 0.0
	_pace = pace
	_turn = null
	if still or _long < 0.01:
		arrive()


func is_walking() -> bool:
	return not _way.is_empty()


## To the end of the way at once.
func arrive() -> void:
	if _way.size() > 1:
		_along(_long)
	_way.clear()
	_speed = 0.0


func face(point: Vector3, at_once := false) -> void:
	var to := point - position
	_turn = atan2(-to.x, -to.z)
	if at_once or still:
		rotation.y = _turn


func look_at_place(point: Variant) -> void:
	model.look_at_point(null if point == null else (get_parent() as Node3D).to_global(point))


func kneel(at_once := false) -> void:
	_lower(KNEELING, at_once)


func sit_down(at_once := false) -> void:
	_lower(SITTING, at_once)


func stand(at_once := false) -> void:
	_down_to = 0.0
	if at_once or still:
		_down = 0.0


## 0 upright, 1 bowed low.
func bow(amount: float, at_once := false) -> void:
	_bow_to = amount
	if at_once or still:
		_bow = amount


## One of HANDS, or "" to let them hang.
func hands(id: String, at_once := false) -> void:
	_hands_to = 0.0 if id.is_empty() else 1.0
	if not id.is_empty():
		_hold_to = HANDS[id]
		if _hands < 0.05:
			_hold = _hold_to
	if at_once or still:
		_hands = _hands_to
		_hold = _hold_to


func feel(mood: String) -> void:
	model.set_expression(mood)


## Everything where it was heading: for a scene that is left early.
func finish() -> void:
	arrive()
	if _turn != null:
		rotation.y = _turn
	_down = _down_to
	_bow = _bow_to
	_hands = _hands_to
	_hold = _hold_to
	step(0.0)


## One frame of them. The story calls this, so a paused story stands still.
func step(delta: float) -> void:
	if not _way.is_empty():
		_gone += delta * _pace * smoothstep(0.0, 0.5, _gone + 0.12) * (0.25 + 0.75 * smoothstep(0.0, 0.7, _long - _gone))
		_speed = _pace
		_along(_gone)
		if _gone >= _long - 0.02:
			arrive()
	elif _turn != null:
		rotation.y = lerp_angle(rotation.y, _turn, 1.0 - exp(-delta * 3.0))
	_down = move_toward(_down, _down_to, delta / SETTLING)
	_bow = lerpf(_bow, _bow_to, 1.0 - exp(-delta * 2.2))
	_hands = move_toward(_hands, _hands_to, delta / 0.9)
	_hold = _hold.lerp(_hold_to, 1.0 - exp(-delta * 3.0))
	_pose(delta)


# --- How they are made -------------------------------------------------------------

## Sleeves and all in the one cloth of the robe, instead of a shirt and
## trousers. They were sewn in green, which is how cloth is told from skin.
func _dress_in(cloth: Color) -> void:
	var body: MeshInstance3D = model._skeleton.get_node("Body")
	var sewn := body.mesh as ArrayMesh
	var parts := sewn.surface_get_arrays(0)
	var tints: PackedColorArray = parts[Mesh.ARRAY_COLOR]
	var at: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var green := Palette.color("cloth_green").get_luminance()
	cloth = cloth.srgb_to_linear() # the robe's own woven stuff comes out darker by that much
	for i in tints.size():
		var belt := absf(at[i].x) < 0.2 and at[i].y < 1.1 # the trunk, down to the shoes
		if belt or tints[i].g > tints[i].r:
			var shade := 1.0 if belt else minf(tints[i].get_luminance() / green, 1.15)
			tints[i] = Color(cloth.r * shade, cloth.g * shade, cloth.b * shade, tints[i].a)
	parts[Mesh.ARRAY_COLOR] = tints
	var mine := ArrayMesh.new() # the sewn one is shared
	mine.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts, [], {}, sewn.surface_get_format(0))
	body.mesh = mine
	# Small steps and small feet: under a long robe neither ought to show.
	for foot: int in [B.L_FOOT, B.R_FOOT]:
		model._skeleton.set_bone_pose_scale(foot, Vector3(0.7, 0.8, 0.5))


func _lower(shape: Array, at_once: bool) -> void:
	_way.clear()
	_speed = 0.0
	_low = shape
	_down_to = 1.0
	if at_once or still:
		_down = 1.0


func _ground(p: Vector3) -> float:
	return Land.floor_at(p.x, p.z)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _along(metres: float) -> void:
	var left := metres
	for i in _way.size() - 1:
		var a := _way[i]
		var b := _way[i + 1]
		var long := _flat(a).distance_to(_flat(b))
		if left <= long or i == _way.size() - 2:
			var p := a.lerp(b, clampf(left / maxf(long, 0.001), 0.0, 1.0))
			p.y = _ground(p)
			position = p
			if long > 0.01:
				var yaw := atan2(a.x - b.x, a.z - b.z)
				rotation.y = yaw if still else lerp_angle(rotation.y, yaw, 0.09)
			return
		left -= long


func _pose(delta: float) -> void:
	var t := _down * _down * (3.0 - 2.0 * _down)
	var hip: float = lerpf(HIP[0], HIP[1] if _low == KNEELING else HIP[2], t)
	model._seat = hip * model._height if t > 0.0 else 0.0
	model.animate(delta, _speed, still)
	if t <= 0.0:
		for bone: int in [B.L_THIGH, B.L_SHIN, B.L_FOOT, B.R_THIGH, B.R_SHIN, B.R_FOOT]:
			model._skeleton.set_bone_pose_rotation(bone, Quaternion.IDENTITY.slerp(model._skeleton.get_bone_pose_rotation(bone), STEP))
	if t > 0.0:
		# On their knees the shins lie behind; seated, they are folded under.
		var fold := Vector2(0.0, -1.5) if _low == KNEELING else Vector2(1.25, -2.75)
		for thigh: int in [B.L_THIGH, B.R_THIGH]:
			model._pose(thigh, Vector3(fold.x * t, 0, 0))
			model._pose(thigh + 1, Vector3(fold.y * t, 0, 0))
			model._pose(thigh + 2, Vector3(-0.9 * t, 0, 0))
	if _bow > 0.005:
		Hands.lean(model, _bow * 0.95)
		var nod := model._skeleton.get_bone_pose_rotation(B.HEAD)
		model._skeleton.set_bone_pose_rotation(B.HEAD, nod * Quaternion(Vector3.RIGHT, -0.42 * _bow))
	if _hands > 0.005:
		var drop := HIP[0] - hip as float
		for right: bool in [true, false]:
			var at := Vector3(_hold.x if right else -_hold.x, _hold.y - drop, _hold.z)
			if _hold_to == HANDS.feet:
				at.y = maxf(_hold.y - drop, 0.06)
			Hands.reach(model, right, at * model._height, _hands * _hands * (3.0 - 2.0 * _hands))
	_robe.rotation = Vector3(0.022 * sin(model._phase * 2.0), 0, 0.03 * sin(model._phase)) if _speed > 0.0 and not still else Vector3.ZERO
	if absf(t - _worn) > 0.004:
		_worn = t
		_cut_robe(t)


## A long robe with soft folds. It follows them down to their knees.
func _cut_robe(t: float) -> void:
	var work := Rock.new(true)
	const SIDES := 24
	var rows: Array[PackedVector3Array] = []
	for j in range(STANDING.size() - 1, -1, -1):
		var row := PackedVector3Array()
		var u := j / float(STANDING.size() - 1)
		var at := []
		for k in 4:
			at.append(lerpf(STANDING[j][k], _low[j][k], t))
		for i in SIDES + 1:
			var a := TAU * (i % SIDES) / SIDES
			var fold := 1.0 + (0.045 * cos(8.0 * a + 0.6) + 0.03 * cos(5.0 * a + 2.0)) * smoothstep(0.1, 0.8, u)
			row.append(Vector3(cos(a) * float(at[1]) * fold, float(at[0]), -sin(a) * float(at[2]) * fold + float(at[3])))
		rows.append(row)
	var cloth: Color = _colours[0]
	var sash: Color = _colours[1]
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color:
		if j == rows.size() - 1:
			return sash
		if j == 0:
			return cloth.darkened(0.16)
		var a := TAU * (i % SIDES) / SIDES
		return cloth.darkened(0.10 - 0.10 * cos(8.0 * a + 0.6) * (1.0 - j / 7.0)))
	_robe.mesh = work.mesh()


## Round the shoulders and down to the elbows, in the chest's own space.
static func _mantle(cloth: Color) -> ArrayMesh:
	var work := Rock.new(true)
	const SIDES := 22
	var rows: Array[PackedVector3Array] = []
	for step: Array in [[-0.19, 0.300, 0.206, 0.02], [-0.10, 0.306, 0.204, 0.018], [0.02, 0.310, 0.196, 0.014], [0.11, 0.304, 0.182, 0.01], [0.175, 0.270, 0.160, 0.008], [0.218, 0.190, 0.128, 0.008], [0.255, 0.098, 0.098, 0.012]]:
		var row := PackedVector3Array()
		for i in SIDES + 1:
			var a := TAU * (i % SIDES) / SIDES
			var low: float = 1.0 - smoothstep(-0.19, 0.12, step[0])
			var fold := 1.0 + 0.04 * cos(7.0 * a) * low
			# Shorter in front, where the hands come out.
			var front := maxf(0.0, sin(a))
			row.append(Vector3(cos(a) * float(step[1]) * fold, float(step[0]) + 0.075 * front * low - 0.05 * maxf(0.0, -sin(a)) * low, -sin(a) * float(step[2]) * fold + float(step[3])))
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color:
		return cloth.darkened(0.13 if j == 0 else 0.05 - 0.05 * cos(7.0 * TAU * i / SIDES)))
	return work.mesh()


## Over the head and round the face, falling on the shoulders. Rings from the
## edge beside the face to the back of the head, in the head's own space.
static func _veil(cloth: Color) -> ArrayMesh:
	var work := Rock.new(true)
	const SIDES := 24
	var rows: Array[PackedVector3Array] = []
	# how far back, half width, up from the middle, down from it
	for step: Array in [[-0.085, 0.140, 0.165, 0.200], [-0.105, 0.166, 0.190, 0.215], [-0.070, 0.190, 0.206, 0.235], [0.0, 0.203, 0.214, 0.262], [0.075, 0.200, 0.204, 0.285], [0.140, 0.172, 0.168, 0.300], [0.180, 0.118, 0.110, 0.305], [0.197, 0.0, 0.010, 0.300]]:
		var row := PackedVector3Array()
		for i in SIDES + 1:
			var a := TAU * (i % SIDES) / SIDES
			var up := sin(a)
			var wide := float(step[1])
			var y := up * float(step[2]) if up > 0.0 else up * float(step[3])
			if up < 0.0:
				wide *= 1.0 - 0.16 * up * up
			row.append(Vector3(cos(a) * wide, 0.125 + y, float(step[0]) + 0.03 * maxf(0.0, -up)))
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color:
		var a := TAU * (i % SIDES) / SIDES
		return cloth.darkened(0.12 if j == 0 else 0.04 + 0.05 * absf(cos(3.0 * a)) * maxf(0.0, -sin(a))))
	return work.mesh()


## The hair that shows at the forehead under the edge of the veil, parted in
## the middle. It tells the younger Mary from the older.
static func _parting(hair: Color) -> ArrayMesh:
	var work := Rock.new(true)
	const STEPS := 20
	var rows: Array[PackedVector3Array] = []
	for step: Array in [[-0.128, 0.0], [-0.116, 0.5], [-0.080, 1.0]]:
		var row := PackedVector3Array()
		for i in STEPS + 1:
			var a := lerpf(-0.05, PI + 0.05, i / float(STEPS))
			var part := pow(absf(cos(a)), 1.5) # deeper at the temples than at the parting
			var wide := lerpf(0.137 - 0.016 * part, 0.160, step[1])
			var high := lerpf(0.146 - 0.012 * part, 0.176, step[1])
			row.append(Vector3(cos(a) * wide, 0.125 + sin(a) * high, float(step[0]) + 0.02 * part))
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color:
		return hair.darkened(0.14 * (i % 2) + (0.1 if j == 0 else 0.0)))
	return work.mesh()
