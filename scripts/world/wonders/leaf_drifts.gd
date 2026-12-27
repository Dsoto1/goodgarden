extends "res://scripts/world/wonders/wonder.gd"
## Autumn. The wind leaves the leaves where it drops them: along the garden
## fence, on the side the child comes by, more of them every few days. Somebody
## walks through, or puts a finger in, and they hop up and
## settle somewhere else.

const Sculpt := preload("res://scripts/world/finds/sculpt.gd")
const DYES := [Color("d9622b"), Color("e8a33a"), Color("b8412f"), Color("d98f2e"), Color("8f5a2f"), Color("c9a83f")]
const DEEP := 0.62 # how far they lie from the wall
const REACH := 0.55 # of a foot
const FALL := 2.1

## From, to, and the side the leaves lie on, in the garden's own space.
var from := Vector3.ZERO
var to := Vector3.ZERO
var side := Vector3.RIGHT
var hops := 0

var _many := MultiMeshInstance3D.new()
var _at := PackedVector3Array()
var _going := PackedVector3Array()
var _tilt := PackedVector3Array()
var _loose := {} # leaf -> true, those in the air
var _inside := false
var _rustle := 0.0
var _was := Vector3.INF


static func along(region: Region, a: Vector3, b: Vector3, out: Vector3, leaves := 70) -> void:
	var drift := new()
	drift.name = "LeafDrift"
	drift.from = a
	drift.to = b
	drift.side = out.normalized()
	drift._rake(leaves)
	region.add_child(drift)


