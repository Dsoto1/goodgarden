extends RefCounted
## The small things a neighbour does without thinking about it. Each is one
## pose at a moment `t` (seconds into the habit), eased in and out by
## `amount`, laid over the standing pose the way the working poses are
## (work_poses.gd). Reaches are in metres in the person's own space; in front
## is -z.

const Poses := preload("res://scripts/world/work_poses.gd")
const B := BodyMesh.Bone


## Bending to a plant with a hand under a leaf, saying something only the
## plant can hear.
static func whisper(model: CharacterModel, t: float, amount: float) -> void:
	Poses.lean(model, 0.34 * amount)
	var nod := sin(t * 1.7) * 0.03
	Poses.reach(model, false, Vector3(-0.16, 0.66 + nod, -0.5), amount)
	Poses.reach(model, true, Vector3(0.17, 0.80, -0.21), amount * 0.85)
	model._pose(B.HEAD, Vector3(-0.16 * amount, 0.1 * sin(t * 0.9) * amount, 0.13 * amount))


## Lifting one leaf to the light and turning it over.
static func leaf(model: CharacterModel, t: float, amount: float) -> void:
	var turn := sin(t * 1.5)
	Poses.lean(model, 0.2 * amount)
	Poses.reach(model, true, Vector3(0.1 + 0.03 * turn, 0.9 + 0.035 * turn, -0.46), amount)
	Poses.reach(model, false, Vector3(-0.12, 0.84, -0.4), amount * smoothstep(0.8, 1.6, t))
	model._pose(B.HEAD, Vector3(-0.2 * amount, -0.06 * amount, 0.1 * turn * amount))


## Three unhurried brushes down the front of an apron.
static func apron(model: CharacterModel, t: float, amount: float) -> void:
	var sweep := fposmod(t * 1.5, 1.0)
	var down := smoothstep(0.0, 0.7, sweep)
	var side := 1.0 if int(t * 1.5) % 2 == 0 else -1.0
	Poses.lean(model, 0.1 * amount)
	for s: float in [-1.0, 1.0]:
		var busy := down if s == side else 0.2
		Poses.reach(model, s > 0, Vector3(s * 0.12, 0.88 - 0.2 * busy, -0.21 - 0.03 * sin(busy * PI)), amount)
	model._pose(B.HEAD, Vector3(-0.3 * amount, 0, 0))


## Hands together, taking a good long look at something well grown.
static func admire(model: CharacterModel, t: float, amount: float) -> void:
	Poses.lean(model, 0.12 * amount)
	var breath := sin(t * 1.2) * 0.008
	for s: float in [-1.0, 1.0]:
		Poses.reach(model, s > 0, Vector3(s * 0.035, 1.02 + breath, -0.235), amount)
	model._pose(B.HEAD, Vector3(-0.1 * amount, 0.12 * sin(t * 0.7) * amount, 0.1 * amount))


## A knuckle on the crust, and an ear turned to hear how it sounds.
static func knock(model: CharacterModel, t: float, amount: float, height := 0.84) -> void:
	var tap := maxf(0.0, sin(t * 7.0)) * (1.0 if fposmod(t, 1.8) < 0.9 else 0.0)
	Poses.lean(model, 0.3 * amount)
	Poses.reach(model, true, Vector3(0.08, height + 0.07 - 0.06 * tap, -0.5), amount)
	Poses.reach(model, false, Vector3(-0.2, 0.86, -0.16), amount * 0.8)
	model._pose(B.HEAD, Vector3(-0.18 * amount, -0.24 * amount, -0.16 * amount))


## Flour clapped from the hands, a little to one side of the apron.
## Returns how hard the hands are meeting, for the puff.
static func dust(model: CharacterModel, t: float, amount: float) -> float:
	var beat := sin(t * 6.5)
	var apart := 0.045 + 0.05 * maxf(0.0, beat)
	Poses.lean(model, 0.08 * amount)
	for s: float in [-1.0, 1.0]:
		Poses.reach(model, s > 0, Vector3(0.1 + s * apart, 0.96 + s * 0.02 * beat, -0.3), amount)
	model._pose(B.HEAD, Vector3(-0.12 * amount, -0.12 * amount, 0))
	return maxf(0.0, -beat) * amount


