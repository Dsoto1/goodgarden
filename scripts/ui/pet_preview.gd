extends Control
## The big picture of a pet on its page: the pet itself in the painted meadow,
## turning slowly (still with Less motion), so every choice shows at once
## wherever the pet is. It draws only while it is on the screen.

const Figures := preload("res://scripts/ui/pet_figures.gd")
const Paper := preload("res://scripts/ui/pet_paper.gd")
## How much larger than life each kind stands, so all eight fill their picture.
const FIT := {"cat": 1.25, "bunny": 1.48, "bird": 3.1, "lamb": 1.28, "puppy": 1.4, "piglet": 1.36, "calf": 1.17, "foal": 1.05, "guide": 2.77}
## The walking pivot is behind the shoulders. Bring the nose and the tail
## equally close to the turntable edge without changing the walking rig.
const CENTER := {"lamb": 0.027, "puppy": 0.038, "piglet": 0.05, "calf": 0.037, "foal": 0.036}
const EYE := Vector3(0, 0.74, 1.9)
const AIM := Vector3(0, 0.36, 0)
const FIELD := 31.0
## The way each one faces at first: the child sees its face and its side.
const TURN := {"cat": 3.50, "bunny": 3.48, "bird": 3.57, "lamb": 3.46, "puppy": 3.43, "piglet": 3.51, "calf": 3.46, "foal": 3.62, "guide": 2.76}
const LOW := {"bird": 0.017, "guide": 0.012} # no feet to stand on: how far it hangs above the ground
const FEET := 0.82 # how far down the picture it stands, on the painted grass
const HOP_SECONDS := 0.42

## A picture name, such as Clover, stays visible while changing a coat.
var name_picture: Texture2D:
	set(value):
		name_picture = value
		queue_redraw()

## Shows the footprints on the picture's corner: this one walks along.
var walking := false:
	set(value):
		walking = value
		if _corner:
			_corner.visible = walking

var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _stage := Node3D.new()
var _scene := Figures.painting()
var _picture := TextureRect.new()
var _corner: Control
var _model: Node3D
var _kind := ""
var _habit := ""
var _look := {}
var _rest := 0.0
var _elapsed := 0.0
var _hop_left := 0.0
var _face: ShaderMaterial
var _dragging := false
var _distance := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_DRAG
	_viewport.size = Vector2i(360, 400)
	set_up(_viewport)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	_viewport.add_child(_stage)
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.fov = FIELD
	_viewport.add_child(_camera)
	_camera.look_at_from_position(EYE, AIM)
	_picture.texture = _viewport.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	_corner = Corner.new()
	_corner.visible = false
	add_child(_corner)
	resized.connect(_fit)


## The one stage every picture of a pet is lit on: its own small world, the
## same sun and the same soft light, so no picture needs a shader of its own.
static func set_up(view: SubViewport) -> void:
	view.own_world_3d = true
	view.transparent_bg = true
	view.handle_input_locally = false
	if Quality.tier() != "low":
		view.msaa_3d = Viewport.MSAA_2X
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.76, 0.05, 0)
	sun.light_energy = 0.82
	view.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.82, 0.75)
	env.environment.ambient_light_energy = 0.54
	view.add_child(env)


## The pet's model as its pictures show it.
static func pose(kind: String, look: Dictionary) -> Node3D:
	var model := PetModel.make(kind, look, true)
	var fit := float(FIT[kind])
	if CENTER.has(kind):
		(model.get_node("Batched") as MeshInstance3D).position.z = CENTER[kind]
	model.scale *= fit
	model.rotation.y = TURN[kind]
	model.position.y = -float(LOW.get(kind, 0.0)) * fit
	return model


## Pixels for each unit of the page, so a picture is as sharp as the words
## beside it on a tablet, without costing more than it shows.
static func sharpness(on: CanvasItem) -> float:
	return clampf(on.get_viewport().get_final_transform().get_scale().x, 1.0, 1.6)


