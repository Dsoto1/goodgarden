class_name WallCalendar
extends Node3D
## The calendar page in the middle of the back wall, where the child sees it
## on waking and from the door. It shows this week the way the open calendar does (CalendarPanel):
## green squares for days gone by, a golden one today, pale ones ahead with a
## red flag on a treat, and next week paler still under a picture of the
## season. Turning to it opens the calendar. Everything on the page is drawn
## as one mesh, made again each morning.

const SIZE := Vector2(1.42, 1.12)
## Where the child stands to look, from the page's own middle: before the low
## bookshelf, and beside the present under the Christmas tree.
const STAND := Vector3(-0.2, 0, 1.25)

var look: Interactable
var _page: Node3D
var _shown := -1
var _merry := false # drawn with its Christmas picture


## `at` is the middle of the page, on the wall's face, facing the room (+z).
static func make(parent: Node3D, at: Vector3) -> WallCalendar:
	var c := WallCalendar.new()
	c.name = "WallCalendar"
	c.position = at
	parent.add_child(c)
	var spot := Vector3(at.x + STAND.x, 0, at.z + STAND.z)
	c.look = Interactable.create(parent, spot, "Look at the calendar", func() -> void:
		parent.get_tree().call_group("main", "open_calendar"), 0.45, 1.25)
	c.look.name = "LookAtCalendar"
	c.look.icon = "calendar"
	c.look.reach = 1.15
	# A tap on the page itself counts, wherever the child is in the room, and
	# the page is what glows until it has been looked at today.
	c.look.tap_box(at, Vector3(SIZE.x + 0.1, SIZE.y + 0.2, 0.25))
	c.look.on_wall(at, SIZE)
	return c


func _ready() -> void:
	refresh()
	Days.day_started.connect(refresh.unbind(1))
	Settings.changed.connect(refresh.unbind(1))


## Draws the page for today (once a day, and again for Christmas Mode).
func refresh() -> void:
	if _shown == Days.current_day and _merry == Christmas.on() and is_instance_valid(_page):
		return
	_shown = Days.current_day
	_merry = Christmas.on()
	if is_instance_valid(_page):
		_page.free()
	_page = Node3D.new()
	_page.name = "Page"
	add_child(_page)
	_hang()
	_season("Winter" if _merry else str(Days.season()))
	if _merry:
		_tree()
	_week(Almanac.this_week(), -0.11, 0.195)
	_week(Almanac.next_week(), -0.37, 0.155)
	StaticBatch.bake_accessories(_page)
	for m: MeshInstance3D in _page.get_children():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Which days the page marks as gone, for tests.
func shown_day() -> int:
	return _shown


func _hang() -> void:
	var w := SIZE.x
	var h := SIZE.y
	MeshKit.sphere(_page, 0.035, Vector3(0, h / 2.0 + 0.2, 0.03), "gold", Vector3.ONE, 8, 4)
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * w * 0.42, h / 2.0 + 0.02, 0.03)
		var to := Vector3(0, h / 2.0 + 0.2, 0.03)
		var twine := MeshKit.box(_page, Vector3(from.distance_to(to), 0.016, 0.016), (from + to) / 2.0, "cloth_tan")
		twine.rotation.z = atan2(to.y - from.y, to.x - from.x)
	var rail := MeshKit.cylinder(_page, 0.042, 0.042, w + 0.14, Vector3(0, h / 2.0, 0.035), "wood", 8)
	rail.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		MeshKit.sphere(_page, 0.058, Vector3(side * (w / 2.0 + 0.08), h / 2.0, 0.035), "wood_dark", Vector3.ONE, 8, 4)
	MeshKit.box(_page, Vector3(w, h, 0.03), Vector3(0, 0, 0.015), "flour")
	MeshKit.box(_page, Vector3(w * 0.98, 0.03, 0.02), Vector3(0, -h / 2.0 + 0.02, 0.03), "cloth_tan")