## Something small carried in both hands, then set down low in front.
## `put` runs 0 (held to the chest) to 1 (set down at `rest`).
static func set_down(model: CharacterModel, thing: Node3D, put: float, rest: Vector3, amount: float) -> void:
	var held := Vector3(0, 1.0, -0.3)
	var down := smoothstep(0.0, 1.0, put)
	thing.position = held.lerp(rest, down)
	Poses.lean(model, 0.42 * sin(down * PI * 0.5) * amount * clampf(1.1 - rest.y, 0.0, 1.0))
	for s: float in [-1.0, 1.0]:
		Poses.reach(model, s > 0, thing.position + Vector3(s * 0.085, 0.02, 0.03), amount)


## A hand run lightly over the tops of something growing at `height`.
static func brush_over(model: CharacterModel, t: float, amount: float, height := 0.78) -> void:
	var along := sin(t * 1.1)
	Poses.lean(model, 0.22 * amount)
	Poses.reach(model, true, Vector3(0.18 * along, height + 0.02 * sin(t * 4.3), -0.5), amount)
	Poses.reach(model, false, Vector3(-0.19, 0.86, -0.14), amount * 0.8)
	model._pose(B.HEAD, Vector3(-0.24 * amount, -0.1 * along * amount, 0))


## A rule held to the work between both hands: level, then upright.
## Returns the rule's place and how far it has turned upright (0..1).
static func measure(model: CharacterModel, rule: Node3D, t: float, amount: float, height := 1.12, reach := 0.52) -> void:
	var upright := smoothstep(2.4, 3.2, t)
	var middle := Vector3(0.02, height - 0.1 * upright, -reach)
	var half := 0.26
	var way := Vector3.RIGHT.lerp(Vector3.UP, upright).normalized()
	rule.position = middle
	rule.basis = Basis(Vector3.BACK, upright * PI / 2.0)
	Poses.lean(model, (0.16 - 0.06 * upright) * amount)
	Poses.reach(model, true, middle + way * half + Vector3(0, 0, 0.03), amount)
	Poses.reach(model, false, middle - way * half * (1.0 - 0.45 * upright) + Vector3(0, 0, 0.03), amount)
	model._pose(B.HEAD, Vector3(-0.1 * amount, 0.16 * sin(t * 1.3) * amount, 0))


## Back a pace with hands on hips and the head on one side, then the other.
static func step_back(model: CharacterModel, t: float, amount: float) -> void:
	for s: float in [-1.0, 1.0]:
		Poses.reach(model, s > 0, Vector3(s * 0.21, 0.93, 0.02), amount)
	var weigh := sin(t * 0.9)
	model._pose(B.SPINE, Vector3(0.07 * amount, 0, 0))
	model._pose(B.CHEST, Vector3(0.05 * amount, 0.06 * weigh * amount, 0))
	model._pose(B.HEAD, Vector3(0.1 * amount, 0, 0.17 * weigh * amount))


## The pencil goes up behind the ear. `lift` runs 0 to 1 and back.
static func tuck(model: CharacterModel, lift: float, amount: float) -> Vector3:
	var ear := Vector3(0.16, model.eye_height() + 0.03, -0.03)
	var hand := Vector3(0.2, 0.98, -0.3).lerp(ear, smoothstep(0.0, 1.0, lift))
	Poses.reach(model, true, hand, amount)
	model._pose(B.HEAD, Vector3(0, 0, -0.07 * lift * amount))
	return hand


## Bent right over, pulling at something stubborn with one hand, then the other.
static func pull(model: CharacterModel, t: float, amount: float) -> void:
	var tug := sin(t * 2.6)
	Poses.lean(model, (0.62 + 0.06 * tug) * amount)
	for s: float in [-1.0, 1.0]:
		var up := maxf(0.0, tug * s)
		Poses.reach(model, s > 0, Vector3(s * 0.13, 0.5 + 0.12 * up, -0.52 + 0.06 * up), amount)
	model._pose(B.HEAD, Vector3(0.2 * amount, 0, 0))
