extends Node
## Reads what the Academy is made of while a grown-up stands at the gate, a
## piece at a time, so that opening it doesn't wait. It goes with the gate, and
## who is quicker only waits for what is left.

const PANEL := "ui/academy/academy_panel"
const REGISTRY := "academy/curriculum_registry"
## Each piece after those it needs itself.
const PIECES := ["academy/academy_dates", "learning/curriculum", REGISTRY, "academy/garden_link", "academy/child_plan",
	"academy/family_papers", "academy/week_view", "academy/academy_family", "academy/practice_session", "learning/learner",
	"ui/academy/academy_page", PANEL, "ui/academy/home_page", "ui/academy/lessons_page", "ui/academy/lesson_page",
	"ui/academy/plan_page", "ui/academy/records_page", "ui/academy/progress_page", "ui/academy/curriculum_page", "ui/academy/choices_page"]

var _left: Array[Callable] = []
var _kept: Array[GDScript] = []
var _registry: GDScript
var _tree: Texture2D # the menu's tree and the subjects share its sheet
var _rest := 10 # frames: the page itself comes first


static func piece(one: String) -> GDScript:
	return load("res://scripts/%s.gd" % one)


func _init() -> void:
	for one: String in PIECES:
		_left.append(func() -> void: _kept.append(piece(one)))
	_left.append(func() -> void:
		_registry = piece(REGISTRY)
		_registry.hold()
		_registry.map())
	_left.append(func() -> void: _registry.all())
	_left.append(func() -> void: _tree = preload("res://scripts/ui/orchard/orchard_portraits.gd").tree("orchard"))
	_left.append(func() -> void: preload("res://scripts/ui/storybook.gd").art("seasons"))


func _process(_delta: float) -> void:
	_rest -= 1
	if _rest > 0:
		return
	_rest = 2
	if _left.is_empty():
		set_process(false)
	else:
		_left.pop_front().call()


func _exit_tree() -> void:
	if _registry:
		_registry.let_go()
