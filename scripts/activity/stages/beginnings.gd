extends "res://scripts/activity/story_stage.gd"
## Genesis, the Christmas night and Easter morning. Timings are keyed to the
## words, while the individual figures still belong to the child's hands.

const LINEN := Color("fff2d4")
const PAPER := Color("fffbeb")
const SUNLIGHT := Color("ffd577")
const AMBER := Color("e5a34a")
const WALNUT := Color("633629")
const PINE := Color("2d654e")
const SHADE := Color("1b2f49")
const SKY := Color("b6dcde")
const CRIMSON := Color("a64537")


func present(index: int, landscape: float) -> void:
	super(index, landscape)
	# The stone's scripted roll replaces the usual slide into position.
	# Its wooden piece waits at the far end so the tomb stays open in retell.
	if story == "empty_tomb" and _pages[index].get("moment") == "roll_stone":
		var stone: DragPiece = figures.stone
		var slide: Tween = stone.get_meta(&"move_tween") if stone.has_meta(&"move_tween") else null
		if slide and slide.is_valid() and not stone.dragging:
			stone.stop_move()
			stone.set_center(ActivityStep.vec(_marks.stone.pos))


func _illustrate() -> void:
	match story:
		"creation": _first_days()
		"noah": _flood()
		"nativity": _bethlehem()
		"empty_tomb": _garden()


func _cut(edge: PackedVector2Array, color: Color, trim: Color, width := 2.0) -> void:
	draw_colored_polygon(edge, color)
	draw_polyline(edge + PackedVector2Array([edge[0]]), trim, width, true)


func _panel(r: Rect2, color: Color, trim: Color, corner := 5.0) -> void:
	_cut(BoardArt._round_rect(r, corner), color, trim)


func _spark(p: Vector2, radius: float, color: Color) -> void:
	if radius < 0.7:
		return
	var points := PackedVector2Array()
	for i in 8:
		var d := Vector2.from_angle(i * PI / 4)
		points.append(p + Vector2(0.75, 1.0) * d * radius * (0.27 if i % 2 else 1.0))
	draw_colored_polygon(points, color)


func _beams(p: Vector2, radius: Vector2, strength: float) -> void:
	if strength < 0.01:
		return
	for i in 24:
		var direction := Vector2.from_angle(TAU * i / 24 + strength * 0.13)
		var length := radius * (0.37 + 0.63 * strength) * (0.76 + 0.24 * cos(i * 2.4))
		var start := p + direction * 9
		var outer := p + direction * length
		var wedge := PackedVector2Array([start, outer, p + direction.rotated(0.12) * length])
		draw_polygon(wedge, PackedColorArray([Color(PAPER, strength * 0.9), Color(SUNLIGHT, 0), Color(SUNLIGHT, 0)]))
		if i % 3 == 0:
			_spark(outer, 5.5 * strength, Color(SUNLIGHT, 0.9))


func _leaf(root: Vector2, tip: Vector2, color: Color) -> void:
	var axis := tip - root
	var normal := axis.orthogonal() * 0.43
	var edge := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		edge.append(root + t * axis + sin(t * PI) * normal * 0.84)
	for i in range(11, 0, -1):
		var t := i / 12.0
		edge.append(root + t * axis - sin(t * PI) * normal * 0.54)
	draw_colored_polygon(edge, color)
	draw_line(root, root + axis * 0.82, color.lightened(0.27), 1.5, true)