func _rake(leaves: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(from.x * 100.0) ^ leaves
	for i in leaves:
		var u := rng.randf()
		var off := pow(rng.randf(), 1.8) * DEEP
		var heap := 0.5 + 0.5 * sin(u * 9.0 + from.x)
		_at.append(from.lerp(to, u) + side * (0.05 + off) + Vector3.UP * (0.02 + 0.13 * heap * pow(1.0 - off / DEEP, 2.0) * rng.randf()))
		_tilt.append(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
		_going.append(Vector3.ZERO)


func _ready() -> void:
	season = "Autumn"
	middle = (from + to) / 2.0 + side * 0.3
	across = from.distance_to(to) / 2.0
	var art := Sculpt.new()
	_leaf(art)
	var one := art.finish(self)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = one.mesh
	many.instance_count = _at.size()
	one.free()
	for i in _at.size():
		many.set_instance_color(i, Color(DYES[i % DYES.size()], 0.9))
		_put(many, i)
	_many.multimesh = many
	_many.material_override = Trimmings.paint()
	_many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_many.visibility_range_end = 26.0
	_many.custom_aabb = AABB(from.min(to) - Vector3(1.2, 0.1, 1.2), (from - to).abs() + Vector3(2.4, 1.6, 2.4))
	_many.add_to_group(DrawAhead.GROUP)
	add_child(_many)
	use = Plaything.new()
	use.prompt = "Rustle the leaves"
	use.icon = "leaf"
	use.action = touch
	use.position = middle
	add_child(use)
	use.set_shape(0.3, 0.6)
	var size := (to - from).abs() + side.abs() * DEEP
	use.tap_box(Vector3(0, 0.08, 0), Vector3(maxf(size.x, 0.4), 0.2, maxf(size.z, 0.4)))
	use.beside = across + 0.9
	use.reach = use.beside
	var zone := Zone.create(self, middle, Vector3(maxf(size.x, 0.6) + 0.9, 1.6, maxf(size.z, 0.6) + 0.9))
	zone.player_entered.connect(func() -> void:
		_inside = true
		if visible and not still:
			set_process(true))
	zone.player_exited.connect(func() -> void: _inside = false)
	begin()


static func _leaf(art: Sculpt) -> void:
	var rim := []
	for k in 10:
		var a := TAU * k / 10.0
		rim.append(Vector3(sin(a) * (0.040 if k % 2 else 0.030), 0.010 * absf(sin(a)), cos(a) * (0.062 if k % 5 == 0 else 0.046)))
	for k in 10:
		for up in 2:
			var n := Vector3.UP if up == 0 else Vector3.DOWN
			var shade := Color.WHITE if up == 0 else Color(0.8, 0.78, 0.74)
			art.tri([Vector3(0, 0.001 if up == 0 else -0.001, 0), rim[k], rim[(k + 1) % 10]], [n, n, n], [shade.darkened(0.18), shade, shade])


## A few on the first day of autumn, all of them three weeks on.
func morning() -> void:
	super()
	if visible:
		_many.multimesh.visible_instance_count = showing()


func showing() -> int:
	var day := Days.current_day
	var into := 0
	while into < 21 and day - into > 1 and str(Content.get_day(day - into - 1).get("season", "")) == season:
		into += 1
	return int(_at.size() * lerpf(0.3, 1.0, into / 21.0))


func stir() -> void:
	if not still:
		_kick(_at[randi() % maxi(1, showing())], 0.45, 0.5)


func touch() -> void:
	var there: Variant = use.spot_on(Plane(Vector3.UP, global_position.y + 0.06))
	var at := to_local(there) if there != null else middle
	notice(to_global(at))
	_sound()
	if still:
		return
	_kick(at, 0.7, 1.0)


func _sound() -> void:
	if _rustle <= 0.0:
		_rustle = 0.32
		AudioService.play("foot_grass")
		AudioService.play("page")


func _kick(at: Vector3, reach: float, hard: float, way := Vector3.ZERO) -> void:
	for i in mini(_at.size(), showing()):
		var off := _at[i] - at
		off.y = 0.0
		if off.length() < reach and not _loose.has(i):
			var near := 1.0 - off.length() / reach
			_going[i] = (off.normalized() * 0.5 + way * 0.35) * hard + Vector3.UP * (0.7 + 1.3 * near * _part(i, 0)) * hard + Vector3(_part(i, 1) - 0.5, 0, _part(i, 2) - 0.5) * 0.7
			_loose[i] = true
			hops += 1
	if not _loose.is_empty():
		set_process(true)


static func _part(i: int, k: int) -> float:
	return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.0)


func step(dt: float) -> void:
	_rustle -= dt
	var who := child()
	if _inside and who:
		var at := to_local(who.global_position)
		var way := (at - _was) / dt if _was.is_finite() else Vector3.ZERO
		_was = at
		way.y = 0.0
		if way.length() > 0.5 and way.length() < 12.0:
			var before := hops
			_kick(at, REACH, clampf(way.length() * 0.4, 0.5, 1.1), way.normalized())
			if hops > before + 2:
				_sound()
	else:
		_was = Vector3.INF
	for i: int in _loose.keys():
		var go := _going[i]
		go.y -= FALL * dt
		go.y = maxf(go.y, -0.55) # a leaf does not drop, it comes down
		go -= Vector3(go.x, 0, go.z) * 1.3 * dt
		_going[i] = go
		_at[i] += (go + Vector3(sin(_at[i].y * 9.0 + i), 0, cos(_at[i].y * 7.0 + i)) * 0.16) * dt
		_tilt[i] += Vector3(3.0 * sin(_at[i].y * 6.0 + i), 1.6, 2.4 * cos(_at[i].y * 5.0 + i)) * dt
		if _at[i].y <= 0.02 and go.y < 0.0:
			_at[i].y = 0.02 + 0.03 * _part(i, 3)
			_tilt[i].x = clampf(wrapf(_tilt[i].x, -PI, PI), -0.35, 0.35)
			_tilt[i].z = clampf(wrapf(_tilt[i].z, -PI, PI), -0.35, 0.35)
			# Not in the wall, and never far from it.
			var off := (_at[i] - from).dot(side)
			_at[i] += side * (clampf(off, 0.05, 1.3) - off)
			_loose.erase(i)
		_put(_many.multimesh, i)


func _put(many: MultiMesh, i: int) -> void:
	many.set_instance_transform(i, Transform3D(Basis.from_euler(_tilt[i]).scaled(Vector3.ONE * (1.3 + 0.6 * _part(i, 4))), _at[i]))


func asleep() -> bool:
	return not _inside and _loose.is_empty()


func settle() -> void:
	super()
	_was = Vector3.INF
	for i: int in _loose:
		_at[i].y = 0.03
		_put(_many.multimesh, i)
	_loose.clear()
