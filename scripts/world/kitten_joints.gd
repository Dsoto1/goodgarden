extends RefCounted
## Joints for the family's cat, for its morning stretch and the few seconds it
## plays with the light on the rug (see Sunspot). It is the same cat: the same
## pieces in the chosen coat, hung on bones in the same place, so nobody sees
## it change over, and its plain mesh is back as soon as the game is done.
##
## A pose only says where the parts should be. Springs take them there, the
## chest first, then the haunches, the head and link by link the tail, so one
## movement flows into the next whatever the child does. Paws stay where they
## were put until the cat has moved on, and then step.

enum { HIPS, CHEST, NECK, HEAD, EAR_L, EAR_R, EYE_L, EYE_R, PUPIL_L, PUPIL_R, LID_L, LID_R, PAW_FL, PAW_FR, PAW_HL, PAW_HR, TAIL }

const LINKS := 6 # of the tail
const SWAY := Vector3(0, 0.6, 0.8) # it swings about a line between up and back
const FACE := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.98384, 0.17903), Vector3(0, -0.17903, 0.98384)), Vector3(0, 0.32, -0.203))
const HIPS_AT := Vector3(0, 0.165, 0.12)
const CHEST_AT := Vector3(0, 0.19, -0.09)
const NECK_AT := Vector3(0, 0.244, -0.141)
const HEAD_AT := Vector3(0, 0.29, -0.165)
const PAWS_AT := [Vector3(-0.065, 0.038, -0.142), Vector3(0.065, 0.038, -0.142), Vector3(-0.082, 0.038, 0.132), Vector3(0.082, 0.038, 0.132)]
const PAIRS := [[0, 3], [1, 2]] # a trot: one front paw with the hind paw across from it

