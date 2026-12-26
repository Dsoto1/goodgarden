class_name HeadStart
extends Node
## Opening a garden is a long wait for a child, and the title is mostly looked
## at. So while it is up, a piece at a time, this gets ready what every garden
## needs: the places' scripts, the models with their pictures, the land, the
## neighbours' bodies, and in a browser the long sounds and the materials'
## programs (Rehearsal). And the looking glass, a new child's first page.
## Whatever isn't ready when the button is pressed is made then, as it always
## was: nothing depends on this having run.

const Storybook := preload("res://scripts/ui/storybook.gd")
const Creator := preload("res://scripts/ui/character_creator.gd")
const Portrait := preload("res://scripts/ui/gardener_portrait.gd")
const SLICE := 24 # milliseconds of work in a frame; the title is a still picture, and one piece may take longer
const REST := 400 # and none for this long after a touch, so that buttons answer at once
## Models in the catalogue that no garden starts with.
const SPARE := ["waterplant", "market", "workshop", "stall_table", "stall_bench", "banner_red", "banner_green",
	"hedge_large", "stone_pillar", "barn", "farm_fence", "cloth_banner", "castle_red", "market_yellow", "city_wall_corner",
	"stage", "tent", "ground_cover", "stone_pad", "food_turnip", "food_corn", "food_mushroom", "food_melon"]

static var _kept := {} # what has been read, so that the next load() finds it

var _jobs: Array[Callable] = [] # each does one piece, and says if that was the last of it
var _rest_until := 0


## Reads a file ahead of its first use. True, as it is read in one piece.
static func read(path: String) -> bool:
	if not _kept.has(path):
		_kept[path] = load(path)
	return true


func _ready() -> void:
	name = "HeadStart"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for place: Dictionary in Content.get_world("regions").get("regions", []):
		_jobs.append(read.bind(str(place.scene)))
	for id: String in Props.catalog()["props"]:
		if not id in SPARE:
			_jobs.append(read.bind(Props.scene_path(id)))
	for kind: Dictionary in FarmAnimal.KINDS.values():
		_jobs.append(read.bind(FarmAnimal.DIR + str(kind.file) + ".fbx"))
	_jobs.append(Terrain.build_ahead)
	for look in _neighbours():
		_jobs.append(func() -> bool: return BodyMesh.build(look, look.get("build", 1.0)) != null)
	_jobs.append(AudioService.unpack_next)
	for picture: String in Storybook.EVERYDAY:
		_jobs.append(func() -> bool: return Storybook.art(picture) != null)
	for step: String in PrimitiveRegistry.PRIMITIVES.values():
		_jobs.append(read.bind(step))
	for part in ResourceLoader.get_dependencies(Rehearsal.SHEET):
		_jobs.append(read.bind(part.get_slice("::", part.get_slice_count("::") - 1)))
	var first: Array[Callable] = [_hold.bind(Creator.CHOICES_PICTURE), _hold.bind(Creator.GLASS), _body, _portrait]
	if SaveService.has_save():
		_jobs.append_array(first)
	else:
		_jobs = first + _jobs


## The mirror's two pictures are large. They go with the title.
func _hold(path: String) -> bool:
	get_parent().set_meta(path.get_file().get_basename(), load(path))
	return true


## The child a new garden begins with, and then a small picture of them out of
## sight: the light in the glass isn't the garden's, and wants programs of its own.
func _body() -> bool:
	var look := Creator.Profile.look(Creator.newcomer())
	return BodyMesh.build(look, look.get("build", 1.0)) != null


func _portrait() -> bool:
	var picture := Portrait.new()
	picture.snapshot = true
	add_child(picture)
	picture.show_child(Creator.newcomer())
	return true


## The people whose looks are known before a garden is.
static func _neighbours() -> Array:
	var people: Dictionary = Content.get_world("characters")
	var looks: Array = people.get("villagers", []).duplicate()
	for id: String in people.get("characters", {}):
		looks.append(World.look_for(id))
	for friend: Array in HideAndSeek.FRIENDS:
		looks.append(friend[1])
	for traveller: Array in Roadside.TRAVELLERS:
		looks.append(traveller[3])
	return looks.filter(func(look: Dictionary) -> bool: return not look.is_empty())


func _input(event: InputEvent) -> void:
	if not event is InputEventMouseMotion:
		_rest_until = Time.get_ticks_msec() + REST


func _resting() -> bool:
	return Time.get_ticks_msec() < _rest_until


func _process(_delta: float) -> void:
	if _resting():
		return
	var end := Time.get_ticks_msec() + SLICE
	while not _jobs.is_empty() and Time.get_ticks_msec() < end:
		if _jobs[0].call():
			_jobs.pop_front()
	if _jobs.is_empty():
		set_process(false)
		var stage := Rehearsal.new()
		add_child(stage)
		await stage.run(_resting)
		queue_free()
