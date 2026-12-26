extends "res://scripts/world/wonders/drawing.gd"
## Winter. The stew simmers on the stove, it is cold outside, and the window
## at the back of the cottage has misted over. A finger wipes a line through
## the mist and the valley shows behind it: the bridge, the houses, and in the
## evening their lights. A finger that rests leaves a whole hand, and now and
## then a drop runs down. The mist comes back by itself after a while. On a
## place that is clear already a tap breathes on the glass.
##
## What shows there is the real valley, drawn once in one small picture as a
## finger touches the window, and again when its light has changed.

const Tools := preload("res://scripts/world/work_props.gd")
const Lanterns := preload("res://scripts/world/lane_lanterns.gd")
const WindowLight := preload("res://scripts/world/window_light.gd")
const B := BodyMesh.Bone

const FRAME := Vector3(1.25, 1.55, -2.88) # as in CottageRoom
const GLASS := Vector2(1.23, 1.01)
const SHOWS := Vector2(0.53, 0.49) # half of what the curtains leave free
const BAR := 0.17 # the two across, above and below the middle
const STAND := Vector3(-0.10, 0, 0.72)
const BY_TREE := Vector3(0.30, 0, 0.72) # Christmas: the little tree hides the left half
const CLOSER := Vector3(0, 0, -0.22)
const VIEW := {"pitch": 16.0, "distance": 2.35, "yaw": 0.0}
const VIEW_BY_TREE := {"pitch": 25.0, "distance": 2.35, "yaw": 25.0}
const WALL := Vector2(2.6, 0.06) # how high it is, and its face from the glass
const FINGER := 0.021
const DOT := 0.026
const HAND := 0.18
const PEEP := 0.09 # the round a child rubs clear at first

const RETURNS := 5.0 # seconds before the mist begins to come back
const RATE := 1.0 / 3.0
const SHARE := 0.02
const GONE := 112 # times: about 40 seconds

const SPAN := Vector2(1.31, 1.09) # metres of the window the picture fills
const PIXELS := Vector2i(528, 440)
const SOFT := Vector2i(36, 30)
const EYE := Vector3(1.7, 2.2, -6.7) # between the washing line and the river
const EYE_TURN := Vector3(2.0, -19.0, 0.0)
const EYE_FOV := 56.0
const AGAIN := 0.1 # how much the evening may go on before the picture is old

const DROPS := 3

## What lies behind the mist, and what the mist lets through of it. Only in winter.
var outside: SubViewport
var haze: SubViewport

var _eye: Camera3D
var _mist := MeshInstance3D.new()
var _veil := ShaderMaterial.new()
var _right := false
var _was_clear := false
var _printed := false
var _rests := 0.0
var _until := 0.0 # the next bit of mist
var _returned := 0
var _greeting := false # the morning's little drawing is still there
var _rub := -1.0 # 0 to 1 while a hand rubs a round clear
var _rub_at := Vector2.ZERO
var _breath := -1.0
var _breath_at := Vector2.ZERO
var _way := Vector2.ZERO # the last place of this line, the lowest,
var _low := Vector2.ZERO
var _long := 0.0 # and how long it is
var _tall := 0.0 # on tiptoe, 0 to 1
var _drops: Array[Dictionary] = []
var _trails := 0
var _beads: MultiMeshInstance3D
var _light := Vector3.INF # what the picture was made in
var _made := 0 # msec, when
var _shown := 0.0
var _heard := 0
var _rest_until := 0
var _sight: Camera3D # which sees no farther than need be now,
var _far := 0.0 # and how far it did


static func place(home: Region) -> void:
	var pane := new()
	pane.position = Vector3(FRAME.x, 0, FRAME.z + 0.10)
	home.add_child(pane)


func _init() -> void:
	name = "WindowPictures"
	season = "Winter"
	middle = Vector3.UP * FRAME.y
	across = 0.6


