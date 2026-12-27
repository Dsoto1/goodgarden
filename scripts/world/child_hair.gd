extends RefCounted
## The dress-up styles are sculpted in millimetres around the head bone.
## Each lock carries its own painted highlight, baked into the head mesh.

const SUN := Color("ffdb9f")

# Reuse the round sections for every lock and wisp in a crowd.
static var _full_section := _section(8)
static var _small_section := _section(5)

var _steps := 9
var _head: Node3D
var _key: String
var _base: Color
var _light: Color
var _shade: Color
var _cloth: String
var _covered: bool
var _cap: bool
var _wrapped: bool
var _locks := SurfaceTool.new()
var _vertex_count := 0


func style(head: Node3D, look: Dictionary) -> void:
	_head = head
	_key = look.get("hair", "hair_brown")
	_base = Palette.color(_key)
	_light = _base.lerp(Color("ffd698"), 0.13)
	_shade = _base.darkened(0.22)
	_cloth = look.get("hat_color", "cloth_red")
	var kind: String = look.get("hair_style", "tousled")
	var hat: String = look.get("hat", "")
	_cap = hat in ["cap", "bobble"]
	_wrapped = hat == "scarf"
	_covered = hat in ["straw", "scarf", "cap", "hood", "bobble"]
	_locks.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == "bald":
		_round(Vector3(0,100,60), Vector3(178,96,148), _base)
		if not look.has("beard"):
			return
	else:
		# A continuous underlayer shows through between locks as the head turns.
		_round(Vector3(0, 157, 39), Vector3(183, 165, 175), _shade)
		for s: int in [-1, 1]:
			_lock(Vector3(86*s,265,64), Vector3(167*s,231,119), Vector3(166*s,110,99), Vector3(89*s,47,92), 58, 49, _base)
			_lock(Vector3(88*s,256,-31), Vector3(161*s,238,-87), Vector3(166*s,152,-47), Vector3(141*s,99,-76), 38, 34, _base)
	_sculpt(look, kind, hat)
	_locks.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = _locks.commit()
	mesh.material_override = Style.material("solid", {"use_vertex_color": true})
	head.add_child(mesh)


func _sculpt(look: Dictionary, kind: String, hat: String) -> void:
	if kind in ["long", "bob", "braid", "pigtails", "puffs", "bun"]:
		_fringe(kind)
	match kind:
		"long", "bob":
			_loose(kind == "long", look.has("backpack"))
		"pigtails", "puffs", "braid":
			for s: int in [-1, 1]:
				_tails(kind, s)
		"bun":
			_bun()
		"tousled", "cropped":
			_short(kind == "tousled")
		"curly":
			_curls(hat)
		_:
			_short(false)


func _short(tousled: bool) -> void:
	_lock(Vector3(-111,233,-37), Vector3(-66,323,-114), Vector3(106,306,-131), Vector3(157,173,-76), 47, 41, _base)
	_lock(Vector3(-73,259,-77), Vector3(-124,297,-115), Vector3(-165,209,-90), Vector3(-150,154,-87), 37, 35, _light)
	_lock(Vector3(-97,246,-98), Vector3(-29,251,-177), Vector3(82,276,-139), Vector3(128,199,-100), 31, 28, _light)
	if tousled:
		# A big comma over the forehead and a short one swept the other way.
		_lock(Vector3(-91,247,-98), Vector3(-54,308,-173), Vector3(98,252,-179), Vector3(20,202,-151), 46, 40, _base)
		_lock(Vector3(-54,259,-112), Vector3(-119,258,-139), Vector3(-88,207,-164), Vector3(-50,215,-145), 32, 26, _light)
		for s: int in [-1, 1]:
			_lock(Vector3(105*s,250,23), Vector3(205*s,232,51), Vector3(192*s,146,69), Vector3(151*s,124+9*s,55), 40, 39, _base)
			_lock(Vector3(29*s,191,162), Vector3(60*s,133,196), Vector3(126*s,73,157), Vector3(133*s,38,87), 43, 35, _light)
		if not _covered:
			_lock(Vector3(-82,251,-82), Vector3(-35,360,-63), Vector3(77,330,111), Vector3(117,195,122), 74, 45, _base)
			_lock(Vector3(-109,252,-83), Vector3(-51,364,-91), Vector3(90,365,-44), Vector3(111,250,-7), 42, 39, _base)
			_lock(Vector3(36,298,19), Vector3(-33,353,9), Vector3(-84,382,-55), Vector3(-110,279,-39), 40, 34, _light)
			_lock(Vector3(-54,283,6), Vector3(33,340,15), Vector3(71,364,-44), Vector3(104,283,-34), 36, 28, _base)
	_nape()


