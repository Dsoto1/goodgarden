class_name Icon
extends RefCounted
## Illustrated stamps with vector fallbacks for the remaining symbols.
## Buttons carry one beside their words (see IconButton), so a
## child who can't read yet can still tell "yes" from "not yet".

const INK := Color("5a3d28")
const _PetIcons := preload("res://scripts/ui/pet_icons.gd")
const _CalendarIcons := preload("res://scripts/ui/calendar_icons.gd")


## Three 400 px sheets. Keep a single cropped region per picture, including
## repeated stamps on a calendar or journal page. Load each sheet on demand.
const STAMPS := {
	"keepsakes": [
		"seedling", "lock", "settings", "next", "door",
		"journal", "letter", "tree", "talk", "book",
		"sun", "sheep", "bird", "cat", "heart",
		"sunflower", "pumpkin", "bean", "poppy", "strawberry",
		"lavender", "sweetpea", "thrift", "yes", "lens",
	],
	"village": [
		"home", "chapel", "village", "map", "bible",
		"dog", "pig", "bunny", "hen", "fish",
		"piano", "music", "bells", "drum", "speaker",
		"star", "apple", "bread", "water", "flower",
		"present", "paint", "lantern", "moon", "pets",
	],
	"play": [
		"wonder", "bun", "boat", "bridge", "flag",
		"cow", "clap", "whistle", "cross", "sit",
		"egg", "kite", "letters", "snowman", "hammer",
		"coin", "leaf", "mill", "box", "picnic",
		"teddy", "butterfly", "walk", "calendar", "bouquet",
	],
}
static var _stamps := {}


static func stamp(kind: String) -> Texture2D:
	if kind == "rose":
		# As with the endpaper, import the SVG before its first use.
		if not _stamps.has(kind):
			_stamps[kind] = load("res://assets/storybook/rose.svg")
		return _stamps[kind]
	if kind == "daisy" or kind == "bee":
		return preload("res://scripts/activity/activity_art.gd").picture("pressed_daisy" if kind == "daisy" else kind)
	if not _stamps.has(kind):
		_stamps[kind] = null
		for sheet: String in STAMPS:
			var index: int = STAMPS[sheet].find(kind)
			if index >= 0:
				_stamps[kind] = preload("res://scripts/ui/storybook.gd").cell(sheet, index, 5, 5)
				break
	return _stamps[kind]


## A ring of `count` dashes, each as long as `share` of its turn, in one piece:
## as arcs of their own every dash is three shapes for the graphics chip.
static func dashes(ci: CanvasItem, c: Vector2, radius: float, count: int, share: float, colours: Array, width: float) -> void:
	const BENDS := 4
	var points := PackedVector2Array()
	var shades := PackedColorArray()
	var corners := PackedInt32Array()
	var soft := 1.0 / radius # the edges fade over a pixel, as for any smooth line
	for k in count:
		var from := TAU * k / count
		var angles: Array[float] = [from - soft]
		for i in BENDS + 1:
			angles.append(from + TAU * share / count * i / BENDS)
		angles.append(angles[-1] + soft)
		var colour: Color = colours[k % colours.size()]
		for i in angles.size():
			var way := Vector2.from_angle(angles[i])
			var end := i == 0 or i == angles.size() - 1
			for j in 4:
				points.append(c + way * (radius + [-0.5, -0.5, 0.5, 0.5][j] * width + [-1.0, 0.0, 0.0, 1.0][j]))
				shades.append(Color(colour, 0.0) if end or j == 0 or j == 3 else colour)
			if i > 0:
				var at := points.size() - 8
				for j in 3:
					corners.append_array([at + j, at + j + 1, at + j + 4, at + j + 1, at + j + 5, at + j + 4])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), corners, points, shades)


