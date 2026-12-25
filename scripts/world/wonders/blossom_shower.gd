extends "res://scripts/world/wonders/wonder.gd"
## Spring. The old apple tree by the pond is in blossom, and one of its boughs
## hangs low enough to reach. Touch it: it dips, swings back and lets go of a
## handful of petals. They rock down on the air, onto the grass or the pond.
## Now and then one comes to rest on the child's hair, until the next breath
## of wind. Of the tree only the bough is ours, and it stays there all year.

const Art := preload("res://scripts/world/wonders/blossom_art.gd")

const STAND := Vector3(-1.78, 0, 0.62) # from the foot of the tree
const PETALS := 44
const HANDFUL := Vector2i(11, 16)
const FALL := 0.52 # metres a second
const WIND := Vector3(-0.15, 0, 0.07)
const LIES := Vector2(4.0, 7.0) # seconds on the ground
const RESTS := Vector2(2.2, 3.4) # and on the hair
const POND := Vector3(-3.0, 0.056, 4.5) # its middle and its water, from the foot
const POND_HALF := Vector2(3.6, 2.6)
const KEYS := Rect2(0.10, -2.05, 8.0, 3.15) # the floor piano beside the tree
const OVER := Vector3(0.3618, 0, 0.9323) # level, and square to the bough: it bends about this
const VIEW := {"pitch": 6.0, "distance": 3.0, "fov": 45.0, "yaw": 20.0}

enum {NONE, HANGS, FALLS, TO_HAIR, ON_HAIR, LIES_DOWN}

var touches := 0
var tree_turn := 0.0
var bend := 0.0 # radians, down
var bending := 0.0
var whip := 0.0 # the bough beyond its elbow, which follows a little late
var whipping := 0.0

var _limb := MeshInstance3D.new()
var _twig := MeshInstance3D.new()
var _blossom := MultiMeshInstance3D.new()
var _petals := MultiMeshInstance3D.new()
var _clock := 0.0
var _pull := 0.0 # seconds the bough is still held down
var _reach := 0.0 # how high the child's arm is
var _side := Vector3.BACK # of the child's head, toward the viewer
var _hair_due := 1 # touches until a petal may land on the child's hair
var _rest_until := 0
var _heard := 0

# The petals.
var _state := PackedInt32Array()
var _at := PackedVector3Array()
var _going := PackedVector3Array()
var _age := PackedFloat32Array() # seconds in this state; below nothing, still on the bough
var _span := PackedFloat32Array() # how long it lies, or rests
var _phase := PackedFloat32Array() # of its rocking
var _rate := PackedFloat32Array()
var _yaw := PackedFloat32Array()
var _sway := PackedVector3Array() # which way it rocks, and how far
var _next := 0


static func place(valley: Region) -> void:
	var shower := new()
	for old in valley.get_children():
		if old is Node3D and old.get_meta(&"prop", "") == Art.KIND and (old as Node3D).position.distance_to(Art.FOOT) < 0.5:
			shower.tree_turn = (old as Node3D).rotation.y
	shower.position = Art.FOOT
	valley.add_child(shower)


func _init() -> void:
	name = "BlossomShower"
	season = "Spring"
	across = 1.4
	middle = Vector3(-1.2, 1.3, 0.4)
	_state.resize(PETALS)
	_at.resize(PETALS)
	_going.resize(PETALS)
	_age.resize(PETALS)
	_span.resize(PETALS)
	_phase.resize(PETALS)
	_rate.resize(PETALS)
	_yaw.resize(PETALS)
	_sway.resize(PETALS)


func _ready() -> void:
	_limb.name = "Limb"
	_limb.mesh = Art.bough(false)
	_limb.position = Art.LIMB[0]
	add_child(_limb)
	_twig.name = "Twig"
	_twig.mesh = Art.bough(true)
	_twig.position = Art.TWIG[0] - Art.LIMB[0]
	_limb.add_child(_twig)
	for part in [_limb, _twig]:
		part.material_override = Art.look(true)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 26.0
	_crowd(_blossom, "Blossom", Art.spray(), Art.SPRAYS.size() + Art.CROWN.size() / 3)
	_blossom.custom_aabb = AABB(Vector3(-1.9, 0.9, -1.6), Vector3(3.4, 3.2, 3.2))
	_blossom.visibility_range_end = 48.0
	for i in Art.CROWN.size() / 3:
		var p := Vector3(Art.CROWN[i * 3], Art.CROWN[i * 3 + 1], Art.CROWN[i * 3 + 2]) / 100.0
		p = p.rotated(Vector3.UP, tree_turn)
		var out := (p - Vector3(0.05, 2.45, 0.0)).normalized()
		out = (out + Vector3(0, 0.25, 0.25)).normalized()
		_blossom.multimesh.set_instance_transform(Art.SPRAYS.size() + i, _grown(p + out * 0.02, out, 1.25 + 0.35 * sin(i * 2.4)))
	_crowd(_petals, "Petals", Art.petal(), PETALS)
	_petals.custom_aabb = AABB(Vector3(-6, -0.2, -3), Vector3(10, 4.2, 8))
	_petals.visible = false
	_petals.add_to_group(DrawAhead.GROUP)
	use = Plaything.new()
	use.prompt = "Touch the blossom"
	use.action = shake
	use.stand = STAND
	use.position = STAND + Vector3(0.32, 0, -0.05)
	add_child(use)
	use.set_shape(0.3, 1.5)
	use.tap_box(Vector3(-0.78, 1.45, 0.35), Vector3(1.45, 0.70, 0.75))
	use.beside = 0.75
	use.far = 0.75
	use.reach = use.beside
	use.landed.connect(_give_way)
	Zone.create(self, Vector3(-1.2, 0.6, 1.0), Vector3(9, 3, 9)).player_entered.connect(stir)
	Settings.changed.connect(func(key: String) -> void:
		if key == "scenery_quality":
			_fill())
	_fill()
	begin()


