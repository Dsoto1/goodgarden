extends RefCounted
## The child's pets as little drawings, in any coat, marking and collar (the
## choices on the pets page), and the child out for a walk with one. Drawn in
## code like the rest of Icon, so they stay crisp at any size. Looks use the
## ids of Pets.LOOKS and colours come from the Palette, as on the models.

const Story := preload("res://scripts/ui/storybook.gd")
const EYES := Color("2f241d")
const PINK := Color("e59a9a")


## A pet facing the child, filling a square with edge `s` around `c`.
static func pet(ci: CanvasItem, kind: String, c: Vector2, s: float, look := {}) -> void:
	if s < 6.0:
		return # not laid out yet
	match kind:
		"cat":
			_cat(ci, c, s, look)
		"bunny":
			_bunny(ci, c, s, look)
		"bird":
			_bird(ci, c, s, look)
		"guide":
			_guide(ci, c, s, look)
		"lamb":
			_lamb(ci, c, s)
		"puppy":
			_puppy(ci, c, s)
		"piglet":
			_piglet(ci, c, s)


static func _cat(ci: CanvasItem, c: Vector2, s: float, look: Dictionary) -> void:
	var fur := Palette.color(PetModel.coat_color("cat", look))
	var marks := str(look.get("marks", "none"))
	ci.draw_arc(c + Vector2(0.21, 0.2) * s, 0.16 * s, PI * 0.45, -PI * 0.32, 14, fur.darkened(0.14), 0.075 * s, true)
	_shape(ci, oval(c + Vector2(0, 0.2) * s, Vector2(0.21, 0.24) * s), fur, s)
	if marks == "bib":
		_shape(ci, oval(c + Vector2(0, 0.17) * s, Vector2(0.115, 0.15) * s), Color.WHITE, s)
	if marks == "tabby":
		for k in 3:
			for side: float in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(side * 0.19, 0.12 + k * 0.085) * s, c + Vector2(side * 0.075, 0.15 + k * 0.085) * s, _stripe(fur), 0.034 * s, true)
	for side: float in [-1.0, 1.0]:
		_shape(ci, oval(c + Vector2(side * 0.1, 0.415) * s, Vector2(0.09, 0.052) * s), Color.WHITE if marks == "socks" else fur.lightened(0.07), s)
	for side: float in [-1.0, 1.0]:
		_shape(ci, PackedVector2Array([c + Vector2(side * 0.215, -0.17) * s, c + Vector2(side * 0.2, -0.43) * s, c + Vector2(side * 0.045, -0.29) * s]), fur, s)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(side * 0.18, -0.24) * s, c + Vector2(side * 0.175, -0.365) * s, c + Vector2(side * 0.095, -0.29) * s]), PINK)
	_shape(ci, oval(c + Vector2(0, -0.13) * s, Vector2(0.24, 0.2) * s), fur, s)
	if marks == "tabby":
		for x: float in [-0.06, 0.0, 0.06]:
			ci.draw_line(c + Vector2(x, -0.31) * s, c + Vector2(x * 0.8, -0.225) * s, _stripe(fur), 0.03 * s, true)
	_face(ci, c + Vector2(0, -0.13) * s, s, fur)


