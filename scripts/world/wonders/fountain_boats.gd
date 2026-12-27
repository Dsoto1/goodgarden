extends "res://scripts/world/wonders/wonder.gd"
## Spring and autumn. What the trees have let fall sails round the fountain:
## blossom in spring, coloured leaves in autumn. A finger in the water makes a
## wave, and the whole little fleet rocks and drifts away from it. (In summer
## the golden fish lives here: FountainFish.)

const Rings := preload("res://scripts/world/wonders/water_rings.gd")
const Sculpt := preload("res://scripts/world/finds/sculpt.gd")
const Toy := preload("res://scripts/world/toy_piano.gd")
const Fish := preload("res://scripts/world/wonders/fountain_fish.gd")
const FLEET := 9
const NEAREST := 0.76
const FARTHEST := 1.36
const DYES := {
	"Spring": [Color("f7b8cc"), Color("fbdce6"), Color("ffffff"), Color("f39bb8")],
	"Autumn": [Color("d9622b"), Color("e8a33a"), Color("b8412f"), Color("d98f2e")],
}


class Boat:
	var at := Vector2.ZERO
	var going := Vector2.ZERO
	var turn := 0.0
	var spin := 0.0
	var size := 1.0
	var rock := 0.0


var boats: Array[Boat] = []
var touches := 0
var rings := Rings.new()
var _fleet := MultiMeshInstance3D.new()
var _t := 0.0
var _near := false
var _waves: Array[Array] = [] # [where, seconds ago]
var _finger := Vector2.INF


func _init() -> void:
	name = "FountainBoats"
	across = 1.4


func _ready() -> void:
	position.y = Fish.WATER
	var art := Sculpt.new()
	_sail(art)
	var one := art.finish(self)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = one.mesh
	many.instance_count = FLEET
	one.free()
	_fleet.name = "Fleet"
	_fleet.multimesh = many
	_fleet.material_override = Trimmings.paint()
	_fleet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fleet.custom_aabb = AABB(Vector3(-1.5, -0.1, -1.5), Vector3(3, 0.4, 3))
	_fleet.visibility_range_end = 30.0
	_fleet.add_to_group(DrawAhead.GROUP)
	add_child(_fleet)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in FLEET:
		var boat := Boat.new()
		boat.at = Vector2.from_angle(TAU * (i + rng.randf() * 0.7) / FLEET) * rng.randf_range(0.85, 1.28)
		boat.turn = rng.randf() * TAU
		boat.size = rng.randf_range(0.85, 1.25)
		boats.append(boat)
	rings.position.y = 0.004
	add_child(rings)
	rings.keep_within(Fish.RIM, Fish.STONE)
	use = Fish.Water.new()
	use.prompt = "Touch the water"
	use.action = touch
	add_child(use)
	use.set_shape(0.4, 1.0)
	for size: Vector3 in [Vector3(3.0, 0.1, 1.1), Vector3(2.2, 0.1, 2.2), Vector3(1.1, 0.1, 3.0)]:
		use.tap_box(Vector3(0, 0.02, 0), size)
	use.beside = 2.5
	use.reach = use.beside
	use.landed.connect(_wet_finger)
	var zone := Zone.create(self, Vector3(0, 0.5, 0), Vector3(17, 3, 17))
	zone.player_entered.connect(func() -> void:
		_near = true
		wake())
	zone.player_exited.connect(func() -> void: _near = false)
	var eye := VisibleOnScreenNotifier3D.new()
	eye.aabb = AABB(Vector3(-1.5, -0.1, -1.5), Vector3(3, 0.6, 3))
	eye.screen_entered.connect(wake)
	add_child(eye)
	begin()


## A small leaf (or petal), curled up at its margins so that it floats.
static func _sail(art: Sculpt) -> void:
	const LONG := 0.105
	const WIDE := 0.056
	for i in 6:
		for s: float in [-1.0, 1.0]:
			var p := []
			for u: float in [i / 6.0, (i + 1) / 6.0]:
				var half := WIDE * pow(sin(PI * clampf(u, 0.02, 0.98)), 0.7)
				var z := (u * 2.0 - 1.0) * LONG
				var keel := 0.006 + 0.030 * pow(absf(u * 2.0 - 1.0), 3.0)
				p.append(Vector3(0, keel, z))
				p.append(Vector3(s * half, keel + 0.022, z))
			var n := Vector3(-s * 0.35, 1, 0).normalized()
			art.tri([p[0], p[1], p[3]], [n, n, n], [Color(0.80, 0.80, 0.80), Color.WHITE, Color.WHITE])
			art.tri([p[0], p[3], p[2]], [n, n, n], [Color(0.80, 0.80, 0.80), Color.WHITE, Color(0.80, 0.80, 0.80)])


