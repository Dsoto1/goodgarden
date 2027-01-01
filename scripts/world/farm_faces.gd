extends RefCounted
## Cheeks sit on the moving head joint. Each species has a single shared
## sculpt with its own silhouette, but the same paint as the child's pets.

const Paint := preload("res://scripts/world/pet_paint.gd")
const Coats := preload("res://scripts/world/farm_coats.gd")
# The fold's two scales use one set of pieces in ewe coordinates.
# Head centre in metres, radius, angle of curiosity.
const FACES := {
	"sheep": [Vector3(0, .713, -.534), .208, -.1],
	"pig": [Vector3(0, .492, -.599), .247, .11],
	"cow": [Vector3(0, 1.082, -.962), .294, -.09],
	"horse": [Vector3(0, 1.514, -.956), .298, .061],
	"dog": [Vector3(0, .374, -.269), .162, .143],
}
static var _faces := {}


static func fit(model: Node3D, kind: String) -> MeshInstance3D:
	var rig := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var pose := Transform3D.IDENTITY
	var parent: Node = rig
	while parent is Node3D:
		pose = (parent as Node3D).transform * pose
		if parent == model:
			break
		parent = parent.get_parent()
	if kind == "lamb":
		kind = "sheep"
		pose = pose.scaled(Vector3.ONE * (.19 / .12))
	Coats.wear(model, rig, pose, kind)
	var link := BoneAttachment3D.new()
	link.name = "Face"
	rig.add_child(link)
	link.bone_name = "Head"
	if not _faces.has(kind):
		var art := Node3D.new()
		_sculpt(art, kind)
		StaticBatch.bake_accessories(art)
		_faces[kind] = (art.get_child(0) as MeshInstance3D).mesh
		art.free()
	var head := MeshInstance3D.new()
	head.name = "Cheeks"
	head.mesh = _faces[kind]
	head.material_override = Coats.material(kind)
	var body := pose * rig.get_bone_global_rest(rig.find_bone("Head"))
	var face: Array = FACES[kind]
	var tilt := Vector3(.04 if kind == "horse" else .135, 0, face[2])
	head.transform = body.affine_inverse() * Transform3D(Basis.from_euler(tilt).scaled(Vector3.ONE * float(face[1])), face[0])
	link.add_child(head)
	return head


static func _sculpt(root: Node3D, kind: String) -> void:
	var wool := kind == "sheep"
	var cow := kind == "cow"
	var dog := kind == "dog"
	var horse := kind == "horse"
	var base: Color = Color("ffe0ac") if wool else Coats.HAIR[kind]
	var shape := Vector3(.849, 1.04, .941) if horse else Vector3(1.04, .939, .951)
	Paint.puff(root, Vector3.ZERO, shape, base, Paint.SHORT, 12, 6, .66)
	for s: float in [-1, 1]:
		var eye := Vector3(s * .457, .018, -.837)
		if horse:
			eye = Vector3(s * .492, .067, -.745)
		if cow and s == 1:
			Paint.puff(root, eye + Vector3(.045, .111, .092), Vector3(.413, .54, .111), Coats.INK, Paint.SHORT, 7, 3).rotation = Vector3(.133, -.465, -.37)
		if dog:
			Paint.puff(root, Vector3(s * .444, .036, -.764), Vector3(.306, .318, .103), Color("975835"), Paint.SHORT, 8, 3).rotation.y = -s * .432
			Paint.puff(root, Vector3(s * .461, .357, -.741), Vector3(.156, .069, .048), Paint.CREAM, Paint.SHORT, 7, 2).rotation = Vector3(.34, -s * .42, -s * .211)
		Paint.eye(root, eye, .186 if cow else .213, s, .48 if horse else .375)
		_ear(root, kind, s, base)
		if not horse:
			Paint.puff(root, Vector3(s * .61, -.234, -.717), Vector3(.165, .073, .055), Paint.ROSE, 0, 6, 2).rotation = Vector3(-.261, -s * .61, 0)
	if wool:
		for i in 5:
			var a := TAU * i / 5
			Paint.puff(root, Vector3(.628 * sin(a), .734 + .069 * sin(a), .462 * cos(a)), Vector3(.43, .399, .48), Coats.FLEECE, Paint.WOOL, 6, 3)
		Paint.puff(root, Vector3(.012, .669, -.625), Vector3(.394, .284, .298), Coats.FLEECE, Paint.WOOL, 8, 3)
	elif horse:
		Paint.puff(root, Vector3(.006, .29, -.865), Vector3(.195, .508, .136), Paint.CREAM, Paint.SHORT, 7, 3).rotation.x = .254
		for i in 3:
			Paint.lock(root, Vector3((i - 1) * .233, .826, -.468), Vector3(.284, .582 - i * .042, .279), Vector3(.667, -.032, .494), Coats.MANE.lightened(.052 * i))
	elif cow or dog:
		Paint.lock(root, Vector3(.052, .85, -.243), Vector3(.233, .363, .19), Vector3(.652, 0, 2.1), base.lightened(.129))
	if dog or wool:
		_smile(root, dog)
	else:
		_snout(root, kind)


