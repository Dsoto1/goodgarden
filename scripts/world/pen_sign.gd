class_name PenSign
extends Node3D
## A sign on an animal pen's gate post that has fallen apart: loose, crooked
## letters on a tilted board. The child mends it with a small word activity
## ("pen_sign_<pen_id>", using the build_word primitive: the same loose
## letters, put back in order), then paints it a colour of their own. Made
## for the pets' pen first; another pen needs only its own short word and a
## copy of content/activities/pen_sign_pets.json with its id and word:
##   PenSign.make(region, "sheep", "lamb", at, turn)
## Facts: pens.<pen_id>.sign (the day it was mended) and
## pens.<pen_id>.sign_color (a Palette name from COLORS).

const COLORS := [["cloth_red", "Red"], ["cloth_blue", "Blue"], ["cloth_green", "Green"], ["flower_yellow", "Yellow"], ["cloth_purple", "Purple"], ["flower_pink", "Pink"]]

var pen_id := ""
var word := ""
var _board: Node3D
var _letters: Array[Label3D] = []
var _whole: Label3D # the mended word in one label (one draw call, not one a letter)
var _fix: Interactable
var _paint: Interactable
var _paint_board: MeshInstance3D
var _shown := ""


## Builds the sign at `at` (in `region`), facing `turn`.
static func make(region: Region, pen: String, sign_word: String, at: Vector3, turn := 0.0) -> PenSign:
	var s := PenSign.new()
	s.name = "PenSign_" + pen
	s.pen_id = pen
	s.word = sign_word
	s.position = at
	s.rotation.y = turn
	region.add_child(s)
	s._build(region)
	return s


func activity_id() -> String:
	return "pen_sign_" + pen_id


func is_mended() -> bool:
	return WorldState.has_fact("pens.%s.sign" % pen_id)


## The chosen colour, or "" while the wood is bare.
func paint() -> String:
	var c: Variant = WorldState.get_fact("pens.%s.sign_color" % pen_id, "")
	for o: Array in COLORS:
		if c is String and o[0] == c:
			return c
	return ""


func _build(region: Region) -> void:
	# The post never changes: plain scenery beside the sign, so the region's
	# merge draws it with the rest of the yard.
	var post := Node3D.new()
	post.name = "PenSignPost_" + pen_id
	post.position = position
	post.rotation = rotation
	region.add_child(post)
	MeshKit.box(post, Vector3(0.1, 1.05, 0.1), Vector3(0, 0.52, 0), "wood_dark")
	_board = Node3D.new()
	_board.name = "Board"
	_board.position = Vector3(0, 1.0, 0.07)
	add_child(_board)
	_paint_board = MeshKit.box(_board, Vector3(0.86, 0.34, 0.05), Vector3.ZERO, "wood_light")
	var bare := _paint_board.material_override
	_paint_board.set_meta(&"bare", bare)
	for i in word.length():
		var l := Label3D.new()
		l.text = word[i].to_upper()
		l.font = UiStyle.font()
		l.font_size = 96
		l.pixel_size = 0.0034
		l.outline_size = 0
		l.modulate = Color("4a2f20")
		l.double_sided = false
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.visibility_range_end = World.LABEL_RANGE
		_board.add_child(l)
		_letters.append(l)
	_whole = _letters[0].duplicate() as Label3D
	_whole.text = word.to_upper()
	_whole.name = "Word"
	_whole.position = Vector3(0, 0, 0.03)
	_board.add_child(_whole)
	var focus := region.to_global(position + Vector3(0, 0.9, 0))
	var front := Vector3(0, 0, 0.8).rotated(Vector3.UP, rotation.y)
	_fix = Interactable.create(region, position + front, "Mend the sign", func() -> void:
		get_tree().call_group("main", "start_activity_here", activity_id(), focus), 0.6, 1.4)
	_fix.round_thing(position + Vector3(0, 1.0, 0), Vector2(0.86, 0.4))
	_fix.icon = "hammer"
	_fix.conditions = [{"fact": "pens.%s.sign" % pen_id, "exists": false}]
	_paint = Interactable.create(region, position + front, "Paint the sign", func() -> void:
		get_tree().call_group("main", "open_sign_paint", self), 0.6, 1.4)
	_paint.round_thing(position + Vector3(0, 1.0, 0), Vector2(0.86, 0.4))
	_paint.icon = "paint"
	_paint.conditions = [{"fact": "pens.%s.sign" % pen_id, "exists": true}, {"fact": "pens.%s.sign_color" % pen_id, "exists": false}]
	for g in find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = World.LABEL_RANGE
	WorldState.fact_changed.connect(func(key: String, _v: Variant) -> void:
		if key.begins_with("pens.%s." % pen_id):
			sync())
	sync()


## Crooked and loose until mended; then straight, and painted once chosen.
func sync() -> void:
	var state := "%s:%s" % [is_mended(), paint()]
	if state == _shown:
		return
	_shown = state
	var mended := is_mended()
	var colour := paint()
	_board.rotation = Vector3.ZERO if mended else Vector3(0.05, 0, -0.16)
	_paint_board.material_override = Palette.mat(colour) if not colour.is_empty() else _paint_board.get_meta(&"bare")
	var ink := Color("fffaf0") if colour in ["cloth_red", "cloth_blue", "cloth_green", "cloth_purple"] else Color("4a2f20")
	_whole.visible = mended
	_whole.modulate = ink
	var gap := 0.18
	var x0 := -gap * (word.length() - 1) / 2.0
	for i in _letters.size():
		var l := _letters[i]
		l.modulate = ink
		l.visible = not mended
		if mended:
			l.position = Vector3(x0 + i * gap, 0, 0.03)
			l.rotation = Vector3.ZERO
			if l.get_parent() != _board:
				l.reparent(_board, false)
		else:
			# Loose letters: crooked on the board, and one fallen in the grass.
			var tilt: float = [0.5, -0.35, 0.25, -0.6, 0.4, -0.2][i % 6]
			l.position = Vector3(x0 + i * gap + (0.03 if i % 2 else -0.04), (0.06 if i % 2 else -0.05), 0.03)
			l.rotation = Vector3(0, 0, tilt)
			if i == _letters.size() - 1:
				if l.get_parent() != self:
					l.reparent(self, false)
				l.position = Vector3(0.32, 0.04, 0.32)
				l.rotation = Vector3(-PI / 2.0, 0, 0.7)


## The world sign for tests and the paint card.
func shown_word() -> String:
	var out := ""
	for l in _letters:
		out += l.text
	return out
