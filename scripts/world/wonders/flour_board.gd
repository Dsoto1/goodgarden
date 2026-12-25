extends "res://scripts/world/wonders/drawing.gd"
## Autumn. The little table in Mr. Tobias's bakery is not needed while the
## harvest is baked on the big one, and it is white with flour. A finger
## draws in it, a tap leaves a small hand, and the brush smooths it over
## again. Now and then Mr. Tobias comes to look, and sometimes he sets his
## own big hand beside the child's.

const Visit := preload("res://scripts/world/wonders/baker_visit.gd")
const Tools := preload("res://scripts/world/work_props.gd")

const TABLE := Vector2(1.40, 0.90)
const HIGH := 0.60
const STAND := Vector3(0, 0, -0.80) # behind it, looking at the viewer
const SNUG := Vector3(0, 0, -0.66)
const VIEW := {"pitch": 47.0, "distance": 2.15, "yaw": 0.0}
const BOTH := {"pitch": 32.0, "distance": 2.55, "yaw": 18.0} # with Mr. Tobias beside the child
const FINGER := 0.021 # metres: half a line's width
const HAND := 0.20
const BIG_HAND := 0.29
const DOTS := 0.20 # this near to a line a tap means a dot
const DRAWN := Vector2(-0.17, 0.05) # what is there in the morning

const REST := Vector2(0.605, 0.0) # where the brush lies
const BRUSH := Vector2(0.038, 0.20) # half as wide, and half as long
const PAINT := Color("98342f")
const ROUND := 2.7 # seconds for one round over the table

const GRAINS := 14

static var _lap: Curve2D # the way round the table

var brush := Node3D.new()
## Where the brush is, and which way it lies.
var brush_at := REST
var brush_turn := 0.0
var visit := Visit.new()

var _table_at := Vector3.ZERO
var _baker: Wanderer
var _flour := MeshInstance3D.new()
var _right := false # which hand comes next
var _dots := false # this finger is near a line
var _printed := false # and has already left a hand
var _holds := false # or holds the brush
var _grip := Vector2.ZERO
var _goal := REST
var _wiped := REST
var _raised := 0.0
var _round := -1.0 # 0 to 1 while it goes round after a tap
var _from := REST
var _made := 0 # since Mr. Tobias last looked
var _rests := 0.0
var _asked := false
var _seen := 0 # how often he has come today
var _dust: MultiMeshInstance3D
var _dust_at := Vector2.ZERO
var _dust_age := 1.0
var _dust_wide := 0.1
var _heard := 0
var _drawn := 0.0
var _joy := 0.0
var _rest_until := 0
var _wide := false
var _whole := false # nothing in the picture steps aside for the child now


## The table stands there all year, part of the room. The flour comes with
## the harvest.
static func place(room: Region, at: Vector3, baker: Wanderer) -> void:
	for k in 3:
		# The sun draws faint stripes on a broad flat thing that casts its own
		# shadow. A board just under the top casts it instead.
		MeshKit.box(room, Vector3(TABLE.x, 0.05, TABLE.y / 3.0 - 0.004), at + Vector3(0, HIGH - 0.025, (k - 1) * TABLE.y / 3.0), "wood_light" if k == 1 else "wood").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshKit.box(room, Vector3(TABLE.x - 0.04, 0.02, TABLE.y - 0.04), at + Vector3(0, HIGH - 0.075, 0), "wood_dark")
	for x: float in [-1.0, 1.0]:
		MeshKit.box(room, Vector3(0.04, 0.09, TABLE.y - 0.22), at + Vector3(x * (TABLE.x / 2.0 - 0.10), HIGH - 0.095, 0), "wood_dark")
		for z: float in [-1.0, 1.0]:
			MeshKit.box(room, Vector3(0.085, HIGH - 0.05, 0.085), at + Vector3(x * (TABLE.x / 2.0 - 0.10), (HIGH - 0.05) / 2.0, z * (TABLE.y / 2.0 - 0.10)), "wood")
	for z: float in [-1.0, 1.0]:
		MeshKit.box(room, Vector3(TABLE.x - 0.22, 0.09, 0.04), at + Vector3(0, HIGH - 0.095, z * (TABLE.y / 2.0 - 0.10)), "wood_dark")
	MeshKit.solid(room, Vector3(TABLE.x, HIGH, TABLE.y), at + Vector3.UP * HIGH / 2.0)
	var board := new()
	board._baker = baker
	board.position = at
	room.add_child(board)


