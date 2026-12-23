extends "res://scripts/world/child_hair.gd"
## The same swept locks, ribbons and highlight brush as the child's. Adults
## use fewer sections per lock, since whole streets appear in one frame.

func _init() -> void:
	_sides = 8
	_steps = 7


func _sculpt(look: Dictionary, kind: String, hat: String) -> void:
	var person: String = look.get("person", "")
	if person == "miriam" and hat == "kerchief":
		_silver_curls()
		return
	match kind:
		"bun":
			_fringe(kind)
			_cloth = "cloth_purple" if person == "greta" else "cloth_red"
			_bun()
			if person == "greta":
				# A fan of three violet glass pins.
				for i in 3:
					var stone := Vector3(-103-32*i, 386-29*i, -15-18*i)
					var root := Vector3(-54,279,-7)
					var pin := MeshKit.cylinder(_head, 0.005, 0.005, stone.distance_to(root)*0.001, (stone+root)*0.0005, "gold", 6)
					pin.quaternion = Quaternion(Vector3.UP, (stone-root).normalized())
					_round(stone, Vector3.ONE*(20 if i == 1 else 14), Palette.color("cloth_purple"))
					_round(stone+Vector3(1,4,-14), Vector3.ONE*6, Palette.color("glass_gold"))
		"braid":
			_fringe(kind)
			_plait(-1 if person == "mara" else 1)
		"long", "bob":
			_fringe(kind)
			_loose(kind == "long", false)
		"bald":
			pass
		"curly":
			_curls(hat)
		_:
			if person in ["sam", "tobias"]:
				_coils(person == "sam")
			elif person in ["elias", "pilgrim", "copyist"]:
				_silver()
			elif person in ["amos", "silas"] or kind == "tousled":
				_waves(person)
			else:
				_short(false)
	if look.has("beard"):
		_beard(person, Palette.color(look.beard))


## Miriam's sea-green headband follows the swept hairline in her portrait.
## The curls and the knot share the baked crown, even in the mirror.
func _silver_curls() -> void:
	_steps = 6
	var teal := Color("1c756f")
	var ivory := Color("fff2d7")
	var pearl := Color("e5d8c9")
	var grey := Color("a99688")
	# A high gathered bun with short, loose locks at the nape.
	_round(Vector3(0,186,154), Vector3(176,164,117), grey)
	for i in 9:
		var a := TAU * i / 9
		var c := Vector3(155 * cos(a), 178 + 126 * sin(a), 152)
		_round(c, Vector3(57,60,62), pearl if i % 2 else _base)
		_lock(c + Vector3(-32, -38, 22), c + Vector3(-100,72,10), c + Vector3(52,80,57), c + Vector3(40,-26,54), 18, 19, pearl)
	for s: int in [-1,1]:
		_lock(Vector3(-16*s,279,-99), Vector3(48*s,362,-157), Vector3(165*s,240,-94),Vector3(164*s,151,-41),51,47,pearl)
		# Sweep back from a side part. Wrap a curved streak over each lock.
		for i in 4:
			var x := s * (15 + i * 40)
			var y := 257 - i * i * 7
			var z := -129 + i*i * 5
			var c := Vector3(x, y, z)
			var h := 12 if s < 0 else -6
			_round(c+Vector3(0, h, 0), Vector3(39,34,34), pearl)
			_lock(c+Vector3(-25*s, h + 9, -9), c+Vector3(-36*s,h+27,-44),
				c+Vector3(25*s,h+43,-38), c+Vector3(35*s,h-25,-17),12,16,ivory)
			_lock(c+Vector3(-24*s,h-26,-23), c+Vector3(-42*s,h+16,-29),
				c+Vector3(13*s,h+23,-48), c+Vector3(14*s,h-6,-28),11,13,ivory)
		# A stray lock framing each cheek. The far end curls back to the ear.
		_lock(Vector3(114*s,238,-93),Vector3(218*s,203,-62),Vector3(111*s,175,-149),Vector3(149*s,134,-110),23,19,ivory)
		_lock(Vector3(145*s,165,-105),Vector3(161*s,132,-125),Vector3(106*s,101,-114),Vector3(159*s,75,-94),14,15,pearl)
		_lock(Vector3(155*s,92,-90),Vector3(206*s,59,-77),Vector3(128*s,72,-151),Vector3(167*s,26,-105),11,11,ivory)
		_round(Vector3(178*s,70,-15),Vector3(13,15,14),Color("e5aa4d"))
	# A rolled edge and two narrow stripes, all part of the same crown.
	var shades := ["0b3e39","196461","26867f","23736f","145557","287568","0e4648","113f40"]
	var start := _vertex_count
	var steps := 34
	for i in steps + 1:
		var a := PI * (-0.24 + float(i) / steps * 1.48)
		var n := Vector3(cos(a), sin(a), 0)
		var c := Vector3(209 * n.x, 165 + 183 * n.y, 49 - 124 * n.y + 24 * n.x)
		for j in 8:
			var b := TAU * j / 8.0
			var at := c + n * (17 * sin(b)) + Vector3(0,20,51) * cos(b)
			var color := Color(shades[j])
			if j == 3 and i % 3 == 0:
				color = Color("b6b461")
			_locks.set_color(color)
			_locks.add_vertex(at * 0.001)
			_vertex_count += 1
			if i > 0:
				var v := start + i * 8 + j
				var w := start + i * 8 + (j+1) % 8
				for index: int in [v-8, v, w-8, w-8, v, w]:
					_locks.add_index(index)
	var knot := Vector3(-29,352,-108)
	for s: int in [-1,1]:
		_lock(knot+Vector3(0,-17,0), knot+Vector3(34*s,46,-14),
			knot+Vector3(82*s,54,13), knot+Vector3(s*105,64+s*12,16), 30, 22, teal)
	_round(knot,Vector3(33,27,33),Color("215c58"))


