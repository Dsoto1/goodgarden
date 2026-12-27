class_name VillageStory
extends RefCounted
## One neighbour's own story: the small habits of their day, and something
## they are making that changes with the seasons whether or not anyone is
## watching. A story never asks the child for anything.
##
## What a story shows is worked out from the day (and from what the garden
## has saved), so a child can come upon it at any point, and a garden opened
## in a later season finds it where it would have been. Each story draws its
## pieces into one mesh, made again only on the morning its look changes.
##
## To give another neighbour a story, extend this, name `who` and `friend`,
## and add it to VillageStories.CAST.

const Round := preload("res://scripts/world/neighbour_day.gd")

var stories: VillageStories
var world: World
## Whose it is: the id their daily round goes by, and the name gifts know.
var who := ""
var friend := ""
## A chapter in somebody's week rather than a story for the whole year.
var small := false
## What stands in each place, by the place's id. Made while the place is built.
var sites := {}
var _look := "?"
var _drawn: Array[Node] = []
var _tools := {} # habit -> what is held for it


## Ground the story needs for good: what is solid, where no grass grows.
## Called while `region` is being built, before the walking ground is made.
func prepare(_region: Region) -> void:
	pass


## The world is whole: neighbours, friends and rooms can be found.
func setup() -> void:
	pass


## How far the story has come by `day`. The same day always gives the same
## answer.
func stage(_day: int) -> int:
	return 0


## Names everything that is drawn today. The pieces are made again only when
## this changes.
func look(day: int) -> String:
	return str(stage(day))


## Draws today's pieces. Keep what is made with `keep` so it is cleared away
## before the next drawing.
func draw(_day: int) -> void:
	pass


## Adds this neighbour's own stops to today's round, in the place's own
## coordinates. Stops go on the end, so the work the round already does keeps
## its order.
func weave(_round: Round, _day: int) -> void:
	pass


## The station to stand at when Less motion keeps the round still.
func quiet_station(_round: Round, _day: int) -> int:
	return 0


## The habits this story acts out: the `work` of its stops.
func habits() -> Array[String]:
	return []


## Poses one moment of a habit. Called after the walking pose, every frame
## the neighbour is at that stop and near enough to be seen.
func perform(_round: Round, _habit: String, _duration: float, _amount: float) -> void:
	pass


## Where the eyes rest during a habit, in the neighbour's own space.
func gaze(_round: Round, _habit: String) -> Variant:
	return null


## Memories to speak when the child lingers, most wanted first: their keys.
## Only ever ones backed by something the garden has saved. Each is said once.
func memories() -> Array[String]:
	return []


## The words of a memory.
func words(_key: String) -> String:
	return ""


## Something has changed that today's pieces depend on.
func refresh(force := false) -> void:
	var now := look(Days.current_day)
	if now == _look and not force:
		return
	_look = now
	for old in _drawn:
		if is_instance_valid(old):
			old.free()
	_drawn.clear()
	draw(Days.current_day)


func keep(node: Node) -> Node:
	_drawn.append(node)
	return node


## One mesh of today's pieces at a site. Small things stop being drawn from
## `reach` metres off, and `low` ones (flowers, things on a shelf) skip the
## shadow pass on lighter tiers, as small props do.
func show(pieces: Trimmings, place: String, title: String, reach := 0.0, low := false) -> MeshInstance3D:
	var mesh := pieces.finish(sites[place], title)
	if low and not Quality.value("small_shadows"):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if reach > 0.0:
		mesh.visibility_range_end = reach
		mesh.visibility_range_end_margin = 3.0
	keep(mesh)
	return mesh


## A node of the story's own in a place, never merged with the scenery.
func site(region: Region, title: String, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = at
	StaticBatch.mark_live(node)
	region.add_child(node)
	sites[region.region_id] = node
	return node


## The first season the story runs through, then the year as it comes round.
static func season(day := -1) -> String:
	return Days.season() if day < 0 else str(Content.get_day(day).get("season", "Spring"))


static func wintry() -> bool:
	return Days.season() == "Winter" or Days.snow() > 0.0


## Something small held for a habit. It belongs to the neighbour, is made the
## first time it is needed and put away when the round turns to other work.
func tool(round: Round, habit: String, make: Callable) -> Node3D:
	if not _tools.has(habit):
		var art := Node3D.new()
		art.name = "Story" + habit.to_pascal_case()
		round.actor.add_child(art)
		make.call(art)
		_tools[habit] = art
	var held: Node3D = _tools[habit]
	held.show()
	return held


func put_down() -> void:
	for held: Node3D in _tools.values():
		if is_instance_valid(held):
			held.hide()


## A stop made on one lap in `often`, in the place's own coordinates.
static func stop_at(x: float, z: float, seconds: float, yaw: float, work: String, often: int, turn: int) -> Round.Stop:
	var stop := Round.Stop.new(x, z, seconds, yaw, work)
	stop.often = often
	stop.turn = turn
	return stop


## The same choice all day, different from one day to the next.
static func pick(day: int, salt: int, of: int) -> int:
	return absi(hash(Vector2i(day, salt))) % maxi(1, of)
