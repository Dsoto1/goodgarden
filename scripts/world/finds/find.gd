extends Node3D
## Something small to come across out of doors, from the first light on. It
## answers a touch and then goes on with its own day. Nothing is counted,
## kept or asked for: a child who never meets it has missed nothing
## (docs/design/GAMEPLAY.md, "Curiosity in everyday places"). It only moves
## while it is on the screen.

## Drawn a little larger than life, as in a picture book.
var grown := 1.0

var use: Interactable
var is_out := false
var _t := 0.0
var _still := false
var _seen := VisibleOnScreenNotifier3D.new()


func _ready() -> void:
	_still = Settings.get_value("reduced_motion")
	Settings.changed.connect(_setting)
	_build()
	_seen.aabb = AABB(Vector3(-2.5, -0.5, -2.5), Vector3(5, 4, 5))
	_seen.screen_entered.connect(func() -> void: set_process(is_out))
	_seen.screen_exited.connect(func() -> void:
		set_process(false)
		_settle())
	add_child(_seen)
	go_in()


func _setting(key: String) -> void:
	if key == "reduced_motion":
		_still = Settings.get_value(key)
		_settle()


## In the shapes of the valley (MeshKit), with `use` made by `offer`.
func _build() -> void:
	pass


## Back to rest at once: out of sight, or motion was switched off.
func _settle() -> void:
	pass


## The child touched it.
func touched() -> void:
	pass


## In free time it stirs by itself now and then, so that a child passing by
## looks round (FreeTime calls this for anything in its group).
func stir() -> void:
	pass


## A bird of the evening waits for the sunset.
func for_the_evening() -> bool:
	return false


func offer(parent: Node3D, words: String, picture: String, size: Vector2, middle: Vector3, reach := 1.8) -> Interactable:
	use = touchable(parent, words, picture, reach, touched)
	use.set_shape(size.x * 0.5, middle.y + size.y * 0.5 + 0.3)
	use.round_thing(middle, size)
	return use


static func touchable(parent: Node3D, words: String, picture: String, reach: float, answer: Callable) -> Interactable:
	var it := Touch.new()
	it.prompt = words
	it.icon = picture
	it.action = answer
	it.arm = reach
	it.reach = reach
	it.leaves_room = true
	parent.add_child(it)
	return it


## Like the pinwheel in the child's garden: it catches the eye by itself, so
## nothing glows round it and no picture floats over it. A finger reaches
## further than an arm: a touch from across the path is answered at once.
class Touch extends Interactable:
	const FINGER := 7.0
	var arm := 1.8

	func set_nearby(_on: bool) -> void:
		pass

	func set_highlighted(_on: bool) -> void:
		pass

	func has_marker() -> bool:
		return false

	func done_today() -> bool:
		return false

	func answer(on: bool) -> void:
		reach = FINGER if on else arm
		super(on)


func come_out(at_once := false) -> void:
	if is_out:
		return
	is_out = true
	visible = true
	_t = 0.0
	if use:
		use.enabled = true
	_settle()
	set_process(_seen.is_on_screen())
	scale = Vector3.ONE * grown
	if not at_once and not _still and is_inside_tree():
		scale = Vector3.ONE * 0.05
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(self, "scale", Vector3.ONE * grown, 0.6)


func go_in() -> void:
	is_out = false
	visible = false
	set_process(false)
	if use:
		use.enabled = false


## One drawing for each moving part.
static func sew(part: Node3D) -> void:
	StaticBatch.bake_accessories(part)
	Style.no_snow(part, true)


static func joint(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


static func ball(parent: Node3D, at: Vector3, size: Vector3, paint: String, round := 10) -> MeshInstance3D:
	return MeshKit.sphere(parent, 1.0, at, paint, size, round, maxi(4, round / 2 + 1))
