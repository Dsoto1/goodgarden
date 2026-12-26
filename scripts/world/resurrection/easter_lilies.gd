extends Node3D
## The garden's lilies as the Easter story needs them: shut tight on Saturday,
## and opening on Resurrection morning from the tomb outwards, in three waves.
## They stand exactly where the garden's own lilies do, which step aside
## meanwhile. Nothing the child does opens them.

const Plants := preload("res://scripts/world/resurrection/garden_plants.gd")
const Rock := preload("res://scripts/world/resurrection/stone_work.gd")

const WAVES := 3
const TOMB := Vector2(0.5, -8.6)

var opened: Array[float] = [1.0, 1.0, 1.0]

var _own: Array[Node3D] = [] # the garden's
var _made: Array[ArrayMesh] = []
static var _shut := []
static var _wide := []


func build(garden: Node3D) -> void:
	name = "EasterLilies"
	if _shut.is_empty():
		_shut = Plants.lily(0.0, false).surface_get_arrays(0)
		_wide = Plants.lily(1.0, false).surface_get_arrays(0)
	var spots: Array[Transform3D] = []
	var look: Material
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: String in ["LilyWest", "LilyEast"]:
		var theirs := garden.get_node_or_null(side) as MultiMeshInstance3D
		if theirs:
			_own.append(theirs)
			look = theirs.material_override
			shadow = theirs.cast_shadow
			for i in theirs.multimesh.instance_count:
				spots.append(theirs.multimesh.get_instance_transform(i))
	# get_instance_transform reads back nothing without a renderer.
	if spots.is_empty() or spots[0].origin == spots[-1].origin:
		spots.assign(Plants.sow.call(garden.get_script()._density()).lily)
	var waves: Array = [[], [], []]
	for t in spots:
		var away := Vector2(t.origin.x, t.origin.z).distance_to(TOMB)
		waves[0 if away < 7.0 else (1 if away < 11.5 else 2)].append(t)
	for w in WAVES:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _wide)
		_made.append(mesh)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = waves[w].size()
		for i in waves[w].size():
			many.set_instance_transform(i, waves[w][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Wave%d" % w
		mi.multimesh = many
		mi.material_override = look
		mi.cast_shadow = shadow
		add_child(mi)
	show_all(1.0)


## Every wave at once.
func show_all(open: float) -> void:
	for w in WAVES:
		show_wave(w, open)


func show_wave(w: int, open: float) -> void:
	open = clampf(open, 0.0, 1.0)
	if is_equal_approx(opened[w], open):
		return
	opened[w] = open
	var arrays := _wide.duplicate()
	if open < 1.0:
		var eased := open * open * (3.0 - 2.0 * open)
		for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			var a: PackedVector3Array = _shut[kind]
			var b: PackedVector3Array = _wide[kind]
			var out := PackedVector3Array()
			out.resize(b.size())
			for i in b.size():
				out[i] = a[i].lerp(b[i], eased)
			arrays[kind] = out
		var from: PackedColorArray = _shut[Mesh.ARRAY_COLOR]
		var to: PackedColorArray = _wide[Mesh.ARRAY_COLOR]
		var tints := PackedColorArray()
		tints.resize(to.size())
		for i in to.size():
			tints[i] = from[i].lerp(to[i], eased)
		arrays[Mesh.ARRAY_COLOR] = tints
	_made[w].clear_surfaces()
	_made[w].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Takes the garden's own lilies' place, or gives it back.
func stand_in(on: bool) -> void:
	visible = on
	for theirs in _own:
		if is_instance_valid(theirs):
			theirs.visible = not on