func at_home() -> bool:
	return Days.season() in DYES and Days.snow() <= 0.0


func morning() -> void:
	super()
	if visible:
		var dyes: Array = DYES[Days.season()]
		for i in FLEET:
			_fleet.multimesh.set_instance_color(i, Color(dyes[i % dyes.size()], 0.0))
	pose()


func wake() -> void:
	if visible and _near and not still:
		set_process(true)


func stir() -> void:
	if not still:
		_wave(boats[randi() % FLEET].at, 0.5)


func _wet_finger() -> void:
	var there: Variant = use.spot_on(Plane(Vector3.UP, global_position.y))
	if there != null:
		var p := to_local(there)
		_finger = Vector2(p.x, p.z)
		_wave(_finger, 1.0)


func touch() -> void:
	touches += 1
	if not _finger.is_finite():
		var who := child()
		var p := to_local(who.global_position) if who else Vector3.BACK
		_wave(Vector2(p.x, p.z), 1.0)
	_finger = Vector2.INF
	notice(global_position)


func _wave(from: Vector2, strong: float) -> void:
	from = from.normalized() * clampf(from.length(), 0.70, 1.42)
	var at := Vector3(from.x, 0, from.y)
	rings.ring(at, 1.5, strong, 2.0)
	Toy.play_at(self, "plop", 5.0, randf_range(0.9, 1.15))
	if still:
		return
	rings.splash(at, 5, 0.9 * strong)
	_waves.append([from, 0.0, strong])
	if _waves.size() > 5:
		_waves.pop_front()
	set_process(true)


func step(dt: float) -> void:
	_t += dt
	for wave in _waves:
		var before: float = wave[1]
		wave[1] += dt
		for boat in boats: # it reaches one after another
			var way := boat.at - (wave[0] as Vector2)
			var far := way.length() / 1.1
			if far >= before and far < wave[1]:
				var push: float = wave[2] * 0.62 / (1.0 + 2.2 * far)
				boat.going += way.normalized() * push
				boat.spin += push * 5.0 * signf(way.cross(boat.at) + 0.01)
				boat.rock = minf(1.0, boat.rock + push * 2.0)
	_waves = _waves.filter(func(w: Array) -> bool: return w[1] < 2.6)
	for boat in boats:
		# The falling water sends everything slowly round.
		var drift := boat.at.orthogonal().normalized() * -0.055
		boat.going += (drift - boat.going) * (1.0 - exp(-0.9 * dt))
		for other in boats:
			var apart := boat.at - other.at
			if other != boat and apart.length_squared() < 0.045:
				boat.going += apart.normalized() * 0.5 * dt
		boat.at += boat.going * dt
		var out := boat.at.length()
		if out < NEAREST or out > FARTHEST:
			var in_or_out := boat.at / out
			boat.at = in_or_out * clampf(out, NEAREST, FARTHEST)
			boat.going -= in_or_out * boat.going.dot(in_or_out) * 1.4
		boat.spin += (0.08 - boat.spin) * (1.0 - exp(-1.1 * dt))
		boat.turn += boat.spin * dt
		boat.rock = maxf(0.0, boat.rock - dt * 0.45)


func pose() -> void:
	for i in boats.size():
		var boat := boats[i]
		var sway := 0.05 + 0.32 * boat.rock
		var turn := Basis(Vector3.UP, boat.turn) * Basis.from_euler(Vector3(sway * sin(_t * 3.1 + i), 0, sway * sin(_t * 3.9 + i * 2.0)))
		_fleet.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * boat.size), Vector3(boat.at.x, 0.008 + 0.012 * boat.rock * sin(_t * 5.0 + i), boat.at.y)))


func asleep() -> bool:
	return not _near and _waves.is_empty()


func settle() -> void:
	super()
	_waves.clear()
	_finger = Vector2.INF
	rings.clear()
	for boat in boats:
		boat.going = Vector2.ZERO
		boat.rock = 0.0
	if _fleet.multimesh:
		pose()