func _nape() -> void:
	# Seen from behind as the child walks. Carry one broad sweep across
	# the crown and let the ends turn back at different heights.
	for i in range(-2, 3):
		var edge := i * i
		_lock(Vector3(i*32-18,277,67), Vector3(i*59+29,256,209-edge*12),
			Vector3(i*59+23,110,224-edge*13), Vector3(i*48-19,38+edge*6+i%2*10,142-edge*10),
			52, 34, _base if i != -1 else _light)


func _fringe(kind: String) -> void:
	var part := 39 if kind in ["long", "bun", "bob"] else -7
	if kind == "pigtails":
		part = -44
	for s: int in [-1, 1]:
		_lock(Vector3(part,277,-67), Vector3(87*s,324,-154), Vector3(163*s,244,-93), Vector3(176*s,128,-29), 51, 45, _base)
		if _wrapped:
			# Tuck the front curl behind the sloping rim of the scarf.
			_lock(Vector3(part,274,-102), Vector3(part+46*s,231,-166), Vector3(120*s,216,-130), Vector3(155*s,183,-62), 29, 27, _light)
		else:
			_lock(Vector3(part,280,-105), Vector3(part+32*s,228,-180), Vector3(130*s,229,-138), Vector3(155*s,201,-65), 33, 30, _light)
		_lock(Vector3(131*s,208,-73), Vector3(181*s,170,-78), Vector3(134*s,100,-98), Vector3(160*s,72,-46), 21, 19, _base)
		if not _covered:
			_lock(Vector3(part,281,-78), Vector3(85*s,353,-35), Vector3(179*s,278,59), Vector3(164*s,159,77), 53, 45, _base)
		if kind in ["braid", "pigtails", "puffs", "bun"]:
			_lock(Vector3(part,301,8), Vector3(104*s,341,109), Vector3(193*s,184,114), Vector3(148*s,111,65), 55, 46, _base)
			_lock(Vector3(3*s,304,-23), Vector3(12*s,361,177), Vector3(48*s,130,256), Vector3(148*s,111,79), 69, 41, _base)
			_lock(Vector3(11*s,26,105), Vector3(19*s,68,210), Vector3(99*s,112,195), Vector3(159*s,133,82), 45, 44, _base)
	if kind == "bob":
		# Three overlapping scallops. Lift them clear of brows and spectacles.
		_lock(Vector3(12,273,-102), Vector3(-75,292,-114), Vector3(-143,240,-133), Vector3(-114,198,-119), 46, 37, _base)
		_lock(Vector3(38,274,-101), Vector3(5,259,-171), Vector3(-55,249,-173), Vector3(-78,200,-131), 44, 36, _light)
		_lock(Vector3(34,280,-82), Vector3(66,259,-172), Vector3(28,223,-172), Vector3(1,205,-157), 42, 36, _base)
	elif kind == "pigtails":
		_lock(Vector3(-56,266,-98), Vector3(-28,218,-203), Vector3(42,262,-163), Vector3(75,192,-143), 25, 24, _base)
	elif kind == "puffs":
		_lock(Vector3(-19,252,-136), Vector3(36,220,-166), Vector3(13,202,-160), Vector3(-13,213,-153), 13, 12, _base)


