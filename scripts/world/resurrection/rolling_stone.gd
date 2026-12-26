extends Node3D
## The great round stone before the tomb.
##
## NOBODY IN THE GAME ROLLS THIS STONE AWAY. The child never opens the tomb, and
## opening it is never a job, a riddle, a price or a prize. In the Easter story
## (Matthew 28:1-10) an angel rolls it back. The calls below are for the scene
## that tells that story, and for the preview tool.
##
##   roll_away(seconds)   the whole movement, once
##   hold() / go_on()     stand still where it is, and carry on
##   seek(share)          show one moment of it, 0 closed to 1 open (a timeline
##                        may drive this instead of roll_away)
##   rest(open)           stand closed or open, at once
##   settle_back()        after an interruption: to the last place it rested
##   roll_shut(seconds)   the other way, once, for the burial on Good Friday
##                        (Joseph of Arimathea, Matthew 27:60)
##
## Where the stone stands comes only from `share`, never from adding up frames,
## so a slow tablet and a fast one show the same movement. It rolls without
## slipping: it turns by exactly the ground it has covered, over its radius.

signal phase_changed(phase: Phase)
signal opened ## it has come to rest beside the doorway
signal moved(share: float, uncovered: float) ## how much of the doorway is clear, 0 to 1

enum Phase { CLOSED, STIRRING, ROLLING, SETTLING, OPEN, CLOSING }

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const Tomb := preload("res://scripts/world/resurrection/rock_tomb.gd")

const RADIUS := 1.1
const THICK := 0.42
const TRAVEL := 2.36 # metres along the channel
const SECONDS := 9.5
# The movement, in shares of its whole time: it resists, gives a little, then
# goes; it slows, comes up against the end of the channel and rocks back.
const GIVES := 0.24
const ARRIVES := 0.86
const CREEP := 0.055
const OVER := 0.03

var phase := Phase.CLOSED
var share := 0.0
var rested_open := false # the state to come back to (see settle_back)
var still := false # Less motion

var wheel := Node3D.new()
var _seconds := SECONDS
var _running := false
var _shutting := false
var _shape := PackedVector2Array()
var _dust: CPUParticles3D
var _grains: CPUParticles3D


func build(cut: Callable) -> void:
	name = "RollingStone"
	position = Vector3(0, -Tomb.CHANNEL_DEEP, Tomb.CHANNEL_Z)
	add_child(wheel)
	Rock.show(wheel, cut.call("rolling_stone", _carve), "Stone")
	for i in 72:
		var a := TAU * i / 72.0
		_shape.append(Vector2(cos(a), sin(a)) * _rim(a))
	_dust = _puffs()
	_grains = _crumbs()
	set_process(false)
	_pose(0.0)


# --- For the story, and the preview tool ------------------------------------

func roll_away(seconds := SECONDS) -> void:
	if share >= 1.0:
		return
	if still:
		# Less motion: the same story in one quiet cut. Every phase is still
		# announced, in order, for whoever is listening.
		for step: Phase in [Phase.STIRRING, Phase.ROLLING, Phase.SETTLING]:
			_enter(step)
		seek(1.0)
		return
	_seconds = maxf(seconds, 1.0)
	_shutting = false
	_running = true
	set_process(true)


## Slowly down its channel until it stands before the doorway.
func roll_shut(seconds := SECONDS) -> void:
	if share <= 0.0:
		return
	if still:
		_enter(Phase.CLOSING)
		seek(0.0)
		return
	_seconds = maxf(seconds, 1.0)
	_shutting = true
	_running = true
	set_process(true)


func hold() -> void:
	_running = false
	set_process(false)
	_quiet()


func go_on() -> void:
	if share > 0.0 and share < 1.0:
		if _shutting:
			roll_shut(_seconds)
		else:
			roll_away(_seconds)