## Where each part goes, measured from the cat standing square.
##   chest, hips, head: metres; turn, nod, tilt: radians the head turns to the
##   left, bows and leans over
##   ears: 0 up, 1 flat back; eyes: 1 open; dark: how wide the pupils are
##   tail: how far it drops, unrolls and sways; coil: how far it lies round
##   paws: front left, front right, hind left, hind right (off the ground: held)
##   long: how far the body is drawn out; bend: how far it curls to one side
const SQUARE := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
const TUCKED := [Vector3(0.022, -0.012, 0.012), Vector3(-0.022, -0.012, 0.012), Vector3(0, -0.012, -0.035), Vector3(0, -0.012, -0.035)]
const POSES := {
	"stand": {},
	"alert": {"chest": Vector3(0, 0.014, -0.004), "head": Vector3(0, 0.03, -0.012), "ears": -0.25, "dark": 0.5, "tail": Vector3(-0.1, 0.0, 0.10)},
	"stalk": {"chest": Vector3(0, -0.052, -0.02), "hips": Vector3(0, -0.026, 0), "head": Vector3(0, -0.05, -0.05), "ears": -0.2, "dark": 0.8, "tail": Vector3(0.45, 0.7, 0.10), "long": 0.05},
	"crouch": {"chest": Vector3(0, -0.094, -0.01), "hips": Vector3(0, 0.04, -0.012), "head": Vector3(0, -0.06, -0.01), "ears": -0.25, "dark": 1.0, "tail": Vector3(-0.2, 0.15, 0.36),
		"paws": [Vector3(-0.004, 0, -0.17), Vector3(0.004, 0, -0.17), Vector3(-0.012, 0, -0.012), Vector3(0.012, 0, -0.012)]},
	"spring": {"chest": Vector3(0, 0.075, -0.075), "hips": Vector3(0, -0.012, 0.0), "head": Vector3(0, 0.02, -0.03), "ears": 0.55, "dark": 1.0, "tail": Vector3(0.5, 0.9, 0.0), "long": 0.11, "air": true,
		"paws": [Vector3(0.0, 0.16, -0.31), Vector3(0.0, 0.18, -0.33), Vector3(0, 0.0, 0.19), Vector3(0, 0.012, 0.17)]},
	"dive": {"chest": Vector3(0, -0.02, -0.075), "hips": Vector3(0, 0.095, 0.0), "head": Vector3(0, -0.025, -0.03), "nod": -0.35, "ears": 0.35, "dark": 1.0, "tail": Vector3(-0.35, 0.4, 0.0), "long": 0.08, "air": true,
		"paws": [Vector3(0.02, 0.035, -0.33), Vector3(-0.02, 0.035, -0.33), Vector3(0, 0.10, 0.08), Vector3(0, 0.12, 0.10)]},
	"caught": {"chest": Vector3(0, -0.1, -0.02), "hips": Vector3(0, 0.045, -0.015), "head": Vector3(0, -0.012, 0.045), "turn": 0.42, "nod": -0.24, "tilt": 0.1, "ears": -0.1, "dark": 1.0, "tail": Vector3(-0.25, 0.0, 0.24),
		"paws": [Vector3(0.018, 0, -0.29), Vector3(-0.018, 0, -0.29), Vector3(-0.012, 0, -0.01), Vector3(0.012, 0, -0.01)]},
	"peek": {"chest": Vector3(0, -0.08, -0.005), "hips": Vector3(0, 0.03, -0.01), "head": Vector3(0.012, -0.012, 0.045), "turn": 0.5, "nod": -0.3, "tilt": 0.5, "ears": -0.25, "dark": 0.9, "tail": Vector3(-0.2, 0.0, 0.16),
		"paws": [Vector3(-0.09, 0.15, -0.27), Vector3(-0.018, 0, -0.29), Vector3(-0.012, 0, -0.01), Vector3(0.012, 0, -0.01)]},
	"dab": {"chest": Vector3(0, -0.05, -0.004), "hips": Vector3(0, -0.022, -0.01), "head": Vector3(0.014, -0.022, 0.012), "nod": -0.2, "tilt": -0.2, "ears": -0.2, "dark": 1.0, "tail": Vector3(0.1, 0.4, 0.3),
		"paws": [Vector3(-0.035, 0.165, -0.25), Vector3(-0.012, 0, -0.05), Vector3(-0.012, 0, -0.01), Vector3(0.012, 0, -0.01)]},
	"pleased": {"chest": Vector3(0, 0.02, -0.008), "hips": Vector3(0, 0.012, 0), "head": Vector3(0, 0.022, -0.012), "nod": 0.12, "tilt": 0.2, "eyes": 0.0, "ears": 0.12, "tail": Vector3(-0.42, 0.1, 0.08)},
	"rest": {"chest": Vector3(0, -0.098, 0.0), "hips": Vector3(0, -0.082, -0.022), "head": Vector3(0, -0.04, 0.012), "ears": -0.2, "dark": 0.5, "tail": Vector3(0, 0, 0.03), "coil": 0.85, "long": -0.04,
		"paws": [Vector3(0.01, -0.006, -0.17), Vector3(-0.01, -0.006, -0.17), Vector3(0, -0.012, -0.03), Vector3(0, -0.012, -0.03)]},
	"loaf": {"chest": Vector3(0, -0.098, 0.0), "hips": Vector3(0, -0.082, -0.022), "head": Vector3(0, -0.075, 0.012), "dark": 0.1, "tail": Vector3(0, 0, 0.05), "coil": 1.0, "long": -0.05, "bend": 0.2, "paws": TUCKED},
	"doze": {"chest": Vector3(0, -0.106, 0.004), "hips": Vector3(0, -0.088, -0.026), "head": Vector3(-0.012, -0.122, 0.012), "nod": -0.16, "tilt": 0.12, "eyes": 0.0, "ears": 0.12, "coil": 1.0, "long": -0.06, "bend": 0.62, "paws": TUCKED},
	"bow": {"chest": Vector3(0, -0.105, 0.012), "hips": Vector3(0, 0.055, 0.03), "head": Vector3(0, -0.03, 0.0), "nod": 0.22, "eyes": 0.0, "ears": 0.45, "tail": Vector3(-0.4, 0.15, 0.04), "long": 0.14,
		"paws": [Vector3(0, 0, -0.25), Vector3(0, 0, -0.23), Vector3.ZERO, Vector3.ZERO]},
	"sit": {"chest": Vector3(0, 0.03, 0.03), "hips": Vector3(0, -0.075, -0.03), "head": Vector3(0, 0.035, 0.03), "ears": -0.12, "dark": 0.2, "tail": Vector3(0.1, 0.0, 0.05), "coil": 0.9, "long": -0.05,
		"paws": [Vector3(0.012, 0, 0.035), Vector3(-0.012, 0, 0.035), Vector3(-0.012, 0, -0.045), Vector3(0.012, 0, -0.045)]},
	"lick": {"chest": Vector3(0, 0.022, 0.026), "hips": Vector3(0, -0.075, -0.03), "head": Vector3(-0.012, -0.004, 0.012), "turn": 0.12, "nod": -0.42, "tilt": 0.1, "eyes": 0.0, "ears": 0.05, "tail": Vector3(0.1, 0.0, 0.03), "coil": 0.9, "long": -0.05,
		"paws": [Vector3(0.045, 0.185, -0.155), Vector3(-0.022, 0, 0.035), Vector3(-0.012, 0, -0.045), Vector3(0.012, 0, -0.045)]},
	"wipe": {"chest": Vector3(0, 0.022, 0.026), "hips": Vector3(0, -0.075, -0.03), "head": Vector3(0.0, 0.0, 0.012), "turn": -0.12, "nod": -0.3, "tilt": 0.42, "eyes": 0.0, "ears": 0.35, "tail": Vector3(0.1, 0.0, 0.03), "coil": 0.9, "long": -0.05,
		"paws": [Vector3(-0.025, 0.31, -0.085), Vector3(-0.022, 0, 0.035), Vector3(-0.012, 0, -0.045), Vector3(0.012, 0, -0.045)]},
	"rock": {"chest": Vector3(0, 0.026, -0.1), "hips": Vector3(0, -0.02, -0.075), "head": Vector3(0, 0.035, -0.03), "nod": 0.14, "eyes": 0.0, "tail": Vector3(0.35, 0.55, 0.02), "long": 0.16,
		"paws": [Vector3(0, 0, -0.03), Vector3(0, 0, -0.03), Vector3(0, 0, 0.05), Vector3(0, 0, 0.13)]},
}
## How far each link of the tail turns to unroll it, and where it points when
## the cat lies down with its tail round it.
const UNROLL := [0.42, 0.36, 0.35, 0.31, 0.62, 0.8]
const LAID := [Vector2(1.15, -0.7), Vector2(1.4, -0.42), Vector2(2.35, 0.0), Vector2(2.95, 0.0), Vector2(3.3, 0.0), Vector2(3.6, 0.0)]


