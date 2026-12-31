class_name Fishing
extends Node
## Sit by the river, choose a ripple and take two gentle turns of the reel.
## The fish waits for the child and swims home when the catch is recorded.

## kind: [what to call it, colour, length in metres].
const FISH := {
	"minnow": ["a little minnow", "9aa88f", 0.12],
	"roach": ["a silver roach", "c9ced6", 0.2],
	"perch": ["a stripy perch", "8fa04a", 0.22],
	"trout": ["a speckled trout", "b08a6a", 0.28],
	"carp": ["a big golden carp", "d9a43a", 0.36],
	"boot": ["an old boot! Not a fish at all", "6b4a30", 0.24],
}
const Ripple := preload("res://scripts/ui/fishing_ripple.gd")
enum Phase { CHOOSE, CAST, WAIT, NIBBLE, REEL, RELEASE }
# Left to right from the seat. Farther out, the shadows grow larger.
const POOLS := [["minnow", "roach"], ["perch", "trout"], ["carp", "boot"]]
const CURRENT := [Vector3(1.38, 0, 0.27), Vector3(-0.35, 0, 1.04), Vector3(-2.04, 0, 0.54)]

var rod: FishingRod
var buddy: Wanderer
var buddy_rod: FishingRod
var _buddy_wait := 0.0
var _phase := Phase.CHOOSE
var _wait := 0.0
var _rng := RandomNumberGenerator.new()
var _center := Vector3.ZERO
var _pool := 1
var _river: Control
var _ripples: Array[Ripple] = []
var _hint: PanelContainer
var _words: Label
var _reel: Button
var _spool: Ripple.Spool
var _settle := 0.72
var _card: Control
var _still := false


static func begin(parent: Node, with_rod: FishingRod, middle := Vector3.ZERO) -> Fishing:
	var f := Fishing.new()
	f.name = "Fishing"
	f.rod = with_rod
	f._center = middle
	f._still = Settings.get_value("reduced_motion")
	f._rng.randomize()
	parent.add_child(f)
	CameraRig.set_see_through(false)
	return f


## Tom comes fishing on every other day (but not when the friends are
## playing by the pond on a Saturday).
static func buddy_today(day: int) -> bool:
	return day % 2 == 0 and SaturdayFun.event_for(day).is_empty()


## A friend sits fishing beside the child: cheers at a catch, and now and
## then catches one too (and lets it go).
func add_buddy(friend: Wanderer, friend_rod: FishingRod) -> void:
	buddy = friend
	buddy_rod = friend_rod
	_buddy_wait = _rng.randf_range(12.0, 20.0)


static func caught(kind: String) -> bool:
	return WorldState.has_fact("fish." + kind)