func _init() -> void:
	name = "FlourBoard"
	season = "Autumn"
	middle = Vector3.UP * HIGH
	across = 0.7
	snug = SNUG
	facing = PI
	if _lap == null:
		_lap = Curve2D.new()
		_lap.bake_interval = 0.03
		var side := Vector2(0.0, 0.16)
		var on := Vector2(0.18, 0.0)
		_lap.add_point(REST, -side, side)
		_lap.add_point(Vector2(0.40, 0.205), on, -on)
		_lap.add_point(Vector2(-0.40, 0.205), on, -on)
		_lap.add_point(Vector2(-REST.x, 0.0), side, -side)
		_lap.add_point(Vector2(-0.40, -0.205), -on, on)
		_lap.add_point(Vector2(0.40, -0.205), -on, on)
		_lap.add_point(REST, -side, side)


func _ready() -> void:
	sheet.name = "Sheet"
	sheet.basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	sheet.position = Vector3.UP * (HIGH + 0.003)
	add_child(sheet)
	var top := QuadMesh.new()
	top.size = TABLE - Vector2(0.02, 0.02)
	_flour.name = "Flour"
	_flour.mesh = top
	_flour.material_override = _powder()
	_flour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.add_child(_flour)
	brush.name = "Brush"
	sheet.add_child(brush)
	var bristles := _brush_model()
	_dust = Tools.particles(sheet, "flour", GRAINS)
	_dust.name = "Dust"
	_dust.hide()
	for part: GeometryInstance3D in [_flour, bristles, _dust]:
		part.add_to_group(DrawAhead.GROUP)
	_flour.add_to_group(DrawAhead.BY_LAMP)
	add_child(visit)
	visit.name = "Visit"
	visit.touched.connect(_his_hand)
	use = Plaything.new()
	use.prompt = "Draw in the flour"
	use.stand = STAND
	use.position = STAND + Vector3(0, 0, 0.3)
	add_child(use)
	use.set_shape(0.3, 0.9)
	use.tap_box(Vector3.UP * HIGH, Vector3(TABLE.x, 0.10, TABLE.y))
	use.beside = 0.8
	use.far = 0.8
	use.reach = use.beside
	Zone.create(self, Vector3(-0.4, 0.6, 0.2), Vector3(4.2, 3, 4.2)).player_entered.connect(stir)
	add_to_group(&"wonders")
	begin()


static func _powder() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flour.gdshader")
	m.set_shader_parameter("extent", TABLE - Vector2(0.02, 0.02))
	m.set_shader_parameter("pigment", load("res://assets/pigment.png"))
	return m


## A long back of wood, a round grip, and soft bristles.
func _brush_model() -> MeshInstance3D:
	var made := Trimmings.new()
	var long := BRUSH.y - 0.012
	made.box(Vector3(0, 0.068, 0), Vector3(0.050, 0.026, long * 2.0 - 0.03), PAINT)
	for end: float in [-1.0, 1.0]:
		made.ball(Vector3(0, 0.068, end * (long - 0.015)), 0.025, PAINT, Vector3(1, 0.52, 1), 0.0, Basis.IDENTITY, 10)
	made.stick(Vector3(0, 0.075, 0), Vector3(0, 0.105, 0), 0.019, Trimmings.WOOD, 0.8)
	made.ball(Vector3(0, 0.118, 0), 0.029, Trimmings.WOOD, Vector3(1, 0.8, 1), 0.0, Basis.IDENTITY, 10)
	for i in 17:
		for k in 3:
			var z := lerpf(-long + 0.012, long - 0.012, i / 16.0)
			var x := (k - 1) * 0.017
			made.stick(Vector3(x, 0.060, z), Vector3(x * 2.0, 0.002, z * 1.02), 0.0095, Color("c9ae7c") if (i + k) % 3 else Color("a98a5a"), 1.15, 0.0, 5)
	var mesh := made.finish(brush, "Bristles")
	mesh.rotation.x = PI / 2.0
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


# --- Each morning ---------------------------------------------------------------

## Snow outside makes no difference to it.
func at_home() -> bool:
	return Days.season() == season


func morning() -> void:
	super()
	if not visible:
		if slate:
			slate.queue_free()
			slate = null
			_flour.material_override.set_shader_parameter("marks", null)
		return
	if slate == null:
		slate = Slate.new((_flour.mesh as QuadMesh).size)
		add_child(slate)
		_flour.material_override.set_shader_parameter("marks", slate.get_texture())
	_strew()


