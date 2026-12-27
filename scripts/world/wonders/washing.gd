extends "res://scripts/world/wonders/wonder.gd"
## Washing on the line. It breathes in the wind while a child is near; a touch
## sends a piece flying up, and the ones beside it after; and a child who runs
## through pushes it aside. It hangs out on every dry day. Towards evening it
## is taken in (WalkHome, VillageEvening).
##
## All of it is one mesh on a few bones, so it is one drawing.

const HIGH := 1.765 # the line
const DEEP := 0.18 # half the way between the two lines
const JOINTS := 3 # to each piece, down its length
const NEAR := 11.0
const Sculpt := preload("res://scripts/world/finds/sculpt.gd")
const LENGTHS := {"home": 4.2, "village": 3.25} # of the two lines there are

## What hangs there: how wide, how long, what it is and its colour.
const PIECES := {
	"home": [[0.62, 0.74, "sheet", "4f79b8"], [0.52, 0.56, "shirt", "fdf5e6"], [0.40, 0.60, "towel", "c5503f"], [0.30, 0.36, "socks", "7fae83"], [0.66, 0.70, "sheet", "f2e3bd"], [0.42, 0.52, "shirt", "ecbb4a"]],
	"village": [[0.62, 0.74, "sheet", "f6efdf"], [0.52, 0.56, "shirt", "89a8d6"], [0.40, 0.60, "towel", "c5503f"], [0.30, 0.36, "socks", "ecbb4a"], [0.46, 0.60, "sheet", "7fae83"]],
}


class Piece:
	var x := 0.0 # its middle
	var z := 0.0
	var wide := 0.5
	var long := 0.6
	var angle := 0.0
	var speed := 0.0
	var after := 0.0 # the lower half comes a little later
	var last := 0.0
	var hung := true


var pieces: Array[Piece] = []
var touches := 0
var _bones := Skeleton3D.new()
var _cloth := MeshInstance3D.new()
var _t := 0.0
var _length := 3.0
var _near := false
var _child_was := Vector3.INF


## On the line `root` (CraftedProps.clothesline), `length` metres of it.
static func hang(root: Node3D, length: float, whose: String) -> Node3D:
	var washing := new()
	washing._length = length
	washing._sew(whose)
	root.add_child(washing)
	return washing


func _init() -> void:
	name = "Washing"


func _ready() -> void:
	middle = Vector3(_length / 2.0, 1.3, 0)
	across = _length / 2.0
	use = Plaything.new()
	use.prompt = "Touch the washing"
	use.action = touch
	use.position = Vector3(_length / 2.0, 0, 0)
	add_child(use)
	use.set_shape(0.3, 1.4)
	use.tap_box(Vector3(_length / 2.0, 1.38, 0), Vector3(_length - 0.3, 0.8, 0.5))
	use.beside = _length / 2.0 + 0.9
	use.reach = use.beside
	var zone := Zone.create(self, Vector3(_length / 2.0, 1.0, 0), Vector3(NEAR * 2.0, 3, NEAR * 2.0))
	zone.player_entered.connect(func() -> void:
		_near = true
		wake())
	zone.player_exited.connect(func() -> void: _near = false)
	var eye := VisibleOnScreenNotifier3D.new()
	eye.aabb = AABB(Vector3(0, 0.6, -0.6), Vector3(_length, 1.6, 1.2))
	eye.screen_entered.connect(wake)
	add_child(eye)
	begin()


## Every day of the year but the wet ones.
func at_home() -> bool:
	return not Days.raining()


func morning() -> void:
	for one in pieces:
		one.hung = true
	super()
	_show()


func wake() -> void:
	if visible and _near and not still:
		set_process(true)


func stir() -> void:
	if not pieces.is_empty():
		_push(randi() % pieces.size(), 2.6)


func asleep() -> bool:
	return not _near and pieces.all(func(one: Piece) -> bool: return absf(one.speed) < 0.02)


func settle() -> void:
	super()
	_child_was = Vector3.INF
	for one in pieces:
		one.angle = 0.0
		one.speed = 0.0
		one.after = 0.0
		one.last = 0.0
	pose()


# --- Answers --------------------------------------------------------------------

func touch() -> void:
	touches += 1
	var who := child()
	var from := to_local(who.global_position) if who else Vector3(_length / 2.0, 0, 1)
	var x := from.x
	var there: Variant = use.spot_on(Plane(global_basis.z.normalized(), to_global(Vector3.UP * HIGH)))
	if there != null:
		x = to_local(there).x
	var i := nearest(x)
	if i < 0:
		return
	AudioService.play("page")
	notice(to_global(Vector3(pieces[i].x, 1.35, pieces[i].z)))
	_push(i, 6.4 * (-1.0 if from.z > 0.0 else 1.0))


