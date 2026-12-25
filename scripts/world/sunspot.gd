extends Node3D
## A pawful of sunlight (docs/design/CURIOSITY_AT_HOME.md). A drop of amber
## hangs from the curtain by the bed, and the sun through it lies on the rug
## as a warm spot. A tap sets the drop swinging and the light slips away over
## the rug. If the family's own cat is in the room it can't leave that alone
## (SunspotKitten); if not, the light plays by itself. In the rain a drop runs
## down the window instead, and in the evening the amber catches the lamp.
##
## Nothing here is a job: it keeps no score and no place in the garden's
## memory. It sleeps until it is touched, and whenever the child is elsewhere.

const Kitten := preload("res://scripts/world/sunspot_kitten.gd")
const PROMPT := "Swing the sun catcher"
const GROUP := &"sunspot"

## Where it hangs, in the home's own space: from a hook on the near tieback,
## clear of the curtain, with bare boards behind it as the child sees it and
## not the bed.
const TIEBACK := Vector3(-3.62, 1.41, -0.2)
const HOOK := Vector3(-3.4, 1.44, -0.03)
const CORD := 0.15
const DROP := 0.155 # metres across its middle, near enough
const HEART := 0.18 # from the end of the cord to the middle of the drop
const PANE := Vector3(-3.73, 1.93, -1.2) # where a raindrop starts, seen between the curtains
const SILL := 1.05

## Places for the light, all on the blue of the rug, a step from the letter.
const REST := Vector3(-1.5, 0, 0.55)
const SPOTS: Array[Vector3] = [REST, Vector3(-0.97, 0, 0.76), Vector3(-1.32, 0, 1.03), Vector3(-1.82, 0, 0.84), Vector3(-0.42, 0, 0.8)]
const BLUE := Vector3(-0.94, 0, 0.83) # the middle of the rug
const LYING := 0.135 # just over the rug
const ACROSS := Vector2(0.9, 0.6)
const FROM_CHILD := 0.65
const ROOM := AABB(Vector3(-3.7, -0.3, -2.8), Vector3(7.4, 1.6, 5.55))

const SWING := 6.4 # how fast it swings
const LAG := 13.0 # and how eagerly the drop follows its cord
const SLIP := 0.6 # seconds from one place to the next
const WATCH := 1.5 # seconds, for a sunset that is about to begin

var home: Node3D
var use: Interactable
var kitten: Kitten
var touches := 0 # today
var at_home := false

var _world: World
var _cord := Node3D.new()
var _drop := Node3D.new()
var _amber: ShaderMaterial
var _pool := Node3D.new()
var _facets := MeshInstance3D.new()
var _shine := StandardMaterial3D.new()
var _strand: MultiMeshInstance3D
var _bead: MeshInstance3D
var _trail: MeshInstance3D
var _star: MeshInstance3D

var _lean := 0.0 # the cord, radians towards the room
var _leaning := 0.0
var _tilt := 0.0 # the drop, a little behind its cord
var _tilting := 0.0
var _twist := 0.0
var _twisting := 0.0

var _place := REST # where the light lies, or is going
var _left := REST # where it came from
var _bow := Vector3.ZERO # how far its way curves
var _going := 1.0 # how far along it is
var _pace := SLIP
var _bright := 0.0
var _held := 0.0 # under a paw
var _hold := 0.0
var _dance: Array[Vector3] = [] # where it goes on to by itself
var _dance_in := 0.0
var _slide := -1.0 # seconds since a raindrop started down the pane
var _glint := -1.0 # seconds since the amber caught the light
var _dusk_watch := 0.0 # seconds it still looks out for the sun going down