func _ready() -> void:
	sheet.name = "Sheet"
	sheet.position = Vector3.UP * FRAME.y
	add_child(sheet)
	var glass := QuadMesh.new()
	glass.size = GLASS + Vector2(0, 0.025) # and the edge of the pane, seen from above
	glass.center_offset = Vector3(0, 0.0125, 0)
	_mist.name = "Mist"
	_mist.mesh = glass
	_veil.shader = preload("res://shaders/window_mist.gdshader")
	_veil.set_shader_parameter("span", SPAN)
	_veil.set_shader_parameter("pigment", load("res://assets/pigment.png"))
	_mist.material_override = _veil
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.add_child(_mist)
	_beads = Tools.particles(sheet, "glass_blue", DROPS)
	_beads.name = "Drops"
	_beads.hide()
	for part: GeometryInstance3D in [_mist, _beads]:
		part.add_to_group(DrawAhead.GROUP)
	use = Plaything.new()
	use.prompt = "Draw on the misty window"
	use.position = Vector3(0.10, 0, 0.42) # between the two places to stand
	add_child(use)
	use.set_shape(0.3, 0.9)
	use.tap_box(sheet.position, Vector3(SHOWS.x * 2.0, SHOWS.y * 2.0, 0.10))
	use.beside = 0.75
	use.far = 0.75
	use.reach = use.beside
	use.landed.connect(_come)
	Zone.create(self, Vector3(-1.2, 1.0, 2.4), Vector3(6.8, 2.4, 4.6)).player_entered.connect(stir)
	begin()
	use.at_play = _at_the_glass


# --- Each morning ---------------------------------------------------------------

## Whenever it is cold: in Christmas Mode, too.
func at_home() -> bool:
	return Days.season() == season or Days.snow() > 0.0


func morning() -> void:
	super()
	use.stand = BY_TREE if Christmas.on() else STAND
	snug = use.stand + CLOSER
	if visible and slate == null:
		slate = Slate.new(GLASS)
		add_child(slate)
		_hang_picture()
		_veil.set_shader_parameter("marks", slate.get_texture())
		_veil.set_shader_parameter("beyond", outside.get_texture())
		_veil.set_shader_parameter("haze", haze.get_texture())
	elif slate and not visible:
		for picture: String in ["marks", "beyond", "haze"]:
			_veil.set_shader_parameter(picture, null)
		for view: SubViewport in [slate, outside, haze]:
			view.queue_free()
		slate = null
		outside = null
		haze = null
		_eye = null
	_light = Vector3.INF
	if slate:
		_veil.set_shader_parameter("snows", 1.0 if Days.snowing() and not still else 0.0)
		_greet()


## Somebody was up early, and has drawn something small.
func _greet() -> void:
	slate.clear()
	_greeting = true
	_trails = 0
	var at := Vector2(0.29, 0.0)
	var line := PackedVector2Array()
	match posmod(Days.current_day, 3):
		0: # a face
			for i in 33:
				line.append(Vector2.from_angle(TAU * i / 30.0 + 1.2) * 0.095)
			for side: float in [-1.0, 1.0]:
				_line(PackedVector2Array([Vector2(side * 0.034, 0.030), Vector2(side * 0.034, 0.020)]), at, FINGER * 0.7)
			var smile := PackedVector2Array()
			for i in 12:
				smile.append(Vector2.from_angle(PI + 0.55 + (PI - 1.1) * i / 11.0) * 0.052)
			_line(smile, at, FINGER * 0.62)
		1: # a heart
			for i in 41:
				var t := TAU * i / 40.0
				line.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t) + 2.0) * 0.0062)
		2: # a star of three lines
			for i in 3:
				var arm := Vector2.from_angle(PI / 2.0 + PI * i / 3.0) * 0.1
				_line(PackedVector2Array([-arm, Vector2.ZERO, arm]), at, FINGER * 0.7)
	if not line.is_empty():
		_line(line, at, FINGER * 0.7)
	slate.marks = 0


func _line(points: PackedVector2Array, at: Vector2, thick: float) -> void:
	slate.begin(at + points[0], thick)
	for p in points:
		slate.go_on(at + p)
	slate.finish()