func show_pet(kind: String) -> void:
	_habit = preload("res://scripts/world/pet_bond.gd").favorite(kind)
	var look := Pets.look(kind)
	if kind == _kind and look == _look and is_instance_valid(_model):
		return
	if kind != _kind:
		_rest = 2.0 # let the child see its face before the first turn
	else:
		_rest = maxf(_rest, 1.5) # hold the angle while trying on a look
	_land()
	var turn := _model.rotation.y if kind == _kind and is_instance_valid(_model) else float(TURN[kind])
	_kind = kind
	_look = look
	if is_instance_valid(_model):
		_stage.remove_child(_model)
		_model.queue_free()
	_model = pose(kind, look)
	_model.rotation.y = turn # a new coat does not turn it round
	_stage.add_child(_model)
	var body := _model.get_node("Body/Batched" if kind == Pets.GUIDE else "Batched") as MeshInstance3D
	_face = body.material_override as ShaderMaterial
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Compatibility can draw the first still before the stage light is ready.
	# Settle it once more after the first rendered frame, even in Less motion.
	if not RenderingServer.frame_post_draw.is_connected(_relight):
		RenderingServer.frame_post_draw.connect(_relight, CONNECT_ONE_SHOT)


func _relight() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _fit() -> void:
	if not is_inside_tree() or size.x < 8.0 or size.y < 8.0:
		return
	_viewport.size = Vector2i(size * sharpness(self))
	var feet := _camera.to_local(Vector3.ZERO)
	_camera.v_offset = feet.y - feet.z * 2.0 * tan(deg_to_rad(_camera.fov) / 2.0) * (FEET - 0.5) * size.y / size.x
	_corner.position = Vector2(size.x, 0)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


## A finger can turn the pet to inspect a marking. A single tap brings
## its face back with a little hop. Less motion keeps the face still.
func _gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_model):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_land()
			_distance = 0.0
		elif _dragging and _distance < 6.0:
			_model.rotation.y = TURN[_kind]
			if not Settings.get_value("reduced_motion"):
				_hop_left = HOP_SECONDS
				_elapsed = 0.0
			_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		_dragging = event.pressed
		_rest = 3.5
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_distance += event.relative.length()
		_model.rotation.y += event.relative.x * TAU / maxf(size.x, 1.0)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		accept_event()


func _land() -> void:
	if _hop_left > 0.0:
		_hop_left = 0.0
		_elapsed = 0.0
		_face.set_shader_parameter("smile", 0.0)
		_stage.transform = Transform3D.IDENTITY
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	if _dragging or (_rest > 0.0 and _hop_left == 0.0):
		return
	if not is_visible_in_tree() or not is_instance_valid(_model) or Settings.get_value("reduced_motion"):
		_land()
		return
	# The hop shares the idle turn's redraw budget. Dragging takes over at once.
	_elapsed += delta
	if _elapsed < 1.0 / 30.0:
		return
	if _hop_left > _elapsed:
		_hop_left -= _elapsed
		var t := 1.0 - _hop_left / HOP_SECONDS
		var lift := 4.0 * t * (1.0 - t)
		_face.set_shader_parameter("smile", smoothstep(0.48, 0.93, lift))
		_stage.position.y = lift * (0.085 if _kind in ["bunny", "bird", "puppy", "guide"] else 0.055)
		_stage.rotation.x = (t - 0.5) * lift * 0.22
		match _habit:
			"rest": # a sleepy bow
				_stage.position.y *= 0.27
				_stage.rotation.x = -0.12 * lift
			"pat": # lean into a scratch
				_stage.rotation.z = lift * 0.14
			"walk", "guide", "play": # eager to be off
				_stage.rotation.y = sin(t * TAU) * 0.15 * lift
	elif _hop_left > 0.0:
		_land()
		return
	else:
		_model.rotation.y += _elapsed * (0.65 + 0.44 * cos(_model.rotation.y))
	_elapsed = 0.0
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	Figures.ground(self, Rect2(Vector2.ZERO, size), _scene, 16.0)
	if name_picture:
		Paper.pin(self, Vector2(38, 38), 30.0, name_picture)
	if _camera.is_inside_tree() and _viewport.size.x > 0:
		var feet := _camera.unproject_position(Vector3.ZERO) * size.x / _viewport.size.x
		draw_colored_polygon(Figures.oval(feet, Vector2(size.x * 0.26, size.x * 0.075)), Color(0.16, 0.2, 0.08, 0.17))


## The footprints, drawn over the picture.
class Corner:
	extends Control

	func _draw() -> void:
		Paper.badge(self, Vector2(-38, 38), 30.0, "paws")