func build(of: Node3D, cat: Wanderer) -> void:
	StaticBatch.mark_live(self)
	home = of
	_world = home.get_parent() as World
	kitten = Kitten.new(self, cat)
	# The hook is part of the room.
	var arm := HOOK - TIEBACK
	MeshKit.cylinder(home, 0.014, 0.018, arm.length(), TIEBACK + arm / 2.0, "gold", 6).basis = Trimmings.along(arm)
	MeshKit.sphere(home, 0.03, HOOK, "gold", Vector3.ONE, 7, 4)
	_hang()
	_lay_light()
	_make_answers()
	var touch_me := SunCatcher.new()
	touch_me.name = "SunCatcher"
	touch_me.prompt = PROMPT
	touch_me.icon = "sun"
	touch_me.action = touch
	touch_me.position = Vector3(-3.3, 0, 0.0)
	touch_me.reach = 0.8
	touch_me.from_afar = false # the light on the rug is all the invitation it needs
	home.add_child(touch_me)
	touch_me.set_shape(0.05, 1.5)
	touch_me.round_thing(_heart(), Vector2(0.34, 0.46))
	use = touch_me
	_sew_ahead()
	leave() # until the child is in the room


## One can set it swinging from anywhere in the room: no walk to the window
## first, and no waiting for the answer.
class SunCatcher:
	extends Interactable

	func approach_point(from: Vector3) -> Vector3:
		return from

	## A finger that lands a thumb's breadth away means it too
	## (Interaction.TAP_SLACK), sooner on the side of the bare wall than on the
	## side of the bed. Any farther, the bed is the bed and the floor the floor.
	func patches(camera: Camera3D) -> Array[Rect2]:
		var found := super(camera)
		if not found.is_empty():
			var tall := camera.get_viewport().get_visible_rect().size.y
			found[0] = Rect2(found[0].get_center() + Vector2(-0.012, 0.012) * tall, Vector2.ZERO)
		return found


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("mood_listeners")
	Days.day_started.connect(_on_day)
	GameState.mode_changed.connect(_on_mode)
	Settings.changed.connect(_on_setting)
	WorldState.fact_changed.connect(_on_fact)


# --- The room ------------------------------------------------------------------

func come_in() -> void:
	if at_home:
		return
	at_home = true
	use.enabled = true
	_dusk_watch = WATCH
	_show(true)
	_sew_ahead()
	_bright = _sunshine()
	_breeze()


## Out of the room: everything as it was, and asleep.
func leave() -> void:
	at_home = false
	if use:
		use.enabled = false
	kitten.stop()
	_quiet()
	_show(false)
	kitten.go_too()


func _on_day(_day: int) -> void:
	touches = 0
	kitten.drop()
	_quiet()
	if at_home:
		_dusk_watch = WATCH
		_bright = _sunshine()
		_breeze()


## A menu, a letter or a talk ends the game: the cat goes about its morning.
func _on_mode(_mode: int) -> void:
	if not GameState.is_exploring():
		_dance.clear()
		kitten.stop()
	elif at_home:
		_sew_ahead()


## The cat's coat is sewn to its joints before anybody waits for it: when the
## garden opens, and after a new coat or collar. Otherwise this costs nothing.
func _sew_ahead() -> void:
	Kitten.Joints.jointed(Pets.look("cat"))


func _on_setting(key: String) -> void:
	if key == "reduced_motion":
		kitten.stop()
		_quiet()
	wake() # the cat in its basket may have a ribbon now


## The sun goes down when the day's work is done (World.begin_evening).
func begin_evening() -> void:
	_dusk_watch = WATCH
	wake()


func _on_fact(key: String, _value: Variant) -> void:
	if key == "valley.free_evening_day":
		begin_evening()
	elif key.begins_with("pets.") or key == "home.cat_in_day":
		wake() # another coat, a walk or a drink for the cat in its basket


func wake() -> void:
	set_process(true)


## The cat wakes in its basket (PetFollower's morning).
func wake_cat(cat: Wanderer) -> void:
	kitten.wake_up(cat)


## A breath of air as the child wakes or comes in: the drop turns a little and
## its light with it.
func _breeze() -> void:
	if not Settings.get_value("reduced_motion"):
		_leaning = 0.9
		_twisting = 1.8
	wake()


func _show(on: bool) -> void:
	for part: Node3D in [_cord, _pool, _strand]:
		part.visible = on
	for part: Node3D in [_bead, _trail, _star]:
		part.visible = false


## Back in its first place, hanging still.
func _quiet() -> void:
	_lean = 0.0
	_leaning = 0.0
	_tilt = 0.0
	_tilting = 0.0
	_twist = 0.0
	_twisting = 0.0
	_place = REST
	_left = REST
	_going = 1.0
	_held = 0.0
	_hold = 0.0
	_dance.clear()
	_slide = -1.0
	_glint = -1.0
	_draw()