## Something that follows its goal like a weight on a spring.
class Spring:
	var at := Vector3.ZERO
	var going := Vector3.ZERO
	var to := Vector3.ZERO
	var pull := 14.0 # how eagerly it follows
	var drag := 1.0 # 1 stops without a wobble, less swings past

	func _init(eager: float, steady: float) -> void:
		pull = eager
		drag = steady

	func step(delta: float) -> void:
		going += ((to - at) * pull * pull - going * 2.0 * drag * pull) * delta
		at += going * delta

	func settle() -> void:
		at = to
		going = Vector3.ZERO


var model: Node3D
var body: MeshInstance3D
var bones := Skeleton3D.new()
var still := false # Less motion: every pose at once, and nothing sways

var _plain: Mesh
var _hung: NodePath
var _chest := Spring.new(24.0, 0.8)
var _hips := Spring.new(19.0, 0.72)
var _head := Spring.new(17.0, 0.78)
var _look := Spring.new(15.0, 0.82) # turn, nod, tilt
var _gaze := Vector3.ZERO # the pose's own, unless there is something to look at
var _ears := Spring.new(26.0, 0.5) # flat, left turned out, right turned out
var _face := Spring.new(22.0, 1.0) # eyes open, pupils wide, tail coiled
var _tail := Spring.new(11.0, 0.7)
var _shape := Spring.new(21.0, 0.6) # drawn out, bent, squashed
var _paws: Array[Spring] = []
var _springs: Array[Spring] = []
var _held := [false, false, false, false]
var _planted := PackedVector3Array() # in the world
var _lifted := PackedVector3Array() # where a stepping paw came from
var _steps := [1.0, 1.0] # how far each pair is through its step
var _in_air := false
var _t := 0.0
var _last := Vector3.ZERO
var _speed := Vector3.ZERO
var _yaw := 0.0
var _turning := 0.0
var _wiggle := 0.0
var _blink := 0.0
var _next_blink := 2.0
var _seen: Variant = null # what it looks at, in the world
var _heard: Variant = null # what one ear turns to


