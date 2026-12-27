extends "res://scripts/world/wonders/wonder.gd"
## The bucket in the village well. A touch, and the winder turns, the bucket
## goes down out of sight, and somewhere below there is a plop. Up it comes
## again, full and dripping. Another touch tips it out.

const Rings := preload("res://scripts/world/wonders/water_rings.gd")
const AT := Vector3(6.4, 0, 6.0)
const TURN := -0.6
const BAR := 0.80
const WATER := 0.455
const HANG := 0.155 # below the bar at rest, to the handle's top
const DEEP := 0.52
const X := -0.17 # along the bar, clear of the old rope
const DOWN := 1.5
const UNDER := 1.1
const UP := 2.6
const POUR := 1.7

var full := false
var drawn := 0 # times it has come up
var rings := Rings.new(8)
var _t := -1.0 # since it was let down
var _pouring := -1.0
var _bucket := Node3D.new()
var _rope: MeshInstance3D
var _inside: MeshInstance3D
var _winder := Node3D.new()
var _after := INF # since it came to rest
var _heard := false
var _drip := 0.0


static func place(village: Region) -> void:
	var well := new()
	well.position = AT
	well.rotation.y = TURN
	village.add_child(well)


func _init() -> void:
	name = "WellBucket"
	middle = Vector3(0, 0.7, 0)
	across = 0.7


func _ready() -> void:
	const Art := preload("res://scripts/world/soul/story_art.gd")
	var art := Art.new()
	# Its handle meets the rope at the origin.
	art.stick(Vector3(0, -0.225, 0), Vector3(0, -0.075, 0), 0.066, Art.TIMBER, 1.22, 0.0, 12)
	for y: float in [-0.20, -0.105]:
		art.stick(Vector3(0, y - 0.011, 0), Vector3(0, y + 0.011, 0), 0.076 + (y + 0.2) * 0.10, Art.SLATE, 1.0, 0.0, 12)
	art.stick(Vector3(0, -0.079, 0), Vector3(0, -0.0735, 0), 0.071, Art.SOIL_DARK, 1.0, 0.0, 12)
	for k in 8:
		var a := PI * k / 8.0
		var b := PI * (k + 1) / 8.0
		art.stick(Vector3(cos(a) * 0.080, -0.082 + sin(a) * 0.082, 0), Vector3(cos(b) * 0.080, -0.082 + sin(b) * 0.082, 0), 0.006, Art.SLATE, 1.0, 0.0, 4)
	art.finish(_bucket, "Bucket").visibility_range_end = 26.0
	_inside = MeshKit.cylinder(_bucket, 0.070, 0.070, 0.004, Vector3(0, -0.0705, 0), "glass_blue", 12)
	_inside.visible = false
	_inside.visibility_range_end = 18.0
	add_child(_bucket)
	var rope := Art.new()
	rope.stick(Vector3(0, -1, 0), Vector3.ZERO, 0.009, Art.ROPE, 1.0, 0.0, 5)
	for k in 3: # wound round the bar
		rope.stick(Vector3(-0.02 + k * 0.02, 0.0, 0), Vector3(-0.001 + k * 0.02, 0.0, 0), 0.088, Art.ROPE.darkened(0.08 * (k % 2)), 1.0, 0.0, 10)
	_rope = rope.finish(self, "Rope")
	_rope.position = Vector3(X, BAR, 0)
	_rope.visibility_range_end = 26.0
	var wheel := Art.new()
	for k in 4:
		var way := Vector3(0, cos(PI * k / 4.0), sin(PI * k / 4.0)) * 0.15
		wheel.stick(-way, way, 0.014, Art.TIMBER, 1.0, 0.0, 6)
		for s: float in [-1.0, 1.0]:
			wheel.ball(way * s, 0.024, Art.TIMBER_PALE, Vector3.ONE, 0.0, Basis.IDENTITY, 7)
	wheel.stick(Vector3(-0.03, 0, 0), Vector3(0.04, 0, 0), 0.03, Art.SLATE, 1.0, 0.0, 8)
	wheel.finish(_winder, "Winder").visibility_range_end = 26.0
	_winder.position = Vector3(-0.79, BAR, 0)
	add_child(_winder)
	rings.position = Vector3(0, WATER + 0.006, 0)
	add_child(rings)
	rings.keep_within(0.36)
	use = Plaything.new()
	use.prompt = "Let the bucket down"
	use.action = touch
	add_child(use)
	use.set_shape(0.75, 1.2)
	use.tap_box(Vector3(0, 0.62, 0), Vector3(1.2, 0.55, 1.0))
	use.tap_box(Vector3(-0.8, 0.8, 0), Vector3(0.25, 0.45, 0.45))
	use.beside = 1.9
	use.reach = use.beside
	begin()