# --- The valley outside ---------------------------------------------------------

func _hang_picture() -> void:
	outside = SubViewport.new()
	outside.name = "Outside"
	outside.size = PIXELS * 2 / 3 if Quality.tier() == "low" else PIXELS
	outside.render_target_update_mode = SubViewport.UPDATE_DISABLED
	outside.gui_disable_input = true
	outside.positional_shadow_atlas_size = 0
	add_child(outside)
	_eye = Camera3D.new()
	_eye.fov = EYE_FOV
	_eye.near = 0.3
	_eye.far = 220.0
	outside.add_child(_eye)
	_eye.global_transform = get_parent_node_3d().global_transform * Transform3D(Basis.from_euler(EYE_TURN * PI / 180.0), EYE)
	haze = SubViewport.new()
	haze.name = "Haze"
	haze.size = SOFT
	haze.disable_3d = true
	haze.gui_disable_input = true
	haze.render_target_update_mode = SubViewport.UPDATE_ONCE # its program is built now, not at the first touch
	var all := ColorRect.new()
	all.size = SOFT
	var soften := ShaderMaterial.new()
	soften.shader = preload("res://shaders/window_haze.gdshader")
	soften.set_shader_parameter("valley", outside.get_texture())
	all.material = soften
	haze.add_child(all)
	add_child(haze)
	# The lanterns on the way to the village shine through the mist, too.
	var lamps := []
	for lamp: Array in Lanterns.lights():
		var where := _eye.unproject_position(lamp[0]) / Vector2(outside.size)
		if not _eye.is_position_behind(lamp[0]) and Rect2(0, 0, 1, 1).grow(0.1).has_point(where):
			lamps.append(Vector4(where.x, where.y, 1.7 / _eye.global_position.distance_to(lamp[0]), WindowLight.way_from_home(lamp[0])))
	lamps.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z > b.z)
	while lamps.size() < 5:
		lamps.append(Vector4.ZERO)
	_veil.set_shader_parameter("lights", lamps.slice(0, 5))


## A finger has come down on the window. Nothing moves on the screen yet, so
## nobody sees that this one frame takes longer.
func _come() -> void:
	_look_out(not lean.is_over() and Time.get_ticks_msec() - _made > 15000)


## Has the picture made, if there is none in this light.
func _look_out(anew := false) -> void:
	var world := get_tree().get_first_node_in_group("world") as World
	if outside == null or world == null or world.environment == null:
		return
	var light := Vector3(world.evening, world.night, world.lamps)
	if not anew and _light.distance_to(light) < AGAIN:
		return
	_light = light
	_made = Time.get_ticks_msec()
	var screen := get_viewport()
	outside.msaa_3d = mini(screen.msaa_3d, Viewport.MSAA_2X)
	outside.mesh_lod_threshold = screen.mesh_lod_threshold
	if screen.get_camera_3d():
		_eye.cull_mask = screen.get_camera_3d().cull_mask
	# The room's own picture gives it the last touch of colour. Neutral, and not
	# off: without it each material out there would need a program of its own,
	# and the first look out of the window would stop the game to build them.
	var air: Environment = world.environment.duplicate()
	air.adjustment_brightness = 1.0
	air.adjustment_contrast = 1.0
	air.adjustment_saturation = 1.0
	_eye.environment = air
	outside.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not RenderingServer.frame_post_draw.is_connected(_soften):
		RenderingServer.frame_post_draw.connect(_soften, CONNECT_ONE_SHOT)


func _soften() -> void:
	if haze:
		haze.render_target_update_mode = SubViewport.UPDATE_ONCE
		outside.msaa_3d = Viewport.MSAA_DISABLED # the picture stays, what it was made with goes


## While the wall fills the whole picture nobody sees what is behind it. Then the
## view reaches only as far as the sun's shadows, and all the village beyond need
## not be drawn: more than the cottage and everything in it.
func _look_no_farther(short: bool) -> void:
	var camera := get_viewport().get_camera_3d() if short else null
	short = camera != null and _is_all_wall(camera)
	if short == is_instance_valid(_sight):
		return
	if short:
		var world := get_tree().get_first_node_in_group("world") as World
		_sight = camera
		_far = camera.far
		camera.far = clampf(world.sun.directional_shadow_max_distance, 12.0, _far)
	else:
		_sight.far = _far
		_sight = null