## Fresh flour, and something small in it to begin with.
func _strew() -> void:
	slate.clear()
	brush_at = REST
	brush_turn = 0.0
	_goal = REST
	_round = -1.0
	_lay_brush()
	_made = 0
	_seen = 0
	var line := PackedVector2Array()
	match posmod(Days.current_day, 3):
		0: # a snail's house
			for i in 44:
				line.append(Vector2.from_angle(i * 0.36 + 0.4) * (0.012 + 0.0024 * i))
		1: # a heart
			for i in 40:
				var t := TAU * i / 39.0
				line.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * 0.0066)
		2: # a loaf with three cuts
			for i in 33:
				line.append(Vector2(0.135 * cos(TAU * i / 32.0), 0.085 * sin(TAU * i / 32.0)).rotated(0.12))
			for i in 3:
				var cut := Vector2(-0.062 + 0.062 * i, -0.004 + 0.008 * i)
				_draw_line(PackedVector2Array([cut + Vector2(-0.014, -0.034), cut, cut + Vector2(0.014, 0.034)]), DRAWN)
	_draw_line(line, DRAWN)
	slate.hand(DRAWN + Vector2(0.31, 0.01), -0.12, BIG_HAND)
	slate.marks = 0


func _draw_line(points: PackedVector2Array, at: Vector2) -> void:
	slate.begin(at + points[0], FINGER * 0.75)
	for p in points:
		slate.go_on(at + p)
	slate.finish()


# --- A finger in the flour ------------------------------------------------------

func look_closely() -> void:
	_wide = visit.is_there()
	var view := BOTH if _wide else VIEW
	# A little above the table, or the camera takes it for something in its way.
	var at := to_global(Vector3(-0.27, HIGH + 0.33, -0.42) if _wide else Vector3(0, HIGH + 0.06, -0.19))
	lean.over(at, view.pitch, view.distance, STAYS, {"yaw": view.yaw, "room_center": at})
	_keep_whole(lean.is_over())


## The game thins out what stands before the child. Here that would be Mr.
## Tobias's face, bent over the table. (The map does the same.)
func _keep_whole(on: bool) -> void:
	if on != _whole:
		_whole = on
		CameraRig.set_see_through(not on)


func _let_go() -> void:
	super()
	if not GameState.is_exploring():
		_keep_whole(false)


func _exit_tree() -> void:
	_keep_whole(false)


func arrived(at: Vector2) -> void:
	if at == Vector2.INF: # with a key: a hand wherever there is room, or the brush
		at = _free_place()
		if at == Vector2.INF:
			_push_brush()
			return
	elif _on_brush(at):
		_push_brush()
		return
	_print(at)


func pressed(at: Vector2) -> bool:
	_rests = 0.0
	_asked = false
	_printed = false
	_holds = _on_brush(at)
	if _holds:
		_round = -1.0
		_grip = at - brush_at
		_goal = brush_at
		_wiped = brush_at
		return true
	if absf(at.x) > TABLE.x / 2.0 + 0.03 or absf(at.y) > TABLE.y / 2.0 + 0.03:
		return false
	_dots = slate.has_near(at, DOTS, Slate.LINE)
	slate.begin(at, FINGER)
	_drawn = 0.0
	return true


func dragged(at: Vector2) -> void:
	_rests = 0.0
	if _holds:
		_goal = (at - _grip).clamp(-_ends(), _ends())
		return
	slate.go_on(at)
	_rustle(0.16)


func held(at: Vector2) -> void:
	if not _holds:
		_printed = true
		_print(at)


func lifted(at: Vector2, tapped: bool) -> void:
	_rests = 0.0
	if _holds:
		_holds = false
		if tapped:
			_push_brush()
		return
	slate.finish()
	_made += 1
	if tapped and not _printed:
		if _dots:
			AudioService.play("foot_grass")
		else:
			_print(at)


## One small hand, the left and the right by turns.
func _print(at: Vector2) -> void:
	_right = not _right
	slate.hand(at.clamp(-TABLE / 2.0, TABLE / 2.0), randf_range(-0.16, 0.16) + (-0.10 if _right else 0.10), HAND * randf_range(0.96, 1.04), _right)
	_puff(at, 0.10)
	AudioService.play("place")
	_made += 1
	_joy = 1.6


func _free_place() -> Vector2:
	var places: Array[Vector2] = []
	for x in 5:
		for y in 3:
			var at := Vector2(x * 0.22 - 0.44, y * 0.21 - 0.21)
			if not slate.has_near(at, 0.12):
				places.append(at)
	return Vector2.INF if places.is_empty() else places.pick_random()