static func draw(ci: CanvasItem, kind: String, r: Rect2, color := INK) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return # not laid out yet
	var picture := stamp("next" if kind == "back" else "bird" if kind == "bluebird" else kind)
	if picture:
		var edge := minf(r.size.x, r.size.y)
		var dest := Rect2(r.get_center() - Vector2.ONE * edge * 0.5, Vector2.ONE * edge)
		if kind == "back":
			dest.size.x = -edge
		ci.draw_texture_rect(picture, dest, false, Color(1, 1, 1, color.a))
		return
	if _PetIcons.draw(ci, kind, r, color) or _CalendarIcons.draw(ci, kind, r, color):
		return
	if kind.begins_with("sign_"): # the cut-out on a pen's sign
		SignShapes.draw(ci, kind.substr(5), r)
		return
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y)
	match kind:
		"backpack", "backpack_open":
			# A canvas pack with a leather flap and a sprout on its pocket.
			var opened := kind == "backpack_open"
			var rim := Color("563827")
			var cloth := Color("438878")
			var hide_color := Color("c77b3f")
			ci.draw_arc(c + Vector2(0, -0.29) * s, s * 0.16, PI, TAU, 14, rim, s * 0.055, true)
			for side: float in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(side * 0.34, 0.18) * s, 0.137 * s, rim)
				ci.draw_circle(c + Vector2(side * 0.34, 0.18) * s, 0.106 * s, hide_color)
			_pack_patch(ci, c, s, Rect2(-0.37, -0.34, 0.74, 0.79), cloth, 0.14)
			if opened:
				_pack_patch(ci, c, s, Rect2(-0.34, -0.46, 0.68, 0.28), hide_color, 0.1)
				_pack_patch(ci, c, s, Rect2(-0.35, -0.23, 0.70, 0.18), rim, 0.09)
			else:
				_pack_patch(ci, c, s, Rect2(-0.38, -0.34, 0.76, 0.32), hide_color, 0.105)
				for x: float in [-0.23, 0.23]:
					_pack_patch(ci, c, s, Rect2(x - 0.045, -0.31, 0.09, 0.36), Color("8a462b"), 0.03)
					ci.draw_circle(c + Vector2(x, -0.06) * s, s * 0.042, Color("ffd374"))
			_pack_patch(ci, c, s, Rect2(-0.245, 0.08, 0.49, 0.29), Color("ffda86"), 0.06)
			draw(ci, "seedling", Rect2(c + Vector2(-0.125, 0.095) * s, Vector2.ONE * s * 0.25))
		"piano":
			_pack_patch(ci, c, s, Rect2(-0.46,-0.34,0.92,0.7), Color("925539"), 0.09)
			for i in 5:
				_pack_patch(ci, c, s, Rect2(-0.415+i*0.166,-0.17,0.17,0.48), Color("fff8dc"), 0.035)
			for i in [1,2,4]:
				ci.draw_rect(Rect2(c+s*Vector2(-0.47+i*0.166,-0.18),Vector2(0.105,0.29)*s),Color("362536"))
		"waltz":
			draw(ci, "sheep", Rect2(c - Vector2(0.46, 0.31) * s, Vector2.ONE * s * 0.8), color)
			draw(ci, "music", Rect2(c + Vector2(0.04, -0.48) * s, Vector2.ONE * s * 0.46), color)
		"bells":
			ci.draw_circle(c + Vector2.UP * s * 0.3, 0.095*s, color)
			ci.draw_circle(c + Vector2.DOWN * s * 0.28, 0.11*s, Color("a45426"))
			ci.draw_colored_polygon(_oval(c, Vector2(0.25,0.31)*s), Color("efaa31"))
			_pack_patch(ci,c,s,Rect2(-0.35,0.14,0.7,0.13),Color("ffd562"),0.06)
			ci.draw_arc(c,0.18*s,PI,PI*1.45,10,Color("fff3b4"),0.06*s,true)
		"bauble":
			# Something to hang on the Christmas tree.
			ci.draw_arc(c + Vector2.UP * 0.35 * s, 0.07 * s, 0.0, TAU, 12, color, 0.045 * s, true)
			_pack_patch(ci, c, s, Rect2(-0.09, -0.29, 0.18, 0.1), Color("efb53a"), 0.03)
			ci.draw_circle(c + Vector2.DOWN * 0.1 * s, 0.3 * s, Color("cf3a44"))
			ci.draw_line(c + Vector2(-0.27, 0.13) * s, c + Vector2(0.27, 0.13) * s, Color("ffdc7a"), 0.075 * s, true)
			ci.draw_arc(c + Vector2.DOWN * 0.1 * s, 0.21 * s, PI * 1.05, PI * 1.4, 8, Color("ffffffcc"), 0.05 * s, true)
		"star":
			var points := PackedVector2Array()
			for i in 10:
				points.append(c + Vector2.UP.rotated(PI / 5.0 * i) * s * (0.42 if i % 2 == 0 else 0.19))
			ci.draw_colored_polygon(points, Color("f3bb3c"))
			ci.draw_circle(c, 0.1 * s, Color("ffe39a"))
		"present":
			_pack_patch(ci, c, s, Rect2(-0.32, -0.1, 0.64, 0.46), Color("cf3a44"), 0.04)
			ci.draw_rect(Rect2(c + Vector2(-0.06, -0.1) * s, Vector2(0.12, 0.46) * s), Color("ffdc7a"))
			for side: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(_oval(c + Vector2(side * 0.14, -0.22) * s, Vector2(0.15, 0.09) * s), Color("efb53a"))
			ci.draw_circle(c + Vector2.UP * 0.18 * s, 0.07 * s, Color("ffdc7a"))
		"drum":
			_pack_patch(ci,c,s,Rect2(-0.35,-0.12,0.70,0.45),Color("b84b44"),0.07)
			for i in 4:
				ci.draw_line(c+Vector2(-0.32+i*0.16,0.04 if i%2 else 0.29)*s,c+Vector2(-0.16+i*0.16,0.29 if i%2 else 0.04)*s,Color("ffdb72"),0.044*s,true)
			ci.draw_colored_polygon(_oval(c+Vector2.UP*0.1*s,Vector2(0.35,0.13)*s),Color("ffdb99"))
			for side in [-1,1]:
				ci.draw_line(c+Vector2(side*0.36,-0.42)*s,c+Vector2(side*0.1,-0.12)*s,color,0.045*s,true)
				ci.draw_circle(c+Vector2(side*0.1,-0.12)*s,0.066*s,Color("8e4428"))
		"clap":
			for side in [-1,1]:
				ci.draw_circle(c+Vector2(side*0.14,0.11)*s,0.155*s,Color("ec9955"))
				for i in 4:
					var start := c+Vector2(side*(0.04+i*0.07),0.12)*s
					ci.draw_line(start,start+Vector2(-side*0.065,-0.36+i*0.034)*s,Color("bd693f"),0.056*s,true)
				ci.draw_line(c+Vector2(side*0.14,-0.31)*s,c+Vector2(side*0.23,-0.43)*s,Color("f2a61a"),0.05*s)
		"whistle":
			_pack_patch(ci,c,s,Rect2(-0.16,-0.2,0.59,0.22),Color("65beb1"),0.05)
			ci.draw_circle(c+Vector2(-0.15,0.04)*s,0.265*s,color)
			ci.draw_circle(c+Vector2(-0.15,0.04)*s,0.215*s,Color("4db6ad"))
			ci.draw_circle(c+Vector2(-0.15,0.04)*s,0.10*s,Color("fff4ce"))
			ci.draw_line(c+Vector2(0,-0.24)*s,c+Vector2(0.08,-0.42)*s,color,0.048*s)
		"bobble":
			# A knitted red hat over a small face.
			ci.draw_circle(c+Vector2.DOWN*0.12*s,0.27*s,Color("f3c692"))
			for side in [-1,1]:
				ci.draw_circle(c+Vector2(side*0.1,0.14)*s,0.036*s,color)
			var wool := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				wool.append(c+Vector2(cos(a)*0.3,0.0+sin(a)*0.32)*s)
			ci.draw_colored_polygon(wool,Color("d8453c"))
			ci.draw_line(c+Vector2(-0.33,0.0)*s,c+Vector2(0.33,0.0)*s,Color("fff6e4"),0.13*s,true)
			ci.draw_circle(c+Vector2(0,-0.36)*s,0.1*s,Color("fff6e4"))
		"straw", "cap", "scarf", "crown", "bow", "bare":
			var fill: Color = {"straw": Color("edb944"), "cap": Color("5989c5"), "scarf": Color("ce5244"), "crown": Color("66884a"), "bow": Color("ee6484"), "bare": Color("804d31")}[kind]
			ci.draw_circle(c+Vector2.DOWN*0.08*s,0.29*s,Color("f3c692"))
			for side in [-1,1]:
				ci.draw_circle(c+Vector2(side*0.11,0.08)*s,0.04*s,color)
			ci.draw_arc(c+Vector2.DOWN*0.04*s,0.266*s,PI,TAU,20,fill,s*0.15,true)
			if kind in ["straw","cap"]:
				ci.draw_line(c+Vector2(-0.4,-0.04)*s,c+Vector2(0.4 if kind=="straw" else 0.16,-0.04)*s,fill,0.1*s)
			if kind == "crown":
				for i in 5:
					ci.draw_circle(c+Vector2.from_angle(PI*1.1+i*0.2*PI)*0.32*s,0.09*s,Color.WHITE)
			if kind == "bow":
				for side in [-1,1]:
					ci.draw_circle(c+Vector2(side*0.11,-0.3)*s,0.13*s,fill)
				ci.draw_circle(c+Vector2.UP*0.30*s,0.065*s,Color("bd3453"))
		"cloth_cream", "cloth_blue", "cloth_red", "cloth_green", "cloth_gold", "cloth_purple":
			var shirt := PackedVector2Array()
			for q in [Vector2(-0.23,0.36),Vector2(-0.23,0),Vector2(-0.37,0.06),Vector2(-0.45,-0.18),Vector2(-0.15,-0.35),Vector2(0,-0.23),Vector2(0.15,-0.35),Vector2(0.45,-0.18),Vector2(0.37,0.06),Vector2(0.23,0),Vector2(0.23,0.36)]:
				shirt.append(c+q*s)
			ci.draw_colored_polygon(shirt,Palette.color(kind))
			ci.draw_polyline(shirt+PackedVector2Array([shirt[0]]),color,1.6,true)
		"music":
			# Two quavers joined by a beam.
			var notes := [c + Vector2(-0.22, 0.24) * s, c + Vector2(0.2, 0.16) * s]
			for n: Vector2 in notes:
				ci.draw_circle(n, 0.1 * s, Color("8a63c9"))
				ci.draw_line(n + Vector2(0.09, 0) * s, n + Vector2(0.09, -0.48) * s, color, 2.5)
			ci.draw_line(notes[0] + Vector2(0.09, -0.48) * s, notes[1] + Vector2(0.09, -0.48) * s, color, 4.0)
		"journal":
			for side: float in [-1.0, 1.0]:
				var page := PackedVector2Array([c + Vector2(0, -0.3) * s, c + Vector2(side * 0.42, -0.36) * s, c + Vector2(side * 0.42, 0.3) * s, c + Vector2(0, 0.36) * s])
				ci.draw_colored_polygon(page, Color("f3e3c0"))
				ci.draw_polyline(page + PackedVector2Array([page[0]]), color, 2.0)
				for i in 3:
					var y := -0.15 + i * 0.13
					ci.draw_line(c + Vector2(side * 0.1, y) * s, c + Vector2(side * 0.33, y - 0.02) * s, Color(color, 0.6), 1.5)
			ci.draw_line(c + Vector2(0, -0.3) * s, c + Vector2(0, 0.36) * s, color, 2.0)
		"map":
			var pts := PackedVector2Array()
			for i in 4:
				pts.append(c + Vector2(-0.42 + i * 0.28, -0.32 + (i % 2) * 0.08) * s)
			for i in range(3, -1, -1):
				pts.append(c + Vector2(-0.42 + i * 0.28, 0.32 + (i % 2) * 0.08) * s)
			ci.draw_colored_polygon(pts, Color("e9d8a6"))
			ci.draw_polyline(pts + PackedVector2Array([pts[0]]), color, 2.0)
			for i in [1, 2]:
				ci.draw_line(pts[i], pts[7 - i], Color(color, 0.6), 1.5)
			ci.draw_circle(c + Vector2(-0.18, -0.05) * s, 0.07 * s, Color("6f9a52"))
			ci.draw_line(c + Vector2(0.05, 0.12) * s, c + Vector2(0.26, -0.1) * s, Color("c9483c"), 2.0)
		"settings":
			var teeth := 8
			var gear := PackedVector2Array()
			for i in teeth * 2:
				var a := TAU * i / (teeth * 2)
				var rad := (0.4 if i % 2 == 0 else 0.3) * s
				gear.append(c + Vector2(cos(a), sin(a)) * rad)
			ci.draw_colored_polygon(gear, Color("b9a07a"))
			ci.draw_polyline(gear + PackedVector2Array([gear[0]]), color, 2.0)
			ci.draw_circle(c, 0.13 * s, Color("f3e3c0"))
			ci.draw_arc(c, 0.13 * s, 0, TAU, 16, color, 2.0)
		"sun":
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 0.3 * s, c + Vector2(cos(a), sin(a)) * 0.45 * s, Color("e8a33c"), 2.5)
			ci.draw_circle(c, 0.24 * s, Color("f2c14e"))
		"letter":
			var env := Rect2(c - Vector2(0.42, 0.28) * s, Vector2(0.84, 0.56) * s)
			ci.draw_rect(env, Color("f6ead0"))
			ci.draw_rect(env, color, false, 2.0)
			ci.draw_polyline(PackedVector2Array([env.position, c + Vector2(0, 0.06) * s, Vector2(env.end.x, env.position.y)]), color, 2.0)
			ci.draw_circle(c + Vector2(0, 0.08) * s, 0.08 * s, Color("c9483c"))
		"seedling":
			ci.draw_line(c + Vector2(0, 0.38) * s, c + Vector2(0, -0.05) * s, Color("4f7a3a"), 3.0)
			for side: float in [-1.0, 1.0]:
				var leaf := PackedVector2Array()
				for i in 9:
					var t := i / 8.0
					leaf.append(c + Vector2(side * (0.05 + 0.32 * t), -0.05 - 0.22 * t - 0.12 * sin(t * PI)) * s)
				for i in range(8, -1, -1):
					var t := i / 8.0
					leaf.append(c + Vector2(side * (0.05 + 0.32 * t), -0.05 - 0.22 * t + 0.06 * sin(t * PI)) * s)
				ci.draw_colored_polygon(leaf, Color("7fb35a"))
			ci.draw_rect(Rect2(c + Vector2(-0.22, 0.3) * s, Vector2(0.44, 0.12) * s), Color("8a5a3a"))
		"kite":
			# A diamond kite with a bowed tail.
			var top := c + Vector2(0.08, -0.4) * s
			var kite := PackedVector2Array([top, c + Vector2(0.36, -0.08) * s, c + Vector2(0.02, 0.2) * s, c + Vector2(-0.24, -0.14) * s])
			ci.draw_colored_polygon(kite, Color("e8b33c"))
			ci.draw_colored_polygon(PackedVector2Array([top, c + Vector2(0.36, -0.08) * s, c + Vector2(0.06, -0.1) * s]), Color("d9564a"))
			ci.draw_polyline(kite + PackedVector2Array([kite[0]]), color, 2.0)
			var tail := PackedVector2Array()
			for i in 7:
				var t := i / 6.0
				tail.append(c + Vector2(0.02 - 0.22 * t + 0.06 * sin(t * 9.0), 0.2 + 0.22 * t) * s)
			ci.draw_polyline(tail, color, 1.5)
			for k in [2, 4]:
				ci.draw_circle(tail[k], 0.04 * s, Color("4f8fd0"))
		"yes":
			# A green tick.
			ci.draw_circle(c, 0.44 * s, Color("dcebc8"))
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.22, 0.0) * s, c + Vector2(-0.06, 0.17) * s, c + Vector2(0.24, -0.18) * s]), Color("4f7a3a"), maxf(2.5, s * 0.12))
		"table":
			# Gold-rimmed china with a painted breakfast roll and a little spoon.
			var plate := c + Vector2(-0.085, 0) * s
			ci.draw_circle(plate + Vector2(0.015, 0.028) * s, 0.396 * s, Color("7443217f"))
			for ring: Array in [[0.397, "89582a"], [0.378, "f5c376"], [0.345, "2d7874"], [0.289, "f6c787"], [0.27, "fff5dd"]]:
				ci.draw_circle(plate, ring[0] * s, Color(ring[1]))
			ci.draw_arc(plate, 0.36 * s, PI, 1.65 * PI, 18, Color("ffe8b2"), 0.025 * s, true)
			ci.draw_texture_rect(stamp("bun"), Rect2(plate - Vector2.ONE * s * 0.266, Vector2.ONE * s * 0.532), false)
			var spoon := c + Vector2(0.401, -0.181) * s
			for trim: Array in [[0.09, "794421"], [0.071, "dfa153"], [0.048, "ffe1a3"]]:
				var width: float = trim[0] * s
				ci.draw_line(spoon, spoon + Vector2(0, 0.49) * s, Color(trim[1]), width * 0.8, true)
				ci.draw_colored_polygon(_oval(spoon, Vector2(width, 1.45 * width)), Color(trim[1]))
		"hen":
			# A brown hen with a red comb, pecking at grain.
			ci.draw_circle(c + Vector2(0.04, 0.06) * s, 0.24 * s, Color("c98a4e"))
			ci.draw_circle(c + Vector2(-0.2, -0.16) * s, 0.13 * s, Color("c98a4e"))
			ci.draw_arc(c + Vector2(0.1, 0.06) * s, 0.13 * s, -0.4, 2.2, 10, Color("8a5a32"), maxf(1.5, s * 0.06))
			ci.draw_circle(c + Vector2(-0.23, -0.18) * s, 0.025 * s, color)
			ci.draw_circle(c + Vector2(-0.2, -0.31) * s, 0.06 * s, Color("c8463a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.32, -0.18) * s, c + Vector2(-0.44, -0.12) * s, c + Vector2(-0.32, -0.1) * s]), Color("e0a73a"))
			for x: float in [-0.36, -0.26, -0.42]:
				ci.draw_circle(c + Vector2(x, 0.38) * s, 0.025 * s, Color("e0a73a"))
		"water":
			# A watering can, pouring.
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.12) * s, Vector2(0.4, 0.38) * s), Color("6f9fc0"))
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.12) * s, Vector2(0.4, 0.38) * s), color, false, 1.5)
			ci.draw_line(c + Vector2(0.1, 0.12) * s, c + Vector2(0.38, -0.14) * s, Color("5f8aa8"), maxf(2.0, s * 0.08))
			ci.draw_arc(c + Vector2(-0.1, -0.12) * s, 0.14 * s, PI, TAU, 10, color, 1.5)
			for k in 3:
				ci.draw_circle(c + Vector2(0.42 + k * 0.02, -0.02 + k * 0.12) * s, 0.03 * s, Color("5f93b8"))
		"bread":
			# A round loaf with scored lines.
			var loaf := PackedVector2Array()
			for i in 18:
				var a := PI + PI * i / 17.0
				loaf.append(c + Vector2(cos(a) * 0.4, sin(a) * 0.3 + 0.12) * s)
			ci.draw_colored_polygon(loaf, Color("d9a15c"))
			ci.draw_line(c + Vector2(-0.4, 0.12) * s, c + Vector2(0.4, 0.12) * s, Color("a8733e"), 2.0)
			for x: float in [-0.16, 0.0, 0.16]:
				ci.draw_line(c + Vector2(x - 0.05, -0.02) * s, c + Vector2(x + 0.05, -0.12) * s, Color("a8733e"), 1.5)
		"heart":
			# Petting an animal: a small heart.
			ci.draw_circle(c + Vector2(-0.14, -0.06) * s, 0.17 * s, Color("e07a8a"))
			ci.draw_circle(c + Vector2(0.14, -0.06) * s, 0.17 * s, Color("e07a8a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.3, 0.0) * s, c + Vector2(0.3, 0.0) * s, c + Vector2(0, 0.36) * s]), Color("e07a8a"))
		"tree":
			# A young apple tree.
			ci.draw_rect(Rect2(c + Vector2(-0.05, 0.02) * s, Vector2(0.1, 0.36) * s), Color("7b5338"))
			ci.draw_circle(c + Vector2(0, -0.12) * s, 0.28 * s, Color("7fb35a"))
			for p: Vector2 in [Vector2(-0.12, -0.16), Vector2(0.1, -0.04), Vector2(0.06, -0.26)]:
				ci.draw_circle(c + p * s, 0.05 * s, Color("c8463a"))
		"card":
			# A folded card with a heart.
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.36) * s, Vector2(0.6, 0.72) * s), Color("fbf5e8"))
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.36) * s, Vector2(0.6, 0.72) * s), color, false, 1.5)
			ci.draw_circle(c + Vector2(-0.07, -0.03) * s, 0.08 * s, Color("e07a8a"))
			ci.draw_circle(c + Vector2(0.07, -0.03) * s, 0.08 * s, Color("e07a8a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.15, 0.0) * s, c + Vector2(0.15, 0.0) * s, c + Vector2(0, 0.17) * s]), Color("e07a8a"))
		"pig":
			# A round pink pig, side on.
			ci.draw_circle(c + Vector2(0.04, 0.04) * s, 0.3 * s, Color("e9a8a8"))
			ci.draw_circle(c + Vector2(-0.26, -0.04) * s, 0.17 * s, Color("e9a8a8"))
			ci.draw_circle(c + Vector2(-0.4, 0.0) * s, 0.07 * s, Color("d98a8a"))
			for x: float in [-0.43, -0.37]:
				ci.draw_circle(c + Vector2(x, 0.0) * s, 0.015 * s, color)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.3, -0.18) * s, c + Vector2(-0.2, -0.3) * s, c + Vector2(-0.16, -0.16) * s]), Color("d98a8a"))
			ci.draw_circle(c + Vector2(-0.27, -0.08) * s, 0.025 * s, color)
			for x: float in [-0.12, 0.2]:
				ci.draw_rect(Rect2(c + Vector2(x - 0.04, 0.26) * s, Vector2(0.08, 0.12) * s), Color("d98a8a"))
			ci.draw_arc(c + Vector2(0.38, -0.04) * s, 0.06 * s, 0, PI * 1.5, 8, Color("d98a8a"), maxf(1.5, s * 0.04))
		"cat":
			# A sitting ginger cat.
			ci.draw_circle(c + Vector2(0, 0.14) * s, 0.24 * s, Color("e0a35a"))
			ci.draw_circle(c + Vector2(0, -0.18) * s, 0.17 * s, Color("e0a35a"))
			for side: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(side * 0.16, -0.24) * s, c + Vector2(side * 0.14, -0.42) * s, c + Vector2(side * 0.04, -0.32) * s]), Color("e0a35a"))
				ci.draw_circle(c + Vector2(side * 0.06, -0.2) * s, 0.025 * s, color)
			ci.draw_arc(c + Vector2(0.3, 0.2) * s, 0.12 * s, -PI * 0.5, PI * 0.6, 10, Color("c98a45"), maxf(2.0, s * 0.06))
		"dog":
			# A little pug, sitting.
			ci.draw_circle(c + Vector2(0, 0.14) * s, 0.24 * s, Color("e6cfa6"))
			ci.draw_circle(c + Vector2(0, -0.16) * s, 0.19 * s, Color("e6cfa6"))
			ci.draw_circle(c + Vector2(0, -0.1) * s, 0.1 * s, Color("5a3f30"))
			for side: float in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(side * 0.17, -0.26) * s, 0.07 * s, Color("5a3f30"))
				ci.draw_circle(c + Vector2(side * 0.08, -0.2) * s, 0.025 * s, color)
		"cow":
			# A black-and-white cow's face.
			ci.draw_circle(c + Vector2(0, -0.04) * s, 0.28 * s, Color("f6f1e4"))
			ci.draw_circle(c + Vector2(-0.12, -0.14) * s, 0.1 * s, Color("3b3430"))
			ci.draw_rect(Rect2(c + Vector2(-0.2, 0.08) * s, Vector2(0.4, 0.2) * s), Color("e9a8a8"))
			for side: float in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(side * 0.1, 0.18) * s, 0.025 * s, color)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(side * 0.22, -0.24) * s, c + Vector2(side * 0.42, -0.3) * s, c + Vector2(side * 0.26, -0.16) * s]), Color("f6f1e4"))
				ci.draw_circle(c + Vector2(side * 0.1, -0.06) * s, 0.025 * s, color)
		"letters":
			# Three little letter tiles: the moveable alphabet.
			var font := UiStyle.font()
			for k in 3:
				var tile := Rect2(c + Vector2(-0.44 + k * 0.3, -0.16 + (k % 2) * 0.08) * s, Vector2(0.27, 0.3) * s)
				ci.draw_rect(tile, Color("f6ecd6"))
				ci.draw_rect(tile, Color("c9a86e"), false, 1.5)
				ci.draw_string(font, tile.position + Vector2(0, tile.size.y * 0.82), ["a", "b", "c"][k], HORIZONTAL_ALIGNMENT_CENTER, tile.size.x, int(tile.size.y * 0.8), Color("2f5fa8") if k == 0 else Color("b8392f"))
		"bun":
			# A round bun with a shiny top.
			ci.draw_circle(c + Vector2(0, 0.06) * s, 0.34 * s, Color("d9963f"))
			ci.draw_circle(c + Vector2(-0.1, -0.04) * s, 0.14 * s, Color("eebd72"))
			ci.draw_arc(c + Vector2(0, 0.06) * s, 0.34 * s, PI * 0.1, PI * 0.9, 12, Color("a8662a"), maxf(1.5, s * 0.04))
		"jam":
			# A jar of red jam with a cloth lid.
			ci.draw_rect(Rect2(c + Vector2(-0.22, -0.14) * s, Vector2(0.44, 0.5) * s), Color("b8392f"))
			ci.draw_rect(Rect2(c + Vector2(-0.22, -0.14) * s, Vector2(0.44, 0.5) * s), color, false, 1.5)
			ci.draw_rect(Rect2(c + Vector2(-0.28, -0.3) * s, Vector2(0.56, 0.16) * s), Color("efe4cf"))
			ci.draw_rect(Rect2(c + Vector2(-0.12, 0.02) * s, Vector2(0.24, 0.16) * s), Color("fbf5e8"))
		"egg":
			var shell := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				shell.append(c + Vector2(cos(a) * 0.26, sin(a) * (0.34 if sin(a) < 0 else 0.3) + 0.04) * s)
			ci.draw_colored_polygon(shell, Color("f3e3c8"))
			ci.draw_polyline(shell + PackedVector2Array([shell[0]]), color, 1.5)
		"nut":
			# A hazelnut: a round brown nut with a pale cap.
			ci.draw_circle(c + Vector2(0, 0.08) * s, 0.28 * s, Color("a8733e"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.3, -0.06) * s, c + Vector2(0, -0.32) * s, c + Vector2(0.3, -0.06) * s]), Color("d9b98a"))
			ci.draw_line(c + Vector2(0, -0.32) * s, c + Vector2(0.04, -0.42) * s, Color("7b5338"), maxf(1.5, s * 0.04))
		"fig":
			# A purple fig with a little stalk.
			var body := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				var w := 0.3 if sin(a) > 0 else 0.3 - 0.14 * absf(sin(a))
				body.append(c + Vector2(cos(a) * w, sin(a) * 0.32 + 0.06) * s)
			ci.draw_colored_polygon(body, Color("7a4a7a"))
			ci.draw_line(c + Vector2(0, -0.26) * s, c + Vector2(0.04, -0.4) * s, Color("5f8a3f"), maxf(2.0, s * 0.05))
		"measure":
			# A stack of three blocks beside a little plant.
			for k in 3:
				var blk := Rect2(c + Vector2(0.04, 0.22 - k * 0.22) * s, Vector2(0.24, 0.2) * s)
				ci.draw_rect(blk, Color("e0b77a"))
				ci.draw_rect(blk, Color("9c7049"), false, 1.5)
			ci.draw_line(c + Vector2(-0.2, 0.42) * s, c + Vector2(-0.2, -0.36) * s, Color("5f8a3f"), maxf(2.0, s * 0.06))
			for k in 3:
				var side := -1.0 if k % 2 == 0 else 1.0
				ci.draw_circle(c + Vector2(-0.2 + side * 0.09, 0.2 - k * 0.22) * s, 0.07 * s, Color("7fb04a"))
		"coin":
			# Two coins, one stamped 1 and one 5.
			ci.draw_circle(c + Vector2(-0.12, 0.08) * s, 0.26 * s, Color("c98a4e"))
			ci.draw_circle(c + Vector2(0.14, -0.08) * s, 0.26 * s, Color("e0b64c"))
			ci.draw_arc(c + Vector2(0.14, -0.08) * s, 0.2 * s, 0, TAU, 18, Color("a8862a"), maxf(1.5, s * 0.04))
			ci.draw_string(UiStyle.font(), c + Vector2(0.02, 0.06) * s, "5", HORIZONTAL_ALIGNMENT_CENTER, 0.24 * s, int(0.3 * s), Color("6b5418"))
		"lens":
			# A magnifying glass.
			ci.draw_line(c + Vector2(0.12, 0.12) * s, c + Vector2(0.38, 0.38) * s, Color("8a5a3a"), maxf(3.0, s * 0.1))
			ci.draw_circle(c + Vector2(-0.08, -0.08) * s, 0.24 * s, Color(0.85, 0.93, 1.0))
			ci.draw_arc(c + Vector2(-0.08, -0.08) * s, 0.26 * s, 0, TAU, 24, Color("b8913a"), maxf(2.0, s * 0.07))
		"pot":
			# A round cooking pot with two ears.
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.12) * s, Vector2(0.6, 0.42) * s), Color("5a5550"))
			ci.draw_rect(Rect2(c + Vector2(-0.34, -0.18) * s, Vector2(0.68, 0.08) * s), Color("75706a"))
			for side: float in [-1.0, 1.0]:
				ci.draw_arc(c + Vector2(side * 0.36, -0.02) * s, 0.07 * s, 0, TAU, 10, Color("75706a"), maxf(2.0, s * 0.05))
		"pan":
			# A frying pan with a long handle.
			ci.draw_circle(c + Vector2(-0.1, 0.04) * s, 0.26 * s, Color("5a5550"))
			ci.draw_circle(c + Vector2(-0.1, 0.04) * s, 0.2 * s, Color("75706a"))
			ci.draw_line(c + Vector2(0.14, 0.04) * s, c + Vector2(0.46, -0.14) * s, Color("8a5a3a"), maxf(3.0, s * 0.08))
		"cup":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.24, -0.22) * s, c + Vector2(0.24, -0.22) * s, c + Vector2(0.18, 0.3) * s, c + Vector2(-0.18, 0.3) * s]), Color("e9dcc0"))
			ci.draw_rect(Rect2(c + Vector2(-0.24, -0.26) * s, Vector2(0.48, 0.06) * s), Color("8fb6d6"))
		"mug":
			ci.draw_rect(Rect2(c + Vector2(-0.24, -0.24) * s, Vector2(0.4, 0.52) * s), Color("8fb6d6"))
			ci.draw_arc(c + Vector2(0.18, 0.02) * s, 0.12 * s, -PI / 2.0, PI / 2.0, 10, Color("6a8fb0"), maxf(3.0, s * 0.07))
		"lid":
			# A pot lid with a knob.
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.4, 0.14) * s, c + Vector2(-0.24, -0.06) * s, c + Vector2(0.24, -0.06) * s, c + Vector2(0.4, 0.14) * s]), Color("75706a"))
			ci.draw_circle(c + Vector2(0, -0.12) * s, 0.07 * s, Color("8a5a3a"))
		"log":
			ci.draw_rect(Rect2(c + Vector2(-0.36, -0.14) * s, Vector2(0.66, 0.3) * s), Color("8a5a3a"))
			ci.draw_circle(c + Vector2(0.3, 0.01) * s, 0.15 * s, Color("d9b98a"))
			ci.draw_arc(c + Vector2(0.3, 0.01) * s, 0.08 * s, 0, TAU, 12, Color("a8733e"), maxf(1.5, s * 0.03))
		"bug":
			# A beetle: round shell, head and six legs.
			for k in 3:
				for side: float in [-1.0, 1.0]:
					ci.draw_line(c + Vector2(0, -0.06 + k * 0.12) * s, c + Vector2(side * 0.3, -0.12 + k * 0.16) * s, Color("3a2a22"), maxf(1.5, s * 0.03))
			ci.draw_circle(c + Vector2(0, 0.04) * s, 0.2 * s, Color("4f7a3a"))
			ci.draw_circle(c + Vector2(0, -0.22) * s, 0.09 * s, Color("3a2a22"))
			ci.draw_line(c + Vector2(0, -0.14) * s, c + Vector2(0, 0.24) * s, Color("2f4a22"), maxf(1.5, s * 0.03))
		"web":
			for k in 8:
				var a := TAU * k / 8.0
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * 0.4 * s, Color("8a8a8a"), maxf(1.0, s * 0.02))
			for ring in 3:
				ci.draw_arc(c, (0.12 + ring * 0.12) * s, 0, TAU, 8, Color("8a8a8a"), maxf(1.0, s * 0.02))
		"fox":
			# A fox's face: orange triangle head, white cheeks, pointed ears.
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.34, -0.16) * s, c + Vector2(0.34, -0.16) * s, c + Vector2(0, 0.34) * s]), Color("d9733a"))
			for side: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(side * 0.34, -0.16) * s, c + Vector2(side * 0.3, -0.42) * s, c + Vector2(side * 0.1, -0.16) * s]), Color("d9733a"))
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(side * 0.3, -0.12) * s, c + Vector2(side * 0.06, -0.02) * s, c + Vector2(0, 0.3) * s]), Color("f6ecdc"))
				ci.draw_circle(c + Vector2(side * 0.12, -0.06) * s, 0.035 * s, Color("2a2420"))
			ci.draw_circle(c + Vector2(0, 0.3) * s, 0.05 * s, Color("2a2420"))
		"weed":
			for k in 5:
				var a := -PI / 2.0 + (k - 2) * 0.4
				ci.draw_line(c + Vector2(0, 0.3) * s, c + Vector2(0, 0.3) * s + Vector2(cos(a), sin(a)) * 0.6 * s, Color("6a8a3a"), maxf(2.0, s * 0.06))
			ci.draw_line(c + Vector2(-0.3, 0.32) * s, c + Vector2(0.3, 0.32) * s, Color("8a5a3a"), maxf(2.0, s * 0.05))
		"flower":
			ci.draw_line(c + Vector2(0, 0.06) * s, c + Vector2(0, 0.42) * s, Color("5f8a3f"), maxf(2.0, s * 0.05))
			for k in 5:
				var a := TAU * k / 5.0 - PI / 2.0
				ci.draw_circle(c + Vector2(0, -0.08) * s + Vector2(cos(a), sin(a)) * 0.16 * s, 0.11 * s, Color("d9473c") if k % 2 == 0 else Color("f2c14e"))
			ci.draw_circle(c + Vector2(0, -0.08) * s, 0.08 * s, Color("f6e3a0"))
		"leaf":
			# A maple leaf.
			var leaf := PackedVector2Array()
			for k in 10:
				var a := TAU * k / 10.0 - PI / 2.0
				leaf.append(c + Vector2(cos(a), sin(a)) * (0.4 if k % 2 == 0 else 0.18) * s)
			ci.draw_colored_polygon(leaf, Color("d9733a"))
			ci.draw_line(c, c + Vector2(0, 0.44) * s, Color("8a4a2a"), maxf(1.5, s * 0.04))
		"acorn":
			ci.draw_circle(c + Vector2(0, 0.08) * s, 0.24 * s, Color("a8733e"))
			ci.draw_rect(Rect2(c + Vector2(-0.28, -0.2) * s, Vector2(0.56, 0.16) * s), Color("7b5338"))
			ci.draw_line(c + Vector2(0, -0.2) * s, c + Vector2(0.06, -0.36) * s, Color("5a3d28"), maxf(2.0, s * 0.05))
		"stone":
			ci.draw_colored_polygon(_oval(c + Vector2(-0.14, 0.1) * s, Vector2(0.24, 0.16) * s), Color("b7aea0"))
			ci.draw_colored_polygon(_oval(c + Vector2(0.22, -0.12) * s, Vector2(0.14, 0.1) * s), Color("9a9184"))
		"bird", "bluebird":
			var blue := kind == "bluebird"
			# A little round songbird.
			ci.draw_circle(c + Vector2(0, 0.06) * s, 0.24 * s, Color("328ad1") if blue else Color("8a5a3a"))
			ci.draw_circle(c + Vector2(0.18, -0.16) * s, 0.13 * s, Color("328ad1") if blue else Color("8a5a3a"))
			ci.draw_circle(c + Vector2(0.06, 0.12) * s, 0.14 * s, Color("d9733a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.3, -0.18) * s, c + Vector2(0.42, -0.14) * s, c + Vector2(0.3, -0.1) * s]), Color("e0b64c"))
			ci.draw_circle(c + Vector2(0.21, -0.19) * s, 0.025 * s, Color("2a2420"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.2, 0.0) * s, c + Vector2(-0.44, -0.12) * s, c + Vector2(-0.36, 0.1) * s]), Color("234983") if blue else Color("6a4a2e"))
		"shapes":
			# A square, a triangle and a circle.
			ci.draw_rect(Rect2(c + Vector2(-0.4, 0.02) * s, Vector2(0.32, 0.32) * s), Color("5f8fd0"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.04, 0.34) * s, c + Vector2(0.4, 0.34) * s, c + Vector2(0.22, 0.02) * s]), Color("d9473c"))
			ci.draw_circle(c + Vector2(-0.02, -0.2) * s, 0.16 * s, Color("e0b64c"))
		"window":
			ci.draw_rect(Rect2(c + Vector2(-0.34, -0.36) * s, Vector2(0.68, 0.72) * s), Color("8a5a3a"))
			for k in 4:
				var pane: Color = [Color("8fb6d6"), Color("e0b64c"), Color("d9473c"), Color("6fa84f")][k]
				ci.draw_rect(Rect2(c + Vector2(-0.28 + (k % 2) * 0.3, -0.3 + (k / 2) * 0.32) * s, Vector2(0.26, 0.28) * s), pane)
		"note":
			# A slip of paper with lines of writing.
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.38) * s, Vector2(0.6, 0.76) * s), Color("fbf5e8"))
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.38) * s, Vector2(0.6, 0.76) * s), color, false, 1.5)
			for k in 4:
				ci.draw_line(c + Vector2(-0.2, -0.22 + k * 0.16) * s, c + Vector2(0.2 - (k % 2) * 0.1, -0.22 + k * 0.16) * s, Color("3b3430"), maxf(1.5, s * 0.04))
		"plank":
			# A saw over a plank.
			ci.draw_rect(Rect2(c + Vector2(-0.42, 0.14) * s, Vector2(0.84, 0.18) * s), Color("c79a62"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.3, -0.04) * s, c + Vector2(0.3, -0.24) * s, c + Vector2(0.32, -0.12) * s, c + Vector2(-0.28, 0.06) * s]), Color("a3a8ae"))
			ci.draw_rect(Rect2(c + Vector2(0.28, -0.32) * s, Vector2(0.16, 0.2) * s), Color("8a5a3a"))
		"birdhouse":
			ci.draw_rect(Rect2(c + Vector2(-0.24, -0.08) * s, Vector2(0.48, 0.42) * s), Color("c79a62"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.34, -0.06) * s, c + Vector2(0, -0.4) * s, c + Vector2(0.34, -0.06) * s]), Color("b8392f"))
			ci.draw_circle(c + Vector2(0, 0.1) * s, 0.08 * s, Color("3b3430"))
		"scales":
			# A balance: a post, a beam and two pans.
			ci.draw_line(c + Vector2(0, -0.34) * s, c + Vector2(0, 0.36) * s, Color("8a5a3a"), maxf(2.0, s * 0.06))
			ci.draw_line(c + Vector2(-0.38, -0.26) * s, c + Vector2(0.38, -0.26) * s, Color("8a5a3a"), maxf(2.0, s * 0.05))
			for side: float in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(side * 0.38, -0.26) * s, c + Vector2(side * 0.38, 0.0) * s, color, 1.5)
				ci.draw_arc(c + Vector2(side * 0.38, 0.0) * s, 0.14 * s, 0, PI, 10, Color("b8913a"), maxf(2.0, s * 0.05))
			ci.draw_line(c + Vector2(-0.16, 0.36) * s, c + Vector2(0.16, 0.36) * s, Color("8a5a3a"), maxf(2.0, s * 0.06))
		"well":
			ci.draw_rect(Rect2(c + Vector2(-0.3, 0.02) * s, Vector2(0.6, 0.32) * s), Color("b7aea0"))
			for x: float in [-0.26, 0.22]:
				ci.draw_rect(Rect2(c + Vector2(x, -0.34) * s, Vector2(0.06, 0.38) * s), Color("8a5a3a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.38, -0.3) * s, c + Vector2(0, -0.46) * s, c + Vector2(0.38, -0.3) * s]), Color("b8392f"))
			ci.draw_line(c + Vector2(0, -0.3) * s, c + Vector2(0, -0.08) * s, color, 1.5)
			ci.draw_rect(Rect2(c + Vector2(-0.06, -0.1) * s, Vector2(0.12, 0.1) * s), Color("8a5a3a"))
		"hill":
			var hillside := PackedVector2Array()
			for k in 17:
				var a := PI + PI * k / 16.0
				hillside.append(c + Vector2(cos(a) * 0.44, 0.3 + sin(a) * 0.5) * s)
			ci.draw_colored_polygon(hillside, Color("6fa84f"))
			ci.draw_circle(c + Vector2(0.22, -0.3) * s, 0.1 * s, Color("e0b64c"))
		"road":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.4, 0.42) * s, c + Vector2(-0.06, -0.4) * s, c + Vector2(0.06, -0.4) * s, c + Vector2(0.4, 0.42) * s]), Color("d9b98a"))
			for k in 3:
				ci.draw_line(c + Vector2(0, 0.3 - k * 0.26) * s, c + Vector2(0, 0.18 - k * 0.26) * s, Color("fbf5e8"), maxf(2.0, s * 0.04))
		"hammer":
			ci.draw_line(c + Vector2(-0.3, 0.36) * s, c + Vector2(0.14, -0.16) * s, Color("8a5a3a"), maxf(3.0, s * 0.09))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.02, -0.4) * s, c + Vector2(0.4, -0.04) * s, c + Vector2(0.3, 0.06) * s, c + Vector2(-0.12, -0.3) * s]), Color("75706a"))
		"paint":
			# A paint pot and a brush.
			ci.draw_rect(Rect2(c + Vector2(-0.34, -0.02) * s, Vector2(0.38, 0.38) * s), Color("8fb6d6"))
			ci.draw_rect(Rect2(c + Vector2(-0.34, -0.06) * s, Vector2(0.38, 0.1) * s), Color("5f8fd0"))
			ci.draw_line(c + Vector2(0.1, 0.1) * s, c + Vector2(0.38, -0.36) * s, Color("8a5a3a"), maxf(3.0, s * 0.06))
			ci.draw_circle(c + Vector2(0.1, 0.1) * s, 0.06 * s, Color("5f8fd0"))
		"apple":
			ci.draw_circle(c + Vector2(0, 0.06) * s, 0.3 * s, Color("c8322a"))
			ci.draw_line(c + Vector2(0, -0.2) * s, c + Vector2(0.04, -0.36) * s, Color("5a3d28"), maxf(2.0, s * 0.05))
			ci.draw_circle(c + Vector2(0.14, -0.3) * s, 0.07 * s, Color("6fa84f"))
		"pie":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.38, 0.18) * s, c + Vector2(0.38, 0.18) * s, c + Vector2(0.3, 0.32) * s, c + Vector2(-0.3, 0.32) * s]), Color("b8863a"))
			var top := PackedVector2Array()
			for k in 17:
				var a := PI + PI * k / 16.0
				top.append(c + Vector2(cos(a) * 0.38, 0.18 + sin(a) * 0.3) * s)
			ci.draw_colored_polygon(top, Color("e8c27a"))
			for k in 3:
				ci.draw_line(c + Vector2(-0.16 + k * 0.16, -0.02) * s, c + Vector2(-0.1 + k * 0.16, 0.1) * s, Color("b8863a"), maxf(1.5, s * 0.03))
		"flag":
			ci.draw_line(c + Vector2(-0.44, -0.3) * s, c + Vector2(0.44, -0.3) * s, Color("8a6446"), maxf(2.0, s * 0.04))
			for k in 4:
				var fc: Color = [Color("d9473c"), Color("f2c14e"), Color("5f8fd0"), Color("6fa84f")][k]
				var x0 := -0.42 + k * 0.22
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x0, -0.3) * s, c + Vector2(x0 + 0.18, -0.3) * s, c + Vector2(x0 + 0.09, 0.1) * s]), fc)
		"wheat":
			for k in 3:
				var dx := (k - 1) * 0.16
				ci.draw_line(c + Vector2(dx * 0.4, 0.42) * s, c + Vector2(dx, -0.1) * s, Color("c9a23a"), maxf(2.0, s * 0.04))
				for g in 4:
					ci.draw_colored_polygon(_oval(c + Vector2(dx + (0.05 if g % 2 else -0.05), -0.14 - g * 0.08) * s, Vector2(0.05, 0.07) * s), Color("e0b64c"))
		"boat":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.42, 0.12) * s, c + Vector2(0.42, 0.12) * s, c + Vector2(0.3, 0.32) * s, c + Vector2(-0.3, 0.32) * s]), Color("8a5a3a"))
			ci.draw_line(c + Vector2(0, 0.12) * s, c + Vector2(0, -0.42) * s, Color("5a3d28"), maxf(2.0, s * 0.04))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.03, -0.4) * s, c + Vector2(0.32, 0.06) * s, c + Vector2(0.03, 0.06) * s]), Color("fbf5e8"))
			ci.draw_line(c + Vector2(-0.46, 0.38) * s, c + Vector2(0.46, 0.38) * s, Color("5f8fd0"), maxf(2.0, s * 0.04))
		"castle":
			ci.draw_rect(Rect2(c + Vector2(-0.34, -0.1) * s, Vector2(0.68, 0.46) * s), Color("b7aea0"))
			for x: float in [-0.38, 0.22]:
				ci.draw_rect(Rect2(c + Vector2(x, -0.34) * s, Vector2(0.16, 0.7) * s), Color("9a9184"))
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x - 0.02, -0.34) * s, c + Vector2(x + 0.08, -0.48) * s, c + Vector2(x + 0.18, -0.34) * s]), Color("5f8fd0"))
			ci.draw_rect(Rect2(c + Vector2(-0.08, 0.1) * s, Vector2(0.16, 0.26) * s), Color("5a3d28"))
		"cross":
			ci.draw_rect(Rect2(c + Vector2(-0.06, -0.4) * s, Vector2(0.12, 0.8) * s), Color("8a5a3a"))
			ci.draw_rect(Rect2(c + Vector2(-0.28, -0.2) * s, Vector2(0.56, 0.12) * s), Color("8a5a3a"))
		"anchor":
			ci.draw_line(c + Vector2(0, -0.3) * s, c + Vector2(0, 0.36) * s, Color("5a5550"), maxf(3.0, s * 0.06))
			ci.draw_arc(c + Vector2(0, -0.36) * s, 0.08 * s, 0, TAU, 12, Color("5a5550"), maxf(2.0, s * 0.04))
			ci.draw_line(c + Vector2(-0.18, -0.16) * s, c + Vector2(0.18, -0.16) * s, Color("5a5550"), maxf(2.0, s * 0.05))
			ci.draw_arc(c + Vector2(0, 0.08) * s, 0.3 * s, PI * 0.15, PI * 0.85, 12, Color("5a5550"), maxf(3.0, s * 0.06))
		"mountain":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.46, 0.36) * s, c + Vector2(-0.06, -0.38) * s, c + Vector2(0.34, 0.36) * s]), Color("8a8f96"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.18, -0.16) * s, c + Vector2(-0.06, -0.38) * s, c + Vector2(0.06, -0.16) * s]), Color("fbf5e8"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.06, 0.36) * s, c + Vector2(0.26, -0.06) * s, c + Vector2(0.46, 0.36) * s]), Color("6a7078"))
		"todo":
			# An empty ring, waiting for its tick.
			ci.draw_arc(c, 0.36 * s, 0, TAU, 32, Color("b89a78"), maxf(2.0, s * 0.08), true)
		"back":
			# A soft arrow curling back: "not yet", "go back".
			ci.draw_circle(c, 0.44 * s, Color("efe4cf"))
			_arrow(ci, c, s, -1.0, color)
		"next":
			ci.draw_circle(c, 0.44 * s, Color("dcebc8"))
			_arrow(ci, c, s, 1.0, Color("4f7a3a"))
		"speaker":
			var cone := PackedVector2Array([c + Vector2(-0.36, -0.1) * s, c + Vector2(-0.2, -0.1) * s, c + Vector2(0.0, -0.3) * s, c + Vector2(0.0, 0.3) * s, c + Vector2(-0.2, 0.1) * s, c + Vector2(-0.36, 0.1) * s])
			ci.draw_colored_polygon(cone, color)
			for k in 2:
				ci.draw_arc(c + Vector2(0.02, 0) * s, (0.16 + k * 0.14) * s, -0.9, 0.9, 10, color, maxf(1.5, s * 0.06))
		"stop":
			ci.draw_rect(Rect2(c - Vector2.ONE * 0.32 * s, Vector2.ONE * 0.64 * s), Color("b74e3e"))
		"pause":
			for x: float in [-0.14, 0.14]:
				ci.draw_rect(Rect2(c + Vector2(x - 0.07, -0.26) * s, Vector2(0.14, 0.52) * s), color)
		"restart":
			ci.draw_arc(c, 0.28 * s, 0.6, TAU - 0.3, 20, color, maxf(2.0, s * 0.09))
			var tip := c + Vector2(cos(0.6), sin(0.6)) * 0.28 * s
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(0.14, -0.04) * s, tip + Vector2(-0.12, -0.08) * s, tip + Vector2(0.02, 0.16) * s]), color)
		"hint":
			# A lightbulb: "show me".
			ci.draw_circle(c + Vector2(0, -0.08) * s, 0.26 * s, Color("f2c14e"))
			ci.draw_arc(c + Vector2(0, -0.08) * s, 0.26 * s, 0, TAU, 20, color, 1.5)
			ci.draw_rect(Rect2(c + Vector2(-0.12, 0.18) * s, Vector2(0.24, 0.18) * s), Color("b9a07a"))
			ci.draw_rect(Rect2(c + Vector2(-0.12, 0.18) * s, Vector2(0.24, 0.18) * s), color, false, 1.5)
		"door":
			# A door with a knob: "finish later", "go to the title".
			var d := Rect2(c - Vector2(0.24, 0.4) * s, Vector2(0.48, 0.8) * s)
			ci.draw_rect(d, Color("b07a4f"))
			ci.draw_rect(d, color, false, 2.0)
			ci.draw_circle(c + Vector2(0.12, 0.04) * s, 0.05 * s, Color("f2c14e"))
		"box":
			# A wooden box with its lid: "put the story away".
			ci.draw_rect(Rect2(c + Vector2(-0.38, -0.08) * s, Vector2(0.76, 0.44) * s), Color("c49a6c"))
			ci.draw_rect(Rect2(c + Vector2(-0.38, -0.08) * s, Vector2(0.76, 0.44) * s), color, false, 2.0)
			ci.draw_rect(Rect2(c + Vector2(-0.44, -0.26) * s, Vector2(0.88, 0.16) * s), Color("7b5338"))
		"keep", "bring":
			# A wooden box for a garden's file: an arrow into it for "save a
			# copy", a seedling coming out of it for "bring in a garden".
			var crate := Rect2(c + Vector2(-0.38, 0.08) * s, Vector2(0.76, 0.34) * s)
			ci.draw_rect(Rect2(c + Vector2(-0.34, 0.0) * s, Vector2(0.68, 0.1) * s), Color("7b5338"))
			if kind == "bring":
				draw(ci, "seedling", Rect2(c + Vector2(-0.3, -0.5) * s, Vector2(0.6, 0.6) * s))
			else:
				ci.draw_rect(Rect2(c + Vector2(-0.07, -0.44) * s, Vector2(0.14, 0.26) * s), Color("4f7a3a"))
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.2, -0.2) * s, c + Vector2(0.2, -0.2) * s, c + Vector2(0, 0.04) * s]), Color("4f7a3a"))
			ci.draw_rect(crate, Color("c49a6c"))
			ci.draw_line(crate.position + Vector2(0, 0.17) * s, crate.position + Vector2(0.76, 0.17) * s, Color(color, 0.45), maxf(1.0, s * 0.03))
			ci.draw_rect(crate, color, false, 2.0)
		"wonder":
			# A little sparkle for wondering questions.
			var star := PackedVector2Array()
			for i in 8:
				var a := TAU * i / 8.0 - PI / 2.0
				star.append(c + Vector2(cos(a), sin(a)) * (0.42 if i % 2 == 0 else 0.14) * s)
			ci.draw_colored_polygon(star, Color("f2c14e"))
			ci.draw_polyline(star + PackedVector2Array([star[0]]), color, 1.5)
		"talk":
			# A speech bubble: "tell it myself", "talk".
			var bubble := Rect2(c - Vector2(0.4, 0.3) * s, Vector2(0.8, 0.5) * s)
			ci.draw_rect(bubble, Color("fbf5e8"))
			ci.draw_rect(bubble, color, false, 2.0)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.18, 0.2) * s, c + Vector2(-0.02, 0.2) * s, c + Vector2(-0.26, 0.4) * s]), color)
		"hand":
			# A pointing hand: "do this".
			ci.draw_circle(c + Vector2(-0.08, 0.1) * s, 0.24 * s, Color("e9c9a4"))
			ci.draw_rect(Rect2(c + Vector2(-0.06, -0.42) * s, Vector2(0.14, 0.42) * s), Color("e9c9a4"))
			ci.draw_arc(c + Vector2(-0.08, 0.1) * s, 0.24 * s, 0, TAU, 18, color, 1.5)
		"up":
			ci.draw_circle(c, 0.44 * s, Color("efe4cf"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.28) * s, c + Vector2(0.22, 0.0) * s, c + Vector2(-0.22, 0.0) * s]), color)
			ci.draw_rect(Rect2(c + Vector2(-0.07, -0.02) * s, Vector2(0.14, 0.28) * s), color)
		"lock":
			# For grown-ups.
			ci.draw_arc(c + Vector2(0, -0.08) * s, 0.16 * s, PI, TAU, 12, color, maxf(2.0, s * 0.07))
			ci.draw_rect(Rect2(c + Vector2(-0.24, -0.08) * s, Vector2(0.48, 0.42) * s), Color("b9a07a"))
			ci.draw_rect(Rect2(c + Vector2(-0.24, -0.08) * s, Vector2(0.48, 0.42) * s), color, false, 2.0)
		"home":
			ci.draw_rect(Rect2(c + Vector2(-0.28, -0.04) * s, Vector2(0.56, 0.4) * s), Color("f2e6cf"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.4, -0.02) * s, c + Vector2(0, -0.4) * s, c + Vector2(0.4, -0.02) * s]), Color("b8584a"))
			ci.draw_rect(Rect2(c + Vector2(-0.07, 0.14) * s, Vector2(0.14, 0.22) * s), Color("7b5338"))
		"chapel":
			ci.draw_rect(Rect2(c + Vector2(-0.24, -0.06) * s, Vector2(0.48, 0.42) * s), Color("e3d6bd"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.3, -0.04) * s, c + Vector2(0, -0.3) * s, c + Vector2(0.3, -0.04) * s]), Color("8a7f8e"))
			ci.draw_line(c + Vector2(0, -0.46) * s, c + Vector2(0, -0.28) * s, Color("e0a73a"), 2.0)
			ci.draw_line(c + Vector2(-0.07, -0.4) * s, c + Vector2(0.07, -0.4) * s, Color("e0a73a"), 2.0)
			ci.draw_rect(Rect2(c + Vector2(-0.07, 0.14) * s, Vector2(0.14, 0.22) * s), Color("7b5338"))
		"village":
			for k in 2:
				var o := Vector2(-0.18 + k * 0.34, 0.06 - k * 0.1)
				ci.draw_rect(Rect2(c + (o + Vector2(-0.15, -0.02)) * s, Vector2(0.3, 0.3) * s), Color("f2e6cf"))
				ci.draw_colored_polygon(PackedVector2Array([c + (o + Vector2(-0.2, 0.0)) * s, c + (o + Vector2(0, -0.22)) * s, c + (o + Vector2(0.2, 0.0)) * s]), Color("d07a3a") if k == 0 else Color("4f8a5a"))
		"river":
			for k in 3:
				var y := -0.2 + k * 0.2
				var wave := PackedVector2Array()
				for i in 9:
					wave.append(c + Vector2(-0.38 + i * 0.095, y + sin(i * 1.2) * 0.05) * s)
				ci.draw_polyline(wave, Color("5f93b8"), maxf(2.0, s * 0.07))
		"sit":
			# A child in profile with their feet dangling over the edge.
			for x: float in [-0.33, 0.0]:
				ci.draw_line(c + Vector2(x, 0.17) * s, c + Vector2(x, 0.44) * s, color, s * 0.09)
			ci.draw_rect(Rect2(c + Vector2(-0.44, 0.14) * s, Vector2(0.55, 0.11) * s), Color("b57436"))
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.17, 0.07) * s, c + Vector2(0.24, 0.07) * s, c + Vector2(0.24, 0.38) * s]), Color("334d70"), s * 0.145, true)
			ci.draw_line(c + Vector2(0.17, 0.38) * s, c + Vector2(0.41, 0.38) * s, color, s * 0.12, true)
			ci.draw_circle(c + Vector2(-0.15, -0.041) * s, 0.16 * s, Color("337d7b"))
			ci.draw_line(c + Vector2(-0.17, -0.12) * s, c + Vector2(0.04, 0.035) * s, Color("f5bb85"), s * 0.076, true)
			ci.draw_circle(c + Vector2(-0.1, -0.3) * s, 0.175 * s, Color("f5bb85"))
			ci.draw_arc(c + Vector2(-0.1, -0.29) * s, s * 0.15, 2.48, 5.94, 12, color, s * 0.108, true)
			ci.draw_circle(c + Vector2(-0.025, -0.29) * s, s * 0.032, color)
		"moon":
			ci.draw_circle(c, 0.32 * s, Color("f2c14e"))
			ci.draw_circle(c + Vector2(0.14, -0.1) * s, 0.28 * s, Color("fbf5e8"))
		"bible":
			# Gilt cover, visible page edges and a silk bookmark.
			var cover := Rect2(c - Vector2(0.35, 0.42) * s, Vector2(0.70, 0.79) * s)
			ci.draw_rect(cover, Color("82343a"))
			ci.draw_rect(Rect2(cover.position + Vector2(0.06, 0.69) * s, Vector2(0.62, 0.09) * s), Color("fff3ce"))
			ci.draw_rect(cover, color, false, 1.6)
			ci.draw_line(c + Vector2(-0.24, -0.39) * s, c + Vector2(-0.24, 0.23) * s, Color("e0ac65"), 1.5, true)
			var gilt := Color("ffe292")
			ci.draw_line(c + Vector2(0.05, -0.3) * s, c + Vector2(0.05, 0.15) * s, gilt, s * 0.08, true)
			ci.draw_line(c + Vector2(-0.10, -0.16) * s, c + Vector2(0.20, -0.16) * s, gilt, s * 0.08, true)
			ci.draw_rect(Rect2(c + Vector2(0.1, 0.26) * s, Vector2(0.1, 0.22) * s), Color("33635c"))
		"book":
			ci.draw_rect(Rect2(c - Vector2(0.3, 0.38) * s, Vector2(0.6, 0.76) * s), Color("b8584a"))
			ci.draw_rect(Rect2(c - Vector2(0.3, 0.38) * s, Vector2(0.6, 0.76) * s), color, false, 2.0)
			ci.draw_line(c + Vector2(-0.2, -0.38) * s, c + Vector2(-0.2, 0.38) * s, color, 1.5)
		"sheep":
			for p: Vector3 in [Vector3(-0.15, 0, 0.18), Vector3(0.1, -0.06, 0.2), Vector3(0.2, 0.06, 0.17), Vector3(-0.02, 0.08, 0.18)]:
				ci.draw_circle(c + Vector2(p.x, p.y) * s, p.z * s, Color("f6f1e4"))
			ci.draw_circle(c + Vector2(-0.32, -0.04) * s, 0.1 * s, Color("3b3430"))
			for x: float in [-0.12, 0.14]:
				ci.draw_line(c + Vector2(x, 0.2) * s, c + Vector2(x, 0.36) * s, Color("3b3430"), 2.0)
		"mill":
			# A water wheel.
			ci.draw_circle(c, 0.36 * s, Color("b07a4f"))
			ci.draw_circle(c, 0.24 * s, Color("efe4cf"))
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 0.08 * s, c + Vector2(cos(a), sin(a)) * 0.4 * s, Color("7b5338"), maxf(1.5, s * 0.05))
			ci.draw_circle(c, 0.08 * s, Color("7b5338"))
		"fish":
			var body := PackedVector2Array()
			for i in 16:
				var a := TAU * i / 16.0
				body.append(c + Vector2(cos(a) * 0.3 - 0.05, sin(a) * 0.14) * s)
			ci.draw_colored_polygon(body, Color("6f9fc0"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.22, 0) * s, c + Vector2(0.42, -0.16) * s, c + Vector2(0.42, 0.16) * s]), Color("5f8aa8"))
			ci.draw_circle(c + Vector2(-0.22, -0.03) * s, 0.03 * s, color)
		"bridge":
			ci.draw_rect(Rect2(c + Vector2(-0.42, -0.08) * s, Vector2(0.84, 0.14) * s), Color("b7aea0"))
			ci.draw_arc(c + Vector2(0, 0.3) * s, 0.24 * s, PI, TAU, 14, Color("8f877b"), maxf(2.0, s * 0.08))
			ci.draw_line(c + Vector2(-0.42, 0.3) * s, c + Vector2(0.42, 0.3) * s, Color("5f93b8"), maxf(2.0, s * 0.08))
		"child":
			# The child: a round face under a mop of brown hair.
			ci.draw_circle(c + Vector2(0, 0.04) * s, 0.3 * s, Color("e9c9a4"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.34, 0.0) * s, c + Vector2(-0.3, -0.26) * s, c + Vector2(0, -0.36) * s, c + Vector2(0.3, -0.26) * s, c + Vector2(0.34, 0.0) * s, c + Vector2(0.1, -0.12) * s, c + Vector2(-0.12, -0.1) * s]), Color("5a3a24"))
			for x: float in [-0.1, 0.1]:
				ci.draw_circle(c + Vector2(x, 0.06) * s, 0.035 * s, color)
		"sun_book":
			ci.draw_rect(Rect2(c - Vector2(0.3, 0.38) * s, Vector2(0.6, 0.76) * s), Color("5f93b8"))
			ci.draw_circle(c + Vector2(0, -0.04) * s, 0.16 * s, Color("f2c14e"))


