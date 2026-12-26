extends RefCounted
## The order of the Easter story, and every word the prototype shows for it.
## docs/review/EASTER_STORYBOARD.md tells what each scene holds and why.
##
## AWAITING SCRIPTURE REVIEW. There is no quotation and no line for anybody in
## here: only a day, a time and where it is written.

const FREE := "free" # the child walks, and goes on when they like
const WATCH := "watch"

## id, day, time, where it is written, kind, seconds, place.
## `flows` runs on from the scene before without closing the eyes.
const ORDER := [
	{"id": "friday_village", "day": "Good Friday", "title": "A quiet village", "from": "", "kind": WATCH, "seconds": 26.0, "place": "village"},
	{"id": "friday_cross", "day": "Good Friday", "title": "Afternoon", "from": "Matthew 27:45-56", "kind": WATCH, "seconds": 30.0, "place": "garden"},
	{"id": "friday_grove", "day": "Good Friday", "title": "Evening", "from": "", "kind": FREE, "seconds": 34.0, "place": "garden"},
	{"id": "friday_burial", "day": "Good Friday", "title": "Evening", "from": "Matthew 27:57-61", "kind": WATCH, "seconds": 44.0, "place": "garden"},
	{"id": "friday_sealed", "day": "Good Friday", "title": "Night comes", "from": "Matthew 27:61", "kind": WATCH, "seconds": 20.0, "place": "garden", "flows": true},
	{"id": "saturday_morning", "day": "Saturday", "title": "The quiet day", "from": "Luke 23:56", "kind": WATCH, "seconds": 22.0, "place": "garden"},
	{"id": "saturday_lily", "day": "Saturday", "title": "Waiting", "from": "", "kind": FREE, "seconds": 30.0, "place": "garden", "flows": true},
	{"id": "saturday_evening", "day": "Saturday", "title": "Evening", "from": "Mark 16:1", "kind": WATCH, "seconds": 20.0, "place": "garden"},
	{"id": "sunday_predawn", "day": "Easter Morning", "title": "Before the sun", "from": "Matthew 28:1", "kind": WATCH, "seconds": 24.0, "place": "garden"},
	{"id": "sunday_approach", "day": "Easter Morning", "title": "On the way", "from": "Matthew 28:1", "kind": FREE, "seconds": 40.0, "place": "garden"},
	{"id": "sunday_stone", "day": "Easter Morning", "title": "The stone", "from": "Matthew 28:2-3", "kind": WATCH, "seconds": 36.0, "place": "garden"},
	{"id": "sunday_news", "day": "Easter Morning", "title": "The news", "from": "Matthew 28:5-7", "kind": WATCH, "seconds": 28.0, "place": "garden", "flows": true},
	{"id": "sunday_first_light", "day": "Easter Morning", "title": "The first sunlight", "from": "Matthew 28:6", "kind": WATCH, "seconds": 24.0, "place": "garden", "flows": true},
	{"id": "sunday_empty_tomb", "day": "Easter Morning", "title": "The empty tomb", "from": "Matthew 28:6", "kind": FREE, "seconds": 26.0, "place": "garden"},
	{"id": "sunday_meeting", "day": "Easter Morning", "title": "On the path", "from": "Matthew 28:8-10", "kind": WATCH, "seconds": 70.0, "place": "garden"},
	{"id": "sunday_gold", "day": "Easter Morning", "title": "The sun is up", "from": "", "kind": WATCH, "seconds": 20.0, "place": "garden", "flows": true},
	{"id": "sunday_lilies", "day": "Easter Morning", "title": "The lilies open", "from": "", "kind": WATCH, "seconds": 22.0, "place": "garden", "flows": true},
	{"id": "sunday_village", "day": "Easter Day", "title": "Home to the village", "from": "", "kind": WATCH, "seconds": 26.0, "place": "village"},
	{"id": "afterwards", "day": "Easter Day", "title": "The open garden", "from": "", "kind": FREE, "seconds": 48.0, "place": "garden"},
]


static func index_of(id: String) -> int:
	for i in ORDER.size():
		if ORDER[i].id == id:
			return i
	return -1
