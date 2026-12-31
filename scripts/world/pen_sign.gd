class_name PenSign
extends Node3D
## A sign beside an animal pen's gate: two posts, a board of two planks with
## the pen's word, and a flat wooden cut-out of the animal on top. It has
## fallen apart: the board hangs askew from one nail, its paint is worn, the
## letters are crooked and one lies in the grass. The child mends it with a
## small word activity ("pen_sign_<id>", using the build_word primitive: the
## same loose letters, put back in order); it springs upright, and the
## animals come to the fence to look. Then the child paints it in a
## colour of their own.
##
## Every pen in the valley and on the farm has one (PENS). A new pen needs a
## line there, a copy of content/activities/pen_sign_sheep.json with its id
## and word, and PenSign.make() in its region.
## Facts: pens.<id>.sign (the day it was mended) and pens.<id>.sign_color (a
## Palette name from COLORS). The hens' and pigs' signs (and an older
## child's cow) are also what the day 2 letter asks for: new boards made at
## the bench by the door (home_animal_signs, facts home.signs and
## home.signs_day) mend them too.

const COLORS := [["cloth_red", "Red"], ["cloth_blue", "Blue"], ["cloth_green", "Green"], ["flower_yellow", "Yellow"], ["cloth_purple", "Purple"], ["flower_pink", "Pink"]]
## id -> the word on the board, the cut-out on top (SignShapes), where it
## stands (for "Things I've Found"), the animals that come to look and what
## they say. In the order a child meets them.
const PENS := {
	"hen": {"word": "hen", "shape": "hen", "where": "by the hens at home", "animals": ["hen"], "sound": "hens"},
	"pets": {"word": "pets", "shape": "pets", "where": "by my pets' pen", "animals": [], "sound": ""},
	"pig": {"word": "pig", "shape": "pig", "where": "by the pigs on the farm", "animals": ["pig"], "sound": "pig", "farm": true},
	"horse": {"word": "horse", "shape": "horse", "where": "by the horse on the farm", "animals": ["horse"], "sound": "horse", "farm": true},
	"sheep": {"word": "sheep", "shape": "sheep", "where": "at the sheepfold", "animals": ["sheep", "lamb"], "sound": "sheep"},
	"cow": {"word": "cow", "shape": "cow", "where": "by the farm's cow pasture", "animals": ["cow"], "sound": "cow", "farm": true},
	"farm_hens": {"word": "eggs", "shape": "eggs", "where": "by the farm's hen house", "animals": ["hen"], "sound": "hens", "farm": true},
	"farm_cows": {"word": "milk", "shape": "milk", "where": "by the farm's cow meadow", "animals": ["cow"], "sound": "cow", "farm": true},
}
const BENCH_JOB := "home_animal_signs"
## Offered here as that same job while it is still to do.
const BENCH_PENS := ["hen", "pig"]

const SEAM := 0.88 # where the board's two planks meet (a seam of the painted wood pattern)
const PLANK := 0.19
const TALL := 0.46 # the cut-out
const PIXEL := 0.0032 # metres per letter pixel
const NAIL := 0.08 # how far in from the ends of a plank its nails are
const MARGIN := 0.2 # plank left bare at each end of the word
const WORN := Color("b79a78")
const TROT := 1.7 # how fast the animals come to look, metres a second

var pen_id := ""
var word := ""
var shape := ""
## Where the pen's animals come to when the sign is mended, just inside the
## fence (in the region).
var gather := Vector3.ZERO
## Which way the play camera looks here (0 = north; on the farm it is south).
var view_yaw := 0.0
var _width := 1.0
var _stand: Node3D # all of the sign that springs upright
var _built: Node3D # posts, planks and cut-out, as one merged mesh
var _board: Node3D # holds the letters
var _letters: Array[Label3D] = []
var _whole: Label3D # the mended word in one label (one draw call, not one a letter)
var _fix: Interactable
var _paint: Interactable
var _shown := ""
var _changed := false