func nearest(x: float) -> int:
	var best := -1
	for i in pieces.size():
		if pieces[i].hung and (best < 0 or absf(pieces[i].x - x) < absf(pieces[best].x - x)):
			best = i
	return best


func _push(i: int, hard: float) -> void:
	if still:
		# It simply hangs a little to one side for a moment.
		pieces[i].angle = 0.3 * signf(hard)
		pieces[i].after = pieces[i].angle
		pieces[i].last = pieces[i].angle
		pose()
		later(1.2, settle)
		return
	for k in pieces.size():
		pieces[k].speed += hard * [1.0, 0.36, 0.14][mini(absi(k - i), 2)]
	set_process(true)


func step(dt: float) -> void:
	_t += dt
	var who := child()
	var at := to_local(who.global_position) if who else Vector3.INF
	var going := (at - _child_was) / dt if _child_was.is_finite() else Vector3.ZERO
	_child_was = at
	for one in pieces:
		var gust := 0.5 + 0.5 * sin(_t * 0.43 + one.x * 0.5)
		var wind := (0.09 + 0.17 * gust) * (0.55 + 0.45 * sin(_t * 1.7 + one.x * 1.3)) + 0.03 * sin(_t * 4.1 + one.x * 3.0)
		var pull := -21.0 * (sin(one.angle) - wind) - 1.9 * one.speed
		# Somebody runs through: it goes along, and slides over their head.
		if absf(at.x - one.x) < one.wide / 2.0 + 0.2 and absf(at.z - one.z) < 0.62:
			var side := signf(going.z) if absf(going.z) > 0.3 else signf(one.z - at.z)
			pull += 46.0 * (side * 0.85 - one.angle)
		one.speed = clampf(one.speed + pull * dt, -9.0, 9.0)
		one.angle = clampf(one.angle + one.speed * dt, -1.75, 1.75)
		one.after += (one.angle - one.after) * (1.0 - exp(-13.0 * dt))
		one.last += (one.after - one.last) * (1.0 - exp(-11.0 * dt))


func pose() -> void:
	for i in pieces.size():
		var one := pieces[i]
		for k in JOINTS:
			var turn: float = [one.angle, one.after - one.angle, one.last - one.after][k]
			_bones.set_bone_pose_rotation(i * JOINTS + k, Quaternion(Vector3.RIGHT, -turn * (1.0 if k == 0 else 1.5)))


# --- Out in the morning, in at night ----------------------------------------------

func hanging() -> int:
	return pieces.filter(func(one: Piece) -> bool: return one.hung).size() if visible else 0


## One piece fewer. False when there is none left.
func take_one() -> bool:
	for one in pieces:
		if one.hung:
			one.hung = false
			_show()
			return hanging() > 0
	return false


func bring_in() -> void:
	for one in pieces:
		one.hung = false
	_show()


func _show() -> void:
	var any := false
	for i in pieces.size():
		any = any or pieces[i].hung
		_bones.set_bone_pose_scale(i * JOINTS, Vector3.ONE if pieces[i].hung else Vector3.ONE * 0.0001)
	_cloth.visible = any
	if use:
		use.enabled = visible and any
	if not any:
		set_process(false)


# --- The mesh ---------------------------------------------------------------------

## As many of the pieces as there is room for, side by side.
static func _lay(whose: String, length: float) -> Array[Piece]:
	var laid: Array[Piece] = []
	var x := 0.42
	for each: Array in PIECES[whose]:
		if x + float(each[0]) > length - 0.25:
			break
		var one := Piece.new()
		one.wide = each[0]
		one.long = each[1]
		one.x = x + one.wide / 2.0
		one.z = -DEEP if laid.size() % 2 == 0 else DEEP
		x += one.wide + 0.16
		laid.append(one)
	return laid


