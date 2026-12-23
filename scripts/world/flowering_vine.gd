extends RefCounted
## A climber trained along a wall. Local +Z faces the street. Each folded
## leaf and cupped blossom joins the wall's static batch, with no physics.

const GREENS := [Color("315644"), Color("538049"), Color("7d9a45"), Color("46805a")]
var _brush := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func grow(wall: Node3D, path: PackedVector3Array, petals: Color, variety: int) -> void:
	_rng.seed = variety
	_brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	var twig := 0
	for i in range(1, path.size()):
		var a := path[i-1]
		var b := path[i]
		var steps := ceili(a.distance_to(b) / .16)
		var along := a.direction_to(b)
		var across := Vector3(-along.y, along.x, 0).normalized()
		var last := a
		for j in steps:
			var t := float(j+1)/steps
			var h := sin(t*PI)
			var p := a.lerp(b,t) + h*(across*.054 + Vector3.BACK*.038)
			# Carry the stem behind the leaves.
			var edge := across*.024
			_quad(last-edge, last+edge, p-edge, p+edge, Color("526035"))
			for s: int in [-1,1]:
				var axis := along*_rng.randf_range(-.6,1.) + across*s + Vector3.BACK*.35
				_leaf(p, axis.normalized()*_rng.randf_range(.17,.32))
			if twig%3 == 1:
				var offset := across*_rng.randf_range(-.11,.11)
				_flower(p+offset+Vector3.BACK*.135, _rng.randf_range(.092,.16), petals)
			last = p
			twig += 1
	_attach(wall, "Climber")


## A loose spray above the sill, with the two outer sprigs falling over
## the lip. All positions are local to the planter, facing the street.
func spray(petals: Color, stems: Array, season: String, flags: int) -> ArrayMesh:
	_rng.seed = petals.to_rgba32()
	# Keep the central positions for the child's flowers. Seasonal colour
	# fills only the spaces left over, even in the snow.
	var order := [4, 2, 0, 1, 3]
	var accent := Color("fff6d8")
	match season:
		"Summer":
			accent = Color("ffbb37")
		"Autumn":
			petals = Color("db582c")
			accent = Color("ffc042")
		"Winter":
			petals = Color("919cef")
		"Christmas":
			petals = Color("d5293f")
	_brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1, 1]:
		var lip := Vector3(side * 0.41, 0.16, 0.20)
		_leaf(lip, Vector3(side * 0.22, -0.14, 0.07))
		_leaf(lip, Vector3(-side * 0.09, -0.23, 0.06))
	for i in 5:
		var x := (i - 2) * 0.225
		var base := Vector3(x, 0.14, 0.11)
		var tall := i % 2 == 1
		for side: int in [-1, 1]:
			_leaf(base, Vector3(side * 0.19, _rng.randf_range(0.15, 0.28), 0.09))
		var y := (0.31 if tall else 0.20) + _rng.randf_range(-0.035, 0.035)
		var center := Vector3(x, y, 0.24 if tall else 0.29)
		var r := 0.108 if tall else _rng.randf_range(0.134, 0.155)
		var kind: String = stems[order[i]] if order[i] < stems.size() else ""
		var tint := accent if tall else petals
		if not kind.is_empty():
			tint = Palette.color(Gifts.COLOURS[kind])
		if kind == "lavender":
			_lavender(center, r, tint)
		else:
			_daisy(center, r, tint, kind)
	for i in flags:
		var x := (i - (flags - 1) * 0.5) * 0.255
		var at := Vector3(x, 0.04, 0.19)
		var cloth := Palette.color(Gifts.COLOURS[stems[i]]) if i < stems.size() else Color("be3843")
		var bottom := at + Vector3(0, -0.24, 0.024)
		for side: int in [-1, 1]:
			var corner := at + Vector3.RIGHT * side * 0.117
			_tri(corner, at, bottom, Color("f8bb50"))
			_tri(corner + Vector3(-side * 0.018, 0, 0.008), at + Vector3.BACK * 0.008,
				bottom + Vector3(0, 0.041, 0.008), cloth.darkened(0.18 if side < 0 else 0.02))
	_brush.index()
	return _brush.commit()