func seek(to: float) -> void:
	_shutting = false
	share = clampf(to, 0.0, 1.0)
	_pose(distance_at(share))
	if share >= 1.0:
		_running = false
		set_process(false)
		_quiet()
		rested_open = true
	elif share <= 0.0:
		_running = false
		set_process(false)
		_quiet()
		rested_open = false
	_enter(phase_at(share))


func rest(open: bool) -> void:
	hold()
	seek(1.0 if open else 0.0)


func settle_back() -> void:
	rest(rested_open)


## The end of whatever movement it is in, at once.
func finish() -> void:
	if _running:
		rest(not _shutting)


func is_moving() -> bool:
	return _running


# --- The movement -------------------------------------------------------------

static func phase_at(s: float) -> Phase:
	if s <= 0.0:
		return Phase.CLOSED
	if s < GIVES:
		return Phase.STIRRING
	if s < ARRIVES:
		return Phase.ROLLING
	return Phase.SETTLING if s < 1.0 else Phase.OPEN


## How far along its channel the stone has come, in metres.
static func distance_at(s: float) -> float:
	if s <= 0.0:
		return 0.0
	if s < GIVES:
		# Two small gives, each a little further, with a breath between them.
		var u := s / GIVES
		var first := smoothstep(0.0, 0.34, u) * (1.0 - smoothstep(0.34, 0.6, u) * 0.65)
		return CREEP * (0.45 * first + (1.0 - 0.45 * 0.35) * smoothstep(0.6, 1.0, u))
	if s < ARRIVES:
		# Slow to gather speed, for it is very heavy, and slow to lose it.
		var u := (s - GIVES) / (ARRIVES - GIVES)
		var eased := u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
		return lerpf(CREEP, TRAVEL + OVER, lerpf(eased, u * u * (3.0 - 2.0 * u), 0.55))
	var u := (s - ARRIVES) / (1.0 - ARRIVES)
	return TRAVEL + OVER * cos(u * TAU * 1.25) * pow(1.0 - u * u, 2.0)


## How much of the doorway stands clear when the stone is `metres` along.
static func uncovered_at(metres: float) -> float:
	return clampf((metres - RADIUS + Tomb.DOOR_HALF) / (Tomb.DOOR_HALF * 2.0), 0.0, 1.0)


func _process(delta: float) -> void:
	var step := minf(delta, 0.1) / _seconds
	if not _shutting:
		seek(share + step)
	elif share - step <= 0.0:
		seek(0.0)
	else:
		share -= step
		# One long push: it goes heavily, and comes up softly against the rock.
		var u := 1.0 - share
		_pose(TRAVEL * (1.0 - u * u * (3.0 - 2.0 * u)))
		_enter(Phase.CLOSING)


func _enter(next: Phase) -> void:
	if next == phase:
		return
	phase = next
	if _running and not still:
		_grains.emitting = phase in [Phase.STIRRING, Phase.ROLLING, Phase.CLOSING]
		_dust.emitting = phase in [Phase.ROLLING, Phase.SETTLING, Phase.CLOSING]
	phase_changed.emit(phase)
	if phase == Phase.OPEN:
		opened.emit()


func _quiet() -> void:
	_grains.emitting = false
	_dust.emitting = false


func _pose(metres: float) -> void:
	var turned := -metres / RADIUS
	# The rim is not quite round. The lowest point is what stands in the channel.
	var low := 0.0
	var s := sin(turned)
	var c := cos(turned)
	for p in _shape:
		low = minf(low, p.x * s + p.y * c)
	wheel.position = Vector3(metres, -low, 0)
	wheel.rotation = Vector3(0, 0, turned)
	_dust.position = Vector3(metres - 0.1, 0.1, 0.34)
	moved.emit(share, uncovered_at(metres))


# --- The stone itself -----------------------------------------------------------

static func _rim(a: float) -> float:
	return RADIUS * (1.0 + 0.010 * sin(2.0 * a + 0.7) + 0.008 * sin(3.0 * a + 2.1) + 0.005 * sin(7.0 * a))


