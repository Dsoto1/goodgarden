extends SubViewportContainer
## A little live picture of a pet on its card, turning slowly (still with
## Less motion), so every choice shows at once wherever the pet is.

var _viewport := SubViewport.new()
var _stage := Node3D.new()
var _model: Node3D
var _kind := ""
var _look := {}


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)
	_viewport.add_child(_stage)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 0.56, 1.9)
	cam.look_at_from_position(cam.position, Vector3(0, 0.346, 0))
	_viewport.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	sun.light_energy = 0.82
	_viewport.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.82, 0.75)
	env.environment.ambient_light_energy = 0.47
	_viewport.add_child(env)


func show_pet(kind: String) -> void:
	var look := Pets.look(kind)
	if kind == _kind and look == _look and is_instance_valid(_model):
		return
	_kind = kind
	_look = look
	if is_instance_valid(_model):
		_model.queue_free()
	_model = PetModel.make(kind, look)
	# Small animals fill the picture; the farm young stand a little back.
	var fit: float = {"cat": 1.36, "bunny": 1.7, "bird": 3.2}.get(kind, 0.75)
	_model.scale *= fit
	_model.rotation.y = 3.48 if kind == "cat" else 2.4
	_stage.add_child(_model)


func _process(delta: float) -> void:
	if is_instance_valid(_model) and is_visible_in_tree() and not Settings.get_value("reduced_motion"):
		# A slow turn and a pause facing the child.
		_model.rotation.y += delta * (0.65 + 0.44 * cos(_model.rotation.y))