## All the year, but for the days when snow lies on the well.
func at_home() -> bool:
	return Days.snow() <= 0.0


func stir() -> void:
	if _t < 0.0 and _pouring < 0.0 and not still:
		_after = 0.6
		set_process(true)


func touch() -> void:
	if _t >= 0.0 or _pouring >= 0.0:
		return
	notice(to_global(Vector3(X, 0.7, 0)), 3.0)
	if still:
		full = not full
		Toy.play_at(self, "plop" if full else "splash", 4.0, 0.8)
		drawn += 1 if full else 0
		pose()
		return
	if full:
		_pouring = 0.0
	else:
		_t = 0.0
		_heard = false
		AudioService.play("foot_wood")
	_after = INF
	set_process(true)


const Toy := preload("res://scripts/world/toy_piano.gd")


func step(dt: float) -> void:
	if _t >= 0.0:
		_t += dt
		if not _heard and _down() >= WATER_AT:
			_heard = true
			Toy.play_at(self, "plop", 5.0, 0.72)
			rings.ring(Vector3(X, 0, 0), 0.62, 1.0, 1.5)
			rings.splash(Vector3(X, 0, 0), 5, 0.8)
		if _t > DOWN + UNDER and not full:
			full = true
		if full and _t > DOWN + UNDER + 0.5:
			_shed(dt, 0.16)
		if _t >= DOWN + UNDER + UP:
			_t = -1.0
			drawn += 1
			_after = 0.0
	elif _pouring >= 0.0:
		var before := _pouring
		_pouring += dt
		if before < 0.5 and _pouring >= 0.5:
			Toy.play_at(self, "splash", 5.0, 1.1)
			full = false
		if _pouring > 0.45 and _pouring < 1.0:
			_drip -= dt
			if _drip <= 0.0:
				_drip = 0.07
				rings.ring(Vector3(X + randf_range(-0.05, 0.05), 0, 0.10 + randf_range(-0.03, 0.05)), 0.55, 0.9, 1.1)
				rings.splash(Vector3(X, 0, 0.11), 4, 0.9)
		if _pouring >= POUR:
			_pouring = -1.0
			_after = 0.0
	elif not is_inf(_after):
		_after += dt
		if full and _after < 2.2:
			_shed(dt, 0.4)
		if _after > 4.0:
			_after = INF


const WATER_AT := BAR - HANG - 0.225 - WATER # so far down it meets the water


func _shed(dt: float, every: float) -> void:
	_drip -= dt
	if _drip <= 0.0:
		_drip = every * randf_range(0.7, 1.4)
		rings.ring(Vector3(X + randf_range(-0.06, 0.06), 0, randf_range(-0.06, 0.06)), 0.28, 0.6, 0.9)


## How far it is let down.
func _down() -> float:
	if _t < 0.0:
		return 0.0
	if _t < DOWN:
		return DEEP * smoothstep(0.0, 1.0, _t / DOWN)
	return DEEP * (1.0 - smoothstep(0.0, 1.0, (_t - DOWN - UNDER) / UP))


func pose() -> void:
	var down := _down()
	var sway := 0.0
	if not is_inf(_after):
		sway = 0.16 * sin(_after * 5.2) * exp(-_after * 1.1)
	elif _t > DOWN + UNDER:
		sway = 0.05 * sin(_t * 6.0)
	var long := HANG + down
	_rope.scale.y = long
	_rope.rotation.z = sway
	_bucket.position = Vector3(X + sin(sway) * long, BAR - cos(sway) * long, 0)
	var tip := 0.0
	if _pouring >= 0.0:
		tip = 2.0 * smoothstep(0.0, 0.5, _pouring) * (1.0 - smoothstep(1.05, POUR, _pouring))
	_bucket.rotation = Vector3(tip, 0, sway)
	_winder.rotation.x = -down * 17.0
	_inside.visible = full
	_bucket.visible = _bucket.position.y > WATER - 0.02 # below that only the rope is seen


func asleep() -> bool:
	return _t < 0.0 and _pouring < 0.0 and is_inf(_after)


func settle() -> void:
	super()
	if _t >= 0.0:
		full = false
	_t = -1.0
	_pouring = -1.0
	_after = INF
	rings.clear()
	pose()


func morning() -> void:
	full = false
	super()