## Puts up the sign of pen `id` at `at` (in `region`), its face toward the
## play camera and `turn` radians round from there; the animals come to
## `meet` once it is mended.
static func make(region: Region, id: String, at: Vector3, turn := 0.0, meet := Vector3.ZERO) -> PenSign:
	var s := PenSign.new()
	s.name = "PenSign_" + id
	s.pen_id = id
	s.word = PENS[id]["word"]
	s.shape = PENS[id]["shape"]
	s.gather = meet if meet != Vector3.ZERO else at
	s.position = at
	s.view_yaw = (region as FarRegion).view_yaw if region is FarRegion else 0.0
	s.rotation.y = s.view_yaw + turn
	region.add_child(s)
	s._build(region)
	return s


## Whether the sign of pen `id` is whole.
static func mended(id: String) -> bool:
	if WorldState.has_fact("pens.%s.sign" % id):
		return true
	# The day 2 job makes a few boards at once. (A garden from before the signs
	# fell apart has home.signs without the day: there they wait to be mended.)
	var made: Variant = WorldState.get_fact("home.signs", [])
	return WorldState.has_fact("home.signs_day") and made is Array and PENS[id]["word"] in made


func is_mended() -> bool:
	return mended(pen_id)


## The activity that mends it now.
func activity_id() -> String:
	if pen_id in BENCH_PENS and not WorldState.has_fact("home.signs"):
		return BENCH_JOB
	return "pen_sign_" + pen_id


## The chosen colour, or "" while the wood is bare.
func paint() -> String:
	var c: Variant = WorldState.get_fact("pens.%s.sign_color" % pen_id, "")
	for o: Array in COLORS:
		if c is String and o[0] == c:
			return c
	return ""