## `look` is the coat, markings and collar the child chose (Pets.look).
func _init(cat: Node3D, look: Dictionary) -> void:
	model = cat
	body = cat.get_child(0) as MeshInstance3D
	_plain = body.mesh
	_hung = body.skeleton
	bones.name = "Joints"
	for joint in TAIL + LINKS:
		bones.add_bone("joint%d" % joint)
	for joint in TAIL + LINKS:
		var up := _parent(joint)
		bones.set_bone_parent(joint, up)
		bones.set_bone_rest(joint, Transform3D(Basis.IDENTITY, _rest(joint) - (_rest(up) if up >= 0 else Vector3.ZERO)))
	bones.reset_bone_poses()
	cat.add_child(bones)
	body.mesh = jointed(look)
	body.skin = bones.create_skin_from_rest_transforms()
	body.skeleton = body.get_path_to(bones)
	for paw in 4:
		_paws.append(Spring.new(30.0, 0.8))
		_paws[paw].at = PAWS_AT[paw]
		_paws[paw].to = PAWS_AT[paw]
	_springs = [_chest, _hips, _head, _look, _ears, _face, _tail, _shape]
	_face.at.x = 1.0
	_face.to.x = 1.0
	stand_here()


## Gives the cat its plain mesh back.
func let_go() -> void:
	if is_instance_valid(body):
		body.skin = null
		body.skeleton = _hung
		body.mesh = _plain
	if is_instance_valid(bones):
		bones.queue_free()


## The cat has been put down somewhere: its paws are under it.
func stand_here() -> void:
	var here := model.global_transform
	_planted.resize(4)
	_lifted.resize(4)
	for paw in 4:
		_planted[paw] = here * PAWS_AT[paw]
	_steps = [1.0, 1.0]
	_last = here.origin
	_yaw = here.basis.get_euler().y
	_speed = Vector3.ZERO


func pose(title: String, mirrored := false) -> void:
	var p: Dictionary = POSES[title]
	_chest.to = p.get("chest", Vector3.ZERO)
	_hips.to = p.get("hips", Vector3.ZERO)
	_head.to = p.get("head", Vector3.ZERO)
	var side := -1.0 if mirrored else 1.0
	_gaze = Vector3(float(p.get("turn", 0.0)) * side, p.get("nod", 0.0), float(p.get("tilt", 0.0)) * side)
	_ears.to.x = p.get("ears", 0.0)
	_face.to = Vector3(p.get("eyes", 1.0), p.get("dark", 0.0), p.get("coil", 0.0))
	_tail.to = p.get("tail", Vector3.ZERO)
	_shape.to = Vector3(p.get("long", 0.0), float(p.get("bend", 0.0)) * side, 0.0)
	_in_air = p.get("air", false)
	var paws: Array = p.get("paws", SQUARE)
	for paw in 4:
		var from: Vector3 = paws[[1, 0, 3, 2][paw]] * Vector3(-1, 1, 1) if mirrored else paws[paw]
		_paws[paw].to = PAWS_AT[paw] + from
		if _in_air or from.y > 0.02:
			_held[paw] = true


## Looks at a point in the world; null looks straight ahead again.
func look_at(point: Variant) -> void:
	_seen = point


## Turns the nearer ear to a point in the world; null lets it go.
func listen_to(point: Variant) -> void:
	_heard = point


## The haunches rock from side to side before a leap.
func wiggle(seconds: float) -> void:
	_wiggle = seconds


## Drops onto its paws: the body gives, and springs back.
func land(weight := 1.0) -> void:
	_shape.at.z = -0.2 * weight
	_shape.going.z = 0.0
	_chest.going.y = -0.9 * weight
	_hips.going.y = -1.1 * weight


func blink() -> void:
	_blink = 0.16


## Everything in its place at once.
func settle() -> void:
	_aim()
	for spring in _springs + _paws:
		spring.settle()
	stand_here()
	_write()


## Back to standing square, near enough to change over unseen.
func is_square() -> bool:
	return _chest.at.length() + _hips.at.length() + _head.at.length() < 0.012 and _look.at.length() < 0.05 and _steps == [1.0, 1.0]