func _loose(long: bool, pack: bool) -> void:
	# The centre travels behind the neck. The outer waves fall over each shoulder.
	for i in range(-3, 4):
		var y := -208 + i*i*7 + i%2*12 if long else -18 + i*i*2
		if long and pack:
			y = -29 - i*i*5
		var wave := 72 if long else 18
		var bend := 1 if i <= 0 else -1
		_lock(Vector3(i*34,302,52), Vector3(i*52-wave*0.56*bend,221,281-i*i*13),
			Vector3(i*62+wave*bend,y+60,224-i*i*9), Vector3(i*55-wave*0.42*bend,y,132-i*i*9),
			65, 54, _light if i in [-2,1] else _base)
	for s: int in [-1, 1]:
		_lock(Vector3(99*s,263,21), Vector3(205*s,206,88), Vector3(200*s,18,59), Vector3(139*s,-147 if long else 2,-2), 57, 66, _base)
		if long:
			_lock(Vector3(114*s,245,-33), Vector3(260*s,121,-47), Vector3(101*s,8,-98), Vector3(214*s,-121,-87), 40, 41, _light)
			_lock(Vector3(137*s,174,-31), Vector3(164*s,51,-78), Vector3(76*s,-102,-147), Vector3(172*s,-163,-122), 34, 31, _base)
			_lock(Vector3(158*s,119,-47), Vector3(198*s,21,-164), Vector3(91*s,-70,-164), Vector3(150*s,-140,-117), 14, 13, _light)
		else:
			_lock(Vector3(126*s,230,-42), Vector3(221*s,181,-33), Vector3(194*s,-8,-61), Vector3(116*s,1,-35), 42, 53, _light)


func _tails(kind: String, s: int) -> void:
	var low := _covered or kind == "braid"
	var root := Vector3(166*s, 99 if low else 211, 68)
	_round(root, Vector3(46, 52, 57), Palette.color(_cloth))
	if kind == "braid":
		# Alternating plait loops turn gently forward around the shoulder.
		_lock(Vector3(115*s,167,74), Vector3(214*s,113,61), Vector3(211*s,64,9), Vector3(207*s,25,-25), 47, 47, _base)
		for i in 7:
			var knot := Vector3(s*(206-6*i), 47-i*27, 12-i*21)
			var sign_x := s if i%2 else -s
			var shape := Vector3(36-i, 49-i, 38-i)
			var loop := _round(knot + Vector3.RIGHT*sign_x*13, shape, _base if i%2 else _shade)
			loop.rotation = Vector3(0.55, 0, -0.89*sign_x)
			# Tuck the ends of each strand under its neighbours.
			_wisp(knot + Vector3(-sign_x*22,32,0), knot + Vector3(sign_x*58,25,-37),
				knot + Vector3(sign_x*46,-18,-57), knot + Vector3(-sign_x*18,-32,-27),
				19.0-i, _light if i%2 else _base)
		var at := Vector3(166*s,-137,-129)
		_tie(at, s)
		for j: int in [-1, 1]:
			var loop := _round(at+Vector3(35*j,4,-28), Vector3(27,19,10), Palette.color(_cloth))
			loop.rotation.z = 0.36*j
		_lock(at+Vector3.UP*12, at+Vector3(0,-39,-16), at+Vector3(-32*s,-74,-26), at+Vector3(8*s,-86,-38), 34, 32, _light)
	elif kind == "pigtails":
		_tie(root + Vector3(22*s,0,-62), s)
		for i in range(-1, 2):
			_lock(root, root+Vector3((127+27*i)*s,82,51*i), root+Vector3((55+18*i)*s,-236,63*i), root+Vector3((174+14*i)*s,-133+29*i,33*i), 45, 44, _light if i < 0 else _base)
	else:
		var centre := root + Vector3(85*s, 7 if low else 36, 20)
		_round(centre, Vector3(105,108,111), _base)
		for i in 12:
			var a := i*2.4
			var y := 1.0 - (i+0.5)/6.0
			var r := sqrt(1-y*y)
			var ball := centre + Vector3(cos(a)*r,y,sin(a)*r)*83
			_round(ball, Vector3(54,62,56), [_base,_light,_base,_shade][i%4]).rotation.z = a


func _tie(at: Vector3, s: int) -> void:
	_round(at, Vector3(39, 20, 38), Palette.color(_cloth)).rotation.z = -0.18*s
	_round(at+Vector3(9*s,1,-34), Vector3(14,14,9), Palette.color("gold"))


