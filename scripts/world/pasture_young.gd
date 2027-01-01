extends Node3D
## A foal, calf or piglet keeps close to its mother. It can be patted and
## invited home, but never joins the adults' sign, snack or letter counts.
## Only an on-screen paddock near the child needs a mesh or any following.

static var _shade: ArrayMesh

var mother: Wanderer
var kind: String
var pen: Rect2
var beside: Vector3
var model: FarmAnimal
var touch: Interactable
var _child: Player
var _pause := 0.0
var _look := 0.0
var _walking := false


func place(parent: Wanderer, little: String, area: Rect2, offset: Vector3) -> void:
	mother = parent
	kind = little
	name = "Young_" + kind
	pen = area
	beside = offset
	position = destination()
	parent.get_parent().add_child(self)


func _ready() -> void:
	set_process(false)
	var view := VisibleOnScreenNotifier3D.new()
	view.aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
	view.screen_entered.connect(_wake)
	view.screen_exited.connect(_sleep)
	add_child(view)


func destination() -> Vector3:
	# Each patch is clear of troughs and gates, even when the herd is
	# called to a sign or the hay cart. Stay on the paddock side.
	var at := mother.position + beside
	return Vector3(clampf(at.x, pen.position.x, pen.end.x), 0, clampf(at.z, pen.position.y, pen.end.y))


func _wake() -> void:
	_child = get_tree().get_first_node_in_group("player") as Player
	_look = 0.0
	set_process(true)


func _sleep() -> void:
	set_process(false)
	_rest()


func _rest() -> void:
	if model and model.visible:
		model.hide()
		touch.hide()
		_pause = 0.0
		_walking = false


func _join() -> void:
	position = destination()
	var way := mother.position - position
	rotation.y = atan2(-way.x, -way.z)
	if not model:
		model = PetModel.make(kind, Pets.look(kind)) as FarmAnimal
		model.scale = Vector3.ONE * (1.25 if kind != "piglet" else 1.0)
		var coat := model.get_node("Batched") as MeshInstance3D
		coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(model)
		_contact()
		touch = Interactable.create(self, Vector3.ZERO, "Pet the " + kind, _pet, .48, 1.1)
		# A Wanderer supplies this automatically. These little ones do
		# not wander, so give a tap on their face or tail the same help.
		var bounds := model.transform * coat.mesh.get_aabb()
		touch.tap_box(bounds.get_center(), bounds.size)
		touch.reach = 1.55
		touch.leaves_room = true
		touch.from_afar = false
	model.show()
	touch.show()
	model.set_moving(false)


## Keep the little feet grounded without a second pass over their coats.
## One shared patch, two triangles, using the village's soft contact shade.
func _contact() -> void:
	if not _shade:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for uv: Vector2 in [Vector2.ONE, Vector2(1, -1), -Vector2.ONE, -Vector2.ONE, Vector2(-1, 1), Vector2.ONE]:
			st.set_uv(uv * .68)
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(Vector3(.44 * uv.x, .025, .61 * uv.y))
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/contact_shade.gdshader")
		st.set_material(mat)
		_shade = st.commit()
	var shade := MeshInstance3D.new()
	shade.mesh = _shade
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(shade)


func _pet() -> void:
	_pause = 3.0
	_walking = false
	model.set_moving(false)
	if not Settings.get_value("reduced_motion"):
		model.hop()
	AnimalMoments.hearts(self, Vector3(0, .66, 0))
	AudioService.play("pet")
	if PetInvite.offer(kind, self, 1.1, touch):
		_pause = PetInvite.SECONDS


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = .4
		if not is_instance_valid(_child):
			_wake()
			return
		var here := model and model.visible
		var near := 22.0 if here else 18.0
		if global_position.distance_squared_to(_child.global_position) > near * near:
			_rest()
		elif not here and not Pets.is_home(kind):
			_join()
	if model and model.visible:
		_follow(minf(delta, .1))


func _follow(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		return
	var way := destination() - position
	if Settings.get_value("reduced_motion") or not GameState.is_exploring():
		if _walking:
			_walking = false
			model.set_moving(false)
		return
	var go := way.length_squared() > (.02 if _walking else .51)
	if go != _walking:
		_walking = go
		model.set_moving(go, mother.speed * 1.5)
	if go:
		position += way.limit_length(mother.speed * 1.5 * delta)
	else:
		way = mother.position - position
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), delta * (6.0 if go else 1.9))
