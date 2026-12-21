class_name Fishing
extends Node
## Fishing at the riverbank spot. While the child sits with the rod, now and
## then a fish nibbles: the float bobs and plops, and a "Pull it in!" button
## shows for a few seconds. Pulled in time, the fish leaps up out of the
## water for a look, then is let go to swim home. Each kind is noted once in
## the journal (and on the "Things I've Found" page). Nothing is counted;
## missing one only means waiting for the next nibble.

## kind: [what to call it, colour, length in metres].
const FISH := {
	"minnow": ["a little minnow", "9aa88f", 0.12],
	"roach": ["a silver roach", "c9ced6", 0.2],
	"perch": ["a stripy perch", "8fa04a", 0.22],
	"trout": ["a speckled trout", "b08a6a", 0.28],
	"carp": ["a big golden carp", "d9a43a", 0.36],
	"boot": ["an old boot! Not a fish at all", "6b4a30", 0.24],
}
## How often each turns up (out of the total).
const WEIGHTS := {"minnow": 5, "roach": 4, "perch": 3, "trout": 3, "carp": 1, "boot": 1}
## Seconds to pull once a fish nibbles.
const BITE_SECONDS := 3.0
## Seconds of waiting between nibbles.
const WAIT := Vector2(5.0, 11.0)

var rod: FishingRod
## A friend fishing alongside (Tom, on some days), and his rod.
var buddy: Wanderer
var buddy_rod: FishingRod
var _buddy_wait := 0.0
var _button: Button
var _wait := 0.0
var _bite_left := 0.0
var _rng := RandomNumberGenerator.new()


## Starts fishing with `rod` (held in the child's hand).
static func begin(parent: Node, with_rod: FishingRod) -> Fishing:
	var f := Fishing.new()
	f.name = "Fishing"
	f.rod = with_rod
	f._rng.randomize()
	f._wait = f._rng.randf_range(3.0, 6.0)
	parent.add_child(f)
	# The view looks over the child's shoulder at the float: nothing between
	# is cut away, so the child, the rod and the leaping fish all show.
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


func _process(delta: float) -> void:
	if not is_instance_valid(rod):
		stop()
		return
	if buddy and is_instance_valid(buddy_rod) and _bite_left <= 0.0:
		_buddy_wait -= delta
		if _buddy_wait <= 0.0:
			_buddy_wait = _rng.randf_range(25.0, 40.0)
			_wait = maxf(_wait, 4.0)
			_leap_at(buddy_rod, ["minnow", "roach", "perch"].pick_random())
			_say(tr("Tom caught one! \"Look, a little fish! Off you go, back to your mum.\""), 4.0)
			return
	if _bite_left > 0.0:
		_bite_left -= delta
		if _bite_left <= 0.0:
			_missed()
		return
	_wait -= delta
	if _wait <= 0.0:
		bite()


## A fish nibbles: the float dips and the button shows.
func bite() -> void:
	rod.biting = true
	_bite_left = BITE_SECONDS
	ToyPiano.play_at(rod, "plop", 5.0)
	_say(tr("Something is nibbling! Pull it in!"), BITE_SECONDS)
	if _button == null:
		_button = UiStyle.button(tr("Pull it in!"), true, "fish")
		_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_button.grow_vertical = Control.GROW_DIRECTION_END
		_button.pressed.connect(pull)
		get_tree().call_group("main", "add_overlay", _button)
	# Low in the middle, just above "Stand up": clear of the caption's words
	# at the top and close to where a hand already is.
	_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 0)
	var hud := get_tree().get_first_node_in_group("hud")
	var floor_y: float = hud.prompt_top() if hud and hud.has_method("prompt_top") else _button.get_viewport_rect().size.y - 110.0
	var h := _button.get_combined_minimum_size().y
	_button.offset_top = floor_y - 14.0 - h - _button.get_viewport_rect().size.y
	_button.offset_bottom = _button.offset_top + h
	_button.visible = true
	_button.grab_focus()