# --- A tap ---------------------------------------------------------------------

func touch() -> void:
	touches += 1
	var way := 1.0 if touches % 2 else -1.0
	var calm: bool = Settings.get_value("reduced_motion")
	_dance.clear()
	if not calm:
		_leaning += 4.1 * way
		_twisting += 7.5 * way
	var sunny := _sunshine() > 0.3
	var dusk := _dusk() > 0.35
	if sunny:
		ToyPiano.play_note(get_tree(), 79 if way > 0.0 else 76, "bells")
		send_light(_elsewhere(way), way * 0.14)
		if calm:
			_glint = 0.0
	else:
		if Days.raining():
			ToyPiano.play_at(use, "plop", 3.0)
			_slide = 0.0
		if dusk or not Days.raining():
			ToyPiano.play_note(get_tree(), 72 if way > 0.0 else 76, "bells")
			_glint = 0.0
	if not kitten.notice(sunny) and sunny and not calm:
		_play_alone(way)
	wake()


## Two more hops over the rug, and home again.
func _play_alone(way: float) -> void:
	_dance_in = 0.95
	_dance = [_elsewhere(-way, _place), REST]
	if _dance[0].is_equal_approx(REST):
		_dance.remove_at(0)


## Sends the light to a place on the rug, along a gentle curve.
func send_light(to: Vector3, curve := 0.0, seconds := SLIP) -> void:
	_left = _lies()
	_place = to
	_pace = seconds
	_hold = 0.0
	var way := to - _left
	_bow = Vector3(-way.z, 0, way.x).normalized() * curve
	_going = 1.0 if Settings.get_value("reduced_motion") else 0.0
	if _going == 1.0:
		_bright = 0.0 # comes up where it is now
	wake()


## Another place for it on the side `way` points to, clear of the child's feet:
## as far as a good leap, or `near`, for a paw to reach.
func _elsewhere(way: float, from := _place, near := false) -> Vector3:
	var best := from
	var most := -INF
	for spot in SPOTS:
		var far := spot.distance_to(from)
		if far < 0.3:
			continue
		var score := -absf(far - (0.5 if near else 0.85))
		if (spot.x - from.x) * way < 0.0:
			score -= 1.0
		score -= 4.0 * maxf(0.0, FROM_CHILD - _from_child(spot))
		if score > most:
			most = score
			best = spot
	return best


func _from_child(spot: Vector3) -> float:
	var child := get_tree().get_first_node_in_group("player") as Node3D
	if child == null:
		return INF
	var at := home.to_local(child.global_position)
	return Vector2(at.x - spot.x, at.z - spot.z).length()


# --- What the cat asks ---------------------------------------------------------

## Where the light is on its way to, and where it is now, in the world.
func light_goal() -> Vector3:
	return home.to_global(_place + Vector3.UP * LYING)


func light_now() -> Vector3:
	return home.to_global(_lies() + Vector3.UP * LYING)


## Whether there is light on the rug to chase.
func is_shining() -> bool:
	return at_home and _sunshine() > 0.3


## What to look at when there isn't: a raindrop on its way down, or the amber.
func sight() -> Vector3:
	return _bead.global_position if _bead.visible else home.to_global(_heart())


## Under both paws, or let go.
func press(on: bool) -> void:
	_hold = 1.0 if on else 0.0
	wake()


## Out from under a paw. Returns where it went.
func slip_out(from_side: Vector3) -> Vector3:
	var side := home.global_basis.inverse() * from_side
	var best := _place
	var most := -INF
	for spot in SPOTS:
		var way := spot - _place
		if way.length() < 0.3 or way.length() > 1.2:
			continue
		var score := way.normalized().dot(side.normalized()) + spot.z * 0.35 # towards the child's side
		score -= 4.0 * maxf(0.0, FROM_CHILD - _from_child(spot))
		if score > most:
			most = score
			best = spot
	send_light(best, 0.1, 0.7)
	return light_goal()


## Hops aside from a dab, without leaving the blue.
func nudge(by: Vector3) -> void:
	var to := _place + home.global_basis.inverse() * by - BLUE
	var out := Vector2(to.x / 0.92, to.z / 0.5).limit_length(1.0)
	send_light(BLUE + Vector3(out.x * 0.92, 0, out.y * 0.5), 0.05, 0.22)