func _build(region: Region) -> void:
	_width = maxf(0.9, UiStyle.font().get_string_size(word.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * PIXEL + MARGIN * 2.0)
	_stand = Node3D.new()
	_stand.name = "Stand"
	add_child(_stand)
	_board = Node3D.new()
	_board.name = "Board"
	_stand.add_child(_board)
	for i in word.length():
		var l := Label3D.new()
		l.text = word[i].to_upper()
		l.font = UiStyle.font()
		l.font_size = 96
		l.pixel_size = PIXEL
		l.outline_size = 0
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.visibility_range_end = World.LABEL_RANGE
		_board.add_child(l)
		_letters.append(l)
	_whole = _letters[0].duplicate() as Label3D
	_whole.text = word.to_upper()
	_whole.name = "Word"
	_whole.position = Vector3.ZERO
	_board.add_child(_whole)
	# Seen while mending and for a moment after: the sign, and the animals
	# coming to it.
	var focus := region.to_global(position.lerp(gather, 0.25) + Vector3(0, 0.9, 0))
	var front := Vector3(0, 0, 0.8).rotated(Vector3.UP, rotation.y)
	_fix = Interactable.create(region, position + front, "Mend the sign", func() -> void:
		get_tree().call_group("main", "start_activity_here", activity_id(), focus, rad_to_deg(view_yaw)), 0.6, 1.4)
	_fix.set_meta(&"activity", "pen_sign_" + pen_id)
	_fix.icon = "hammer"
	_paint = Interactable.create(region, position + front, "Paint the sign", func() -> void:
		get_tree().call_group("main", "open_sign_paint", self), 0.6, 1.4)
	_paint.icon = "paint"
	for it: Interactable in [_fix, _paint]:
		it.round_thing(position + Vector3(0, 1.0, 0), Vector2(_width, 1.0))
	WorldState.fact_changed.connect(func(key: String, _v: Variant) -> void:
		if key.begins_with("pens.%s." % pen_id) or key.begins_with("home.signs"):
			_sync_soon())
	Days.day_started.connect(func(_day: int) -> void: _sync_soon())
	ActivityRunner.activity_finished.connect(_on_activity_finished)
	sync()


## Loading a garden changes many facts at once: put it right once after all.
func _sync_soon() -> void:
	if not _changed:
		_changed = true
		sync.call_deferred()


## The board of letters closes: now the child sees the sign spring upright.
func _on_activity_finished(_def: ActivityDefinition, completed: bool) -> void:
	var was := _shown.begins_with("true")
	sync()
	if completed and not was and _shown.begins_with("true"):
		_cheer()


## Letters that can be read on that paint ("" is bare wood).
static func ink_on(colour: String) -> Color:
	return Color("fffaf0") if colour in ["cloth_red", "cloth_blue", "cloth_purple"] else Color("4a2f20")


## Crooked and loose until mended; then straight, and painted once chosen.
func sync() -> void:
	_changed = false
	if ActivityRunner.is_running():
		return # still hidden behind the letters; _on_activity_finished will do it
	var whole := is_mended()
	var colour := paint()
	_fix.enabled = not whole and (activity_id() != BENCH_JOB or Days.current_day >= 2)
	_paint.enabled = whole and colour.is_empty()
	var state := "%s:%s" % [whole, colour]
	if state == _shown:
		return
	_shown = state
	_raise(whole, colour)
	_place_letters(whole, ink_on(colour))


## The wooden parts, as one mesh. Broken, one post leans, each plank swings
## from its last nail and the cut-out has slipped.
func _raise(whole: bool, colour: String) -> void:
	if is_instance_valid(_built):
		_built.free()
	_built = Node3D.new()
	_built.name = "Wood"
	_stand.add_child(_built)
	var reach := _width / 2.0 - NAIL
	for side: float in [-1.0, 1.0]:
		var post := _part(Vector3(side * reach, 0, -0.06), 0.0 if whole else (0.04 if side < 0.0 else -0.13))
		MeshKit.box(post, Vector3(0.09, 1.14, 0.09), Vector3(0, 0.57, 0), "wood_dark")
		MeshKit.box(post, Vector3(0.13, 0.05, 0.13), Vector3(0, 1.16, 0), "wood_dark")
	var wood := Style.flat(WORN if not whole else Palette.color("wood_light" if colour.is_empty() else colour), {"pattern": Palette.PATTERNS["wood"]})
	for k in 2:
		var at := Vector3(-reach, SEAM + (PLANK / 2.0 + 0.004) * (1.0 if k == 0 else -1.0), 0)
		var plank := _part(at, 0.0 if whole else [-0.15, -0.34][k])
		MeshKit.box(plank, Vector3(_width - k * 0.03, PLANK, 0.05), Vector3(reach, 0, 0), "wood_light").material_override = wood
		MeshKit.box(plank, Vector3(0.04, 0.04, 0.03), Vector3(0, 0, 0.03), "dark")
		if whole:
			MeshKit.box(plank, Vector3(0.04, 0.04, 0.03), Vector3(reach * 2.0, 0, 0.03), "dark")
	var animal := MeshInstance3D.new()
	animal.mesh = SignShapes.mesh(shape)
	# Its colours are in the mesh; out in the rain they have faded.
	animal.material_override = Style.flat(Color.WHITE, {"use_vertex_color": true, "saturation": 1.0 if whole else 0.5, "tint": Vector3.ONE if whole else Vector3(0.88, 0.85, 0.8)})
	animal.scale = Vector3.ONE * TALL
	animal.position = Vector3(0, SEAM + PLANK + 0.02, 0) if whole else Vector3(0.12, SEAM + PLANK - 0.05, 0.02)
	animal.rotation.z = 0.0 if whole else -0.5
	_built.add_child(animal)
	StaticBatch.bake_accessories(_built, true)
	var mesh := _built.get_child(0) as MeshInstance3D
	mesh.visibility_range_end = World.LABEL_RANGE
	if not Quality.value("small_shadows"):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _part(at: Vector3, tilt: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.z = tilt
	_built.add_child(n)
	return n


func _place_letters(whole: bool, ink: Color) -> void:
	var reach := _width / 2.0 - NAIL
	var tilt := 0.0 if whole else -0.22
	_board.rotation = Vector3(0, 0, tilt)
	_board.position = Vector3(-reach, SEAM, 0.03) + Vector3(reach, 0, 0).rotated(Vector3.BACK, tilt)
	_whole.visible = whole
	_whole.modulate = ink
	var gap := (_width - MARGIN * 2.0) / word.length()
	for i in _letters.size():
		var l := _letters[i]
		var fallen := not whole and i == _letters.size() - 1
		l.modulate = ink
		l.visible = not whole
		l.position = Vector3(gap * (i - (word.length() - 1) / 2.0), 0, 0)
		l.rotation = Vector3.ZERO
		if l.get_parent() != (self if fallen else _board):
			l.reparent(self if fallen else _board, false)
		if fallen: # in the grass before it
			l.position = Vector3(0.34, 0.05, 0.36)
			l.rotation = Vector3(-PI / 2.0, 0, 0.7)
		elif not whole:
			l.position += Vector3(0.03 if i % 2 else -0.03, 0.06 if i % 2 else -0.05, 0.01)
			l.rotation.z = [0.5, -0.35, 0.25, -0.6, 0.4, -0.2][i % 6]


## Mended! The sign springs upright in a sparkle, and the pen's animals look
## up, come to the fence and say so. With Less motion they stay where they
## are and turn to look.
func _cheer() -> void:
	var still: bool = Settings.get_value("reduced_motion")
	HeartPuffs.burst(self, to_global(Vector3(0, 1.15, 0.15)), "sparkle", 4)
	if not still:
		_stand.rotation.z = -0.32
		create_tween().tween_property(_stand, "rotation:z", 0.0, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if pen_id == "pets":
		get_tree().call_group("pet_pen", "welcome_home")
		return
	var spot := (get_parent() as Node3D).to_global(gather)
	var first: Wanderer = null # the one that is there soonest
	var soonest := INF
	for w in animals():
		var there := w.global_position.distance_to(spot)
		if still:
			w.pause_for(5.0)
		else:
			there = w.visit(spot, 9.0, 0.7, TROT / w.speed)
		if there < soonest:
			soonest = there
			first = w
	if first == null:
		return
	var hello := create_tween()
	hello.tween_interval(0.4)
	hello.tween_callback(func() -> void:
		if is_instance_valid(first):
			SoundSpot.once(first, str(PENS[pen_id]["sound"]), Vector3(0, 0.6, 0), 20.0, -4.0))
	hello.tween_interval(0.1 if still else clampf(soonest - 0.4, 0.1, 1.8))
	hello.tween_callback(func() -> void:
		if is_instance_valid(first):
			AnimalMoments.hearts(first, Vector3(0, AnimalMoments._marker_height(first) - 0.4, 0)))


## The animals this sign is for: those at home near where they would gather.
func animals() -> Array[Wanderer]:
	var out: Array[Wanderer] = []
	for c in get_parent().get_children():
		var w := c as Wanderer
		if w and w.model and not w.model is CharacterModel and AnimalMoments.kind_of(w) in PENS[pen_id]["animals"] and w.home.distance_to(gather) < 9.0:
			out.append(w)
	return out


## Fresh paint: a small pop and a sparkle (SignPaintCard).
func show_fresh_paint() -> void:
	HeartPuffs.burst(self, to_global(Vector3(0, 1.0, 0.15)), "sparkle", 2)
	if Settings.get_value("reduced_motion"):
		return
	var tw := create_tween()
	tw.tween_property(_stand, "scale", Vector3(1.06, 0.95, 1.0), 0.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_stand, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The world sign for tests and the paint card.
func shown_word() -> String:
	var out := ""
	for l in _letters:
		out += l.text
	return out
