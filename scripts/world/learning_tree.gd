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
const TALL := 2.9

var _hung: Node3D
var _kept: Array[GDScript] = []
var _wide := 1.8 # its crown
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
	var tree := Props.place(self, "tree_a", Vector3.ZERO, 0.6)
	# Whatever model stands for it, a young tree somewhat taller than a grown-up.
	var box := Props.bounds(tree)
	tree.scale = Vector3.ONE * TALL / box.size.y
	_wide = minf(box.size.x, box.size.z) * TALL / box.size.y
	# A ring of stones and flowers round its foot.
	for n in 9:
		var turn := TAU * n / 9.0
		MeshKit.sphere(self, 0.12, Vector3(cos(turn) * 0.62, 0.03, sin(turn) * 0.62), "stone", Vector3(1.2, 0.7, 1), 7, 4)
	MeshKit.flowers(self, Vector3.ZERO, 0.42, 7, 11)
	MeshKit.solid(self, Vector3(0.5, 1.6, 0.5), Vector3(0, 0.8, 0))
	var visit := Interactable.create(yard, AT + Vector3(-0.9, 0, -0.5), "Visit my orchard", func() -> void:
		get_tree().call_group("main", "open_orchard"), 0.7, 1.6)
	visit.round_thing(AT + Vector3(0, 1.4, 0), Vector2(1.7, 2.5))
	Journal.entry_added.connect(func(_e: Dictionary) -> void: refresh())
	ActivityRunner.practice_finished.connect(func(_def: ActivityDefinition, _done: bool) -> void: refresh())
	refresh()
	_read_ahead()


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
	for n in now.x:
		# Round the crown, lower and higher by turns, where they are seen.
		var turn := n * 2.4 + 0.5
		MeshKit.sphere(_hung, 0.085, _on_crown(turn, 0.42 + 0.14 * (n % 3)), "cloth_red", Vector3.ONE, 8, 5)
	for n in now.y:
		var turn := n * 1.26 + 1.2
		var at := _on_crown(turn, 0.36)
		var dye := Style.flat(Milestones.ribbon(kept[n]))
		for side: float in [-1.0, 1.0]:
			MeshKit.sphere(_hung, 0.085, at + Vector3(side * 0.085, 0, 0), "white", Vector3(1, 0.75, 0.45), 7, 4).material_override = dye
			MeshKit.box(_hung, Vector3(0.05, 0.24, 0.02), at + Vector3(side * 0.045, -0.15, 0), "white").material_override = dye


## A place on the outside of the crown, `up` of the way up the tree.
func _on_crown(turn: float, up: float) -> Vector3:
	var out := _wide * 0.5 * sin(clampf((up - 0.2) / 0.8, 0.0, 1.0) * PI) * 0.94
	return Vector3(cos(turn) * out, TALL * up, sin(turn) * out)


## [apples, ribbons] on it, for the tests.
func shown() -> Vector2i:
	return _shown