func step(delta: float) -> void:
	if not is_instance_valid(model) or not is_instance_valid(bones) or not model.is_inside_tree():
		return
	delta = minf(delta, 0.1)
	_t += delta
	var here := model.global_transform
	var moved := here.origin - _last
	_last = here.origin
	if moved.length() > 1.5: # put down somewhere else
		stand_here()
		moved = Vector3.ZERO
	var yaw := here.basis.get_euler().y
	if not still:
		_speed = _speed.lerp(moved / maxf(delta, 0.001), minf(delta * 18.0, 1.0))
		_turning = lerpf(_turning, angle_difference(_yaw, yaw) / maxf(delta, 0.001), minf(delta * 14.0, 1.0))
	_yaw = yaw
	_aim()
	_shut_eyes(delta)
	_wiggle = maxf(0.0, _wiggle - delta)
	_walk(delta)
	if still:
		for spring in _springs + _paws:
			spring.settle()
	else:
		var parts := maxi(1, ceili(delta * 100.0))
		for i in parts:
			for spring in _springs:
				spring.step(delta / parts)
			for paw in 4:
				if _held[paw]:
					_paws[paw].step(delta / parts)
	_write()


## Turns the head, as far as a neck goes, and one ear.
func _aim() -> void:
	var back := model.global_transform.affine_inverse()
	_look.to = _gaze
	if _seen != null:
		var to: Vector3 = back * (_seen as Vector3) - (HEAD_AT + _head.at + _chest.at)
		var turn := atan2(-to.x, -to.z)
		_look.to.x = clampf(turn, -1.2, 1.2) if absf(turn) < 2.7 else _look.at.x
		_look.to.y = clampf(atan2(to.y, Vector2(to.x, to.z).length()) * 0.8 + _gaze.y * 0.35, -0.75, 0.6)
	_ears.to.y = 0.0
	_ears.to.z = 0.0
	if _heard != null:
		var to: Vector3 = back * (_heard as Vector3) - HEAD_AT
		if to.x < 0.0:
			_ears.to.y = 1.0
		else:
			_ears.to.z = 1.0