static func _carve() -> ArrayMesh:
	var work := Rock.new(true)
	const SIDES := 40
	# From the middle of the back, over the rim, to the middle of the front.
	var profile := [[0.0, -0.45], [0.45, -0.47], [0.84, -0.42], [0.955, -0.30], [1.0, -0.08], [1.0, 0.10], [0.955, 0.30], [0.87, 0.40], [0.72, 0.43], [0.56, 0.455], [0.40, 0.465], [0.24, 0.47], [0.10, 0.475], [0.0, 0.475]]
	var rows: Array[PackedVector3Array] = []
	for j in profile.size():
		var row := PackedVector3Array()
		for i in SIDES + 1:
			var a := TAU * (i % SIDES) / SIDES
			var r := _rim(a) * float(profile[j][0])
			var chip := 0.0
			if j in [3, 6]: # knocks along the edges, always inwards
				chip = 0.12 * maxf(0.0, Rock.chance(i % SIDES / 2, j) - 0.55)
			var x := cos(a) * (r - chip)
			var y := sin(a) * (r - chip)
			var z: float = THICK * float(profile[j][1]) + (minf(1.0, r / 0.5) * (0.034 * Rock.grain(x * 1.7, y * 1.7, 2.0) + 0.010 * Rock.grain(x * 3.4, y * 3.4, 4.0)) if absf(profile[j][1]) > 0.35 else 0.0)
			row.append(Vector3(x, y, z))
		rows.append(row)
	work.skin(rows, func(p: Vector3, j: int, i: int) -> Color:
		var c := Rock.LIME.lerp(Rock.LIME_PALE, 0.5 + 0.4 * Rock.grain(p.x * 1.1, p.y * 1.1, 3.0))
		# Calm towards the middle, where all the lines run together.
		var plain := smoothstep(0.1, 0.6, Vector2(p.x, p.y).length() / RADIUS)
		c = Rock.LIME.lerp(Rock.LIME_PALE, 0.5).lerp(c, plain)
		c = c.lerp(Rock.LIME_WARM, plain * clampf(1.1 * Rock.grain(p.x * 0.8 + 4.0, p.y * 0.8, 1.0), 0.0, 0.55))
		c = c.lerp(Rock.LIME_SHADE, plain * clampf(0.9 * Rock.grain(p.x * 2.0, p.y * 2.0, 8.0) - 0.1, 0.0, 0.4))
		if j in [3, 6]:
			c = c.lightened(0.12) # worn pale along the edge
		return c.darkened(0.06 * Rock.chance(i % SIDES, j, 2) if j > 2 and j < 9 else 0.0), true)
	return work.mesh()


## A little dust that hugs the ground and is gone in a moment. One small pool of
## specks, made once and used every time.
func _puffs() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Dust"
	p.emitting = false
	p.amount = 16
	p.lifetime = 1.3
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.34, 0.03, 0.1)
	p.direction = Vector3(0, 1, 0.5)
	p.spread = 50.0
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_min = 0.08
	p.initial_velocity_max = 0.26
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var swell := Curve.new()
	swell.add_point(Vector2(0, 0.35))
	swell.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = swell
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	var soft := GradientTexture2D.new()
	soft.width = 32
	soft.height = 32
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color("f6ecd8")
	m.albedo_texture = soft
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this a speck that has not been let go yet shows as a dark spot.
	m.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.44)
	quad.material = m
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## A few crumbs of limestone from the lip of the recess.
func _crumbs() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Grains"
	p.emitting = false
	p.amount = 9
	p.lifetime = 0.72
	p.local_coords = false
	p.position = Vector3(0.6, 2.62, 0.12)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.1, 0.02, 0.05)
	p.direction = Vector3(0, -1, 0.2)
	p.spread = 12.0
	p.gravity = Vector3(0, -8.0, 0)
	p.initial_velocity_max = 0.25
	p.angular_velocity_max = 200.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var crumb := Rock.new()
	crumb.pebble(Vector3.ZERO, Vector3(0.026, 0.02, 0.024), 0.0, 4, Rock.LIME_PALE)
	p.mesh = crumb.mesh()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p