func _crowd(host: MultiMeshInstance3D, title: String, mesh: Mesh, count: int) -> void:
	host.name = title
	host.multimesh = MultiMesh.new()
	host.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	host.multimesh.use_colors = true # or the painted colours are lost
	host.multimesh.mesh = mesh
	host.multimesh.instance_count = count
	for i in count:
		host.multimesh.set_instance_color(i, Color.WHITE)
	host.material_override = Art.look()
	host.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(host)


## Fewer sprays on the crown for a tablet on Low; the bough always has its own.
func _fill() -> void:
	_blossom.multimesh.visible_instance_count = Art.SPRAYS.size() + Art.CROWN.size() / 3 * (2 if Quality.value("small_shadows") else 1) / 2


static func _grown(at: Vector3, out: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP, out)) * Basis(Vector3.UP, at.x * 9.0 + at.z * 5.0) * Basis.from_scale(Vector3.ONE * size), at)


## The bough is there in every season. Only in spring it blossoms and answers.
func morning() -> void:
	super()
	visible = true
	_blossom.visible = at_home()
	_hair_due = 1
	_rest_until = 0


# --- A hand on the bough --------------------------------------------------------

## A finger has only just come down: the bough stirs under it.
func _give_way() -> void:
	if not still and use.spot_on(Plane(Vector3.BACK, global_position.z)) != null:
		bending += 0.55
		set_process(true)


func shake() -> void:
	touches += 1
	lean.over(global_position + Vector3(-1.18, 1.16, 0.55), VIEW.pitch, VIEW.distance, 9.0, {"fov": VIEW.fov, "yaw": VIEW.yaw})
	notice(_limb.to_global(Art.TWIG[2] - Art.LIMB[0]), 2.6)
	if Time.get_ticks_msec() - _heard > 140:
		_heard = Time.get_ticks_msec()
		AudioService.play("foot_grass") # it rustles
	_hair_due -= 1
	if still:
		_appear()
		return
	_pull = 0.17
	set_process(true)
	# A first handful as it springs back, a few more while it swings. After
	# many touches in a row there are not so many left to fall.
	var many := randi_range(HANDFUL.x, HANDFUL.y)
	var hanging := _state.count(HANGS) + _state.count(FALLS)
	many = maxi(3, many - hanging / 3)
	for k in many:
		var high := k % 4 == 3 # out of the crown
		_let_go(_start(high), 0.15 + pow(randf(), 1.7) * (1.5 if high else 0.75))
	if _hair_due <= 0 and not _state.has(TO_HAIR) and not _state.has(ON_HAIR):
		_hair_due = randi_range(1, 3)
		var from := _start(false)
		for k in 6: # from one of the higher twigs, or it is down before it is there
			var other := _start(false)
			if other.y > from.y:
				from = other
		var i := _let_go(from, 0.35)
		_state[i] = TO_HAIR
		_age[i] = -0.35


## Somewhere among the blossom, in the tree's own space.
func _start(high: bool) -> Vector3:
	if high:
		var k := randi() % (Art.CROWN.size() / 3)
		var p := Vector3(Art.CROWN[k * 3], Art.CROWN[k * 3 + 1], Art.CROWN[k * 3 + 2]) / 100.0
		return p.rotated(Vector3.UP, tree_turn)
	var spray: Array = Art.SPRAYS[randi() % Art.SPRAYS.size()]
	return (spray[1] as Vector3) + Vector3(randf_range(-0.07, 0.07), randf_range(-0.05, 0.03), randf_range(-0.07, 0.07))