func in_room(at: Vector3) -> bool:
	return ROOM.has_point(home.to_local(at))


# --- Each frame, while something moves -------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_sway(delta)
	_travel(delta)
	kitten.step(delta)
	if _slide >= 0.0:
		_slide += delta
	if _glint >= 0.0:
		_glint += delta
	_draw()
	if _at_rest():
		set_process(false)


func _sway(delta: float) -> void:
	for i in 2:
		var part := delta / 2.0
		var pull := -SWING * SWING * sin(_lean) - 1.25 * _leaning
		if _lean < -0.16: # the curtain is soft
			pull += (-0.16 - _lean) * 150.0 - _leaning * 5.0
		_leaning += pull * part
		_lean += _leaning * part
		_tilting += ((_lean + _leaning * 0.07 - _tilt) * LAG * LAG - _tilting * 5.5) * part
		_tilt += _tilting * part
		_twisting += (-9.0 * _twist - 1.1 * _twisting) * part
		_twist += _twisting * part


func _travel(delta: float) -> void:
	_going = minf(1.0, _going + delta / _pace)
	_held = move_toward(_held, _hold, delta * 9.0)
	_bright = move_toward(_bright, _sunshine(), delta * 2.6)
	var dusk := _dusk()
	_dusk_watch = WATCH if dusk > 0.0 and dusk < 1.0 else maxf(0.0, _dusk_watch - delta)
	if not _dance.is_empty():
		_dance_in -= delta
		if _dance_in <= 0.0:
			_dance_in = 0.9
			var to: Vector3 = _dance.pop_front()
			send_light(to, 0.16 if to.x > _place.x else -0.16, 0.7)


func _at_rest() -> bool:
	# Half a dot on the screen is as good as still.
	if absf(_lean) + absf(_leaning) * 0.2 + absf(_twist) * 0.2 + absf(_twisting) * 0.05 + absf(_tilt) > 0.025:
		return false
	return _dusk_watch <= 0.0 and _going >= 1.0 and _dance.is_empty() and (not kitten.is_busy() or kitten.is_settled()) and _slide < 0.0 and _glint < 0.0 \
			and is_equal_approx(_bright, _sunshine()) and is_equal_approx(_held, _hold)


## Snow lies pale outside, and the sun that comes in is paler too.
func _sunshine() -> float:
	if Days.raining():
		return 0.0
	return (1.0 - smoothstep(0.1, 0.5, _dusk())) * (0.8 if Days.snow() > 0.4 else 1.0)


func _dusk() -> float:
	return _world.evening if _world else 0.0


## Where the light lies now, without the drop's own swinging.
func _lies() -> Vector3:
	var far := 1.0 - pow(1.0 - _going, 2.6)
	return _left.lerp(_place, far) + _bow * sin(PI * far)


func _heart() -> Vector3:
	return HOOK + Vector3(sin(_lean), -cos(_lean), 0) * CORD + Vector3(sin(_tilt), -cos(_tilt), 0) * HEART


func _draw() -> void:
	_cord.rotation.z = _lean
	_drop.rotation = Vector3(0, 0, _tilt - _lean)
	_drop.get_child(0).rotation.y = _twist
	# As the drop swings, its light swings with it, unless a paw is on it.
	var free := 1.0 - _held
	var at := _lies() + Vector3(_tilt * 0.3, 0, (_tilt - _lean) * 0.22) * free
	_pool.position = at + Vector3.UP * LYING
	var hurry := sin(PI * _going) * 0.3
	_pool.scale = Vector3(1.0 + hurry - _held * 0.2, 1.0, 1.0 - hurry * 0.4 - _held * 0.16)
	_facets.rotation.y = _twist * 0.35
	var glow := _bright * (0.94 + 0.06 * cos(_twist * 2.0))
	_shine.albedo_color = Color(1, 1, 1, glow)
	_pool.visible = at_home and glow > 0.01
	_strand.visible = _pool.visible
	if _pool.visible:
		_draw_strand(at + Vector3.UP * LYING)
	_draw_rain()
	_draw_star()


