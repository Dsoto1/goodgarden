extends RefCounted
## Paint the pieces before they are sewn together. Only the final material
## survives on screen. One mipmapped swatch sheet for the whole family.
const SHORT := 11
const SILK := 12
const WOOL := 13
const DOWN := 14
const EYE := 15
const PUPIL := 16
const NOSE := 17
const CREAM := Color("fff0d6")
const ROSE := Color("f29585")
const MOUTH := Color("7c3531")
const COATS := {
	"ginger": Color("ef9a44"), "grey": Color("969095"), "black": Color("514850"),
	"cream": Color("ffdfab"), "brown": Color("885537"), "white": Color("fff5df"),
	"tan": Color("f0bb79"), "pink": Color("ffb9a5"), "peach": Color("ffd09a"),
	"red": Color("be6435"), "gold": Color("efbc71"), "bluebird": Color("659fd9"),
	"robin": Color("a97b57"), "canary": Color("ffcf43"), "dove": Color("fffaf0"),
}
static var _inks := {}
static var _lens: ArrayMesh
static var _tuft: ArrayMesh
static var _sheet: Texture2D


static func coat(kind: String, look: Dictionary) -> Color:
	var key := str(look.get("coat", Pets.choices(kind, "coat")[0][0]))
	if kind == "bunny" and key == "brown":
		return Color("ca8a53")
	return COATS[key]


static func finish() -> ShaderMaterial:
	if _sheet == null:
		_sheet = load("res://assets/storybook/pet_fleece.webp") as Texture2D
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/pet_coat.gdshader")
	m.set_shader_parameter("fleece", _sheet)
	m.set_shader_parameter("stays_whole", true)
	m.set_shader_parameter("smile", 0.0)
	m.set_shader_parameter("snow_cover", 0.0)
	m.set_shader_parameter("wrap", 0.36)
	m.set_shader_parameter("rim_strength", 0.07)
	return m


static func ink(color: Color, brush: int, pressure := 1.0) -> ShaderMaterial:
	var key := [color, brush, pressure]
	if not _inks.has(key):
		_inks[key] = Style.flat(color, {"pattern": brush, "pattern_strength": pressure})
	return _inks[key]


## Dye large groups (body, legs and paws) in one go. Never edit a shared
## Palette material. Other animals, accessories and the room use it too.
static func dye(parent: Node3D, original: String, color: Color, brush: int, pressure := 1.0) -> void:
	var was := Palette.mat(original)
	var paint := ink(color, brush, pressure)
	for mi: MeshInstance3D in parent.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override == was:
			mi.material_override = paint


static func puff(parent: Node3D, pos: Vector3, size: Vector3, color: Color, brush := SHORT, sides := 9, rings := 4, pressure := 1.0) -> MeshInstance3D:
	var part := MeshKit.sphere(parent, 1.0, pos, "white", size, sides, rings)
	part.material_override = ink(color, brush, pressure)
	return part


## One swept lock. Full at the root, tapered and curled at its lower tip.
## Turn it over for a cowlick. Smooth normals follow the bend.
static func lock(parent: Node3D, pos: Vector3, size: Vector3, turn: Vector3, color: Color, brush := SILK) -> void:
	var part := puff(parent, pos, size, color, brush, 7, 4)
	if _tuft == null:
		var arrays := part.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in vertices.size():
			var p := vertices[i]
			var taper := 0.84 + p.y * 0.29
			var curl := 1.0 - p.y
			vertices[i] = Vector3(p.x * taper + 0.143 * curl * curl, p.y, p.z * taper - 0.143 * curl * curl)
			var n := normals[i]
			normals[i] = Vector3(n.x, n.y * taper - 0.29 * (n.x * p.x + n.z * p.z) + 0.286 * curl * (n.x - n.z), n.z).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		_tuft = ArrayMesh.new()
		_tuft.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	part.mesh = _tuft
	part.rotation = turn


## Leave the hidden back of the eye out entirely. Three rings form a dome.
## A short rim tucks into the fur. The picture on the lens uses its own
## coordinates, so it turns and blinks along with the face.
static func _cornea() -> ArrayMesh:
	const SIDES := 16
	var points := PackedVector3Array([Vector3.FORWARD])
	var uv := PackedVector2Array([Vector2.ZERO])
	var indices := PackedInt32Array()
	for ring in 4:
		var angle := (ring + 1) * PI / 6.0
		for i in SIDES:
			var a := i * TAU / SIDES
			var p := Vector2(cos(a), sin(a)) * sin(angle)
			points.append(Vector3(p.x, p.y, -cos(angle)))
			uv.append(p.normalized() if ring == 3 else p)
			var left := 1 + ring * SIDES + i
			var right := 1 + ring * SIDES + (i + 1) % SIDES
			if ring == 0:
				indices.append_array([0, left, right])
			else:
				indices.append_array([left - SIDES, left, right, right, right - SIDES, left - SIDES])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var lens := ArrayMesh.new()
	lens.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return lens


## The kitten can dilate its own pupils on the cottage rig. The signed
## height in UV2.y lets the still pet-book models smile on a tap too.
static func eye(parent: Node3D, at: Vector3, r: float, side: float, yaw := 0.39, kitten := false) -> void:
	if _lens == null:
		_lens = _cornea()
	var iris := Color("a49748") if kitten else Color("ae6d37")
	var height := r * 1.105 * parent.scale.y
	var lens := puff(parent, at, Vector3(1, 1.105, 0.6) * r, iris, EYE, 8, 4, -height if kitten else height)
	lens.mesh = _lens
	lens.rotation.y = -side * yaw
	if kitten:
		var pupil := puff(parent, at + Vector3(-side * 0.002, 0.004, -0.015), Vector3(0.72, 0.81, 0.49) * r, iris, PUPIL, 8, 4, height)
		pupil.mesh = _lens
		pupil.rotation.y = lens.rotation.y


## A downy cap and an open singing beak for both birds. The hopping bird
## needs every face piece to follow the same head joint.
static func songbird(root: Node3D, at: Vector3, feathers: Color, crest := false) -> void:
	var first := root.get_child_count()
	puff(root, at, Vector3(0.063, 0.06, 0.059), feathers, DOWN, 14, 7)
	for side: float in [-1.0, 1.0]:
		eye(root, at + Vector3(side * 0.033, 0.008, -0.047), 0.0135, side, 0.5)
		puff(root, at + Vector3(side * 0.041, -0.011, -0.043), Vector3(0.012, 0.007, 0.004), ROSE, DOWN, 7, 3).rotation.y = -side * 0.65
		lock(root, at + Vector3(side * 0.008, 0.053, 0.004), Vector3(0.013, 0.041 if crest else 0.021, 0.014), Vector3(0.86, 0, PI + side * 0.55), feathers.lightened(0.11), DOWN)
	for lower in [true, false]:
		var beak := MeshKit.cone(root, 0.013 if lower else 0.017, 0.032, at + Vector3(0, -0.015 if lower else -0.005, -0.066), "gold", 8)
		beak.scale.z = 0.57
		beak.rotation.x = -1.78 if lower else -1.48
		beak.material_override = ink(Color("d96c29") if lower else Color("ffbe3e"), 0)
	for i in range(first, root.get_child_count()):
		root.get_child(i).set_meta(&"joint", &"head")