func _plait(s: int) -> void:
	# Wrap around the ear and lay one plait over the shoulder. The last
	# two crossings flatten against the front of the coat.
	_lock(Vector3(33*s,168,145), Vector3(162*s,131,159), Vector3(217*s,93,65), Vector3(193*s,32,-25), 58, 48, _base)
	for i in 8:
		var sign_x := s if i%2 else -s
		var knot := Vector3(s*(193-7*i), 38-i*29, 17-i*23)
		var loop := _round(knot + Vector3.RIGHT*sign_x*13, Vector3(44-i,53-i,45-i), _light if i%2 else _base)
		loop.rotation = Vector3(0.63, 0, -0.86*sign_x)
		if i == 1 or i == 5:
			_round(knot + Vector3(20*sign_x,-4,-33), Vector3(12,10,9), Palette.color("gold"))
	var at := Vector3(142*s,-181,-154)
	_tie(at, s)
	_lock(at+Vector3.UP*16, at+Vector3(10*s,-33,-18), at+Vector3(-43*s,-75,-22), at+Vector3(-4*s,-86,-25), 38, 29, _base)


func _coils(high: bool) -> void:
	for ring in (3 if high else 1):
		var count := 16-5*ring
		for i in count:
			var a := i*TAU/count + ring*0.53
			var radius := 157-ring*46
			var y := 177 + 52*ring + (68-22*ring)*maxf(0,-sin(a)) + 6*sin(i*2.3)
			var at := Vector3(cos(a)*radius,y,sin(a)*radius+25)
			var tone := _base.lerp(_light, 0.52 if i%3 == 0 else 0.06)
			_round(at, Vector3(45,46,44), tone)


func _silver() -> void:
	# A high, swept-back hairline with a flash of white over each temple.
	_lock(Vector3(-78,260,-46), Vector3(-24,325,-105), Vector3(57,315,-41), Vector3(84,231,80), 57, 46, _base)
	for s: int in [-1, 1]:
		_lock(Vector3(19*s,268,-34), Vector3(64*s,318,-27), Vector3(164*s,267,86), Vector3(124*s,93,146), 61, 44, _base)
		_lock(Vector3(66*s,237,-79), Vector3(111*s,267,-81), Vector3(182*s,213,-27), Vector3(176*s,119,54), 37, 37, _light)
		_lock(Vector3(118*s,215,-91), Vector3(155*s,185,-92), Vector3(186*s,158,-33), Vector3(164*s,129,-26), 19, 21, _base.lightened(0.35))
	_nape()


func _nape() -> void:
	for i in range(-2,3):
		_lock(Vector3(i*31,277,70), Vector3(i*61,268,203-i*i*14), Vector3(i*54,107,221-i*i*9), Vector3(i*42,42,153-i*i*12), 49, 35, _base if i%2 else _shade)


