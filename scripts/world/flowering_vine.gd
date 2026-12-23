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
	var vine := MeshInstance3D.new()
	vine.name = "Climber"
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