func _bun() -> void:
	var centre := Vector3(0, 116, 223) if _covered else Vector3(0, 357, 67)
	_round(centre, Vector3(106, 102, 102), _base)
	for i in 7:
		var a := i * TAU/7.0
		var row := _round(centre+Vector3(sin(a)*62, 0, cos(a)*62), Vector3(58, 96, 58), _light if i%2 else _base)
		row.rotation = Vector3(0, a, 0.42)
	if not _covered:
		MeshKit.cylinder(_head, 0.121, 0.120, 0.027, Vector3(0, 0.333, 0.067), _cloth, 18)
		_round(Vector3(-72,334,-33), Vector3(19,19,19), Palette.color("gold"))


func _curls(hat: String) -> void:
	for ring in (1 if _covered else 3):
		var count := 15 - 4*ring
		for i in count:
			var a := i*TAU/count + ring*0.38
			var radius := 158 - 51*ring
			var y := 177 + 53*ring + (88-30*ring)*maxf(0,-sin(a)) + 11*sin(i*2.7)
			if _covered:
				y = 151 + 84*maxf(0,-sin(a)) + 8*sin(i*2.7)
			if hat == "crown":
				radius -= 23
			var at := Vector3(cos(a)*radius,y,sin(a)*radius+15)
			var size := 43.0 if _covered else 53+7.0*sin(i*1.9)
			var tint: Color = [_base,_shade,_base,_light][i%4]
			_round(at, Vector3(1.08,1.09,1.02)*size, tint)
			# A sweep of light curls over each tuft, turning with the head.
			var out := Vector3(cos(a),0,sin(a))*size
			var side := Vector3(-sin(a),0,cos(a))*size
			var up := Vector3.UP * size
			_wisp(at+side*.75, at+up*1.5+out*1.1, at-side*1.38+out,
				at-side*.22+out*.8-up*.68, size*.37, tint.lerp(_light, .61))


# Short accents only need five rings along the arc.
func _wisp(a: Vector3, b: Vector3, c: Vector3, d: Vector3, width: float, tint: Color) -> void:
	_lock(a,b,c,d,width,width*.85,tint,true)


func _round(at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var piece := MeshKit.sphere(_head, 0.1, at*0.001, _key, size*0.01, 15 if size.x > 100 else 8, 8 if size.x > 100 else 4)
	piece.material_override = Style.flat(tint)
	return piece


static func _section(sides: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for j in sides:
		result.append(Vector2.from_angle(TAU*j/sides))
	return result


## A cubic sweep. Keep the section perpendicular to the curve through bends.
func _lock(a: Vector3, b: Vector3, c: Vector3, d: Vector3, width: float, depth: float, tint: Color, wisp := false) -> void:
	var ring := _small_section if wisp else _full_section
	var sides := ring.size()
	var steps := 5 if wisp else _steps
	var first := _vertex_count
	_vertex_count += (steps + 1) * sides
	var normal := Vector3.FORWARD
	for i in steps+1:
		var t := float(i)/steps
		var point := a.bezier_interpolate(b, c, d, t)
		var tangent := a.bezier_derivative(b, c, d, t).normalized()
		var across := tangent.cross(normal).normalized()
		normal = across.cross(tangent)
		var taper := sqrt(sin(PI*(0.001+0.998*t)))*(1.22-0.38*t)
		for j in sides:
			var arc := ring[j]
			var p := point + (across*arc.x*width + normal*arc.y*depth)*taper
			if _covered and p.y > 248:
				p.y = 248 + (p.y-248)*0.32
			if _cap and p.y > 194:
				p.z *= 1.0 - 0.16*smoothstep(194,236,p.y)
			if _wrapped and p.y > 121 and p.z > 0:
				p.x *= 1.0 - 0.14*smoothstep(121,187,p.y)
			# One brush of sunlight across the whole curl, with deep seams
			# where it rolls underneath the next. No fine glitter at a distance.
			var gleam := maxf(0, 1.0 - absf(t-0.42+arc.x*0.072)*4.8)
			var shine := (0.04 + gleam * 0.28) * absf(arc.y)
			_locks.set_color(tint.darkened(0.30*arc.x*arc.x + 0.12*t*t).lerp(SUN, shine))
			_locks.add_vertex(p*0.001)
			if i > 0:
				var v := first + i*sides + j
				var next := first + i*sides + (j+1)%sides
				for index: int in [v-sides, next-sides, v, next-sides, next, v]:
					_locks.add_index(index)