static func _bunny(ci: CanvasItem, c: Vector2, s: float, look: Dictionary) -> void:
	var fur := Palette.color(PetModel.coat_color("bunny", look))
	var marks := str(look.get("marks", "blaze"))
	for side: float in [-1.0, 1.0]:
		_shape(ci, oval(c + Vector2(side * 0.1, -0.31) * s, Vector2(0.065, 0.17) * s, side * 0.16), fur, s)
		ci.draw_colored_polygon(oval(c + Vector2(side * 0.1, -0.3) * s, Vector2(0.032, 0.12) * s, side * 0.16), PINK)
	_shape(ci, oval(c + Vector2(0.21, 0.3) * s, Vector2(0.075, 0.07) * s), Color.WHITE, s)
	var middle := c + Vector2(0, 0.21) * s
	var round_body := Vector2(0.21, 0.235) * s
	_shape(ci, oval(middle, round_body), fur, s)
	if marks == "band":
		var belt := PackedVector2Array()
		for y: float in [-0.42, -0.2, 0.02, 0.24]:
			belt.append(middle + Vector2(-sqrt(1.0 - y * y) * round_body.x, y * round_body.y))
		for y: float in [0.24, 0.02, -0.2, -0.42]:
			belt.append(middle + Vector2(sqrt(1.0 - y * y) * round_body.x, y * round_body.y))
		_shape(ci, belt, Color.WHITE, s)
	if marks == "spots":
		for p: Vector3 in [Vector3(-0.1, 0.17, 0.045), Vector3(0.085, 0.22, 0.055), Vector3(-0.05, 0.3, 0.04)]:
			ci.draw_circle(c + Vector2(p.x, p.y) * s, p.z * s, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		_shape(ci, oval(c + Vector2(side * 0.1, 0.42) * s, Vector2(0.095, 0.045) * s), fur.lightened(0.07), s)
	_shape(ci, oval(c + Vector2(0, -0.06) * s, Vector2(0.2, 0.175) * s), fur, s)
	if marks == "blaze":
		_shape(ci, oval(c + Vector2(0, -0.125) * s, Vector2(0.038, 0.085) * s), Color.WHITE, s)
	_face(ci, c + Vector2(0, -0.06) * s, s * 0.92, fur)


static func _bird(ci: CanvasItem, c: Vector2, s: float, look: Dictionary) -> void:
	var coat := str(look.get("coat", "bluebird"))
	var marks := str(look.get("marks", "none"))
	var feathers := Palette.color(PetModel.coat_color("bird", look))
	var breast: Color = {"bluebird": Palette.color("hair_red"), "robin": Color("cf5a3c"), "canary": feathers.lightened(0.3), "dove": Color.WHITE}.get(coat, feathers)
	for x: float in [-0.04, 0.07]:
		ci.draw_line(c + Vector2(x, 0.28) * s, c + Vector2(x + 0.01, 0.44) * s, Color("c98a3a"), 0.03 * s, true)
	_shape(ci, PackedVector2Array([c + Vector2(-0.2, 0.02) * s, c + Vector2(-0.46, -0.1) * s, c + Vector2(-0.43, 0.08) * s, c + Vector2(-0.2, 0.2) * s]), feathers.darkened(0.12), s)
	if marks == "crest":
		_shape(ci, PackedVector2Array([c + Vector2(0.06, -0.31) * s, c + Vector2(0.03, -0.5) * s, c + Vector2(0.13, -0.41) * s, c + Vector2(0.17, -0.48) * s, c + Vector2(0.2, -0.33) * s]), feathers.darkened(0.12), s)
	_shape(ci, oval(c + Vector2(-0.01, 0.1) * s, Vector2(0.265, 0.22) * s), feathers, s)
	_shape(ci, oval(c + Vector2(0.12, 0.12) * s, Vector2(0.135, 0.165) * s), breast, s)
	_shape(ci, PackedVector2Array([c + Vector2(0.27, -0.24) * s, c + Vector2(0.43, -0.17) * s, c + Vector2(0.27, -0.12) * s]), Color("e0a73a"), s)
	_shape(ci, oval(c + Vector2(0.14, -0.18) * s, Vector2(0.165, 0.155) * s), feathers, s)
	_shape(ci, oval(c + Vector2(-0.09, 0.08) * s, Vector2(0.17, 0.11) * s, 0.3), feathers.darkened(0.12), s)
	if marks == "bars":
		for k in 2:
			ci.draw_line(c + Vector2(-0.16 + k * 0.1, 0.0 + k * 0.03) * s, c + Vector2(-0.19 + k * 0.1, 0.13 + k * 0.03) * s, Color.WHITE, 0.042 * s, true)
	_eye(ci, c + Vector2(0.19, -0.2) * s, s, feathers)


## The guide bird, one wing up as if to say "this way".
static func _guide(ci: CanvasItem, c: Vector2, s: float, look: Dictionary) -> void:
	var f := GuideBird.feathers(look)
	_shape(ci, PackedVector2Array([c + Vector2(-0.2, 0.08) * s, c + Vector2(-0.47, 0.02) * s, c + Vector2(-0.45, 0.14) * s, c + Vector2(-0.43, 0.23) * s, c + Vector2(-0.18, 0.23) * s]), f.wing, s)
	_shape(ci, oval(c + Vector2(0, 0.16) * s, Vector2(0.26, 0.21) * s), f.blue, s)
	_shape(ci, oval(c + Vector2(0.1, 0.21) * s, Vector2(0.15, 0.15) * s), f.breast, s)
	_shape(ci, oval(c + Vector2(0.03, 0.3) * s, Vector2(0.14, 0.065) * s), f.belly, s)
	_shape(ci, PackedVector2Array([c + Vector2(0.3, -0.15) * s, c + Vector2(0.45, -0.08) * s, c + Vector2(0.29, -0.03) * s]), Color("e0a73a"), s)
	_shape(ci, oval(c + Vector2(0.15, -0.09) * s, Vector2(0.18, 0.17) * s), f.blue, s)
	for k in 3:
		_shape(ci, oval(c + Vector2(-0.13 - k * 0.075, -0.09 + k * 0.055) * s, Vector2(0.075, 0.23 - k * 0.03) * s, -0.5 - k * 0.3), f.wing if k % 2 == 0 else f.blue, s)
	var scarf := str(look.get("extra", ""))
	if scarf.is_empty():
		scarf = str(look.get("ribbon", ""))
	if not scarf.is_empty():
		ci.draw_line(c + Vector2(0.0, 0.03) * s, c + Vector2(0.27, 0.075) * s, Palette.color(scarf), 0.075 * s, true)
	ci.draw_circle(c + Vector2(0.25, 0.0) * s, 0.028 * s, Color("ee9a94"))
	_eye(ci, c + Vector2(0.2, -0.1) * s, s, f.blue)


## A black face, black feet and white wool, like the one in the pen.
static func _lamb(ci: CanvasItem, c: Vector2, s: float) -> void:
	var wool := Color("f8f2e4")
	var dark := Color("4a403b")
	for side: float in [-1.0, 1.0]:
		_shape(ci, oval(c + Vector2(side * 0.11, 0.415) * s, Vector2(0.075, 0.055) * s), dark, s)
	_shape(ci, _fleece(c + Vector2(0, 0.2) * s, Vector2(0.27, 0.22) * s, 11), wool, s)
	for side: float in [-1.0, 1.0]:
		_shape(ci, oval(c + Vector2(side * 0.225, -0.14) * s, Vector2(0.11, 0.05) * s, side * 0.4), dark, s)
	_shape(ci, oval(c + Vector2(0, -0.1) * s, Vector2(0.165, 0.185) * s), dark, s)
	_shape(ci, _fleece(c + Vector2(0, -0.28) * s, Vector2(0.17, 0.105) * s, 7), wool, s)
	_face(ci, c + Vector2(0, -0.1) * s, s * 0.9, EYES)


## A fawn pug: a dark mask, soft ears and a curl of a tail.
static func _puppy(ci: CanvasItem, c: Vector2, s: float) -> void:
	var fur := Color("dcbd94")
	var dark := Color("4f3f38")
	ci.draw_arc(c + Vector2(0.23, 0.09) * s, 0.07 * s, -PI, PI * 0.7, 14, fur.darkened(0.16), 0.055 * s, true)
	_shape(ci, oval(c + Vector2(0, 0.2) * s, Vector2(0.2, 0.235) * s), fur, s)
	for side: float in [-1.0, 1.0]:
		_shape(ci, oval(c + Vector2(side * 0.1, 0.42) * s, Vector2(0.09, 0.05) * s), fur.lightened(0.1), s)
	_shape(ci, oval(c + Vector2(0, -0.12) * s, Vector2(0.235, 0.205) * s), fur, s)
	for side: float in [-1.0, 1.0]:
		_shape(ci, oval(c + Vector2(side * 0.205, -0.215) * s, Vector2(0.06, 0.105) * s, side * -0.45), dark, s)
	_shape(ci, oval(c + Vector2(0, -0.05) * s, Vector2(0.125, 0.09) * s), dark, s)
	for side: float in [-1.0, 1.0]:
		_eye(ci, c + Vector2(side * 0.11, -0.15) * s, s * 1.1, fur)
		ci.draw_arc(c + Vector2(side * 0.028, -0.028) * s, 0.03 * s, 0.1, PI - 0.1, 8, fur, maxf(1.0, 0.016 * s), true)
	ci.draw_colored_polygon(oval(c + Vector2(0, -0.085) * s, Vector2(0.042, 0.028) * s), Color("241a16"))


## A pink piglet with a round snout.
static func _piglet(ci: CanvasItem, c: Vector2, s: float) -> void:
	var skin := Color("f0b7ae")
	ci.draw_arc(c + Vector2(0.255, 0.17) * s, 0.045 * s, -PI, PI * 0.8, 12, skin.darkened(0.2), 0.03 * s, true)
	_shape(ci, oval(c + Vector2(0, 0.2) * s, Vector2(0.23, 0.225) * s), skin, s)
	for side: float in [-1.0, 1.0]:
		_shape(ci, oval(c + Vector2(side * 0.11, 0.42) * s, Vector2(0.07, 0.05) * s), skin.darkened(0.25), s)
		_shape(ci, PackedVector2Array([c + Vector2(side * 0.06, -0.27) * s, c + Vector2(side * 0.2, -0.4) * s, c + Vector2(side * 0.225, -0.19) * s]), skin.darkened(0.1), s)
	_shape(ci, oval(c + Vector2(0, -0.11) * s, Vector2(0.23, 0.2) * s), skin, s)
	_shape(ci, oval(c + Vector2(0, -0.065) * s, Vector2(0.1, 0.07) * s), skin.darkened(0.12), s)
	for side: float in [-1.0, 1.0]:
		_eye(ci, c + Vector2(side * 0.115, -0.155) * s, s, skin)
		ci.draw_colored_polygon(oval(c + Vector2(side * 0.035, -0.065) * s, Vector2(0.015, 0.024) * s), Color("9c5a55"))
	ci.draw_arc(c + Vector2(0, 0.012) * s, 0.05 * s, 0.35, PI - 0.35, 8, _line(skin), maxf(1.0, 0.016 * s), true)


## An oval of woolly curls.
static func _fleece(middle: Vector2, half: Vector2, curls: int) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in curls * 6:
		var a := TAU * i / (curls * 6.0)
		line.append(middle + Vector2.from_angle(a) * half * (0.88 + 0.16 * absf(sin(a * curls / 2.0))))
	return line


## Eyes, a pink nose and a small smile.
static func _face(ci: CanvasItem, c: Vector2, s: float, fur: Color) -> void:
	for side: float in [-1.0, 1.0]:
		_eye(ci, c + Vector2(side * 0.095, -0.01) * s, s, fur)
		ci.draw_arc(c + Vector2(side * 0.028, 0.085) * s, 0.03 * s, 0.1, PI - 0.1, 8, _line(fur), maxf(1.0, 0.016 * s), true)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.032, 0.05) * s, c + Vector2(0.032, 0.05) * s, c + Vector2(0, 0.088) * s]), PINK)