func _lavender(at: Vector3, r: float, dye: Color) -> void:
	for side in [-1, 0, 1]:
		var axis := Vector3(side * 0.58, 1.8 - absf(side) * 0.4, 0.13) * r
		var base := at - Vector3.UP * r * 0.65
		_quad(base, base + Vector3.RIGHT * 0.012, base + axis, base + axis + Vector3.RIGHT * 0.012, GREENS[0])
		for j in 4:
			var point := base + axis * (0.38 + 0.20 * j)
			var wing := Vector3.RIGHT * (0.26 - j * 0.028) * r
			var ink := dye.lightened(0.13 * j)
			_quad(point - Vector3.UP * r * 0.32, point - wing, point + wing, point + Vector3.UP * r * 0.32, ink)


func _daisy(center: Vector3, r: float, dye: Color, kind: String) -> void:
	var petals := 5
	match kind:
		"sunflower": petals = 9
		"poppy": petals = 4
		"daisy", "thrift": petals = 7
	var dark_eye := kind in ["sunflower", "poppy"]
	var phase := _rng.randf_range(0.0, TAU)
	var core := center + Vector3.BACK * 0.035
	var rim := PackedVector3Array()
	var dark := dye.darkened(0.24)
	var light := dye.lightened(0.18)
	if kind == "rose":
		dark = Color("b62247")
	if kind == "sweetpea":
		light = Color("ffe6f4")
	for i in petals:
		var angle := phase + TAU * i / petals
		var ray := Vector3(cos(angle), sin(angle), 0)
		var wing := Vector3(-ray.y, ray.x, 0) * (5.0 / petals)
		rim.append(center + (ray + wing * 0.73) * r * (0.39 if dark_eye else 0.31) + Vector3.BACK * 0.005)
		# Fan three triangles from the throat to the rounded petal rim.
		var normal := (Vector3.BACK - ray * 0.22).normalized()
		var prev := center + r * (ray * 0.58 + wing * 0.39)
		for point: Vector3 in [ray * 0.96 + wing * 0.24, ray * 0.96 - wing * 0.24, ray * 0.58 - wing * 0.39]:
			var tip := center + r * point + Vector3.BACK * 0.02
			_brush.set_normal(Vector3.BACK)
			_brush.set_color(dark)
			_brush.add_vertex(center)
			_brush.set_normal(normal)
			_brush.set_color(light)
			_brush.add_vertex(prev)
			_brush.add_vertex(tip)
			prev = tip
	_brush.set_normal(Vector3.BACK)
	for i in petals:
		_brush.set_color(Color("884423") if dark_eye else (Color("ee5f83") if kind == "rose" else Color("ffde67")))
		_brush.add_vertex(core)
		_brush.set_color(Color("442133") if dark_eye else (dark if kind == "rose" else Color("dc690c")))
		_brush.add_vertex(rim[i])
		_brush.add_vertex(rim[i-1])


func _attach(wall: Node3D, label: String) -> void:
	var vine := MeshInstance3D.new()
	vine.name = label
	vine.mesh = _brush.commit()
	vine.material_override = Style.material("solid", {"use_vertex_color":true})
	wall.add_child(vine)


func _leaf(base: Vector3, axis: Vector3) -> void:
	var wing := Vector3(-axis.y,axis.x,0)*.37
	var heart := base + axis*.41
	var ridge := heart + Vector3.BACK*.042
	var tip := base + axis
	var green: Color = GREENS[_rng.randi_range(0, GREENS.size()-1)]
	_quad(base,heart+wing,ridge,tip,green)
	_quad(tip,heart-wing,ridge,base,green.darkened(.22))


func _flower(at: Vector3, r: float, dye: Color) -> void:
	var phase := _rng.randf_range(0.,TAU)
	var core := at + Vector3.BACK*r*.27
	var hue := dye.lerp(Color("fff3cb"), _rng.randf_range(.0,.38))
	for i in 5:
		var angle := phase + TAU*i/5.
		var ray := Vector3(cos(angle),sin(angle),0)
		var side := Vector3(-ray.y,ray.x,0)
		var tip := at + (ray+Vector3.BACK*.34)*r
		var lip := at + (ray*.48+Vector3.BACK*.24)*r
		_quad(at, lip+side*r*.43, lip-side*r*.43, tip, hue.lightened(.14) if ray.y>.0 else hue)
		_tri(core, at+(ray+side*.77)*r*.32, at+(ray-side*.77)*r*.32, Color("ffba42"))


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	_tri(a,b,c,colour)
	_tri(c,b,d,colour.lightened(.08))


func _tri(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	_brush.set_color(colour)
	_brush.set_normal(normal if normal.z >= 0 else -normal)
	_brush.add_vertex(a)
	_brush.add_vertex(b if normal.z >= 0 else c)
	_brush.add_vertex(c if normal.z >= 0 else b)