## No sooner than it can be heard, a soft sound as something slides along.
func _rustle(seconds: float) -> void:
	if Time.get_ticks_msec() - _heard > seconds * 1000.0:
		_heard = Time.get_ticks_msec()
		AudioService.play("foot_grass")


# --- The brush ------------------------------------------------------------------

func _on_brush(at: Vector2) -> bool:
	var away := (at - brush_at).rotated(-brush_turn).abs()
	return away.x < BRUSH.x + 0.035 and away.y < BRUSH.y + 0.03


func _ends() -> Vector2:
	return Vector2(TABLE.x / 2.0 - 0.02, TABLE.y / 2.0 - 0.02)


## A tap sends it once round the table: over along the far side, back along the
## near one, and to its place again.
func _push_brush() -> void:
	_from = brush_at
	_round = 0.0
	_wiped = brush_at
	_made = 0
	AudioService.play("page")
	if still:
		_finish_round()


func _go_round(more: float) -> void:
	_round = minf(_round + more, 1.0)
	var far := (smoothstep(0.0, 1.0, _round) * 0.55 + _round * 0.45) * _lap.get_baked_length()
	var at := _lap.sample_baked(far)
	var way := _lap.sample_baked(far + 0.02) - _lap.sample_baked(far - 0.02)
	# Its broad side leans into the way it goes, as far as a wrist turns.
	_sweep(at + (_from - REST) * (1.0 - smoothstep(0.0, 0.6, far)), 0.4 * sin(2.0 * way.angle()))
	if _round >= 1.0:
		_round = -1.0
		_goal = brush_at


func _finish_round() -> void:
	while _round >= 0.0:
		_go_round(0.01)


## The brush goes on to `at`, and the flour is smooth behind it.
func _sweep(at: Vector2, turn: float) -> void:
	brush_at = at
	brush_turn = turn
	while _wiped.distance_to(brush_at) > 0.024:
		_wiped = _wiped.move_toward(brush_at, 0.024)
		slate.wipe(_wiped, brush_turn, BRUSH * Vector2(1.0, 1.06))


## In the hand it follows the finger, a little late, and turns its broad side
## to the way it goes.
func _follow(dt: float) -> void:
	var next := brush_at.lerp(_goal, 1.0 - exp(-dt * 22.0))
	var way := next - brush_at
	var turn := brush_turn
	if way.length() > 0.001:
		var aim := way.angle()
		aim -= PI * roundf((aim - brush_turn) / PI) # either side will do
		turn = lerp_angle(brush_turn, aim, minf(way.length() * 7.0, 0.35))
		_rustle(0.22)
	if way.length() > 0.012 and _dust_age > 0.3:
		_puff(next + way.normalized() * 0.05, 0.16)
	_sweep(next, turn)


## Lifted in a hurry, the finger is ahead of it: it still comes up to there.
func _on_its_way() -> bool:
	return _holds or _round < 0.0 and brush_at.distance_to(_goal) > 0.003


func _lay_brush() -> void:
	brush.position = Vector3(brush_at.x, brush_at.y, _raised)
	brush.rotation = Vector3(0, 0, brush_turn)


# --- Flour in the air -----------------------------------------------------------

func _puff(at: Vector2, wide: float) -> void:
	if still:
		return
	_dust_at = at
	_dust_wide = wide
	_dust_age = 0.0


func _fly() -> void:
	_dust.visible = _dust_age < 0.62
	if not _dust.visible:
		return
	for i in GRAINS:
		var t := clampf(_dust_age / (0.46 + 0.02 * (i % 6)), 0.0, 1.0)
		var out := Vector2.from_angle(i * 2.4) * _dust_wide * (0.55 + 0.75 * sqrt(t))
		var r := maxf(0.0001, sin(PI * pow(t, 0.6))) * (0.0048 + 0.0022 * (i % 4))
		_dust.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(_dust_at.x + out.x, _dust_at.y + out.y, 0.012 + 0.055 * t * (1.4 - t) * (1.0 + 0.3 * (i % 4)))))


# --- Mr. Tobias -----------------------------------------------------------------

## The child has made something and lets it be for a moment. The first time he
## is sure to come and look, later only now and then.
func _call_him() -> void:
	_asked = true
	if _made < 3 or not is_instance_valid(_baker) or visit.is_on():
		return
	if still:
		_he_was_here()
		return
	if _seen > 0 and randf() > 0.4:
		return
	_seen += 1
	_made = 0
	visit.come(_baker, position + Vector3(-0.60, 0, SNUG.z - 0.10), PI, to_global(Vector3(-0.1, HIGH, 0.05)), _his_place())