## A soft ray from the drop to its light on the rug.
func _draw_strand(to: Vector3) -> void:
	var from := _heart()
	var way := from - to
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := home.to_local(camera.global_position) if camera else Vector3(-0.4, 8.0, 9.0)
	var side := way.cross(eye - to).normalized()
	_strand.multimesh.set_instance_transform(0, Transform3D(Basis(side, way, side.cross(way).normalized()), to))
	_strand.multimesh.set_instance_custom_data(0, Color(0.25, 0.36 * (1.0 - 0.4 * _held), 0, 0))


## It gathers at the top of the pane, runs, waits, and runs on to the sill.
func _draw_rain() -> void:
	const FALL := 1.5
	var on := _slide >= 0.0 and _slide < FALL + 0.5
	if not on:
		_slide = -1.0
	_bead.visible = on
	_trail.visible = on
	if not on:
		return
	var calm: bool = Settings.get_value("reduced_motion")
	var t := 0.62 if calm else clampf(_slide / FALL, 0.0, 1.0)
	var down := 0.42 * smoothstep(0.1, 0.45, t) + 0.58 * smoothstep(0.55, 1.0, t)
	var y := lerpf(PANE.y, SILL, down)
	var gone := smoothstep(FALL, FALL + 0.5, _slide)
	_bead.position = Vector3(PANE.x, y, PANE.z + sin(down * 9.0) * 0.025)
	var full := smoothstep(0.0, 0.1, t) * (1.0 - gone)
	_bead.scale = Vector3(1.0, 1.35 - 0.5 * smoothstep(0.97, 1.0, t), 1.0) * maxf(full, 0.01)
	var long := maxf(PANE.y - y, 0.02)
	_trail.position = Vector3(PANE.x - 0.015, y + long / 2.0, PANE.z)
	_trail.scale = Vector3(1.0, long, 1.0)
	_trail.transparency = gone


## The amber lights up from within, and a star of light opens on it.
func _draw_star() -> void:
	const OPEN := 0.95
	var on := _glint >= 0.0 and _glint < OPEN
	if not on:
		_glint = -1.0
	_star.visible = on
	var flash := sin(PI * clampf(_glint / OPEN, 0.0, 1.0)) if on else 0.0
	_amber.set_shader_parameter("emission_color", Color("a8480c").lerp(Color("ffb648"), flash))
	if on:
		var camera := get_viewport().get_camera_3d()
		_star.position = _heart() + Vector3(0.03, 0.05, 0.1)
		if camera:
			_star.look_at(_star.global_position * 2.0 - camera.global_position)
			_star.rotate_object_local(Vector3.BACK, 0.0 if Settings.get_value("reduced_motion") else _glint * 1.1)
		_star.scale = Vector3.ONE * maxf(flash, 0.01)


# --- Making it ------------------------------------------------------------------

func _hang() -> void:
	_cord.name = "Cord"
	_cord.position = HOOK
	add_child(_cord)
	var beads := Trimmings.new()
	beads.stick(Vector3.ZERO, Vector3.DOWN * CORD, 0.009, Trimmings.GOLD, 1.0, 0.0, 5)
	for k in 3:
		beads.ball(Vector3.DOWN * CORD * (0.24 + 0.27 * k), 0.021, Trimmings.GOLD if k % 2 else Color("e58a2c"))
	_unshadowed(beads.finish(_cord, "Beads"))
	_drop.name = "Drop"
	_drop.position = Vector3.DOWN * CORD
	_cord.add_child(_drop)
	var amber := _unshadowed(MeshInstance3D.new())
	amber.name = "Amber"
	amber.mesh = _cut_amber()
	_amber = Style.material("solid", {"use_vertex_color": true, "snow_cover": 0.0, "wrap": 0.5, "rim_strength": 0.3, "stays_whole": true})
	amber.material_override = _amber
	_drop.add_child(amber)


static func _unshadowed(thing: MeshInstance3D) -> MeshInstance3D:
	thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return thing