func _let_go(from: Vector3, wait: float) -> int:
	var i := _free_petal()
	_state[i] = HANGS
	_age[i] = -wait
	_at[i] = from
	_going[i] = Vector3(randf_range(-0.55, 0.20), randf_range(0.15, 0.75), randf_range(-0.10, 0.50))
	_phase[i] = randf() * TAU
	_rate[i] = randf_range(3.4, 5.2)
	_yaw[i] = randf() * TAU
	_sway[i] = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.07, 0.14)
	_span[i] = randf_range(LIES.x, LIES.y)
	_petals.visible = true
	return i


## The next one round, but never the one on the child's hair.
func _free_petal() -> int:
	for k in PETALS:
		_next = (_next + 1) % PETALS
		if _state[_next] != TO_HAIR and _state[_next] != ON_HAIR:
			break
	return _next


# --- On the air -----------------------------------------------------------------

func step(dt: float) -> void:
	_clock += dt
	_swing(dt)
	for i in PETALS:
		if _state[i] == NONE:
			continue
		_age[i] += dt
		if _age[i] < 0.0:
			continue
		match _state[i]:
			HANGS:
				_state[i] = FALLS
				_age[i] = 0.0
			FALLS:
				_fall(i, dt)
			TO_HAIR:
				_fall(i, dt)
				_find_hair(i, dt)
			ON_HAIR:
				_rest_on_hair(i)
			LIES_DOWN:
				if _age[i] > _span[i] + 0.9:
					_state[i] = NONE


## A pull, and then two springs: the bough at the trunk, and the end of it,
## which swings a little longer.
func _swing(dt: float) -> void:
	_pull = maxf(0.0, _pull - dt)
	var down := 0.17 if _pull > 0.0 else 0.0
	bending += ((down - bend) * (520.0 if _pull > 0.0 else 74.0) - bending * (30.0 if _pull > 0.0 else 2.5)) * dt
	bend = clampf(bend + bending * dt, -0.20, 0.26)
	whipping += ((bend * 1.5 - whip) * 105.0 - whipping * 2.7 - bending * 0.9) * dt
	whip = clampf(whip + whipping * dt, -0.34, 0.42)
	_reach = move_toward(_reach, 1.0 if _pull > 0.0 else 0.0, dt * (9.0 if _pull > 0.0 else 1.6))


## A petal rocks from side to side, slow where it turns and quicker between,
## and drifts on what wind there is.
func _fall(i: int, dt: float) -> void:
	_phase[i] += _rate[i] * dt
	_going[i] *= exp(-2.4 * dt)
	var breath := 0.75 + 0.45 * sin(_clock * 0.9 + _at[i].x)
	var sinks := FALL * (0.55 + 0.75 * absf(cos(_phase[i]))) * (1.0 - exp(-_age[i] * 2.6))
	_at[i] += (_going[i] + WIND * breath + _sway[i] * _rate[i] * cos(_phase[i]) + Vector3.DOWN * sinks) * dt
	_yaw[i] += 0.7 * sin(_phase[i] * 0.43) * dt
	if _state[i] == FALLS:
		var ground := _ground(_at[i])
		if _at[i].y <= ground:
			_at[i].y = ground
			_state[i] = LIES_DOWN
			_age[i] = 0.0


## Grass, the keys of the floor piano, or the water of the pond.
func _ground(p: Vector3) -> float:
	if Vector2((p.x - POND.x) / POND_HALF.x, (p.z - POND.z) / POND_HALF.y).length() < 1.0:
		return POND.y + 0.012
	if KEYS.has_point(Vector2(p.x, p.z)):
		return 0.15
	return 0.018


## This one is on its way to the top of the child's head.
func _find_hair(i: int, dt: float) -> void:
	var who := child()
	if who == null or who.velocity.length() > 0.6:
		_state[i] = FALLS
		return
	var top := to_local(who.model.perch_position())
	var above := _at[i].y - top.y
	if above < -0.05 or (above < 0.012 and Vector2(_at[i].x - top.x, _at[i].z - top.z).length() > 0.15): # it has gone by
		_state[i] = FALLS
		return
	var pull := 1.0 - exp(-lerpf(5.0, 1.1, clampf(above / 0.8, 0.0, 1.0)) * dt)
	_at[i].x += (top.x - _at[i].x) * pull
	_at[i].z += (top.z - _at[i].z) * pull
	if above < 0.012:
		_land_on_hair(i, who)


func _land_on_hair(i: int, who: Player) -> void:
	_state[i] = ON_HAIR
	_age[i] = 0.0
	_span[i] = randf_range(RESTS.x, RESTS.y)
	# On the side of the head one sees, and turned a little that way.
	var eye := who.camera.global_position - who.global_position
	_side = who.global_basis.inverse() * (eye * Vector3(1, 0, 1)).normalized()
	_rest_on_hair(i)
	who.model.set_expression("delighted")