# The seven days unfold from one gleam on the water. The tree, sun, living
# creatures and moon each keep their own place in the finished panorama.
func _first_days() -> void:
	var dawn := progress("first_light")
	var rest := progress("sabbath_rest")
	var breathe := 1.0 - rest
	for j in 4:
		var foam := PackedVector2Array()
		for i in 65:
			var x := i * 10
			var ripple := sin(x * 0.047 + elapsed * 1.55 + j * 1.7) * 4.3 * breathe
			foam.append(Vector2(180 + x, 167 + j * 24 + ripple))
		draw_polyline(foam, Color(SKY, 0.28 * (1 - dawn)), 2.5, true)
	if staged("light"):
		var center := at("light")
		var size := 1.0 - 0.56 * smoothstep(1, 3, light)
		claim("light", center, Vector2(112, 110) * size)
		_beams(center, Vector2(85, 91) * size, dawn)
		glow(center, (43 + 42 * dawn) * size, Color(SUNLIGHT, 0.69))
		_spark(center, (14 + 37 * dawn) * size, PAPER)
		draw_circle(center, (6 + 11 * dawn) * size, PAPER, true, -1, true)
	if page == 1 and dawn > 0:
		for i in 14:
			var p := Vector2(230 + i * 45, 175 + 35 * sin(i * 3.8))
			_spark(p, 13 * smoothstep(i / 17.0, i / 17.0 + 0.2, dawn), LINEN)
	if staged("sky"):
		var sky := at("sky")
		claim("sky", sky, Vector2(140, 64))
		_cloudlet(sky, 1, 0.85)
		_cloudlet(Vector2(641, 137), 0.69, 0.6)
	if staged("plants"):
		var orchard := at("plants")
		claim("plants", orchard - Vector2(0, 25), Vector2(161, 145))
		_tree(orchard, progress("fruit_trees"))
	var dusk := progress("stars_appear")
	if staged("sun"):
		var sun := at("sun")
		_beams(sun, Vector2(91, 71), dusk)
		peg("sun", sun, 1.35 + 0.62 * dusk, 0.24 * dusk)
	if staged("moon"):
		var moon := at("moon")
		peg("moon", moon, 1.75)
		for i in 19:
			var pos := Vector2(480 + i * 23, 56 + 59 * absf(sin(i * 3.9)))
			var twinkle := 8 + 2.4 * sin(elapsed * 1.7 + i * 3) * breathe
			_spark(pos, twinkle * smoothstep(0.03 * i, 0.4 + 0.03 * i, dusk), LINEN)
	var alive := progress("sea_and_sky")
	if staged("fish"):
		var school := at("fish") + Vector2(-80 * alive, 10 * sin(elapsed * 1.32) * breathe)
		peg("fish", school, 1.48, 0.11 * sin(elapsed * 1.33) * breathe)
		if alive > 0.06:
			_whale(Vector2(647 - alive * 118, 223 - alive * 33), alive, breathe)
	if staged("bird"):
		var bird := at("bird") + Vector2(-52 * alive, -17 * sin(elapsed * 1.52) * breathe)
		if claim("bird", bird, Vector2(102, 74)):
			_bird(bird, 0.88, Color("efb967"), false, breathe)
	peg("animals", at("animals"), 1.55)
	peg("man", at("man"), 1.45)
	peg("woman", at("woman"), 1.45)
	if rest > 0:
		for i in 15:
			var p := Vector2(123 + 54 * i, 321 + 12 * sin(i * 0.46))
			_spark(p, rest * (10 if i % 2 else 5), SUNLIGHT)


func _cloudlet(p: Vector2, size: float, opacity: float) -> void:
	var cloud := Color(LINEN, opacity)
	for part: Vector3 in [Vector3(-37, -4, 23), Vector3(-6, -10, 33), Vector3(29, -4, 23), Vector3(50, -1, 13)]:
		oval(p + Vector2(part.x, part.y) * size, Vector2(part.z, part.z * 0.89) * size, cloud)
	oval(p + Vector2(0, 8 * size), Vector2(70, 13) * size, cloud)


func _tree(p: Vector2, growth: float) -> void:
	oval(p + Vector2(0, 34), Vector2(56, 9), Color(SHADE, 0.35))
	_cut(PackedVector2Array([p + Vector2(-14, 34), p + Vector2(-6, -42), p + Vector2(6, -42), p + Vector2(14, 34)]), Color("a7683a"), WALNUT)
	for i in 5:
		var branch := Vector2.from_angle(-PI + i * PI / 4) * (20 + 28 * growth)
		var crown := p + Vector2(0, -12) + branch
		draw_line(p, crown, Color("995537"), 7, true)
		var radius := 20 + 12 * growth
		draw_circle(crown, radius, PINE if i % 2 == 0 else Color("558044"), true, -1, true)
		draw_arc(crown, radius - 5, 3.4, 4.97, 10, Color("93b64e"), 3, true)
		for j in 3:
			var fruit := crown + Vector2.from_angle(i + j * 2.1) * 14
			draw_circle(fruit, 7 * growth, Color("ee673d") if j % 2 else AMBER, true, -1, true)
			draw_circle(fruit - Vector2(2, 2), 2 * growth, LINEN, true, -1, true)