## Dark eyes; a dark coat gives them a pale rim, or they would not show.
static func _eye(ci: CanvasItem, at: Vector2, s: float, fur: Color) -> void:
	if fur.get_luminance() < 0.2:
		ci.draw_circle(at, 0.045 * s, Color("f3dc8a"))
	ci.draw_circle(at, 0.03 * s, EYES)
	ci.draw_circle(at + Vector2(0.01, -0.011) * s, 0.01 * s, Color.WHITE)


## A collar with its gold bell, or an empty one ("").
static func collar(ci: CanvasItem, c: Vector2, s: float, cloth: String) -> void:
	var tint := Palette.color(cloth) if not cloth.is_empty() else Color("d8c7a2")
	var ring := oval(c + Vector2(0, -0.04) * s, Vector2(0.34, 0.22) * s)
	ring.append(ring[0])
	ci.draw_polyline(ring, tint.darkened(0.28), 0.15 * s, true)
	ci.draw_polyline(ring, tint, 0.115 * s, true)
	if cloth.is_empty():
		_no(ci, c, s)
		return
	_shape(ci, oval(c + Vector2(0, 0.27) * s, Vector2(0.095, 0.095) * s), Palette.color("gold"), s)
	ci.draw_line(c + Vector2(-0.045, 0.29) * s, c + Vector2(0.045, 0.29) * s, Color("8a6426"), maxf(1.0, 0.026 * s), true)