func _shut_eyes(delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0 and not still:
		_next_blink = 1.7 + fmod(_t * 7.13, 2.6)
		blink()
	_blink = maxf(0.0, _blink - delta)


## Paws on the ground stay there. When the body has gone on, one pair steps
## to where it will be wanted, and then the other.
func _walk(delta: float) -> void:
	var here := model.global_transform
	var fast := Vector2(_speed.x, _speed.z).length()
	var time := clampf(0.17 - 0.045 * fast, 0.08, 0.17)
	for paw in 4:
		if _held[paw]:
			_planted[paw] = here * _paws[paw].at
			# Down again: from now on it stands where it landed.
			if not _in_air and _paws[paw].to.y < 0.05 and _paws[paw].at.y < 0.052:
				_held[paw] = false
	if still:
		for paw in 4:
			_planted[paw] = here * _paws[paw].to
		return
	var ahead := Vector3(_speed.x, 0, _speed.z) * time * 0.85
	for pair in 2:
		var other: float = _steps[1 - pair]
		if _steps[pair] < 1.0:
			_steps[pair] = minf(1.0, _steps[pair] + delta / time)
			for paw: int in PAIRS[pair]:
				if _held[paw]:
					continue
				var goal: Vector3 = here * _paws[paw].to + ahead
				var part := smoothstep(0.0, 1.0, _steps[pair])
				_planted[paw] = _lifted[paw].lerp(goal, part) + Vector3.UP * sin(PI * _steps[pair]) * (0.022 + 0.026 * minf(fast, 1.4))
		elif other >= 1.0 or other > 0.86 and fast > 1.0:
			var off := 0.0
			for paw: int in PAIRS[pair]:
				if not _held[paw]:
					var gap: Vector3 = here * _paws[paw].to - _planted[paw]
					off = maxf(off, Vector2(gap.x, gap.z).length() + maxf(0.0, absf(gap.y) - 0.01))
			if off > (0.036 if fast > 0.12 else 0.018):
				_steps[pair] = 0.0
				for paw: int in PAIRS[pair]:
					_lifted[paw] = _planted[paw]
				break


func _write() -> void:
	var back := model.global_transform.affine_inverse()
	var fast := Vector2(_speed.x, _speed.z).length()
	var trot := 0.0 if _in_air or still else minf(fast, 1.5)
	# Each step lifts the body a little, and rolls it to that side.
	var lift := 0.0
	var roll := 0.0
	for pair in 2:
		if _steps[pair] < 1.0:
			lift += sin(PI * _steps[pair]) * 0.011 * trot
			roll += sin(PI * _steps[pair]) * 0.05 * trot * (1.0 if pair == 0 else -1.0)
	var rock := 0.0
	if _wiggle > 0.0 and not still:
		rock = sin(_wiggle * 19.0) * smoothstep(0.0, 0.14, _wiggle)
	var breath := 0.0 if still else sin(_t * (1.9 if _face.at.x < 0.5 else 2.9))
	var chest := CHEST_AT + _chest.at + Vector3(-rock * 0.006, lift, 0)
	var hips := HIPS_AT + _hips.at + Vector3(rock * 0.044, lift * 0.8, 0)
	var spine := hips - chest
	var lean := -(atan2(spine.y, spine.z) - atan2(HIPS_AT.y - CHEST_AT.y, HIPS_AT.z - CHEST_AT.z))
	var bend := _shape.at.y + clampf(_turning * 0.06, -0.3, 0.3)
	var long := 1.0 + _shape.at.x
	var tall := 1.0 + _shape.at.z
	var stout := 1.0 / sqrt(maxf(0.4, long * tall))
	var chest_turn := Basis(Vector3.UP, bend * 0.7 + _look.at.x * 0.14) * Basis(Vector3.RIGHT, lean * 0.85) * Basis(Vector3.BACK, roll * 0.5)
	var hips_turn := Basis(Vector3.UP, -bend * 0.8 + rock * 0.17) * Basis(Vector3.RIGHT, lean * 0.85) * Basis(Vector3.BACK, roll - rock * 0.24)
	hips.x -= bend * 0.05
	_put(CHEST, Transform3D(chest_turn * Basis.from_scale(Vector3(stout * (1.0 + breath * 0.012), tall * (1.0 + breath * 0.018), long)), chest))
	_put(HIPS, Transform3D(hips_turn * Basis.from_scale(Vector3(stout, tall * (1.0 + breath * 0.008), long)), hips))
	var head := chest + chest_turn * (HEAD_AT - CHEST_AT) + _head.at + Vector3(-_look.at.x * 0.012, lift * 0.4, 0)
	var gaze := Basis(Vector3.UP, _look.at.x) * Basis(Vector3.RIGHT, _look.at.y) * Basis(Vector3.BACK, _look.at.z - roll * 0.3)
	_put(HEAD, Transform3D(gaze, head))
	var collar := chest_turn.orthonormalized().slerp(gaze, 0.45)
	_put(NECK, Transform3D(collar, (chest + chest_turn * (NECK_AT - CHEST_AT)).lerp(head + gaze * (NECK_AT - HEAD_AT), 0.55)))
	for ear in 2:
		var side := -1.0 if ear == 0 else 1.0
		var out: float = _ears.at.y if ear == 0 else _ears.at.z
		var flat := _ears.at.x
		var turned := Basis(Vector3.UP, -side * out * 0.85) * Basis(Vector3.BACK, -side * (out * 0.42 + maxf(flat, 0.0) * 0.5)) * Basis(Vector3.RIGHT, flat * 0.95)
		_put(EAR_L + ear, Transform3D(turned, _rest(EAR_L + ear) - HEAD_AT))
		var open := clampf(_face.at.x, 0.0, 1.0) * (1.0 - sin(PI * clampf(_blink / 0.16, 0.0, 1.0)))
		# Shut, the eye sinks into the head and a small smiling line takes its place.
		var shut := open < 0.25
		_put(EYE_L + ear, Transform3D(Basis.from_scale(Vector3(1.0, maxf(open, 0.12), 1.0)), _rest(EYE_L + ear) - HEAD_AT + Vector3(0, -0.006 * (1.0 - open), 0.06 if shut else 0.0)))
		_put(LID_L + ear, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if shut else 0.01)), _rest(LID_L + ear) - HEAD_AT))
		_put(PUPIL_L + ear, Transform3D(Basis.from_scale(Vector3(1, 1, 1) + Vector3(0.22, 0.2, 0.0) * _face.at.y), _rest(PUPIL_L + ear) - _rest(EYE_L + ear)))
	for paw in 4:
		var at: Vector3 = _paws[paw].at if _held[paw] else back * _planted[paw]
		if not _held[paw]:
			_paws[paw].at = at
			_paws[paw].going = Vector3.ZERO
		_put(PAW_FL + paw, Transform3D(Basis(Vector3.RIGHT, clampf((at.y - 0.038) * -4.0, -0.7, 0.3)), at))
	_wag(hips, hips_turn)