func _whale(p: Vector2, size: float, motion: float) -> void:
	var blue := Color("245779")
	var bob := sin(elapsed * 2.2) * motion
	draw_set_transform(p, bob * 0.04, Vector2.ONE * size)
	var tail := Vector2(78, -9 + bob * 10)
	draw_line(Vector2(22, 2), tail, blue, 16, true)
	_leaf(tail, tail + Vector2(28, -20), blue)
	_leaf(tail, tail + Vector2(-18, -31), blue)
	oval(Vector2.ZERO, Vector2(61, 30), blue)
	oval(Vector2(-5, 14), Vector2(46, 14), SKY)
	_leaf(Vector2(0, 5), Vector2(30, 29), Color("326a87"))
	draw_circle(Vector2(-35, -6), 4.4, SHADE)
	draw_circle(Vector2(-36, -7), 1.6, PAPER)
	draw_arc(Vector2(-44, -5), 16, 1.1, 2.48, 12, SHADE, 2.1, true)
	for i in 5:
		var t := fposmod(elapsed * 0.65 + i * 0.2, 1.0) if motion > 0.6 else 0.5
		var drop := Vector2(-16 + (i - 2) * t * 9, -30 - 29 * sin(t * PI))
		draw_circle(drop, 3 * sin(t * PI) * motion, SKY, true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _bird(p: Vector2, size: float, color: Color, leaf: bool, motion: float) -> void:
	var flap := 0.5 + 0.5 * sin(elapsed * 5.6) * motion
	draw_set_transform(p, 0, Vector2.ONE * size)
	_leaf(Vector2(8, 3), Vector2(48, -9), color.darkened(0.16))
	oval(Vector2.ZERO, Vector2(32, 15), color)
	draw_circle(Vector2(-24, -8), 14, color, true, -1, true)
	draw_circle(Vector2(-28, -10), 3, SHADE)
	draw_colored_polygon(PackedVector2Array([Vector2(-36, -10), Vector2(-49, -4), Vector2(-36, -2)]), AMBER)
	for i in 4:
		var tip := Vector2(3 + 9 * i, -45 + 4 * i).rotated((1 - flap) * 1.6)
		_leaf(Vector2(-10, 3), tip, color.darkened(0.18 - i * 0.06))
	if leaf:
		draw_line(Vector2(-46, -5), Vector2(-57, 12), PINE, 2, true)
		_leaf(Vector2(-52, 4), Vector2(-72, 0), Color("96c963"))
		_leaf(Vector2(-52, 4), Vector2(-42, 17), PINE)
	draw_set_transform(Vector2.ZERO)


func _flood() -> void:
	var water := smoothstep(0.55, 1, light)
	var rise := sin(elapsed * 1.53) * water
	if staged("rainbow"):
		var bow := at("rainbow")
		if claim("rainbow", bow, Vector2(412, 152)):
			_promise(bow, progress("rainbow"))
	if staged("ark"):
		var boat := at("ark") + Vector2(0, 7 * rise)
		var size := 0.8 if boat.x > 610 else 1.0
		if claim("ark", boat, Vector2(377, 186) * size):
			draw_set_transform(boat, 0.035 * rise, Vector2.ONE * size)
			_ark(progress("close_ark"))
			draw_set_transform(Vector2.ZERO)
		if water > 0:
			for j in 3:
				var foam := PackedVector2Array()
				for i in 66:
					var x := -210 + i * 6.5
					foam.append(boat + Vector2(x, 62 + j * 12 + 4 * sin(x * 0.08 + elapsed * 2 + 3 * j)))
				draw_polyline(foam, Color(SKY, water * (0.9 - j * 0.23)), 3, true)
	for id: String in ["noah", "wife", "animals"]:
		peg(id, at(id), 1.43)
	if claim("waves", at("waves"), Vector2(145, 91)):
		_waves(at("waves"), rise)
	if staged("dove"):
		var second := page >= 8
		var flight := progress("olive_leaf" if second else "dove_returns")
		var p := at("dove")
		var returning := sin(flight * PI)
		p += Vector2(-279 * returning, 48 * returning + 23 * sin(TAU * flight))
		if claim("dove", p, Vector2(102, 82)):
			var with_leaf := second and flight >= 0.5
			_bird(p, 0.99, PAPER, with_leaf, 0.32 + 0.68 * returning)


func _waves(p: Vector2, rise: float) -> void:
	draw_set_transform(p + Vector2(0, 7 * rise), 0.06 * rise)
	for i in 3:
		var base := Vector2(-54 + i * 18, 3 + i * 17)
		var line := PackedVector2Array()
		for j in 26:
			var t := j / 25.0
			line.append(base + Vector2(t * 93, -sin(PI * t) * (28 - i * 4)))
		var right := line[-1]
		for j in 21:
			var t := j / 20.0
			line.append(right + Vector2(t * 28, -sin(t * 2.55) * 18))
		draw_polyline(line, SHADE, 18, true)
		draw_polyline(line, Color("51a9b6"), 13, true)
		draw_polyline(line, LINEN, 4, true)
		var curl := line[18]
		draw_arc(curl, 14, -1.9, 2.8, 19, LINEN, 4, true)
	draw_set_transform(Vector2.ZERO)


func _ark(closed: float) -> void:
	# Hand-laid overlapping timbers, a plank door and a listening window.
	oval(Vector2(0, 66), Vector2(144, 12), Color(SHADE, 0.4))
	_panel(Rect2(-141, -62, 282, 84), Color("c07845"), WALNUT)
	for i in 6:
		var y := -53 + i * 10
		draw_line(Vector2(-139, y), Vector2(139, y), Color("9e5437"), 2)
	_cut(PackedVector2Array([Vector2(-170, -55), Vector2(-119, -104), Vector2(97, -104), Vector2(161, -55)]), CRIMSON, WALNUT, 3)
	for j in 7:
		var x := -108 + 32 * j
		draw_line(Vector2(x, -102), Vector2(x - 26, -58), Color("d6784d"), 3, true)
	_cut(PackedVector2Array([Vector2(26, -54), Vector2(96, -104), Vector2(159, -54)]), Color("e7ae64"), WALNUT, 3)
	draw_circle(Vector2(95, -73), 11, WALNUT)
	draw_circle(Vector2(95, -73), 7, SUNLIGHT)
	for x: int in [-112, -70, 64, 108]:
		_panel(Rect2(x - 13, -44, 26, 31), Color("523634"), Color("edb974"), 3)
		draw_rect(Rect2(x - 8, -38, 16, 16), Color("eca650"))
		draw_line(Vector2(x, -40), Vector2(x, -21), WALNUT, 3)
		draw_line(Vector2(x - 10, -29), Vector2(x + 10, -29), WALNUT, 3)
	for k in 5:
		var top := k * 14.0 - 1
		var upper := 186 - k * 12.0
		var lower := upper - 15
		var strake := PackedVector2Array([Vector2(-upper, top - 14), Vector2(0, top - 4), Vector2(upper, top - 14), Vector2(lower, top), Vector2(0, top + 11), Vector2(-lower, top)])
		_cut(strake, Color("a45931") if k % 2 else Color("c37c46"), WALNUT)
		for side: int in [-1, 1]:
			draw_circle(Vector2(side * (lower - 12), top - 6), 2.8, AMBER)
	for x: int in [-173, 173]:
		draw_circle(Vector2(x, -14), 8, WALNUT)
		draw_circle(Vector2(x, -14), 5, AMBER)
	draw_circle(Vector2(0, -20), 39, WALNUT)
	draw_rect(Rect2(-39, -20, 78, 75), WALNUT)
	_panel(Rect2(-35, -35, 70, 90), Color("392b25"), WALNUT)
	var height := 86 * closed
	if height > 0.8:
		var door := Rect2(-33, -33, 66, height)
		draw_rect(door, Color("da9753"))
		for x: int in [-23, -12, 0, 12, 23]:
			draw_line(Vector2(x, -33), Vector2(x, -33 + height), Color("995a31"), 2)
		draw_rect(Rect2(-33, height - 37, 66, 6), Color("72412c"))
		draw_dashed_line(Vector2(-33, -29), Vector2(33, -29), LINEN, 2, 4)
	if closed < 1:
		var y := 56 + 40 * (1 - closed)
		_cut(PackedVector2Array([Vector2(-34, 55), Vector2(34, 55), Vector2(49, y), Vector2(-49, y)]), Color("c3956a"), WALNUT)


func _promise(p: Vector2, amount: float) -> void:
	var foot := p + Vector2(0, 50)
	if amount < 1.0:
		for i in 35:
			var d := Vector2.from_angle(PI + i * PI / 34.0)
			draw_circle(foot + d * Vector2(194, 106), 2.4, Color(LINEN, 0.72 * (1 - amount)), true, -1, true)
	var colors := ["ea6a69", "ef9753", "f5cc63", "67b883", "6bbfce", "7d86ca", "ac85ce"]
	if amount > 0.02:
		for j in 7:
			var arc := PackedVector2Array()
			for i in 57:
				var angle := PI * (1 + amount * i / 56.0)
				arc.append(foot + Vector2.from_angle(angle) * Vector2(219 - 8 * j, 131 - 8 * j))
			draw_polyline(arc, Color(colors[j]), 9.1, true)
			if j == 2:
				for i in range(1, 55, 3):
					draw_line(arc[i], arc[i].lerp(arc[i + 1], 0.42), Color(PAPER, amount * 0.85), 2, true)
		var tip := foot + Vector2.from_angle(PI * (1 + amount)) * Vector2(186, 105)
		_spark(tip, 26 * sin(PI * amount), PAPER)
	for x: int in [-197, 197]:
		_cloudlet(foot + Vector2(x, 0), 0.74, 0.92)


# The same feathered wings shelter both messengers. At Bethlehem, the
# shepherds see the light spread from one angel to the whole sky.
func _angel(center: Vector2, opening: float) -> void:
	if not staged("angel"):
		return
	var p := center + Vector2(0, 3 * sin(elapsed * 1.6))
	glow(p, 81, Color(LINEN, 0.38 + opening * 0.36))
	for side: int in [-1, 1]:
		var shoulder := p + Vector2(side * 14, -4)
		for i in 5:
			var angle := 1.22 - 1.85 * opening + i * 0.24
			var tip := shoulder + Vector2(side * cos(angle), sin(angle)) * (82 - i * 8)
			_leaf(shoulder, tip, PAPER.lerp(SKY, i * 0.17))
	peg("angel", p, 1.41)
	draw_arc(p - Vector2(0, 32), 25, PI, TAU, 20, SUNLIGHT, 3, true)


func _bethlehem() -> void:
	var cradle := progress("manger_glow")
	var glory := progress("angel_wings")
	var treasure := progress("mary_remembers")
	if page > 0:
		# A lamplit courtyard beneath the town. Keep the room open to the road.
		var room := Rect2(290, 174, 312, 118)
		_panel(room, Color("ad7752"), WALNUT, 24)
		for i in 6:
			var x := 298 + i * 52
			_panel(Rect2(x, 184, 36, 105), Color("805043"), Color("bc8156"), 12)
		_panel(Rect2(278, 167, 336, 18), Color("98552e"), WALNUT)
		draw_dashed_line(Vector2(283, 173), Vector2(610, 173), AMBER, 2, 7)
		oval(Vector2(442, 288), Vector2(165, 23), Color("c79954"))
		for i in 28:
			var start := Vector2(304 + 10 * i, 293 + 6 * sin(i * 0.88))
			draw_line(start, start + Vector2(15, -5), SUNLIGHT, 2, true)
		for x: int in [304, 585]:
			_panel(Rect2(x - 10, 186, 20, 33), Color("5f3831"), WALNUT, 3)
			draw_rect(Rect2(x - 6, 191, 12, 21), SUNLIGHT)
			glow(Vector2(x, 201), 38, Color(AMBER, 0.57))
	peg("mary", at("mary"), 1.42, 0.09 * cradle)
	peg("joseph", at("joseph"), 1.52, -0.07 * cradle)
	if staged("manger"):
		var p := at("manger")
		glow(p - Vector2(0, 22), 94, Color(SUNLIGHT, 0.95 * cradle))
		_beams(p - Vector2(0, 23), Vector2(80, 79), cradle)
		if claim("manger", p, Vector2(147, 115)):
			_manger(p, cradle)
		if staged("mary") and page == 10:
			var star := (p - Vector2(27, 18)).lerp(at("mary"), treasure)
			glow(star, 33, Color(SUNLIGHT, 0.88 * treasure))
			_spark(star, 14 * treasure, PAPER)
	for id: String in ["shepherd_a", "shepherd_b", "sheep"]:
		peg(id, at(id), 1.33)
	if staged("angel"):
		_beams(at("angel"), Vector2(165, 81), glory)
		_angel(at("angel"), glory)
		var choir := progress("heavenly_host")
		if choir > 0.03:
			for i in 7:
				var center := Vector2(217 + i * 61, 82 - 11 * sin(i * 1.72))
				if i >= 3:
					center = Vector2(552 + (i - 3) * 49, 102 - 10 * (i - 3))
				var a := smoothstep(0.06 * i, 0.48 + 0.06 * i, choir)
				if a < 0.08:
					continue
				var pos := center + Vector2(0, 23 * (1 - a) + 2 * sin(elapsed + i))
				glow(pos, 32, Color(SUNLIGHT, 0.68 * a))
				for side: int in [-1, 1]:
					_leaf(pos, pos + Vector2(side * 24, -12) * a, LINEN)
				_leaf(pos - Vector2(0, 6 * a), pos + Vector2(0, 18 * a), PAPER)
				draw_circle(pos - Vector2(0, 10 * a), 7 * a, SUNLIGHT, true, -1, true)


func _manger(p: Vector2, shine: float) -> void:
	draw_set_transform(p, 0.036 * sin(PI * shine))
	for side: int in [-1, 1]:
		var foot := Vector2(45 * side, 41)
		draw_line(foot, -foot * 0.76, WALNUT, 13, true)
		draw_line(foot, -foot * 0.76, Color("d09b54"), 8, true)
	oval(Vector2(0, -9), Vector2(62, 22), Color("c59044"))
	for i in 16:
		var stem := Vector2(i * 8 - 61, -3)
		draw_line(stem, stem + Vector2(-11 + i, -21 + 4 * sin(i * 12.8)), SUNLIGHT, 3, true)
	_cut(PackedVector2Array([Vector2(-67, -7), Vector2(67, -7), Vector2(44, 21), Vector2(-44, 21)]), Color("9c5428"), WALNUT, 3)
	draw_line(Vector2(-65, -5), Vector2(65, -5), Color("edb363"), 6, true)
	oval(Vector2(7, -19), Vector2(39, 17), PAPER)
	for i in 3:
		var x := 2 + i * 11
		draw_line(Vector2(x, -33), Vector2(x - 12, -5), Color("bebfae"), 3, true)
	var head := Vector2(-28, -26)
	draw_circle(head, 20, LINEN, true, -1, true)
	draw_circle(head, 16, Color("d69861"), true, -1, true)
	for x: int in [-6, 6]:
		draw_arc(head + Vector2(x, -1), 3, 0.24, 2.87, 10, WALNUT, 1.6, true)
	draw_set_transform(Vector2.ZERO)


func _garden() -> void:
	var dawn := progress("dawn")
	var open := progress("roll_stone")
	var risen := progress("he_is_risen")
	var greeting := progress("greetings")
	var doorway := Vector2(720, 206)
	if staged("sun"):
		var sun := at("sun")
		_beams(sun, Vector2(91, 59), dawn)
		peg("sun", sun, 1.3 + 0.79 * dawn, 0.35 * dawn)
		for i in 11:
			var point := Vector2(240 + i * 39, 143 + 23 * sin(i * 0.73))
			_spark(point, 8 * smoothstep(i * 0.06, 0.33 + i * 0.06, dawn) * (1 - risen), SUNLIGHT)
	# Limestone blocks cut into the rock around an empty burial ledge.
	_panel(Rect2(624, 115, 192, 134), Color("ac8d72"), Color("6c5145"), 33)
	for row in 4:
		for x: int in [618, 780]:
			_panel(Rect2(x, 128 + 30 * row, 42, 27), Color("d8b98b"), Color("8d6950"))
	_panel(Rect2(631, 104, 180, 29), Color("dfc093"), Color("88654f"), 12)
	_panel(Rect2(662, 137, 116, 107), Color("8a6853"), Color("674a40"), 16)
	_panel(Rect2(677, 154, 86, 87), SHADE.lerp(Color("eaad5a"), risen), Color("482f2b"), 23)
	_panel(Rect2(683, 211, 74, 21), Color("756758").lerp(LINEN, risen), Color("675445"), 6)
	if open > 0:
		glow(doorway, 88, Color(SUNLIGHT, 0.8 * risen))
		_beams(doorway, Vector2(129, 113), risen)
	if staged("stone"):
		var p := doorway.lerp(at("stone"), open) + Vector2.UP * (sin(open * PI) * 11)
		if claim("stone", p, Vector2(120, 120)):
			oval(p + Vector2(0, 56), Vector2(61, 12), Color(SHADE, 0.38))
			draw_circle(p, 60, Color("6e584b"), true, -1, true)
			draw_circle(p, 56, Color("bca993"), true, -1, true)
			draw_circle(p, 45, Color("9f8874"), true, -1, true)
			draw_arc(p, 51, 3.3, 5.29, 26, LINEN, 3.5, true)
			for i in 9:
				var a := TAU * i / 9 + 2.65 * open
				draw_arc(p, 37, a, a + 0.4, 6, Color("c7b49a"), 4, true)
			draw_line(p, p + Vector2.from_angle(2.65 * open - 1.5) * 30, Color("806b59"), 3, true)
	if staged("angel"):
		_angel(at("angel") - Vector2(0, 43 * (1 - open)), open)
	var flowers := [Vector2(87, 305), Vector2(134, 309), Vector2(542, 313), Vector2(591, 303), Vector2(744, 306), Vector2(793, 315), Vector2(925, 304)]
	for i in flowers.size():
		var growth := smoothstep(i * 0.08, 0.5 + i * 0.08, risen)
		if growth > 0.04:
			_lilies(flowers[i], growth * (1.0 if i % 2 == 0 else 0.68))
	if staged("jesus"):
		var p := at("jesus")
		glow(p, 108, Color(SUNLIGHT, 0.77 * greeting))
		_beams(p - Vector2(0, 40), Vector2(126, 115), greeting)
		peg("jesus", p, 1.7 + 0.37 * greeting)
	for id: String in ["mary_m", "mary_o"]:
		peg(id, at(id) + Vector2(0, greeting * 9), 1.43, -0.32 * greeting)


func _lilies(p: Vector2, size: float) -> void:
	for i in 3:
		var bud := p + Vector2((i - 1) * 21, -27 - 20 * (i % 2)) * size
		draw_line(p, bud, PINE, 4 * size, true)
		_leaf(p, bud + Vector2((i - 1) * size * 15, 16 * size), Color("8eb354"))
		for j in 3:
			_leaf(bud, bud + Vector2((j - 1) * 10, -12 - j % 2 * 5) * size, LINEN)
		draw_circle(bud - Vector2(0, 5 * size), 3.4 * size, AMBER, true, -1, true)