## A ribbon tied in a bow, or none ("").
static func bow(ci: CanvasItem, c: Vector2, s: float, cloth: String) -> void:
	var tint := Palette.color(cloth) if not cloth.is_empty() else Color("d8c7a2")
	for side: float in [-1.0, 1.0]:
		_shape(ci, PackedVector2Array([c + Vector2(side * 0.02, 0.02) * s, c + Vector2(side * 0.1, 0.34) * s, c + Vector2(side * 0.17, 0.28) * s, c + Vector2(side * 0.26, 0.31) * s]), tint.darkened(0.1), s)
		_shape(ci, PackedVector2Array([c + Vector2(side * 0.03, -0.05) * s, c + Vector2(side * 0.2, -0.24) * s, c + Vector2(side * 0.36, -0.22) * s, c + Vector2(side * 0.4, -0.04) * s, c + Vector2(side * 0.34, 0.12) * s, c + Vector2(side * 0.18, 0.12) * s]), tint, s)
	_shape(ci, oval(c + Vector2(0, -0.04) * s, Vector2(0.08, 0.09) * s), tint.lightened(0.12), s)
	if cloth.is_empty():
		_no(ci, c, s)


## The stroke across a picture that says "without".
static func _no(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_line(c + Vector2(-0.3, 0.3) * s, c + Vector2(0.3, -0.36) * s, Color("a5674a"), 0.055 * s, true)


## The child out walking with a pet, in their own hair, skin and shirt.
static func walk(ci: CanvasItem, r: Rect2, kind: String, look: Dictionary, child: Dictionary) -> void:
	var h := minf(r.size.y, r.size.x * 0.72)
	if h < 12.0:
		return
	var c := r.get_center()
	ci.draw_colored_polygon(oval(c + Vector2(0, 0.42) * h, Vector2(0.62, 0.075) * h), Color("e3cf9c"))
	_child(ci, c + Vector2(-0.31, 0.0) * h, h, child)
	pet(ci, kind, c + Vector2(0.27, 0.165) * h, h * 0.58, look)


static func _child(ci: CanvasItem, c: Vector2, h: float, child: Dictionary) -> void:
	var skin := Palette.color(str(child.get("skin", "skin_2")))
	var hair := Palette.color(str(child.get("hair", "hair_dark")))
	var shirt := Palette.color(str(child.get("shirt", "cloth_cream")))
	var pants := Palette.color(str(child.get("pants", "cloth_brown")))
	var style := str(child.get("hair_style", "tousled"))
	for leg: Array in [[Vector2(-0.045, 0.2), Vector2(-0.1, 0.385)], [Vector2(0.05, 0.2), Vector2(0.115, 0.375)]]:
		ci.draw_line(c + (leg[0] as Vector2) * h, c + (leg[1] as Vector2) * h, pants, 0.085 * h, true)
		_shape(ci, oval(c + (leg[1] as Vector2) * h + Vector2(0.018, 0.026) * h, Vector2(0.062, 0.036) * h), Color("7b5338"), h)
	ci.draw_line(c + Vector2(-0.09, -0.02) * h, c + Vector2(-0.17, 0.13) * h, shirt.darkened(0.12), 0.07 * h, true)
	ci.draw_circle(c + Vector2(-0.175, 0.145) * h, 0.037 * h, skin)
	if style in ["long", "braid", "pigtails", "bob"]:
		_shape(ci, oval(c + Vector2(-0.03, -0.17) * h, Vector2(0.185, 0.2 if style == "bob" else 0.25) * h), hair, h)
	_shape(ci, PackedVector2Array([c + Vector2(-0.1, -0.06) * h, c + Vector2(0.1, -0.06) * h, c + Vector2(0.15, 0.25) * h, c + Vector2(-0.14, 0.25) * h]), shirt, h)
	ci.draw_line(c + Vector2(0.09, -0.01) * h, c + Vector2(0.18, 0.12) * h, shirt.darkened(0.06), 0.07 * h, true)
	ci.draw_circle(c + Vector2(0.19, 0.133) * h, 0.037 * h, skin)
	if style in ["bun", "puffs"]:
		for x: float in ([0.0] if style == "bun" else [-0.13, 0.13]):
			_shape(ci, oval(c + Vector2(x, -0.4) * h, Vector2(0.075, 0.07) * h), hair, h)
	_shape(ci, oval(c + Vector2(0, -0.215) * h, Vector2(0.158, 0.155) * h), skin, h)
	var cap := PackedVector2Array()
	for i in 13:
		var a := PI * 0.98 + PI * 1.04 * i / 12.0
		cap.append(c + Vector2(0, -0.225) * h + Vector2(cos(a) * 0.178, sin(a) * 0.172) * h)
	cap.append(c + Vector2(0.1, -0.265) * h)
	cap.append(c + Vector2(-0.06, -0.285) * h)
	_shape(ci, cap, hair, h)
	for x: float in [-0.025, 0.085]:
		ci.draw_circle(c + Vector2(x, -0.205) * h, 0.019 * h, EYES)
	ci.draw_arc(c + Vector2(0.03, -0.165) * h, 0.045 * h, 0.35, PI - 0.35, 8, Color("a5533f"), maxf(1.0, 0.016 * h), true)


## The painting a pet's picture is set in: the meadow, or the wintry valley
## (the last of the four seasons) while there is snow. The picture keeps it.
static func painting() -> Texture2D:
	return Story.art("seasons" if Days.snow() > 0.3 else "meadow")


## The ground a pet stands on in its picture: the open middle of `scene`, or
## soft paper hills for a kind the child has not met yet.
static func ground(ci: CanvasItem, r: Rect2, scene: Texture2D, radius := 12.0) -> void:
	if r.size.x < 8.0 or r.size.y < 8.0:
		return
	var shape := PackedVector2Array()
	for k in 4: # its rounded corners, clockwise from the top left
		var middle := Vector2(r.end.x - radius if k in [1, 2] else r.position.x + radius, r.end.y - radius if k > 1 else r.position.y + radius)
		for i in 7:
			shape.append(middle + Vector2.from_angle(PI + PI / 2.0 * (k + i / 6.0)) * radius)
	if scene == null:
		_paper_hills(ci, r, shape, radius)
		return
	var whole := Rect2(Vector2.ZERO, scene.get_size())
	if scene.resource_path.ends_with("seasons.webp"):
		whole = Rect2(whole.size / 2.0, whole.size / 2.0).grow(-1.0)
	# A tall picture shows its full height, a wide one the ground and the hills.
	var tall := minf(whole.size.y, whole.size.x * 0.5 * r.size.y / r.size.x)
	var part := Vector2(tall * r.size.x / r.size.y, tall)
	var from := whole.position + (whole.size - part) * Vector2(0.45, 1.0)
	var places := PackedVector2Array()
	for p in shape:
		places.append((from + (p - r.position) / r.size * part) / scene.get_size())
	ci.draw_colored_polygon(shape, Color.WHITE, places, scene)


static func _paper_hills(ci: CanvasItem, r: Rect2, shape: PackedVector2Array, radius: float) -> void:
	ci.draw_colored_polygon(shape, Color("efe5cd"))
	for k in 2:
		var top := r.position.y + r.size.y * (0.5 + k * 0.13)
		var rise := r.size.y * (0.13 if k == 0 else 0.07)
		var hill := PackedVector2Array()
		for i in 21:
			var t := i / 20.0
			hill.append(Vector2(r.position.x + r.size.x * t, top - rise * (sin(t * PI * 1.3 + 0.5) if k == 0 else sin(t * PI * 0.9 + 1.7))))
		hill.append_array(shape.slice(14)) # round the foot of the picture
		ci.draw_colored_polygon(hill, Color("e6dabd") if k == 0 else Color("ddcfae"))


static func _stripe(fur: Color) -> Color:
	return Palette.color("hair_brown") if fur.get_luminance() > 0.2 else Color("8d857a")


static func _line(fill: Color) -> Color:
	return fill.darkened(0.42) if fill.get_luminance() > 0.2 else fill.lightened(0.3)


## A filled shape with a thin darker edge, smooth at any size.
static func _shape(ci: CanvasItem, points: PackedVector2Array, fill: Color, s: float) -> void:
	ci.draw_colored_polygon(points, fill)
	var edge := points.duplicate()
	edge.append(points[0])
	var line := fill.darkened(0.3) if fill.get_luminance() > 0.2 else fill.lightened(0.16)
	ci.draw_polyline(edge, line, clampf(s * 0.018, 1.2, 3.0), true)


static func oval(c: Vector2, radii: Vector2, turn := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(turn))
	return pts