## Whether the upper corners of the picture show the wall, and nothing over it.
func _is_all_wall(camera: Camera3D) -> bool:
	var wall := Plane(global_basis.z.normalized(), to_global(Vector3(0, 0, -WALL.y)))
	for x: float in [0.0, get_viewport().get_visible_rect().size.x]:
		var corner := Vector2(x, 0)
		var hit: Variant = wall.intersects_ray(camera.project_ray_origin(corner), camera.project_ray_normal(corner))
		if hit == null or to_local(hit).y > WALL.x:
			return false
	return true


func _exit_tree() -> void:
	super()
	_look_no_farther(false)


# --- A finger on the glass ------------------------------------------------------

## While the child is here a finger on the window means the window. At Christmas
## the little tree is in front of it, and a finger on that still rings its bells.
func _at_the_glass() -> bool:
	return lean.is_over() and not (Christmas.on() and _on_tree())


func _on_tree() -> bool:
	var who := child()
	if who == null or not who._pointer_held:
		return false
	var foot := get_parent_node_3d().to_global(ChristmasHome.TREE)
	var eye := who.camera.project_ray_origin(who._press_at)
	var facing_us := Vector3(eye.x - foot.x, 0, eye.z - foot.z).normalized()
	var hit: Variant = Plane(facing_us, foot).intersects_ray(eye, who.camera.project_ray_normal(who._press_at))
	if hit == null:
		return false
	var at: Vector3 = hit - foot
	var narrower := 1.0 - at.y / (ChristmasHome.TREE_HEIGHT + 0.3)
	return at.y > 0.0 and Vector2(at.x, at.z).length() < ChristmasHome.TREE_REACH * narrower + 0.03


func look_closely() -> void:
	var view := VIEW_BY_TREE if Christmas.on() else VIEW
	var at := to_global(Vector3(-0.02, FRAME.y - 0.13, 0.06))
	lean.over(at, view.pitch, view.distance, STAYS, {"yaw": view.yaw, "room_center": at})


func arrived(at: Vector2) -> void:
	_look_out()
	if at == Vector2.INF: # with a key: the middle of one of the panes
		at = Vector2([-0.29, 0.29].pick_random(), [-0.34, 0.0, 0.34].pick_random())
	_rub_at = _in_pane(at, PEEP * 1.2)
	_rub = 0.0
	_begin(_rub_at, FINGER * 1.6)
	if still:
		_rub_on(1.0)


## The place nearest to `at` where a round of this size fits between the bars.
func _in_pane(at: Vector2, size: float) -> Vector2:
	var side := 1.0 if at.x >= 0.0 else -1.0
	return Vector2(side * clampf(absf(at.x), 0.03 + size, SHOWS.x - size * 0.6), clampf(at.y, _foot(at.y) + size, _head(at.y) - size))


## The lower and the upper edge of the pane at this height.
func _foot(y: float) -> float:
	return BAR + 0.025 if y > BAR else (-BAR + 0.025 if y > -BAR else -SHOWS.y)


func _head(y: float) -> float:
	return SHOWS.y if y > BAR else (BAR - 0.025 if y > -BAR else -BAR - 0.025)


## A hand rubs a small round clear, to look out.
func _rub_on(more: float) -> void:
	var from := _rub
	_rub = minf(_rub + more, 1.0)
	var parts := maxi(1, ceili((_rub - from) * 60.0))
	for k in range(1, parts + 1):
		var u := lerpf(from, _rub, float(k) / parts)
		slate.go_on(_rub_at + Vector2.from_angle(u * TAU * 2.6) * (PEEP - FINGER) * sqrt(u))
	_rustle(0.2)
	if _rub >= 1.0:
		_rub = -1.0
		slate.finish()