## The season's picture over the week: hills and the tree as it looks now.
## (Plain palette colours only: glass, lamplight and the far haze have
## materials of their own and can't share the page's one mesh.)
func _season(season: String) -> void:
	var top := SIZE.y / 2.0
	var looks: Dictionary = {
		"Spring": ["flower_blue", "leaf_light", ["flower_pink", "flower_white", "flower_pink"]],
		"Summer": ["cloth_blue", "leaf", ["leaf_light", "leaf", "leaf_light"]],
		"Autumn": ["dough", "roof_thatch", ["hair_red", "cloth_gold", "awning_red"]],
		"Winter": ["felt_blue", "white", ["white", "flour", "white"]],
	}
	var art: Array = looks.get(season, looks["Spring"])
	var z := 0.032
	MeshKit.box(_page, Vector3(SIZE.x - 0.1, 0.32, 0.012), Vector3(0, top - 0.25, z), art[0])
	for hill: Array in [[-0.3, 0.33], [0.13, 0.4], [0.43, 0.21]]:
		MeshKit.sphere(_page, float(hill[1]), Vector3(hill[0], top - 0.41, z + 0.004), art[1], Vector3(1.0, 0.3, 0.04), 12, 6)
	# Trim the hills' feet back to the picture's lower edge.
	MeshKit.box(_page, Vector3(SIZE.x - 0.06, 0.13, 0.03), Vector3(0, top - 0.475, z + 0.008), "flour")
	var foot := Vector3(-0.42, top - 0.36, z + 0.02)
	MeshKit.box(_page, Vector3(0.03, 0.15, 0.014), foot + Vector3(0, 0.05, 0), "trunk")
	for k in 3:
		MeshKit.sphere(_page, 0.075, foot + Vector3(-0.055 + k * 0.055, 0.15 + (k % 2) * 0.045, 0.006 + k * 0.002), art[2][k], Vector3(1, 1, 0.16), 10, 5)
	match season:
		"Summer":
			MeshKit.sphere(_page, 0.065, Vector3(0.44, top - 0.19, z + 0.012), "gold", Vector3(1, 1, 0.2), 12, 6)
		"Winter":
			for k in 7:
				MeshKit.sphere(_page, 0.016, Vector3(-0.6 + k * 0.2, top - 0.17 - (k % 3) * 0.06, z + 0.02), "white", Vector3(1, 1, 0.4), 6, 3)
		_:
			for k in 5:
				MeshKit.sphere(_page, 0.02, Vector3(-0.1 + k * 0.15, top - 0.36 + (k % 2) * 0.025, z + 0.026), art[2][k % 3], Vector3(1, 1, 0.4), 6, 3)


## Christmas Mode: a tree with a star stands in the snow of the picture.
func _tree() -> void:
	var foot := Vector3(0.3, SIZE.y / 2.0 - 0.38, 0.06)
	for k in 3:
		var bough := MeshKit.cone(_page, 0.115 - k * 0.028, 0.11, foot + Vector3(0, 0.05 + k * 0.062, 0), "pine", 10)
		bough.scale.z = 0.12
	for ball: Array in [[-0.045, 0.045, "awning_red"], [0.05, 0.05, "gold"], [0.0, 0.105, "awning_red"], [-0.022, 0.165, "gold"]]:
		MeshKit.sphere(_page, 0.014, foot + Vector3(ball[0], ball[1], 0.018), ball[2], Vector3(1, 1, 0.4), 6, 3)
	MeshKit.sphere(_page, 0.026, foot + Vector3(0, 0.24, 0.012), "gold", Vector3(1, 1, 0.4), 8, 4)


func _week(days: Array[int], y: float, edge: float) -> void:
	var gap := 0.193
	for k in days.size():
		var day := days[k]
		var at := Vector3((k - 3) * gap, y, 0.034)
		match Almanac.when(day):
			Almanac.PAST:
				MeshKit.box(_page, Vector3(edge * 0.9, edge * 0.9, 0.01), at, "leaf")
				MeshKit.sphere(_page, edge * 0.34, at + Vector3(0, 0, 0.007), "white", Vector3(1, 1, 0.12), 12, 5)
				MeshKit.sphere(_page, edge * 0.2, at + Vector3(0, 0, 0.012), "pine", Vector3(1, 1, 0.16), 10, 5)
			Almanac.TODAY:
				MeshKit.box(_page, Vector3(edge * 1.12, edge * 1.12, 0.014), at, "way_honey")
				MeshKit.box(_page, Vector3(edge * 0.98, edge * 0.98, 0.014), at + Vector3(0, 0, 0.005), "flower_yellow")
				MeshKit.sphere(_page, edge * 0.27, at + Vector3(0, 0, 0.012), "awning_red", Vector3(1, 1, 0.16), 12, 5)
			Almanac.AHEAD:
				MeshKit.box(_page, Vector3(edge * 0.88, edge * 0.88, 0.01), at, "wood_light")
			_:
				MeshKit.box(_page, Vector3(edge * 0.8, edge * 0.8, 0.008), at, "cloth_cream")
		if Almanac.when(day) in [Almanac.TODAY, Almanac.AHEAD, Almanac.NEXT_WEEK] and Almanac.is_big(day):
			var flag := MeshKit.cone(_page, edge * 0.26, edge * 0.34, at + Vector3(0, edge * 0.3, 0.012), "cloth_red" if Almanac.when(day) != Almanac.NEXT_WEEK else "cheek", 3)
			flag.rotation.x = PI
			flag.scale.z = 0.12