## The tail trails behind: each link follows the one before it a little late.
## Lying down, it goes round the cat on the rug instead.
func _wag(hips: Vector3, hips_turn: Basis) -> void:
	var coil := clampf(_face.at.z, 0.0, 1.0)
	var side := -1.0 if _shape.at.y >= 0.0 else 1.0
	var at := hips + hips_turn * (_rest(TAIL) - HIPS_AT)
	var turn := hips_turn * Basis(Vector3.RIGHT, _tail.at.x)
	for link in LINKS:
		var sway := 0.0 if still else sin(_t * 5.2 - link * 0.62) * _tail.at.z * (0.35 + 0.16 * link)
		turn = turn * Basis(Vector3.RIGHT, UNROLL[link] * _tail.at.y) * Basis(SWAY, sway + clampf(-_turning * 0.035, -0.22, 0.22))
		var way: Vector3 = PetModel.CAT_TAIL[link + 1] - PetModel.CAT_TAIL[link]
		var points := turn.orthonormalized() * way
		if coil > 0.0:
			var laid: Vector2 = LAID[link]
			var down := Vector3(sin(laid.x) * side, laid.y, cos(laid.x)).normalized() * way.length()
			points = points.normalized().slerp(down.normalized(), coil) * way.length()
		_put(TAIL + link, Transform3D(Basis(Quaternion(way.normalized(), points.normalized())), at))
		at += points


func _put(joint: int, where: Transform3D) -> void:
	bones.set_bone_pose_position(joint, where.origin)
	bones.set_bone_pose_rotation(joint, where.basis.get_rotation_quaternion())
	bones.set_bone_pose_scale(joint, where.basis.get_scale())


static func _parent(joint: int) -> int:
	match joint:
		EAR_L, EAR_R, EYE_L, EYE_R, LID_L, LID_R:
			return HEAD
		PUPIL_L, PUPIL_R:
			return joint - 2
	return -1


## Where a joint sits in the cat standing square.
static func _rest(joint: int) -> Vector3:
	match joint:
		HIPS:
			return HIPS_AT
		CHEST:
			return CHEST_AT
		NECK:
			return NECK_AT
		HEAD:
			return HEAD_AT
		EAR_L, EAR_R:
			return FACE * Vector3(-0.088 if joint == EAR_L else 0.088, 0.062, 0)
		EYE_L, EYE_R:
			return FACE * Vector3(-0.068 if joint == EYE_L else 0.068, 0.008, -0.123)
		LID_L, LID_R:
			return FACE * Vector3(-0.068 if joint == LID_L else 0.068, 0.008, -0.1)
		PUPIL_L, PUPIL_R:
			return FACE * Vector3(-0.066 if joint == PUPIL_L else 0.066, 0.012, -0.138)
		PAW_FL, PAW_FR, PAW_HL, PAW_HR:
			return PAWS_AT[joint - PAW_FL]
	return PetModel.CAT_TAIL[joint - TAIL]


# --- The body --------------------------------------------------------------------

static var _sewn := {} # look -> the jointed mesh


## The cat in this look, each corner tied to the joints it moves with.
static func jointed(look: Dictionary) -> ArrayMesh:
	var key := " ".join([look.get("coat", ""), look.get("marks", ""), look.get("extra", ""), look.get("ribbon", "")])
	if not _sewn.has(key):
		if _sewn.size() >= 4: # a child trying on every coat and collar
			_sewn.clear()
		_sewn[key] = _sew(look)
	return _sewn[key]