func _waves(person: String) -> void:
	var silver := person == "silas"
	var sun := _base.lerp(Palette.color("hair_grey"), 0.44) if person == "amos" else _light
	_lock(Vector3(-101,231,-49), Vector3(-38,335,-123), Vector3(112,319,-122), Vector3(156,175,-91), 54, 53, _base)
	_lock(Vector3(-93,247,-96), Vector3(-3,230,-187), Vector3(76,287,-165), Vector3(100,206,-122), 36, 35, _light)
	_lock(Vector3(-68,273,-73), Vector3(-134,277,-121), Vector3(-178,218,-57), Vector3(-141,138,-76), 46, 35, _base)
	if not _covered:
		_lock(Vector3(-80,264,-83), Vector3(-13,344,-93), Vector3(98,317,-17), Vector3(158,251,38), 55, 49, _base)
		_lock(Vector3(-75,256,-92), Vector3(-22,323,-148), Vector3(86,359,-113), Vector3(112,295,-73), 33, 36, _light)
		if not silver:
			_lock(Vector3(-89,243,-91), Vector3(-45,265,-184), Vector3(-17,230,-160), Vector3(-49,189,-133), 32, 30, _base)
	for s: int in [-1,1]:
		_lock(Vector3(114*s,216,-66), Vector3(158*s,196,-76), Vector3(183*s,179,9), Vector3(187*s,122,35), 29, 38, sun)
		_lock(Vector3(38*s,208,148), Vector3(63*s,159,195), Vector3(125*s,61,169), Vector3(164*s,42,73), 52, 47, _light)
		if silver or _covered:
			_lock(Vector3(100*s,212,83), Vector3(178*s,207,116), Vector3(152*s,72,84), Vector3(215*s,77,48), 40, 37, _base)
	_nape()


func _beard(person: String, hair: Color) -> void:
	# Leave the smile, including the open speaking pose, free to move.
	var deep := hair.darkened(0.14)
	var tip := hair.lerp(Color("fff0db"), 0.19 if person in ["silas", "amos"] else 0.09)
	var curl := person in ["tobias", "silas"]
	var length := 86
	match person:
		"tobias": length = 72
		"finn": length = 59
		"amos": length = 101
		"silas": length = 122
		"elias": length = 171
		"cantor": length = 114
	_round(Vector3(0, -26, -68), Vector3(109, 54, 74), deep)
	for s: int in [-1, 1]:
		_lock(Vector3(151*s,133,-53), Vector3(161*s,47,-68), Vector3(121*s,7,-134), Vector3(55*s,-52,-94), 36, 34, deep)
		_lock(Vector3(141*s,85,-79), Vector3(141*s,38,-99), Vector3(102*s,-27,-152), Vector3(32*s,-length*0.76,-124), 36, 31, hair)
		_lock(Vector3(92*s,41,-121), Vector3(82*s,13,-146), Vector3(57*s,-length*0.5,-149), Vector3(7*s,-length,-117), 37, 28, tip)
		if person != "finn":
			var end := Vector3(113*s,86,-129) if curl else Vector3(97*s,46,-127)
			_lock(Vector3(5*s,77,-158), Vector3(38*s,94,-173), Vector3(64*s,53,-165), end, 17 if curl else 12, 14, hair)
		if person in ["silas", "elias"]:
			_lock(Vector3(126*s,41,-90), Vector3(140*s,-45,-116), Vector3(54*s,-98,-116), Vector3(51*s,-length,-100), 42, 44, hair)
			_lock(Vector3(36*s,1,-105), Vector3(38*s,-35,-185), Vector3(49*s,-87,-137), Vector3(8*s,-length,-124), 38, 39, tip)
		elif person == "tobias":
			for i in 4:
				var x := s * (17 + i * 27)
				_lock(Vector3(x, 20 + i * i * 3, -128), Vector3(x + s * 9, -9, -169 + i * 6),
					Vector3(x - s * 9, -60 + i * i * 3, -158), Vector3(x - s * 18, -72 + i * i * 5, -101), 25, 24, tip if i % 2 else hair)
	if person == "elias":
		_lock(Vector3(0,7,-117), Vector3(10,-53,-168), Vector3(-17,-127,-159), Vector3(19,-196,-127), 47, 41, hair)
	elif person == "silas":
		_lock(Vector3(0,10,-135), Vector3(4,-25,-185), Vector3(-5,-73,-182), Vector3(0,-102,-121), 36, 29, hair)
	else:
		_lock(Vector3(0,11,-122), Vector3(0,-22,-159), Vector3(0,-length*0.69,-149), Vector3(8,-length,-135), 40, 22, hair)