## The child pulls: a fish if one is nibbling. Returns the kind caught.
func pull() -> String:
	if _bite_left <= 0.0:
		return ""
	_bite_left = 0.0
	rod.biting = false
	_hide_button()
	var kind := _pick()
	_leap(kind)
	if buddy and is_instance_valid(buddy):
		AnimalMoments.wiggle(buddy.model)
		AnimalMoments.hearts(buddy, Vector3(0, 1.1, 0))
	var what := str(FISH[kind][0])
	if kind == "boot":
		_say(tr("You pulled up %s. Back it goes into the river, with a splash!") % tr(what), 4.5)
	else:
		_say(tr("You caught %s! Look how it shines. Now off you go, little fish, home to the river.") % tr(what), 5.0)
	show_card(kind, not caught(kind))
	if not caught(kind):
		var line := tr("I fished up an old boot from the river!") if kind == "boot" else tr("I caught %s at the fishing spot, and let it swim home.") % tr(what)
		Journal.add("found", line, "fish_" + kind)
	WorldState.set_fact("fish." + kind, Days.current_day)
	WorldState.set_fact("play.fished_day", Days.current_day) # ticks a letter's "go fishing" job
	_wait = _rng.randf_range(WAIT.x, WAIT.y) + 3.0
	return kind


## A picture card of the catch at the top of the screen for a few seconds,
## so it's easy to see what came up (and "New!" the first time).
func show_card(kind: String, first: bool) -> Control:
	var picture := FishPicture.new()
	picture.kind = kind
	return PictureCard.pop(get_tree(), PictureCard.make(picture, TranslationServer.translate(str(NAMES[kind])), first))


func _missed() -> void:
	rod.biting = false
	_hide_button()
	_say(tr("The fish swam away. Wait quietly for the next nibble..."), 3.0)
	_wait = _rng.randf_range(WAIT.x, WAIT.y)


func stop() -> void:
	CameraRig.set_see_through(true)
	if is_instance_valid(rod):
		rod.biting = false
	if _button and is_instance_valid(_button):
		_button.queue_free()
	_button = null
	queue_free()


func _hide_button() -> void:
	if _button and is_instance_valid(_button):
		_button.visible = false


func _pick() -> String:
	var total := 0
	for k: String in WEIGHTS:
		total += int(WEIGHTS[k])
	var roll := _rng.randi_range(1, total)
	for k: String in WEIGHTS:
		roll -= int(WEIGHTS[k])
		if roll <= 0:
			return k
	return "minnow"


## The catch leaps up out of the water by the float, wriggles, and dives home.
func _leap(kind: String) -> void:
	_leap_at(rod, kind)


func _leap_at(from_rod: FishingRod, kind: String) -> void:
	var at := from_rod.float_position()
	var fish := make_fish(kind)
	fish.top_level = true
	fish.scale = Vector3.ONE * 2.4
	from_rod.add_child(fish)
	fish.global_position = at + Vector3(0, -0.1, 0)
	ToyPiano.play_at(from_rod, "splash", 6.0)
	var face := from_rod.global_position - at
	fish.rotation.y = atan2(face.x, face.z) + PI / 2.0
	var tw := fish.create_tween()
	tw.tween_property(fish, "global_position", at + Vector3(0, 1.0, 0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for k in 4:
		tw.tween_property(fish, "rotation:z", 0.35 if k % 2 == 0 else -0.35, 0.2)
	tw.tween_property(fish, "rotation:z", -1.2, 0.2)
	tw.parallel().tween_property(fish, "global_position", at + Vector3(0, -0.2, 0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(from_rod):
			ToyPiano.play_at(from_rod, "plop", 5.0)
		fish.queue_free())


## A small fish (or the old boot), its length along X.
static func make_fish(kind: String) -> Node3D:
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
	return root


static func _tinted(m: MeshInstance3D, color: Color) -> void:
	m.material_override = Style.flat(color)


func _say(text: String, seconds := 4.0) -> void:
	get_tree().call_group("main", "show_caption", text, seconds)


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
		var length := {"minnow": 0.6, "roach": 0.8, "perch": 0.85, "trout": 0.95, "carp": 1.0}[kind] as float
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
		draw_circle(eye + Vector2(-0.015, 0) * s, 0.04 * s * length, ink)
		draw_arc(c + Vector2(-rx * 0.86, ry * 0.12) * s, 0.06 * s * length, 0.2, 1.6, 6, ink, 2.0)