static func _sew(look: Dictionary) -> ArrayMesh:
	var root := PetModel.parts("cat", look)
	_add_lids(root, look)
	var ties := PackedInt32Array() # four to a corner, and as many weights
	var shares := PackedFloat32Array()
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var place := part.transform
		var holder := part.get_parent() as Node3D
		if holder != root:
			place = holder.transform * place
		_tie(part, holder, place, (part.mesh.surface_get_arrays(0))[Mesh.ARRAY_VERTEX], ties, shares)
	StaticBatch.bake_accessories(root)
	var arrays := ((root.get_child(0) as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
	root.free()
	arrays[Mesh.ARRAY_BONES] = ties
	arrays[Mesh.ARRAY_WEIGHTS] = shares
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## A shut eye: a line that curves up like a smile, on the front of the head.
static func _add_lids(root: Node3D, look: Dictionary) -> void:
	var head := root.get_children().filter(func(part: Node) -> bool: return (part as Node3D).position.is_equal_approx(FACE.origin))[0] as Node3D
	for right in 2:
		var before := Vector3.ZERO
		for k in 7:
			var a := PI * (0.06 + 0.88 * k / 6.0)
			var p := Vector2((0.068 if right else -0.068) + cos(a) * 0.033, -0.014 + sin(a) * 0.033)
			var at := Vector3(p.x, p.y, -0.144 * sqrt(1.0 - pow(p.x / 0.168, 2.0) - pow(p.y / 0.144, 2.0)))
			if k > 0:
				var line := MeshKit.cylinder(head, 0.0062, 0.0062, before.distance_to(at) + 0.004, (before + at) / 2.0, "fur_grey" if look.get("coat", "") == "black" else "hair_black", 5)
				line.quaternion = Quaternion(Vector3.UP, before.direction_to(at))
				line.set_meta(&"lid", right)
			before = at


## Which joints one piece hangs on. The head, collar and paws are each of one
## piece. The trunk bends between the chest and the haunches, a leg between
## the body and its paw, and the tail from link to link.
static func _tie(part: MeshInstance3D, holder: Node3D, place: Transform3D, corners: PackedVector3Array, ties: PackedInt32Array, shares: PackedFloat32Array) -> void:
	var at := place.origin
	var whole := -1
	var tail := -1
	var paw := -1
	if holder.position.is_equal_approx(FACE.origin): # the head
		var on := part.position
		var right := 1 if on.x > 0.0 else 0
		if part.has_meta(&"lid"):
			whole = LID_L + int(part.get_meta(&"lid"))
		elif on.y > 0.05 and absf(on.x) > 0.09:
			whole = EAR_L + right
		elif absf(on.y - 0.012) < 0.02 and absf(on.x) > 0.05:
			whole = (PUPIL_L if on.z < -0.1345 else EYE_L) + right
		else:
			whole = HEAD
	elif holder.position != Vector3.ZERO or at.z < -0.2 or absf(at.x) < 0.001 and at.y > 0.24 and at.z < 0.0:
		whole = NECK # the ribbon, the bell and the collar
	elif at.z > 0.18 and at.y > 0.19:
		tail = 0
		for link in LINKS: # the link whose middle, or whose end, is here
			var from: Vector3 = PetModel.CAT_TAIL[link]
			var to: Vector3 = PetModel.CAT_TAIL[link + 1]
			if at.distance_to(from.lerp(to, 0.5)) < 0.001 or at.distance_to(to) < 0.001:
				tail = link
	elif at.y < 0.125 and absf(at.x) > 0.05:
		paw = (0 if at.z < 0.0 else 2) + (1 if at.x > 0.0 else 0)
	for corner in corners:
		var p := place * corner
		if whole >= 0:
			_share(ties, shares, whole, whole, 1.0)
		elif tail >= 0:
			var from: Vector3 = PetModel.CAT_TAIL[tail]
			var way: Vector3 = PetModel.CAT_TAIL[tail + 1] - from
			var along := clampf((p - from).dot(way) / way.length_squared(), 0.0, 1.0)
			if along < 0.5:
				_share(ties, shares, TAIL + tail, TAIL + tail - 1 if tail > 0 else HIPS, 0.5 + along)
			else:
				_share(ties, shares, TAIL + tail, TAIL + mini(tail + 1, LINKS - 1), 1.5 - along)
		elif paw >= 0:
			_share(ties, shares, PAW_FL + paw, CHEST if paw < 2 else HIPS, 1.0 - smoothstep(0.052, 0.15, p.y))
		else:
			_share(ties, shares, HIPS, CHEST, smoothstep(-0.075, 0.095, p.z))


static func _share(ties: PackedInt32Array, shares: PackedFloat32Array, first: int, second: int, much: float) -> void:
	ties.append_array(PackedInt32Array([first, second, 0, 0]))
	shares.append_array(PackedFloat32Array([much, 1.0 - much, 0.0, 0.0]))