func _rest_on_hair(i: int) -> void:
	var who := child()
	if who:
		_at[i] = _at[i].lerp(to_local(who.model.perch_position() + who.global_basis * _side * 0.115 + Vector3.DOWN * 0.018), 0.35 if _age[i] < 0.4 else 1.0)
	if who == null or _age[i] > _span[i] or who.velocity.length() > 0.6:
		_state[i] = FALLS # the next breath of wind takes it
		_age[i] = 0.35
		_phase[i] = 0.0
		_going[i] = Vector3(-0.62, 1.05, 0.38)
		if who:
			who.model.set_expression("smile")


func asleep() -> bool:
	if absf(bend) + absf(bending) * 0.1 + absf(whip) + absf(whipping) * 0.1 > 0.004 or _pull > 0.0 or _reach > 0.0:
		return false
	for one in _state:
		if one != NONE:
			return false
	_petals.visible = false
	return true


func pose() -> void:
	_limb.basis = Basis(OVER, bend)
	_twig.basis = Basis(OVER, whip)
	for i in Art.SPRAYS.size():
		var spray: Array = Art.SPRAYS[i]
		var p: Vector3 = spray[1]
		var on: Transform3D = Transform3D(_limb.basis, Art.LIMB[0])
		p -= Art.LIMB[0]
		if not spray[0]:
			on = on * Transform3D(_twig.basis, Art.TWIG[0] - Art.LIMB[0])
			p -= Art.TWIG[0] - Art.LIMB[0]
		var out := Vector3(0.12 * sin(i * 3.0), 0.55 if i % 2 else 0.95, 0.75).normalized()
		_blossom.multimesh.set_instance_transform(i, on * _grown(p, out, spray[2]))
	if _petals.visible:
		for i in PETALS:
			_petals.multimesh.set_instance_transform(i, _lie(i))
	var who := child()
	if who and (_reach > 0.0 or _pull > 0.0):
		who.model.gesture(smoothstep(0.0, 1.0, _reach))


func _lie(i: int) -> Transform3D:
	if _state[i] == NONE or _age[i] < 0.0:
		return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	var turned := Basis(Vector3.UP, _yaw[i])
	var size := 1.0
	match _state[i]:
		FALLS, TO_HAIR:
			var over := _sway[i].normalized().cross(Vector3.UP)
			turned = Basis(over, -0.95 * cos(_phase[i])) * turned * Basis(Vector3.BACK, 0.35 * sin(_phase[i] * 0.7))
		ON_HAIR:
			var who := child()
			var side := who.global_basis * _side if who else Vector3.BACK
			var over := Vector3.UP.cross(side).normalized()
			turned = Basis(over, 0.85 + 0.22 * exp(-_age[i] * 3.0) * sin(_age[i] * 15.0)) * Basis(Vector3.UP, atan2(side.x, side.z) + 0.5)
		LIES_DOWN:
			size = 1.0 - smoothstep(_span[i], _span[i] + 0.9, _age[i])
			turned = turned * Basis(Vector3.BACK, 0.16 * sin(_phase[i]))
	return Transform3D(turned * Basis.from_scale(Vector3.ONE * size), _at[i])


# --- Coming and going -----------------------------------------------------------

## As the child comes near, one petal lets go by itself.
func stir() -> void:
	if not at_home() or still or is_processing() or Time.get_ticks_msec() < _rest_until or not seen():
		return
	_rest_until = Time.get_ticks_msec() + 25000
	_let_go(Art.SPRAYS[6][1], 0.4)
	bending += 0.12
	set_process(true)


## Less motion: the petals have already fallen. They lie round the child's
## feet, one on the hair, and a while after the last touch they are gone.
func _appear() -> void:
	var who := child()
	for k in 12:
		var i := _let_go(Vector3.ZERO, 0.0)
		var out := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.35, 1.0)
		var p := STAND + Vector3(0.40, 0, 0.25) + out
		_at[i] = Vector3(p.x, _ground(p), p.z)
		_state[i] = LIES_DOWN
		_age[i] = 0.0
	if who and _hair_due <= 0 and not _state.has(ON_HAIR):
		_hair_due = randi_range(1, 3)
		var i := _let_go(to_local(who.model.perch_position()), 0.0)
		_land_on_hair(i, who)
	pose()
	later(6.0, _clear)


func settle() -> void:
	super()
	_clear()


## Not a petal anywhere, the bough at rest and the child's arm down.
func _clear() -> void:
	if _state.has(ON_HAIR) or _reach > 0.0:
		var who := child()
		if who and is_instance_valid(who.model):
			who.model.set_expression("smile")
			who.model.gesture(0.0)
	_state.fill(NONE)
	bend = 0.0
	bending = 0.0
	whip = 0.0
	whipping = 0.0
	_pull = 0.0
	_reach = 0.0
	pose()
	_petals.visible = false