static func _draw(whose: String, laid: Array[Piece]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in laid.size():
		_piece(st, laid[i], i * JOINTS, PIECES[whose][i][2], Color(str(PIECES[whose][i][3])))
	st.generate_normals()
	st.index()
	return st.commit()


## What is drawn ahead (tools/bake_sculpts.gd): both lines, full.
static func drawn() -> Dictionary:
	var all := {}
	for whose: String in PIECES:
		var laid := _lay(whose, LENGTHS[whose])
		all["washing_%s_%d" % [whose, laid.size()]] = _draw.bind(whose, laid)
	return all


func _sew(whose: String) -> void:
	pieces = _lay(whose, _length)
	for i in pieces.size():
		var one := pieces[i]
		var first := i * JOINTS
		for k in JOINTS:
			_bones.add_bone("%d_%d" % [i, k])
			if k > 0:
				_bones.set_bone_parent(first + k, first + k - 1)
			_bones.set_bone_rest(first + k, Transform3D(Basis.IDENTITY, Vector3(one.x, HIGH, one.z) if k == 0 else Vector3(0, -one.long / JOINTS, 0)))
	_bones.name = "Line"
	_bones.reset_bone_poses()
	add_child(_bones)
	_cloth.name = "Cloth"
	_cloth.mesh = Sculpt.kept("washing_%s_%d" % [whose, pieces.size()], _draw.bind(whose, pieces))
	_cloth.material_override = Trimmings.paint()
	_cloth.skin = _bones.create_skin_from_rest_transforms()
	_cloth.visibility_range_end = 42.0
	_cloth.custom_aabb = AABB(Vector3(0, 0.7, -1.0), Vector3(_length, 1.7, 2.0))
	add_child(_cloth)
	_cloth.skeleton = _cloth.get_path_to(_bones)


## Across at `v` of the way down: left and right, from -1 to 1, one pair for
## each strip.
static func _cut(kind: String, v: float) -> Array:
	match kind:
		"shirt": # upside down, held by the hem: the sleeves hang lowest
			var sleeve := smoothstep(0.58, 0.66, v)
			return [[-lerpf(0.60, 1.0, sleeve), lerpf(0.60, 1.0, sleeve)]] if v < 0.9 else [[-1.0, -0.62], [-0.5, 0.5], [0.62, 1.0]]
		"socks":
			var toe := smoothstep(0.62, 0.72, v) * 0.36
			return [[-0.92, -0.42 + toe], [0.14, 0.64 + toe]]
	return [[-1.0, 1.0]]


static func _dye(kind: String, colour: Color, v: float) -> Color:
	var pale := colour.lerp(Color.WHITE, 0.62)
	match kind:
		"towel":
			return pale if fposmod(v * 5.0, 1.0) < 0.42 else colour
		"socks":
			return pale if v < 0.16 or v > 0.86 else colour
		"shirt":
			return colour.darkened(0.12) if v > 0.9 or v < 0.05 else colour
	return pale if v > 0.86 and v < 0.94 else colour


static func _piece(st: SurfaceTool, one: Piece, first: int, kind: String, colour: Color) -> void:
	const DOWN := 18
	const OVER := 6
	for row in DOWN:
		var v0 := float(row) / DOWN
		var v1 := float(row + 1) / DOWN
		var mid := (v0 + v1) / 2.0
		st.set_color(Color(_dye(kind, colour, mid), 0.0))
		var strips := _cut(kind, mid)
		var above := _cut(kind, v0) if _cut(kind, v0).size() == strips.size() else strips
		var below := _cut(kind, v1) if _cut(kind, v1).size() == strips.size() else strips
		for s in strips.size():
			for col in OVER:
				var c0 := float(col) / OVER
				var c1 := float(col + 1) / OVER
				var corner := [[lerpf(above[s][0], above[s][1], c0), v0], [lerpf(above[s][0], above[s][1], c1), v0], [lerpf(below[s][0], below[s][1], c1), v1], [lerpf(below[s][0], below[s][1], c0), v1]]
				for side in 2:
					st.set_smooth_group(side)
					for k: int in ([0, 1, 2, 0, 2, 3] if side == 0 else [0, 2, 1, 0, 3, 2]):
						_corner(st, one, first, corner[k][0], corner[k][1], 0.004 if side == 0 else -0.004)
	# The pegs belong to it: they go when it goes.
	for s: float in [-0.78, 0.78] if kind != "socks" else [-0.67, 0.39]:
		_peg(st, one, first, s * (0.6 if kind == "shirt" else 1.0) * one.wide / 2.0)


static func _corner(st: SurfaceTool, one: Piece, first: int, u: float, v: float, out: float) -> void:
	var sag := 0.022 * (1.0 - u * u) * (1.0 - v)
	var fold := 0.017 * sin(u * 7.0 + one.x * 5.0) * smoothstep(0.0, 0.7, v)
	_weigh(st, first, v)
	st.add_vertex(Vector3(one.x + u * one.wide / 2.0, HIGH - sag - v * one.long, one.z + fold + out))


static func _weigh(st: SurfaceTool, first: int, v: float) -> void:
	var along := clampf(v * JOINTS - 0.5, 0.0, JOINTS - 1.0)
	var k := mini(int(along), JOINTS - 2)
	st.set_bones(PackedInt32Array([first + k, first + k + 1, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0 - (along - k), along - k, 0.0, 0.0]))


static func _peg(st: SurfaceTool, one: Piece, first: int, x: float) -> void:
	st.set_color(Color(Trimmings.WOOD.lightened(0.25), 0.0))
	st.set_smooth_group(-1)
	var at := Vector3(one.x + x, HIGH + 0.012, one.z)
	var half := Vector3(0.013, 0.05, 0.02)
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = way
			var a := Vector3.ZERO
			a[(axis + 1) % 3] = 1.0
			var b := n.cross(a)
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				_weigh(st, first, 0.0)
				st.add_vertex(at + (n + a * c.x + b * c.y) * half)
