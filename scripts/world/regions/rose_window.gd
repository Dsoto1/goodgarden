extends RefCounted
## One shared design for the two chapel windows and the little easel.
## The workshop edits a copy. Only "Keep it" changes the saved glass.

const FACT := "chapel.rose_window"
const ORIGINAL := ["blue", "red", "blue", "red", "blue", "red", "blue", "red"]
const COLORS := {
	"red": Color("eb535f"), "gold": Color("ffb522"), "green": Color("52bd68"),
	"blue": Color("478ddd"), "purple": Color("a071dc"), "pink": Color("f181b5")
}

var glass := ShaderMaterial.new()
var light := ShaderMaterial.new()
var _last := []


func _init() -> void:
	# Wait for the renderer to register the valley's rain and dusk uniforms.
	glass.shader = load("res://shaders/rose_glass.gdshader")
	light.shader = load("res://shaders/stained_light.gdshader")


static func design() -> Array:
	var saved: Variant = WorldState.get_fact(FACT)
	if saved is Array and saved.size() == 8:
		for key: Variant in saved:
			if not key is String or not COLORS.has(key):
				return ORIGINAL.duplicate()
		return saved.duplicate()
	return ORIGINAL.duplicate()


static func paint(material: ShaderMaterial, pattern: Array) -> void:
	var petals := PackedVector4Array()
	for key: String in pattern:
		var c: Color = COLORS[key]
		petals.append(Vector4(c.r, c.g, c.b, 1.0))
	material.set_shader_parameter("petals", petals)


func sync() -> void:
	var pattern := design()
	var made := WorldState.has_fact(FACT)
	if pattern == _last and made == light.get_shader_parameter("show_rose"):
		return
	_last = pattern
	paint(glass, pattern)
	paint(light, pattern)
	light.set_shader_parameter("show_rose", made)


func pane(parent: Node3D, at: Vector3, radius: float) -> void:
	var face := MeshInstance3D.new()
	face.name = "RoseGlass"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	face.mesh = quad
	face.material_override = glass
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.position = at
	face.add_to_group(DrawAhead.BY_LAMP)
	parent.add_child(face)


## Low enough to touch. The easel sits against the hall wall, between
## the altar and the Atrium passage, clear of all the story trays.
func easel(parent: Node3D) -> void:
	var bench := Node3D.new()
	bench.name = "GlassWorkshop"
	bench.position = Vector3(2.92, 0.1, -1.78)
	bench.rotation.y = -0.71
	parent.add_child(bench)
	for side: float in [-1.0, 1.0]:
		MeshKit.box(bench, Vector3(0.083, 1.52, 0.09), Vector3(side * 0.24, 0.75, 0), "wood_dark").rotation.z = side * 0.17
	var center := Vector3(0, 0.99, 0.085)
	MeshKit.cylinder(bench, 0.48, 0.48, 0.11, center, "wood", 24).rotation.x = PI / 2
	pane(bench, center + Vector3.BACK * 0.06, 0.446)
	MeshKit.box(bench, Vector3(1.0, 0.08, 0.34), Vector3(0, 0.48, 0.085), "wood_light")
	MeshKit.solid(bench, Vector3(0.8, 1.35, 0.24), Vector3(0, 0.68, 0.04))
	for i in COLORS.size():
		var gem := MeshKit.box(bench, Vector3(0.118, 0.046, 0.145), Vector3((i - 2.5) * 0.147, 0.546, 0.155), "glass")
		gem.material_override = Style.flat(COLORS.values()[i], {"window_pane": true})
	var use := Interactable.create(bench, Vector3(0, 0.33, 0.31), "Make a rose window", func() -> void:
		parent.get_tree().call_group("main", "open_rose_window"), 0.56, 1.38)
	use.reach = 1.36
	use.icon = "window"
