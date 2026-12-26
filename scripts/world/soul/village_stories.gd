class_name VillageStories
extends Node
## The villagers' own lives: a few habits each, and a story that goes on
## through the seasons (see VillageStory). This keeps the cast, hands each
## neighbour's round its extra stops, and turns the page each morning.
##
## Nothing here runs between mornings except the habit a neighbour is acting
## out at their stop, and that is part of the round they were already on.

const Round := preload("res://scripts/world/neighbour_day.gd")
const CAST := [
	preload("res://scripts/world/soul/miriam_wildflowers.gd"),
	preload("res://scripts/world/soul/tobias_harvest_loaf.gd"),
	preload("res://scripts/world/soul/amos_treehouse.gd"),
]
## A memory is spoken once, the day it is first heard.
const SAID := "stories.said."

var world: World
var all: Array[VillageStory] = []
var _by_who := {}
var _by_friend := {}
var _habits := {}


func _init() -> void:
	for script: GDScript in CAST:
		var story: VillageStory = script.new()
		story.stories = self
		all.append(story)
		_by_who[story.who] = story
		_by_friend[story.friend] = story
		for habit in story.habits():
			_habits[habit] = story


## A place is being built: its stories lay their ground.
static func site(region: Region) -> void:
	var garden := region.get_parent() as World
	if garden:
		for story in garden.stories.all:
			story.prepare(region)


func _ready() -> void:
	world = get_parent() as World
	for story in all:
		story.world = world
		story.setup()
	Days.day_started.connect(_morning)
	Settings.changed.connect(_setting)
	_morning(Days.current_day)


func _morning(_day: int) -> void:
	for story in all:
		story.refresh()


func _setting(key: String) -> void:
	if key == Christmas.KEY:
		_morning(Days.current_day)


func of(who: String) -> VillageStory:
	return _by_who.get(who)


# --- The daily round ----------------------------------------------------------

func weave(round: Round, day: int) -> void:
	var story: VillageStory = _by_who.get(round.who)
	if story:
		story.weave(round, day)


func quiet_station(round: Round, day: int) -> int:
	var story: VillageStory = _by_who.get(round.who)
	return story.quiet_station(round, day) if story else 0


## Acts out a habit, if `habit` is one. The round's own work is left alone.
func perform(round: Round, habit: String, duration: float, amount: float) -> bool:
	var story: VillageStory = _habits.get(habit)
	if story == null or story.who != round.who:
		return false
	round._set_tool(habit)
	story.perform(round, habit, duration, amount)
	return true


func put_down(round: Round) -> void:
	var story: VillageStory = _by_who.get(round.who)
	if story:
		story.put_down()


func gaze(round: Round, habit: String) -> Variant:
	var story: VillageStory = _habits.get(habit)
	return story.gaze(round, habit) if story and story.who == round.who else null


# --- Memories -----------------------------------------------------------------

## Something `friend` remembers, for when the child lingers beside them: a
## topic for Friendships, or "". Never the same memory twice.
func topic(friend: String) -> String:
	var story: VillageStory = _by_friend.get(friend)
	if story == null:
		return ""
	for key in story.memories():
		if not WorldState.has_fact(SAID + key):
			return "story." + key
	return ""


## The words for a topic, which is then kept as said.
func words(friend: String, topic_key: String) -> String:
	var story: VillageStory = _by_friend.get(friend)
	var key := topic_key.trim_prefix("story.")
	if story == null:
		return ""
	WorldState.set_fact(SAID + key, Days.current_day)
	return story.words(key)