func _begin(at: Vector2, thick: float) -> void:
	_rests = 0.0
	_returned = 0
	_greeting = false
	slate.begin(at, thick)


func pressed(at: Vector2) -> bool:
	if absf(at.x) > SHOWS.x or absf(at.y) > SHOWS.y:
		return false
	if _rub >= 0.0:
		_rub_on(1.0)
	_was_clear = slate.has_near(at, 0.035)
	_printed = false
	_way = at
	_low = at
	_long = 0.0
	_begin(at, FINGER)
	return true


func dragged(at: Vector2) -> void:
	_rests = 0.0
	_long += at.distance_to(_way)
	_way = at
	if at.y < _low.y:
		_low = at
	slate.go_on(at)
	_rustle(0.22)


func held(at: Vector2) -> void:
	_printed = true
	_right = not _right
	slate.hand(at, randf_range(-0.14, 0.14) + (-0.10 if _right else 0.10), HAND, _right)
	AudioService.play("foot_grass")


func lifted(at: Vector2, tapped: bool) -> void:
	_rests = 0.0
	slate.finish()
	if not tapped:
		if _long > 0.12 and randf() < 0.5:
			_drip(_low, randf_range(0.10, 0.34), randf_range(0.5, 1.2))
	elif not _printed:
		if _was_clear:
			_breathe(at)
		else:
			slate.begin(at, DOT)
			slate.finish()
			AudioService.play("foot_grass")


## A cloud of breath on the glass, and there is a new place to draw on.
func _breathe(at: Vector2) -> void:
	_breath = 0.0
	_breath_at = at
	AudioService.play("page")
	if still:
		_cloud(1.0)


func _cloud(more: float) -> void:
	_breath = minf(_breath + more, 1.0)
	slate.wipe(_breath_at, 0.0, Vector2.ONE * lerpf(0.05, 0.125, sqrt(_breath)), 1.0 if more >= 1.0 else 0.17)
	if _breath >= 1.0:
		_breath = -1.0


func _rustle(seconds: float) -> void:
	if Time.get_ticks_msec() - _heard > seconds * 1000.0:
		_heard = Time.get_ticks_msec()
		AudioService.play("foot_grass")


# --- Drops ----------------------------------------------------------------------

## A drop gathers at `at`, waits, and runs down for a while, at most to the foot
## of its pane.
func _drip(at: Vector2, long: float, waits: float) -> void:
	var ends := maxf(at.y - long, _foot(at.y))
	if still or _drops.size() >= DROPS or at.y - ends < 0.06:
		return
	_drops.append({"at": at, "ends": ends, "waits": waits, "t": randf() * 9.0, "x": at.x, "r": randf_range(0.0065, 0.009)})
	_rests = minf(_rests, RETURNS)
	set_process(true)


func _run_down(dt: float) -> void:
	for k in range(_drops.size() - 1, -1, -1):
		var drop := _drops[k]
		drop.t += dt
		if drop.waits > 0.0:
			drop.waits -= dt
			continue
		# It hangs on, and lets go, and hangs on.
		var pace := 0.03 + 0.17 * pow(0.5 + 0.5 * sin(drop.t * 3.1), 2.0)
		drop.at = Vector2(drop.x + 0.004 * sin(drop.at.y * 47.0), drop.at.y - pace * dt)
		slate.trickle(drop.at, drop.r * 0.9)
		_returned = 0
		if drop.at.y <= drop.ends:
			_drops.remove_at(k)


## By itself, when somebody comes in or has an idle moment.
func stir() -> void:
	if not at_home() or still or slate == null or Time.get_ticks_msec() < _rest_until or not seen():
		return
	_rest_until = Time.get_ticks_msec() + 20000
	if _greeting: # its trail stays as long as the little drawing
		_trails += 1
		if _trails > 3:
			return
	else:
		slate.marks += 1
		_rests = 0.0
	_drip(Vector2([-0.42, -0.31, -0.18, 0.11, 0.46].pick_random(), randf_range(0.02, 0.12) + [0.0, 0.34].pick_random()), 0.4, 0.4)