func _build_controls() -> void:
	_river = Control.new()
	_river.name = "RiverFishing"
	_river.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_river.process_mode = Node.PROCESS_MODE_PAUSABLE
	get_tree().call_group("main", "add_overlay", _river)
	_river.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint = PanelContainer.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("panel", UiStyle.card(UiStyle.PAPER, 18))
	_river.add_child(_hint)
	_words = UiStyle.label("", "LetterLabel")
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	_hint.add_child(_words)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 20)
	for i in CURRENT.size():
		var ripple := Ripple.new()
		ripple.pool = i
		ripple.name = "Ripple%d" % i
		ripple.pressed.connect(_touch.bind(i))
		ripple.set_meta(&"spoken", [tr("Little fish"), tr("Stripy fish"), tr("Big fish")][i])
		_river.add_child(ripple)
		_ripples.append(ripple)
	_reel = UiStyle.story_button(tr("Reel in"), true)
	_reel.name = "Reel"
	_reel.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_reel.pressed.connect(_turn)
	_river.add_child(_reel)
	var font := _reel.get_theme_font("font")
	var points := _reel.get_theme_font_size("font_size")
	var width := maxf(font.get_string_size(tr("Reel in"), HORIZONTAL_ALIGNMENT_LEFT, -1, points).x,
		font.get_string_size(tr("Again!"), HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
	_reel.custom_minimum_size = Vector2(maxf(240.0, width + 118.0), 94)
	_spool = Ripple.Spool.new()
	_reel.add_child(_spool)
	_reel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_reel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_reel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
	_choose()


func _choose() -> void:
	_phase = Phase.CHOOSE
	if not _river:
		return
	_reel.hide()
	_hint.show()
	_words.text = tr("Tap a ripple to cast")
	for ripple in _ripples:
		ripple.visible = true
		ripple.disabled = false
		ripple.nibbling = false
		ripple.swimming = 0.0
		ripple.queue_redraw()
	_ripples[_pool].grab_focus()


func _touch(index: int) -> void:
	if GameState.mode() != GameState.Mode.REFLECTION:
		return
	if _phase == Phase.CHOOSE:
		_cast(index)
	elif index == _pool:
		_turn()


func _cast(index: int) -> void:
	_pool = index
	_phase = Phase.CAST
	_wait = 0.06 if _still else 0.5
	rod.cast(_center + CURRENT[_pool])
	if _river:
		_words.text = tr("Watch the float…")
		for ripple in _ripples:
			ripple.visible = ripple.pool == index
			ripple.swimming = 1.0


func _process(delta: float) -> void:
	if not is_instance_valid(rod):
		stop()
		return
	if GameState.mode() != GameState.Mode.REFLECTION:
		return
	if not _river:
		# Wait for the seated camera before projecting any tap targets.
		_settle -= delta
		if not _still and _settle > 0.0:
			return
		_build_controls()
	var camera := get_viewport().get_camera_3d()
	if camera:
		for ripple in _ripples:
			if ripple.visible:
				var at: Vector3 = _center + CURRENT[ripple.pool]
				if _phase == Phase.REEL:
					at = rod.float_position()
				ripple.position = camera.unproject_position(at) - ripple.size * 0.5
	_tick(delta)


func _tick(delta: float) -> void:
	# Tom fishes alongside only while the child looks for a place to cast.
	if _phase == Phase.CHOOSE:
		if is_instance_valid(buddy_rod) and not _still:
			_buddy_wait -= delta
			if _buddy_wait <= 0.0:
				_buddy_wait = _rng.randf_range(25.0, 40.0)
				_leap_at(buddy_rod, ["minnow", "roach", "perch"].pick_random())
		return
	if _phase in [Phase.NIBBLE, Phase.REEL]:
		return
	_wait -= delta
	if _phase == Phase.WAIT and _river:
		_ripples[_pool].swimming = clampf(_wait / 1.3, 0.0, 1.0)
	if _wait > 0.0:
		return
	match _phase:
		Phase.CAST:
			_phase = Phase.WAIT
			_wait = _rng.randf_range(1.3, 2.6)
			ToyPiano.play_at(rod, "plop", 4.0, 0.8)
		Phase.WAIT:
			bite()
		Phase.RELEASE:
			if is_instance_valid(_card):
				_card.queue_free()
			_choose()


## A nibble stays until the child is ready. No timeout, score or lost fish.
func bite() -> void:
	_phase = Phase.NIBBLE
	rod.biting = true
	ToyPiano.play_at(rod, "plop", 5.0, 1.15)
	if not _river:
		return
	_words.text = tr("A nibble!")
	var ripple := _ripples[_pool]
	ripple.nibbling = true
	ripple.swimming = 0.0
	ripple.queue_redraw()
	_spool._turn(0.0)
	_reel.text = tr("Reel in")
	_reel.show()
	_reel.grab_focus()


## Two turns of the reel, as far apart as the child likes. Either the
## button or the fish itself works. Each turn brings the float closer.
func _turn() -> void:
	if GameState.mode() != GameState.Mode.REFLECTION:
		return
	if _phase == Phase.NIBBLE:
		_phase = Phase.REEL
		rod.cast((_center + CURRENT[_pool]).lerp(_center + Vector3(-0.35, 0, -0.68), 0.47), false)
		ToyPiano.play_at(rod, "plop", 5.0, 1.32)
		_words.text = tr("Almost here…")
		_reel.text = tr("Again!")
		_spool.wind()
	elif _phase == Phase.REEL:
		pull()


## The last pull lifts the catch into view and sends it home.
func pull() -> String:
	if _phase not in [Phase.NIBBLE, Phase.REEL]:
		return ""
	_phase = Phase.RELEASE
	rod.biting = false
	_wait = 2.8
	if _river:
		_hint.hide()
		_reel.hide()
		_ripples[_pool].hide()
	var kind := _pick()
	if not _still:
		_leap_at(rod, kind)
	else:
		ToyPiano.play_at(rod, "splash", 5.0)
	if is_instance_valid(buddy) and not _still:
		AnimalMoments.wiggle(buddy.model)
		AnimalMoments.hearts(buddy, Vector3(0, 1.1, 0))
	var what := str(FISH[kind][0])
	show_card(kind, not caught(kind))
	if not caught(kind):
		var line := tr("I fished up an old boot from the river!") if kind == "boot" else tr("I caught %s at the fishing spot, and let it swim home.") % tr(what)
		Journal.add("found", line, "fish_" + kind)
	WorldState.set_fact("fish." + kind, Days.current_day)
	WorldState.set_fact("play.fished_day", Days.current_day) # ticks a letter's "go fishing" job
	return kind


## Keep the little portrait on the opposite bank of the screen, clear of
## the leaping fish. It puts itself away when the next cast is ready.
func show_card(kind: String, first: bool) -> Control:
	if is_instance_valid(_card):
		_card.queue_free()
	var picture := FishPicture.new()
	picture.kind = kind
	_card = PictureCard.make(picture, tr(str(NAMES[kind])), first)
	if _river:
		_river.add_child(_card)
	else:
		get_tree().call_group("main", "add_overlay", _card)
	var side := Control.PRESET_TOP_RIGHT if _pool == 0 else Control.PRESET_TOP_LEFT
	_card.set_anchors_and_offsets_preset(side, Control.PRESET_MODE_MINSIZE, 20)
	AudioService.narrate(tr(str(NAMES[kind])))
	return _card


func stop() -> void:
	CameraRig.set_see_through(true)
	if is_instance_valid(rod):
		rod.biting = false
	if is_instance_valid(_river):
		_river.queue_free()
	if is_instance_valid(_card):
		_card.queue_free()
	queue_free()


## A different pair of discoveries in each current. The deeper water has
## an occasional surprise for someone who's already seen a golden carp.
func _pick() -> String:
	var pair: Array = POOLS[_pool]
	if not caught(pair[0]):
		return pair[0]
	if not caught(pair[1]):
		return pair[1]
	return pair[_rng.randi_range(0, 1)]


## The catch leaps up out of the water by the float, wriggles, and dives home.
func _leap_at(from_rod: FishingRod, kind: String) -> void:
	var at := from_rod.float_position()
	var fish := make_fish(kind, true)
	fish.top_level = true
	# Turn the catch broadside to the child, including a tiny minnow.
	var camera := get_viewport().get_camera_3d()
	if camera:
		fish.basis = camera.global_basis
	fish.scale = Vector3.ONE * (1.5 + 0.52 / float(FISH[kind][2]))
	from_rod.add_child(fish)
	fish.global_position = at + Vector3(0, -0.1, 0)
	ToyPiano.play_at(from_rod, "splash", 6.0)
	var tw := fish.create_tween()
	tw.tween_property(fish, "global_position", at + Vector3(0, 1.0, 0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for k in 4:
		tw.tween_property(fish, "rotation:z", 0.21 if k % 2 == 0 else -0.21, 0.2)
	tw.tween_property(fish, "rotation:z", -1.2, 0.2)
	tw.parallel().tween_property(fish, "global_position", at + Vector3(0, -0.2, 0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(from_rod):
			ToyPiano.play_at(from_rod, "plop", 5.0)
		fish.queue_free())


## A small fish (or the old boot), its length along X.
static func make_fish(kind: String, close := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Catch_" + kind
	var length := float(FISH[kind][2])
	var color := Color(str(FISH[kind][1]))
	if kind == "boot":
		_tinted(MeshKit.box(root, Vector3(0.1, 0.2, 0.1), Vector3(-0.05, 0.1, 0), "wood_dark"), color)
		_tinted(MeshKit.box(root, Vector3(0.24, 0.08, 0.1), Vector3(0.02, 0.04, 0), "wood_dark"), color)
		return root
	_tinted(MeshKit.sphere(root, length * 0.5, Vector3.ZERO, "white", Vector3(1.0, 0.42, 0.22), 10, 6), color)
	var tail := MeshKit.sphere(root, length * 0.22, Vector3(-length * 0.55, 0, 0), "white", Vector3(0.5, 1.0, 0.12), 6, 4)
	_tinted(tail, color.darkened(0.2))
	MeshKit.sphere(root, length * 0.05, Vector3(length * 0.3, length * 0.06, length * 0.1), "dark", Vector3.ONE, 6, 3)
	MeshKit.sphere(root, length * 0.05, Vector3(length * 0.3, length * 0.06, -length * 0.1), "dark", Vector3.ONE, 6, 3)
	if close:
		# Reuse the back and belly colours only on the leaping model.
		var fin := MeshKit.sphere(root, length * 0.15, length * Vector3(-0.07, 0.18, 0), "white", Vector3(1.0, 0.62, 0.22), 8, 4)
		fin.material_override = tail.material_override
		fin.rotation.z = -0.34
		MeshKit.sphere(root, length * 0.3, length * Vector3(0.01, -0.116, 0), "cloth_cream", Vector3(1.18, 0.35, 0.32), 10, 5)
		MeshKit.sphere(root, length * 0.019, length * Vector3(0.315, 0.077, 0.146), "white", Vector3.ONE, 6, 3)
	return root


static func _tinted(m: MeshInstance3D, color: Color) -> void:
	m.material_override = Style.flat(color)


## Short names for the card and the found page.
const NAMES := {"minnow": "Minnow", "roach": "Roach", "perch": "Perch", "trout": "Trout", "carp": "Golden carp", "boot": "An old boot!"}


## Draws one catch, facing left, in its own colours and markings.
class FishPicture:
	extends Control
	var kind := "minnow"

	func _draw() -> void:
		var c := size / 2.0
		var s := minf(size.x / 2.2, size.y / 1.2)
		var ink := Color("3b3430")
		if kind == "boot":
			var boot := PackedVector2Array([c + Vector2(-0.1, -0.5) * s, c + Vector2(0.3, -0.5) * s, c + Vector2(0.3, 0.3) * s,
				c + Vector2(0.15, 0.42) * s, c + Vector2(-0.7, 0.42) * s, c + Vector2(-0.72, 0.22) * s, c + Vector2(-0.3, 0.12) * s, c + Vector2(-0.1, 0.0) * s])
			draw_colored_polygon(boot, Color("6b4a30"))
			draw_rect(Rect2(c + Vector2(-0.72, 0.36) * s, Vector2(1.02, 0.08) * s), Color("3e2a1b"))
			for k in 3:
				draw_line(c + Vector2(-0.05, -0.3 + k * 0.12) * s, c + Vector2(0.22, -0.3 + k * 0.12) * s, Color("d9c7a8"), 2.0)
			# A trickle of river water dripping off.
			draw_circle(c + Vector2(0.38, 0.1) * s, 0.04 * s, Color("6f9fc0"))
			draw_circle(c + Vector2(0.42, 0.3) * s, 0.03 * s, Color("6f9fc0"))
			return
		var color := Color(str(FISH[kind][1]))
		var length := {"minnow": 0.8, "roach": 0.85, "perch": 0.9, "trout": 0.95, "carp": 1.0}[kind] as float
		c.x -= 0.1 * s
		var rx := 0.62 * length
		var ry := 0.3 * length
		var body := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			body.append(c + Vector2(cos(a) * rx, sin(a) * ry) * s)
		# The tail, then the body over it, then a paler belly.
		var tail_at := c + Vector2(rx - 0.05, 0) * s
		draw_colored_polygon(PackedVector2Array([tail_at, tail_at + Vector2(0.36, -0.26) * s * length, tail_at + Vector2(0.28, 0) * s * length, tail_at + Vector2(0.36, 0.26) * s * length]), color.darkened(0.25))
		draw_colored_polygon(body, color)
		body.append(body[0])
		draw_polyline(body, color.darkened(0.37), 2.5, true)
		draw_arc(c + Vector2(-0.32 * rx, -0.13 * ry) * s, 0.54 * ry * s, -1.06, 1.25, 11, color.darkened(0.25), 2, true)
		var belly := PackedVector2Array()
		for i in 13:
			var a := PI * i / 12.0
			belly.append(c + Vector2(cos(a) * rx * 0.85, 0.06 * length + sin(a) * ry * 0.7) * s)
		draw_colored_polygon(belly, color.lightened(0.35))
		# A fin on the back.
		draw_colored_polygon(PackedVector2Array([c + Vector2(-0.12, -ry + 0.02) * s, c + Vector2(0.05, -ry - 0.16 * length) * s, c + Vector2(0.2, -ry + 0.04) * s]), color.darkened(0.2))
		match kind:
			"perch":
				for k in 4:
					var x := -0.25 + k * 0.17
					draw_line(c + Vector2(x, -ry * 0.85) * s, c + Vector2(x - 0.04, ry * 0.5) * s, color.darkened(0.45), maxf(3.0, s * 0.06))
			"trout":
				var rng := RandomNumberGenerator.new()
				rng.seed = 5
				for k in 14:
					draw_circle(c + Vector2(rng.randf_range(-rx * 0.7, rx * 0.8), rng.randf_range(-ry * 0.6, ry * 0.2)) * s, 0.025 * s, Color("5a3a24"))
			"carp":
				for row in 2:
					for k in 5:
						draw_arc(c + Vector2(-0.25 + k * 0.15, -0.08 + row * 0.13) * s, 0.07 * s, 0.3, PI - 0.3, 6, color.darkened(0.2), 2.0)
			"roach":
				draw_line(c + Vector2(-rx * 0.8, -0.02) * s, c + Vector2(rx * 0.9, -0.02) * s, Color(1, 1, 1, 0.6), 3.0)
		# The eye and a smile.
		var eye := c + Vector2(-rx * 0.62, -ry * 0.25) * s
		draw_circle(eye, 0.07 * s * length, Color.WHITE)
		draw_circle(eye + Vector2(-0.015, 0) * s, 0.05 * s * length, ink)
		draw_circle(eye + Vector2(-0.025, -0.02) * s, 0.015 * s * length, Color.WHITE)
		for k in 3:
			var bubble := c + Vector2(-rx - 0.05 - k * 0.05, -0.06 - k * 0.12) * s
			draw_circle(bubble, (0.022 + 0.008 * k) * s, Color("8ac6d4"), false, 2.0, true)
		draw_arc(c + Vector2(-rx * 0.86, ry * 0.12) * s, 0.06 * s * length, 0.2, 1.6, 6, ink, 2.0)
