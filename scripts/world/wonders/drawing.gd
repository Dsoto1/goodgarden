extends "res://scripts/world/wonders/wonder.gd"
## A flat place to draw on with a finger or the mouse: flour on a table, mist
## on a window. The first tap brings the child there and the view leans in.
## From then on a finger that comes down on it draws, wherever it slides,
## and can't steer the child away by accident. A finger beside it walks on, as
## everywhere.
##
## `sheet` is the surface: x to the right, y up on it, z towards the viewer.

const Slate := preload("res://scripts/world/wonders/slate.gd")
const Work := preload("res://scripts/world/work_poses.gd")

const TAP := 0.017 # of the picture's height: a finger that moves less rests
const HELD := 0.5 # seconds
const STAYS := 22.0 # seconds the view waits for the next touch
const NEARS := 1.0 # seconds in which the child steps right up to it

var sheet := Node3D.new()
var slate: Slate # only in its own season
## Right up to it, and facing it, as near as nobody walks by themselves.
var snug := Vector3.INF
var facing := 0.0
## A finger is on it now.
var drawing := false

var _came := Vector2.ZERO # where, on the screen
var _last := Vector2.ZERO # and on the sheet, where it was last
var _slid := false
var _down := 0.0
var _meant := Vector2.INF # the place touched from farther off, before the walk
var _nears := 0.0
var _leaning := 0.0 # how far the child bends over it, 0 to 1
var _whole := false # nothing in the picture steps aside for the child now


func begin() -> void:
	set_process_input(false)
	use.landed.connect(_land)
	use.action = _arrive
	GameState.mode_changed.connect(_let_go.unbind(1))
	super()


# --- For the flour and the window to fill in ------------------------------------

## A finger is on the sheet, in metres from its middle. False: it means
## something else there.
func pressed(_at: Vector2) -> bool:
	return true


func dragged(_at: Vector2) -> void:
	pass


## It has rested in one place for a while.
func held(_at: Vector2) -> void:
	pass


## It is off again. `tapped`: without having gone anywhere.
func lifted(_at: Vector2, _tapped: bool) -> void:
	pass


## The child has come, to the place that was touched. INF: with a key.
func arrived(_at: Vector2) -> void:
	pass


## Leans the view in, or keeps it there.
func look_closely() -> void:
	pass


# --- The finger -----------------------------------------------------------------

## The place on the sheet under a point of the screen, INF beside its plane.
func under(on_screen: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.INF
	var surface := Plane(sheet.global_basis.z.normalized(), sheet.global_position)
	var hit: Variant = surface.intersects_ray(camera.project_ray_origin(on_screen), camera.project_ray_normal(on_screen))
	if hit == null:
		return Vector2.INF
	var at := sheet.to_local(hit)
	return Vector2(at.x, at.y)


func _land() -> void:
	var who := child()
	var on_screen: Vector2 = who._press_at
	var at := under(on_screen)
	_meant = at
	if not lean.is_over() or drawing or at == Vector2.INF or not pressed(at):
		return # from farther off a tap leads there first
	# This finger draws now. It isn't the child's to follow any more.
	_meant = Vector2.INF
	who.stop()
	drawing = true
	_came = on_screen
	_last = at
	_slid = false
	_down = 0.0
	set_process_input(true)
	set_process(true)


func _arrive() -> void:
	look_closely()
	_nears = NEARS
	set_process(true)
	arrived(_meant)
	_meant = Vector2.INF


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
			_let_go() # it was lifted somewhere outside
			return
		if not _slid and event.position.distance_to(_came) < TAP * get_viewport().get_visible_rect().size.y:
			return
		_slid = true
		var at := under(event.position)
		if at != Vector2.INF:
			_last = at
			dragged(at)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		get_viewport().set_input_as_handled()
		_lift(not _slid and not event.canceled)


func _lift(tapped: bool) -> void:
	if not drawing:
		return
	drawing = false
	set_process_input(false)
	lifted(_last, tapped)
	lean.linger(STAYS)


func _let_go() -> void:
	_lift(false)
	if not GameState.is_exploring():
		_keep_whole(false)


func _notification(what: int) -> void:
	if drawing and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_MOUSE_EXIT]:
		_let_go()


# --- Each step ------------------------------------------------------------------

## The game thins out what stands before the child. So close up that would be
## Mr. Tobias's face, bent over the table, or a curtain. (The map does the same.)
func _keep_whole(on: bool) -> void:
	if on != _whole:
		_whole = on
		CameraRig.set_see_through(not on)


func _exit_tree() -> void:
	_keep_whole(false)


func step(dt: float) -> void:
	# (With a page open it is no longer ours to say: the map wants it whole, too.)
	_keep_whole(lean.is_over() and GameState.is_exploring())
	if drawing:
		lean.linger(STAYS)
		_down += dt
		if not _slid and _down >= HELD and _down - dt < HELD:
			held(_last)
	_leaning = move_toward(_leaning, 1.0 if lean.is_over() else 0.0, dt / (0.45 if lean.is_over() else 0.2))
	var who := child()
	_nears = maxf(0.0, _nears - dt)
	if lean.is_over() and snug != Vector3.INF and who and who.walk_goal() == null:
		if _nears > 0.0 and Vector2(who.velocity.x, who.velocity.z).length() < 0.2:
			var to := to_global(snug) - who.global_position
			to.y = 0.0
			who.global_position += to.limit_length(dt * 0.8)
			lean.moved()
		who.rotation.y = lerp_angle(who.rotation.y, facing, minf(dt * 7.0, 1.0))


func asleep() -> bool:
	return not drawing and not lean.is_over() and _leaning <= 0.0


func settle() -> void:
	_let_go()
	super()
	_keep_whole(false)
	_leaning = 0.0
	_meant = Vector2.INF