## Where there is room for his hand within his reach, or INF.
func _his_place() -> Vector3:
	if _seen > 1 and randf() < 0.35:
		return Vector3.INF
	for at: Vector2 in [Vector2(-0.47, 0.14), Vector2(-0.48, 0.05), Vector2(-0.38, 0.17)]:
		if not slate.has_near(at - Vector2(0, 0.04), 0.13):
			return sheet.to_global(Vector3(at.x, at.y, 0))
	return Vector3.INF


func _his_hand(where: Vector3) -> void:
	var at := sheet.to_local(where)
	slate.hand(Vector2(at.x, at.y), PI + randf_range(-0.12, 0.12), BIG_HAND)
	slate.marks -= 1
	if visit.is_on():
		_puff(Vector2(at.x, at.y), 0.15)
		AudioService.play("place")
		_joy = 2.0


## The child had gone before he came, or plays with Less motion: later his
## hand is simply there.
func _he_was_here() -> void:
	if _made < 3 or _seen > 0:
		return
	_seen += 1
	_made = 0
	var where := _his_place()
	if where != Vector3.INF:
		_his_hand(where)


# --- By itself ------------------------------------------------------------------

## A draught lifts a little of it, and the brush rocks.
func stir() -> void:
	if not at_home() or still or Time.get_ticks_msec() < _rest_until or not seen():
		return
	_rest_until = Time.get_ticks_msec() + 20000
	_puff(Vector2(0.28, -0.05), 0.13)
	set_process(true)


# --- Each step ------------------------------------------------------------------

func step(dt: float) -> void:
	super(dt)
	_rests += dt
	_dust_age += dt
	if _on_its_way():
		_follow(dt)
	elif _round >= 0.0:
		var before := brush_at
		_go_round(dt / ROUND)
		_rustle(0.34)
		if _dust_age > 0.4 and brush_at.distance_to(before) > 0.012:
			_puff(brush_at + before.direction_to(brush_at) * 0.05, 0.17)
	_raised = move_toward(_raised, 0.006 if _holds else 0.0, dt * 0.08)
	if not _asked and not drawing and _rests > 2.4 and not (still and lean.is_over()):
		_call_him()
	if not lean.is_over():
		_keep_whole(false)
	elif visit.is_there() != _wide and not drawing and _rests > 1.0:
		look_closely()
	if _joy > 0.0:
		_joy -= dt
		var who := child()
		if who:
			who.model.set_expression("joy" if _joy > 0.0 else "smile")


func pose() -> void:
	_lay_brush()
	_fly()
	var who := child()
	if who == null or _leaning <= 0.0:
		return
	# Bent over the edge, a hand on it at each side. The nearer one comes
	# along with the finger or the brush, as far as an arm reaches.
	var bent := smoothstep(0.0, 1.0, _leaning)
	var busy := drawing or _round >= 0.0
	var hand_at := _last if drawing else brush_at
	var looks := hand_at if busy else Vector2(0, -0.05)
	if visit.is_there():
		who.model.glance_at(visit.who.global_position + Vector3.UP * 1.45, 0.2)
	elif _joy > 0.0 and _rests > 0.35: # look what I made
		who.model.glance_at(who.camera.global_position, 0.2)
	else:
		who.model.glance_at(sheet.to_global(Vector3(looks.x, looks.y, 0)), 0.2)
	Work.lean(who.model, 0.17 * bent)
	for side: float in [-1.0, 1.0]:
		var rim := Vector3(side * 0.17, HIGH + 0.03, SNUG.z + TABLE.y / 2.0 - 0.05)
		if busy and signf(-hand_at.x + 0.001) == side:
			rim = Vector3(-hand_at.x, HIGH + 0.06, SNUG.z + hand_at.y)
		Work.reach(who.model, side > 0.0, rim, bent)


func asleep() -> bool:
	return super() and _round < 0.0 and not _on_its_way() and _dust_age > 0.7 and not visit.is_on() and (_asked or _made < 3) and _joy <= 0.0


func settle() -> void:
	super()
	_finish_round()
	visit.stop()
	_keep_whole(false)
	if slate:
		_he_was_here()
	_holds = false
	_goal = brush_at
	_asked = true
	_raised = 0.0
	_dust_age = 1.0
	if _dust:
		_dust.hide()
		_lay_brush()
	if _joy > 0.0:
		_joy = 0.0
		var who := child()
		if who:
			who.model.set_expression("smile")