## A tear of amber with seven sides, each facet its own shade of honey, in a
## little gold cap.
static func _cut_amber() -> ArrayMesh:
	const RINGS := [Vector2(0.0, -0.1), Vector2(0.17, -0.34), Vector2(0.62, -0.84), Vector2(0.74, -1.3), Vector2(0.48, -1.82), Vector2(0.0, -2.08)]
	const SIDES := 7
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shades := RandomNumberGenerator.new()
	shades.seed = 11
	var corner := func(ring: int, k: int) -> Vector3:
		var a := TAU * (k + (ring % 2) * 0.5) / SIDES
		return Vector3(sin(a) * RINGS[ring].x, RINGS[ring].y, cos(a) * RINGS[ring].x) * DROP
	for ring in RINGS.size() - 1:
		var on: int = ring % 2
		for k in SIDES:
			var a: Vector3 = corner.call(ring, k)
			var b: Vector3 = corner.call(ring, k + 1)
			var c: Vector3 = corner.call(ring + 1, k + on)
			var d: Vector3 = corner.call(ring + 1, k + 1 + on)
			for facet: Array in [[a, b, c], [b, d, c]]:
				var out: Vector3 = (facet[1] - facet[0]).cross(facet[2] - facet[0])
				if out.length() < 1e-7:
					continue
				out = out.normalized()
				var middle: Vector3 = (facet[0] + facet[1] + facet[2]) / 3.0 + Vector3.UP * 1.15 * DROP
				if out.dot(middle) < 0.0:
					out = -out
					facet.reverse()
				facet.reverse() # the engine winds its fronts clockwise
				var shade := Color("b8520c").lerp(Color("ffd873"), shades.randf_range(0.0, 1.0))
				for p: Vector3 in facet:
					cloth.set_color(shade)
					cloth.set_normal(out)
					cloth.add_vertex(p)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.26 * DROP
	cap.bottom_radius = 0.36 * DROP
	cap.height = 0.34 * DROP
	cap.radial_segments = 8
	cap.rings = 0
	var arrays := cap.get_mesh_arrays()
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		cloth.set_color(Trimmings.GOLD)
		cloth.set_normal(arrays[Mesh.ARRAY_NORMAL][i])
		cloth.add_vertex(arrays[Mesh.ARRAY_VERTEX][i] + Vector3.DOWN * 0.2 * DROP)
	return cloth.commit()


func _lay_light() -> void:
	_pool.name = "Light"
	add_child(_pool)
	# The holder squashes the round picture, so it turns without wobbling.
	var oval := Node3D.new()
	oval.scale = Vector3(ACROSS.x, 1.0, ACROSS.y)
	_pool.add_child(oval)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	_facets.mesh = flat
	_unshadowed(_facets)
	_shine = _plain(ImageTexture.create_from_image(_light_picture()))
	_facets.material_override = _shine
	_facets.add_to_group(DrawAhead.GROUP)
	oval.add_child(_facets)
	var beam := ShaderMaterial.new()
	beam.shader = preload("res://shaders/sunbeam.gdshader")
	var cone := _cone()
	cone.surface_set_material(0, beam)
	var one := MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.use_custom_data = true
	one.mesh = cone
	one.instance_count = 1
	_strand = MultiMeshInstance3D.new()
	_strand.name = "Ray"
	_strand.multimesh = one
	_strand.custom_aabb = AABB(Vector3(-3.9, 0, -1.0), Vector3(4.0, 2.0, 2.6))
	_strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_strand)


## A ray one long: as narrow as the drop at its top, and as wide as the light
## where it lands. In strips, or its softness would bend along the way.
static func _cone() -> ArrayMesh:
	const STRIPS := 8
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in STRIPS + 1:
		var up := float(k) / STRIPS
		var half := lerpf(0.36, 0.07, up)
		for side: float in [-1.0, 1.0]:
			cloth.set_uv(Vector2(0.5 + side * 0.5, 1.0 - up))
			cloth.add_vertex(Vector3(side * half, up, 0))
		if k > 0:
			for corner: int in [0, 1, 2, 2, 1, 3]:
				cloth.add_index(k * 2 - 2 + corner)
	return cloth.commit()


