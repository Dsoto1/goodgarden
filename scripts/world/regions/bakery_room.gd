class_name BakeryRoom
extends RoomRegion
## Mr. Tobias's bakery in the village: the big oven at the back, the kneading
## table floured for the day's dough, sacks of flour and shelves of loaves.
## Entered by the door under the "Bakery" sign.


var _delivery: Interactable
var _bag: MeshInstance3D
var _roll: MeshInstance3D


func build() -> void:
	floor_color = "stone"
	wall_color = "plaster_warm"
	room(Vector2(10, 7), "village_bakery_door", "Go back out to the square")
	preload("res://scripts/world/village_interior.gd").decorate(self, 7)
	# The oven, warm and glowing, with wood stacked beside it.
	Props.place(self, "bread_oven", Vector3(1.6, 0, -2.6), 0.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffb060")
	glow.light_energy = 0.096
	glow.omni_range = 3.5
	glow.position = Vector3(1.6, 0.8, -1.8)
	add_child(glow)
	Props.place(self, "firewood", Vector3(3.6, 0, -2.8), 0.2)
	Props.place(self, "wood_bucket", Vector3(-0.2, 0, -3.0), 0.0)
	# The kneading table, with dough and the morning's loaves.
	Props.place(self, "long_table", Vector3(-1.2, 0, 0.0), 0.0)
	for i in 3:
		MeshKit.sphere(self,.21,Vector3(-1.74+.52*i,.938,.02),"cloth_gold" if i<2 else "plaster",Vector3(1,.76,1.29))
		for j in [-1,1]:
			MeshKit.box(self,Vector3(.213,.031,.047),Vector3(-1.74+.52*i,1.08,j*.086),"wood",false,.3)
	_delivery_bench()
	# Flour in sacks, and shelves of bread along the side walls.
	for s: Vector3 in [Vector3(-4.2, 0, -2.6), Vector3(-3.5, 0, -2.9), Vector3(-4.3, 0, -1.8)]:
		Props.place(self, "sack", s, s.z)
	Props.place(self, "wall_shelf_long", Vector3(-4.75, 1.4, 0.6), PI / 2.0)
	Props.place(self, "wall_shelf_long", Vector3(4.75, 1.4, 0.4), -PI / 2.0)
	Props.place(self, "crate", Vector3(3.8, 0, 1.6), 0.3)
	RestSpots.furniture(self, "stool", Vector3(2.6, 0, 1.0), 0.0)
	var baker := passerby(World.look_for("tobias"), Vector3(.33, 0, -1.23), 1201, 0.8)
	preload("res://scripts/world/wonders/flour_board.gd").place(self, Vector3(3.72, 0, -0.45), baker)
	add_activity_focus(Vector3(0, 0.8, 0))


## One delivery per morning. Retain today's even when the child visits
## another mill before visiting the shop. This never completes a lesson.
static func send_flour() -> void:
	var today := Days.current_day
	var days := [today+1]
	if has_delivery():
		days.append(today)
	WorldState.set_fact("discovery.flour.deliveries", days)


static func has_delivery() -> bool:
	# Gardens saved before the delivery shelf still remember milling day.
	var day := Days.current_day
	var saved: Variant = WorldState.get_fact("discovery.flour.deliveries", [])
	# JSON restores the dates as floats. Array membership in Godot 4.3
	# distinguishes those from the integer game day.
	if saved is Array:
		for arrival in saved:
			if (arrival is int or arrival is float) and int(arrival) == day:
				return true
	return int(WorldState.get_fact("village.flour_day",-1)) == day-1


func _delivery_bench() -> void:
	# Fit the free end of the existing kneading table. Keep the aisle and
	# the other side of the bakery (oven story, family rolls) clear.
	var at := Vector3(-2.36,.81,0)
	_delivery = Interactable.create(self,Vector3(-2.28,0,.89),"See your flour",_knead,.39,1.56)
	_delivery.name = "MorningFlour"
	_delivery.icon = "bread"
	_delivery.tap_box(at+Vector3.UP*.45,Vector3(1.04,1.07,1.17))
	var gift := preload("res://scripts/world/country_interior.gd").new()
	gift.box(Vector3.ZERO,Vector3(.85,.05,1.02),gift.PINE)
	gift.box(Vector3(0,-.24,.51),Vector3(.85,.53,.04),gift.PINE)
	for s in [-1,1]:
		gift.box(Vector3(.33*s,-.24,.54),Vector3(.043,.52,.018),gift.GOLD)
	gift.sack(Vector3.UP*.024,1.16,gift.PINE)
	_bag = gift.finish(_delivery,"FlourSack")
	_bag.position = at-_delivery.position
	var loaf := Trimmings.new()
	loaf.box(Vector3.ZERO,Vector3(.89,.06,.89),loaf.PINE)
	for i in 3:
		loaf.ball(Vector3(0,.182,i*.185-.185),.24,Color("e9a14a"),Vector3(1.68,.93,.84),0,Basis(Vector3.UP,.26),10)
		loaf.box(Vector3(0,.409,i*.185-.185),Vector3(.26,.018,.04),loaf.CREAM,Basis(Vector3.UP,.26))
	_roll = loaf.finish(_delivery,"ChildsLoaf")
	_roll.position = at-_delivery.position
	for mesh: MeshInstance3D in [_bag,_roll]:
		mesh.add_to_group(DrawAhead.GROUP)
	ActivityRunner.activity_committed.connect(func(job: ActivityDefinition) -> void:
		if job.id == "mill_flour":
			send_flour())


func sync_with_world() -> void:
	if not _delivery:
		return
	_delivery.visible = has_delivery()
	var baked := int(WorldState.get_fact("discovery.flour.loaf",-1)) == Days.current_day
	_roll.visible = baked
	_bag.visible = not baked
	_delivery.prompt = "See your loaf" if baked else "See your flour"


func _knead() -> void:
	var line := tr("A warm loaf to share!")
	if _bag.visible:
		WorldState.set_fact("discovery.flour.loaf", Days.current_day)
		sync_with_world()
		SaveService.autosave()
		var child := preload("res://scripts/child_profile.gd").nickname()
		line = tr("Yesterday’s flour made this loaf!") if child.is_empty() else tr("%s, your flour made this loaf!") % child
	AudioService.play("place")
	get_tree().call_group("main","show_caption",line,3.2)
