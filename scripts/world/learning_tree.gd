extends Node3D
## The young tree in the child's own yard that leads into the Learning Orchard.
## It bears an apple for each kind of work the child has done, a dozen at the
## most, and a ribbon for each whole piece of learning. Built only while the
## orchard is open to children (scripts/learning/orchard_gate.gd), so an
## ordinary garden has nothing of it.

const Gate := preload("res://scripts/learning/orchard_gate.gd")
## South of the path, beside the letterbox: in sight from the door, and with
## nothing behind it that a child would want to reach.
const AT := Vector3(5.9, 0, 7.9)
## What the orchard is made of, each after those it needs itself.
const PIECES := ["learning/learner", "learning/orchard", "ui/orchard/orchard_paint", "ui/orchard/orchard_spot", "ui/orchard/orchard_ground",
	"ui/orchard/painted_orchard", "ui/orchard/orchard_card", "ui/orchard/orchard_page"]
const APPLES := 12
const RIBBONS := 5
const Sapling := preload("res://scripts/world/orchard_sapling.gd")

var _bird: Node3D
var _hello: Tween
var _hung: Node3D
var _kept: Array[GDScript] = []
var _shown := Vector2i(-1, -1)


static func offer(yard: Node3D) -> Node3D:
	if not Gate.open():
		return null
	var tree := new()
	tree.name = "LearningTree"
	tree.position = AT
	yard.add_child(tree)
	tree._build(yard)
	return tree


func _build(yard: Node3D) -> void:
	StaticBatch.mark_live(self)
	var tree := MeshInstance3D.new()
	tree.name = "Sapling"
	tree.mesh = Sapling.new().grow()
	add_child(tree)
	_bird = Sapling.bluebird(self)
	MeshKit.solid(self, Vector3(0.5, 1.6, 0.5), Vector3(0, 0.8, 0))
	var visit := Interactable.create(yard, AT + Vector3(-0.9, 0, -0.5), "Visit my orchard", func() -> void:
		get_tree().call_group("main", "open_orchard"), 0.22, 1.6)
	# Walk up the same clear aisle. Tap the bird, trunk or leaves without
	# borrowing the empty ground beside the letterbox.
	visit.icon = "tree"
	visit.leaves_room = true
	visit.round_thing(AT + Vector3(0, 2.15, 0), Vector2(2.1, 1.6), false)
	visit.tap_box(AT + Vector3(-.06, .75, .21), Vector3(.84, 1.5, 1.2))
	visit.tap_box(AT + Vector3(0, 1.9, -.05), Vector3(2.16, 1.2, 1.99))
	visit.tap_box(AT + Vector3(0, 2.72, 0), Vector3(1.25, .46, 1.15))
	Interaction.focus_changed.connect(_greet.bind(visit))
	Journal.entry_added.connect(func(_e: Dictionary) -> void: refresh())
	ActivityRunner.practice_finished.connect(func(_def: ActivityDefinition, _done: bool) -> void: refresh())
	refresh()
	_read_ahead()


## One curious hop at the edge of the path. No polling or pause before play.
func _greet(target: Interactable, tree: Interactable) -> void:
	if target != tree or not is_visible_in_tree() or Settings.get_value("reduced_motion"):
		return
	if _hello and _hello.is_valid():
		return
	_hello = create_tween()
	_hello.tween_method(_hop, 0.0, 1.0, 0.88)


func _hop(t: float) -> void:
	var perch := Sapling.NOOK.translated_local(Sapling.PERCH)
	var u := minf(1.0, t * 2.2)
	var lift := 4.0 * u * (1.0 - u)
	var tilt := sin(PI * t) if t < 1.0 else 0.0
	_bird.transform = perch.translated_local(Vector3(0, .135 * lift, .08 * tilt)).rotated_local(Vector3.UP, -.62 * tilt).rotated_local(Vector3.BACK, .19 * tilt)


## Read a piece at a time while the child stands still, so that the first tap
## on the tree doesn't wait for all of it.
func _read_ahead() -> void:
	var steps: Array[Callable] = [func() -> void: Curriculum.open(), func() -> void: Curriculum.open().get_ready()]
	for piece: String in PIECES:
		steps.append(func() -> void: _kept.append(load("res://scripts/%s.gd" % piece)))
	while not steps.is_empty():
		await get_tree().create_timer(0.4).timeout
		if not is_inside_tree():
			return
		var child := get_tree().get_first_node_in_group("player") as CharacterBody3D
		if child and child.velocity.length_squared() < 0.01:
			(steps.pop_front() as Callable).call()


## What hangs on it now, worked again only when that changes.
func refresh() -> void:
	var done := 0
	for id: String in LearningRecord.read(WorldState.to_save()):
		if Curriculum.is_activity(id):
			done += 1
	var kept := Milestones.all().filter(func(e: Dictionary) -> bool: return not Milestones.is_quiet(e))
	var now := Vector2i(mini(done, APPLES), mini(kept.size(), RIBBONS))
	if now == _shown:
		return
	_shown = now
	if _hung:
		_hung.free()
	_hung = Node3D.new()
	_hung.name = "Hung"
	add_child(_hung)
	Sapling.dress(_hung, now, kept)


## [apples, ribbons] on it, for the tests.
func shown() -> Vector2i:
	return _shown
