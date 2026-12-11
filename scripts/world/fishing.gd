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


static func caught(kind: String) -> bool:
	return WorldState.has_fact("fish." + kind)


func _process(delta: float) -> void:
	if not is_instance_valid(rod):
		stop()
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
		# At the top, clear of the float and the caption.
		_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 24)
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
	var what := str(FISH[kind][0])
	if kind == "boot":
		_say(tr("You pulled up %s. Back it goes into the river, with a splash!") % tr(what), 4.5)
	else:
		_say(tr("You caught %s! Look how it shines. Now off you go, little fish, home to the river.") % tr(what), 5.0)
	if not caught(kind):
		var line := tr("I fished up an old boot from the river!") if kind == "boot" else tr("I caught %s at the fishing spot, and let it swim home.") % tr(what)
		Journal.add("found", line, "fish_" + kind)
	WorldState.set_fact("fish." + kind, Days.current_day)
	_wait = _rng.randf_range(WAIT.x, WAIT.y) + 3.0
	return kind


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
	var at := rod.float_position()
	var fish := make_fish(kind)
	fish.top_level = true
	fish.scale = Vector3.ONE * 2.4
	rod.add_child(fish)
	fish.global_position = at + Vector3(0, -0.1, 0)
	ToyPiano.play_at(rod, "splash", 6.0)
	var face := rod.global_position - at
	fish.rotation.y = atan2(face.x, face.z) + PI / 2.0
	var tw := fish.create_tween()
	tw.tween_property(fish, "global_position", at + Vector3(0, 1.0, 0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for k in 4:
		tw.tween_property(fish, "rotation:z", 0.35 if k % 2 == 0 else -0.35, 0.2)
	tw.tween_property(fish, "rotation:z", -1.2, 0.2)
	tw.parallel().tween_property(fish, "global_position", at + Vector3(0, -0.2, 0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(rod):
			ToyPiano.play_at(rod, "plop", 5.0)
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