## Sun through honey: pale in the middle, gold at the rim, with the soft
## edges of the amber's facets across it.
static func _light_picture() -> Image:
	const WIDE := 96
	var picture := Image.create(WIDE, WIDE, false, Image.FORMAT_RGBA8)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.36, 0.62, 0.82, 1.0])
	ramp.colors = PackedColorArray([Color("fff0b8f2"), Color("ffdf86eb"), Color("ffc651c8"), Color("ffb03650"), Color("ffa02c00")])
	for y in WIDE:
		for x in WIDE:
			var p := Vector2(x + 0.5, y + 0.5) / WIDE * 2.0 - Vector2.ONE
			var angle := p.angle()
			var r := p.length() * (1.0 + 0.035 * cos(angle * 7.0))
			var c := ramp.sample(minf(r, 1.0))
			# Two rings of facets, turned half a side against each other.
			var outer := absf(fposmod(angle * 7.0 / TAU, 1.0) - 0.5) * 2.0
			var inner := absf(fposmod(angle * 7.0 / TAU + 0.5, 1.0) - 0.5) * 2.0
			var facet := lerpf(smoothstep(0.35, 1.0, inner) * smoothstep(0.05, 0.3, r), smoothstep(0.35, 1.0, outer), smoothstep(0.4, 0.6, r))
			picture.set_pixel(x, y, Color(c.lerp(Color("fffadd"), facet * 0.42 * (1.0 - smoothstep(0.55, 0.95, r))), c.a))
	return picture


## Lamplight caught in the amber: four fine rays and a glow.
static func _star_picture() -> Image:
	const WIDE := 64
	var picture := Image.create(WIDE, WIDE, false, Image.FORMAT_RGBA8)
	for y in WIDE:
		for x in WIDE:
			var p := (Vector2(x + 0.5, y + 0.5) / WIDE * 2.0 - Vector2.ONE).abs()
			var ray := 1.0 - smoothstep(0.55, 1.0, pow(p.x, 0.5) + pow(p.y, 0.5))
			var glow := pow(maxf(0.0, 1.0 - p.length() * 1.25), 2.2)
			picture.set_pixel(x, y, Color(Color("ffc55e").lerp(Color("fffdf0"), clampf(ray + glow * 0.8, 0.0, 1.0)), clampf(ray + glow * 0.75, 0.0, 1.0)))
	return picture


static func _plain(picture: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = picture
	return m


## What it does when there is no sun: a raindrop with its wet track, and a star.
func _make_answers() -> void:
	_bead = _unshadowed(MeshInstance3D.new())
	_bead.name = "Raindrop"
	var ball := SphereMesh.new()
	ball.radius = 0.058
	ball.height = 0.116
	ball.radial_segments = 12
	ball.rings = 6
	_bead.mesh = ball
	_trail = _unshadowed(MeshInstance3D.new())
	_trail.name = "Track"
	var strip := QuadMesh.new()
	strip.size = Vector2(0.075, 1.0)
	_trail.mesh = strip
	_trail.rotation.y = 0.9 # half towards the child, or it would be a hair wide
	var wet := GradientTexture2D.new()
	wet.width = 4
	wet.height = 64
	wet.fill_from = Vector2(0, 1)
	wet.fill_to = Vector2(0, 0)
	wet.gradient = Gradient.new()
	wet.gradient.colors = PackedColorArray([Color("e4f5ffe0"), Color("bfe3ff00")])
	_trail.material_override = _plain(wet)
	var shiny := GradientTexture2D.new()
	shiny.width = 4
	shiny.height = 32
	shiny.fill_from = Vector2(0, 0)
	shiny.fill_to = Vector2(0, 1)
	shiny.gradient = Gradient.new()
	shiny.gradient.offsets = PackedFloat32Array([0.0, 0.36, 0.6, 1.0])
	shiny.gradient.colors = PackedColorArray([Color("ffffff"), Color("d9f0ff"), Color("5fb1ea"), Color("bfe6ff")])
	_bead.material_override = _plain(shiny)
	_star = _unshadowed(MeshInstance3D.new())
	_star.name = "Glint"
	var square := QuadMesh.new()
	square.size = Vector2.ONE * 0.62
	_star.mesh = square
	_star.material_override = _plain(ImageTexture.create_from_image(_star_picture()))
	for part: MeshInstance3D in [_bead, _trail, _star]:
		part.visible = false
		part.add_to_group(DrawAhead.GROUP)
		add_child(part)