static func _ear(root: Node3D, kind: String, s: float, tint: Color) -> void:
	var at := Vector3(s * 1.03, .434, 0)
	var shape := Vector3(.566, .27, .233)
	var tilt := -.346
	if kind == "dog":
		var cocoa := Color("774634")
		Paint.puff(root, Vector3(s * .949, .383, -.148), Vector3(.321, .574, .331), cocoa, Paint.SILK, 7, 3).rotation.z = s * .436
		return
	match kind:
		"cow":
			tint = Coats.INK
			tilt = .313
			Paint.puff(root, Vector3(s * .552, .907, .025), Vector3(.135, .291, .132), Color("e9c392"), Paint.SHORT, 7, 3).rotation.z = -s * .5
		"horse":
			at = Vector3(s * .563, .986, .014)
			shape = Vector3(.213, .488, .161)
			tilt = -.327
		"pig":
			at = Vector3(s * .874, .679, 0)
			shape = Vector3(.383, .459, .186)
			tilt = -.77
			Paint.lock(root, Vector3(s * 1.149, .727, -.082), Vector3(.204, .302, .172), Vector3(0, 0, s * .627), tint)
	Paint.puff(root, at, shape, tint, Paint.SHORT, 6, 3).rotation.z = tilt * s
	var inner := Color("b35839") if kind == "horse" else Paint.ROSE
	Paint.puff(root, at + Vector3(0, 0, -shape.z * .644), shape * Vector3(.691, .708, .492), inner, Paint.SHORT, 6, 3).rotation.z = tilt * s


static func _smile(root: Node3D, dog: bool) -> void:
	var mask := Color("774638") if dog else Paint.CREAM
	Paint.puff(root, Vector3(0, -.464, -.881), Vector3(.246, .198, .119), Paint.MOUTH, 0, 7, 2)
	Paint.puff(root, Vector3(0, -.566, -.968), Vector3(.136, .178 if dog else .078, .076), Paint.ROSE, 0, 6, 2)
	for s: float in [-1, 1]:
		Paint.puff(root, Vector3(s * .179, -.274, -.889), Vector3(.297, .236, .215), mask, Paint.SHORT, 7, 3)
	var nose := Vector3(.227, .149, .136) if dog else Vector3(.135, .093, .087)
	Paint.puff(root, Vector3(0, -.162, -1.066), nose, Color("392534") if dog else Color("c5726b"), Paint.NOSE, 8, 3)


static func _snout(root: Node3D, kind: String) -> void:
	var horse := kind == "horse"
	var pig := kind == "pig"
	var center := Vector3(0, -.532 if horse else -.301, -1.209 if horse else -.96)
	var tone := Color("f88c82") if pig else Color("bd8056") if horse else Color("fbb19c")
	var r := Vector3(.466, .313, .254) if pig else Vector3(.485 if horse else .595, .351, .363)
	if horse:
		Paint.puff(root, Vector3(0, -.289, -.914), Vector3(.491, .43, .614), Coats.CHESTNUT, Paint.SHORT, 8, 4).rotation.x = -.427
	Paint.puff(root, center + Vector3(0, -.277, -.044), Vector3(.292, .173, .152), Paint.MOUTH, 0, 7, 2)
	Paint.puff(root, center + Vector3(0, -.363, -.139), Vector3(.157, .066, .071), Paint.ROSE, 0, 6, 2)
	Paint.puff(root, center, r, tone, Paint.NOSE, 10, 4)
	for s: float in [-1, 1]:
		var at := center + Vector3(s * r.x * .432, .042, -r.z * .874)
		Paint.puff(root, at, Vector3(.082, .109, .043), Color("984b43") if not horse else Color("6d3c2a"), 0, 6, 2).rotation = Vector3(.191, -s * .43, s * .172)