# --- Each step ------------------------------------------------------------------

func step(dt: float) -> void:
	super(dt)
	_rests += dt
	if _rub >= 0.0:
		_rub_on(dt / 1.1)
	if _breath >= 0.0:
		_cloud(dt / 0.55)
	if not _drops.is_empty():
		_run_down(dt)
	if slate.marks > 0 and not drawing and _rests > RETURNS:
		_until -= dt
		if _until <= 0.0:
			_until = RATE
			slate.fade(SHARE)
			_returned += 1
			if _returned > GONE:
				slate.clear()
	_shown = _looks_out() if still else move_toward(_shown, _looks_out(), dt / 0.7)
	var high := clampf((_busy_at().y + 0.34) / 0.45, 0.0, 1.0) if _busy() else 0.0
	_tall = move_toward(_tall, high * _leaning, dt * 3.0)
	if lean.is_over() and not drawing and _rests > 1.0 and Time.get_ticks_msec() - _made > 6000:
		_look_out()


## 1 while there is somebody to see it, or something wiped clear.
func _looks_out() -> float:
	return 1.0 if _light != Vector3.INF and (lean.is_over() or slate.marks > 0) else 0.0


func _busy() -> bool:
	return drawing or _rub >= 0.0


func _busy_at() -> Vector2:
	return _last if drawing else (_rub_at if _rub >= 0.0 else Vector2(0.04, -0.12))


func pose() -> void:
	_look_no_farther(lean.is_over())
	_veil.set_shader_parameter("seen", _shown)
	_beads.visible = not _drops.is_empty()
	for k in DROPS:
		var small := Transform3D(Basis.from_scale(Vector3.ONE * 0.00001), Vector3.ZERO)
		if k < _drops.size():
			var drop := _drops[k]
			var r: float = drop.r * (1.25 if drop.waits <= 0.0 else 1.25 - 0.8 * clampf(drop.waits, 0.0, 1.0))
			small = Transform3D(Basis.from_scale(Vector3(r, r * 1.25, r * 0.6)), Vector3(drop.at.x, drop.at.y, 0.001))
		_beads.multimesh.set_instance_transform(k, small)
	var who := child()
	if who == null or _leaning <= 0.0:
		return
	var up := smoothstep(0.0, 1.0, _leaning)
	var at := _busy_at()
	who.model.glance_at(_on_glass(at), 0.2)
	# On tiptoe for what is high.
	var sk := who.model._skeleton
	var rise := 0.05 * smoothstep(0.0, 1.0, _tall)
	sk.set_bone_pose_position(B.HIPS, sk.get_bone_pose_position(B.HIPS) + Vector3.UP * rise / who.model._height)
	for foot: int in [B.L_FOOT, B.R_FOOT]:
		who.model._pose(foot, Vector3(-asin(rise / 0.11), 0, 0))
	# One hand on the glass, the other on the sill.
	var side := signf(at.x - snug.x + 0.02)
	for one: float in [-1.0, 1.0]:
		var to := to_global(Vector3(snug.x + one * 0.16, 1.0, 0.16))
		if _busy() and one == side:
			to = _on_glass(at)
		Work.reach(who.model, one > 0.0, who.to_local(to), up)


## A place on the glass, in the world.
func _on_glass(at: Vector2) -> Vector3:
	return sheet.to_global(Vector3(at.x, at.y, 0.02))


func asleep() -> bool:
	return super() and slate.marks == 0 and _rub < 0.0 and _breath < 0.0 and _drops.is_empty() and _tall <= 0.0 and _shown == _looks_out()


func settle() -> void:
	super()
	_look_no_farther(false)
	_rub = -1.0
	_breath = -1.0
	_tall = 0.0
	_shown = 0.0
	_drops.clear()
	_veil.set_shader_parameter("seen", 0.0)
	if _beads:
		_beads.hide()
	if slate and slate.marks > 0:
		slate.clear() # it has misted over again meanwhile
		_returned = 0
