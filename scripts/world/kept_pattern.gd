extends MeshInstance3D
## A pattern the child laid, out in the world where it was meant to go: flags,
## flowers, stones, a painted page. The row in the save ("made.<activity>") is
## the only copy; this looks at it, and is worked again only when it changes.
## Until the job is done there is nothing here.
##
## A garden from before the rows were kept knows only the day of the job. It
## gets the pattern that job had in those days.

const FACT := "made."
## The fact each job has always left behind (its day).
const DAY := {
	"book_border": "season3.book_border_day", "city_fair_bunting": "season3.city_fair_bunting_day",
	"lantern_flags": "season2.lantern_flags_day", "mountain_cairn": "places.mountain_cairn_day",
	"mountain_trail_stones": "season2.mountain_trail_stones_day", "road_city_flags": "season3.road_city_flags_day",
	"sea_signal_flags": "season3.sea_signal_flags_day", "wild_spring_flowers": "season2.wild_spring_flowers_day",
}

var made: String # the activity
var work: Callable # (row) -> Mesh
var sleeps := false # flowers: only leaves in the snow
var times := 0 # how often it has been worked, for the tests
var _shown := []
var _asked := false
var _body: StaticBody3D


static func place(parent: Node3D, activity: String, at: Transform3D, how: Callable, outdoors := true) -> MeshInstance3D:
	var thing := new()
	thing.name = "Kept_" + activity
	thing.made = activity
	thing.work = how
	thing.transform = at
	thing.material_override = _paint(outdoors)
	# Hung high, set low or standing indoors: it lives on the light there is.
	thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(thing)
	return thing


## Something to walk round, while it is there. (Not baked into the walking map:
## the child's own work comes and goes with the garden that is open.)
func solid(size: Vector3) -> void:
	_body = MeshKit.solid(self, size, Vector3.UP * size.y / 2.0, 0.0, MeshKit.LAYER_CHARACTER)
	refresh()


## Living plants: they sway with the meadow and sleep while there is snow
## (which would lie on them, and hide the colours the child chose).
func grows() -> void:
	sleeps = true
	material_override = null # the flowers bring the meadow's own
	Days.day_started.connect(func(_day: int) -> void: refresh())
	Settings.changed.connect(func(key: String) -> void:
		if key == Christmas.KEY:
			refresh())
	refresh()


static func winter() -> bool:
	return Days.season() == "Winter" or Days.snow() > 0.0


## `count` even places along a path, `from` to `to` metres up it, `aside` to
## its right (left if below 0).
static func beside(points: Array, count: int, from: float, to: float, aside: float) -> Array:
	var out := []
	var line := PackedVector3Array(PathKit.smooth(points))
	var gone := 0.0
	for i in line.size() - 1:
		var length := line[i].distance_to(line[i + 1])
		while out.size() < count:
			var next := from + (to - from) * out.size() / maxf(1.0, count - 1)
			if next > gone + length:
				break
			var way := line[i].direction_to(line[i + 1])
			out.append(line[i].lerp(line[i + 1], (next - gone) / length) + Vector3(-way.z, 0, way.x) * aside)
		gone += length
	return out


static var _paints := {}


static func _paint(outdoors: bool) -> ShaderMaterial:
	if not _paints.has(outdoors):
		_paints[outdoors] = StaticBatch.baked_material(outdoors)
	return _paints[outdoors]


## The pieces in the order the child laid them, or nothing if it isn't done.
static func row(activity: String) -> Array:
	var kept: Variant = WorldState.get_fact(FACT + activity)
	if kept is Array and preload("res://scripts/world/kept_art.gd").knows(activity, kept):
		return kept
	if not WorldState.has_fact(DAY[activity]):
		return []
	var out := []
	var def := Content.get_activity(activity)
	if def == null:
		return out
	var step: Dictionary = def.steps[0]
	for i in int(step.length):
		out.append(str(step.unit[i % step.unit.size()]))
	return out


func _ready() -> void:
	refresh()
	WorldState.fact_changed.connect(_on_fact)


## A garden being read in sets hundreds of facts: look once, when it is done.
func _on_fact(key: String, _value: Variant) -> void:
	if not _asked and (key == FACT + made or key == DAY[made]):
		_asked = true
		_look_again.call_deferred()


func _look_again() -> void:
	_asked = false
	refresh()


func refresh() -> void:
	var now := row(made)
	visible = not now.is_empty()
	if _body:
		_body.collision_layer = MeshKit.LAYER_CHARACTER if visible else 0
	if sleeps and visible and winter():
		now = ["asleep"] + now
	if visible and now != _shown:
		_shown = now.duplicate()
		mesh = work.call(row(made))
		times += 1