static func _arrow(ci: CanvasItem, c: Vector2, s: float, dir: float, color: Color) -> void:
	var tail_from := c + Vector2(-0.24 * dir, 0) * s
	var tail_to := c + Vector2(0.04 * dir, 0) * s
	ci.draw_line(tail_from, tail_to, color, maxf(2.5, s * 0.12))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.28 * dir, 0) * s, c + Vector2(0.0, -0.22) * s, c + Vector2(0.0, 0.22) * s]), color)


## A button with an icon drawn to the left of its words. A clear placeholder
## texture reserves the icon's space in the button's own layout; the icon is
## then drawn over it.
class IconButton:
	extends Button
	const EDGE := 30
	static var _blank: ImageTexture
	var kind := ""
	var _plain := false

	func _init(icon_kind: String, label: String) -> void:
		kind = icon_kind
		text = label
		if _blank == null:
			var img := Image.create(EDGE, EDGE, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			_blank = ImageTexture.create_from_image(img)
		icon = _blank
		icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_theme_constant_override("h_separation", 10)

	## The grown-ups' pages (scripts/ui/academy/look.gd) go without pictures.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_ENTER_TREE:
			_plain = has_theme_constant("plain", "Button") and get_theme_constant("plain", "Button") == 1
			icon = null if _plain else _blank

	func _draw() -> void:
		if _plain:
			return
		var box := get_theme_stylebox("normal")
		var left := box.get_margin(SIDE_LEFT) if box else 12.0
		# Large menu buttons have room for a bigger picture without
		# increasing the width of their label or any compact toolbar.
		var edge := 38.0 if size.x >= 330 and size.y >= 58 else float(EDGE)
		Icon.draw(self, kind, Rect2(Vector2(left, (size.y - EDGE) / 2.0), Vector2(EDGE, EDGE)).grow((edge - EDGE) * 0.5))


## A square, labelled icon button like the mockup's Journal / Map / Settings tiles.
class Tile:
	extends Button
	var kind := ""
	var caption := ""
	var caption_inset := 16.0
	var picture: Texture2D

	func _init(icon_kind: String, label: String) -> void:
		kind = icon_kind
		caption = label
		theme_type_variation = "StoryButton"
		custom_minimum_size = Vector2(104, 104)
		tooltip_text = label

	# Keep a margin inside the painted seam even for a tall capital or
	# a descender. Use the actual font metrics, including the text setting.
	func layout() -> Dictionary:
		var font := get_theme_font("font", "Label")
		var points := mini(roundi(size.y * 0.26), roundi(get_theme_font_size("font_size", "Label") * 0.85))
		var width := size.x - 2 * caption_inset
		var rows := 1
		while points > 10:
			var measured := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
			if measured <= width:
				break
			if size.y >= 116 and caption.contains(" ") and 2 * font.get_height(points) + 66 <= size.y:
				var split := font.get_multiline_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, width, points, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
				if split.x <= width and split.y <= 2 * font.get_height(points) + 1:
					rows = 2
					break
			points -= 1
		var height := font.get_height(points) * rows
		var top := floorf(size.y - 14 - height)
		return {"points": points, "text": Rect2(caption_inset, top, width, height),
			"art": Rect2(14, 14, size.x - 28, maxf(1, top - 16))}

	func _draw() -> void:
		var parts := layout()
		var rect: Rect2 = parts.art
		if picture:
			var fitted := picture.get_size() * minf(rect.size.x / picture.get_width(), rect.size.y / picture.get_height())
			draw_texture_rect(picture, Rect2(rect.get_center() - fitted * 0.5, fitted), false)
		else:
			Icon.draw(self, kind, rect)
		var font := get_theme_font("font", "Label")
		var words: Rect2 = parts.text
		draw_multiline_string(font, words.position + Vector2.DOWN * font.get_ascent(parts.points), caption,
			HORIZONTAL_ALIGNMENT_CENTER, words.size.x, parts.points, -1, Icon.INK, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)


## Draws one icon inside a fixed-size control.
class Glyph:
	extends Control
	var kind := ""

	func _init(icon_kind: String, edge := 34.0) -> void:
		kind = icon_kind
		custom_minimum_size = Vector2(edge, edge)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Icon.draw(self, kind, Rect2(Vector2.ZERO, size))


static func _oval(c: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts

static func _pack_patch(ci: CanvasItem, centre: Vector2, edge: float, patch: Rect2, fill: Color, radius: float) -> void:
	var leather := StyleBoxFlat.new()
	leather.bg_color = fill
	leather.border_color = Color("563827")
	leather.set_border_width_all(maxi(1, roundi(edge * 0.033)))
	leather.set_corner_radius_all(roundi(radius * edge))
	ci.draw_style_box(leather, Rect2(centre + patch.position * edge, patch.size * edge))
