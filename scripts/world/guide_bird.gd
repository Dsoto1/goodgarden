class_name GuideBird
extends Node3D
## A little bluebird shows the walkable way to the current job. It flies a
## few steps ahead with an easy flap-and-glide, leans into the bends, and
## when the child stops it waits, looks back and beckons. A soft trail of
## light leads from the child's feet along the same way (guide_ribbon.gd).
## The child can stop, turn back, or ask again from the letter at any time.
##
## Everything it does is eased. A change of course never makes it jump: it
## keeps the place and speed it had, and drifts over to the new way.

const BED := "home.bed" # the job name of the bed at night
const Ribbon := preload("res://scripts/world/guide_ribbon.gd")
const IDLE_SECONDS := 9.0
const AHEAD := 3.2
const PAST := 4.4 # metres the light goes on beyond the bird
const HOVER := 1.27 # metres above the ground: over fences, under the lintel
const TOP_SPEED := 5.6
const EASE := 0.5 # seconds to catch up with where it wants to be
const STRAY := 1.5 # metres beside the way before it looks for a new one
const GIVE_UP := 45.0
const REST := 30.0
const LEAVE := 0.95
const SIZE := 3.0
const STOP_WORDS := ["with", "the", "your", "some", "from", "into", "them", "their", "this", "that", "for", "and"]

const LANDMARK_REACH := 1.25
var _landmark := ""
var _quiet_job := {} # put aside until the letter is asked for again
var target: Interactable
var job: Dictionary = {}
var _model: Node3D
var _worn := {} # the look it has now (Pets.look)
var _wings: Array[Node3D] = []
var _trail: CPUParticles3D
var _t := 0.0
var _idle := 0.0
var _rest := 0.0
var _shown := 0.0
var _leaving := 0.0
var _last_player := Vector3.INF
var _jobs_seen_day := -1
var _check := 0.0 # the jobs are looked at twice a second, not every frame
var _ribbon: Ribbon
var _flight := 0.0 # metres along the route
var _pace := 0.0 # metres per second along it
var _along := 0.0 # how far along it the child has come
var _slip := Vector3.ZERO # what is left of a change of course
var _slip_speed := Vector3.ZERO
var _going := Vector3.ZERO # its own speed
var _walk := Vector3.ZERO # the child's, evened out
var _yaw := 0.0
var _turning := 0.0
var _bank := 0.0
var _beat := 0.0 # where the wings are in their stroke
var _stroke := 0.0 # how wide they beat
var _wave := 0.0 # where it is in its rise and fall
var _wait := 0.0 # 0 flying on, 1 waiting for the child
var _waited := 0.0
var _grow := 1.0
var _astray := 0.0
var _planned := 0.0 # seconds since the way was last worked out
var _lost := 0
var _destination := Vector3.ZERO
var _end := 0.0
var _greeted := {}
var _lead_point := Vector3.ZERO


func _ready() -> void:
	add_to_group("guide_bird")
	top_level = true
	_build_bird()
	_ribbon = Ribbon.new()
	_ribbon.name = "GoldenThread"
	add_child(_ribbon)
	_build_wake()
	visible = false
	Interaction.interacted.connect(func(it: Interactable) -> void:
		_idle = 0.0
		if not _landmark.is_empty() and it != target:
			hide_now())
	Days.day_started.connect(func(_d: int) -> void:
		_jobs_seen_day = -1
		_greeted.clear()
		_quiet_job = {}
		_rest = 0.0
		hide_now())
	Settings.changed.connect(_on_setting)
	WorldState.fact_changed.connect(_on_fact)


## Christmas Mode was switched on or off: a scarf, or none.
func _on_setting(key: String) -> void:
	if key == Christmas.KEY:
		_dress()


func _on_fact(key: String, _value: Variant) -> void:
	if key.begins_with("pets.guide."):
		_dress.call_deferred()


## The feathers and scarf the child chose, put on in mid-air.
func _dress() -> void:
	if Pets.look(Pets.GUIDE) == _worn:
		return
	var old := _model
	_wings.clear()
	_build_bird()
	_model.transform = old.transform
	_model.visible = old.visible
	old.queue_free()


## Its feathers for each coat in Pets.LOOKS; the bluebird's are in the Palette.
const COATS := {
	"robin": {"blue": Color("93714f"), "breast": Color("dd6239"), "belly": Color("fbf1dc"), "wing": Color("735539"), "tip": Color("cdb48f")},
	"canary": {"blue": Color("f3c83f"), "breast": Color("f8dd79"), "belly": Color("fdf3cf"), "wing": Color("dba02f"), "tip": Color("fdeeb0")},
	"finch": {"blue": Color("76aa58"), "breast": Color("ecd05a"), "belly": Color("f8f1c8"), "wing": Color("4d8045"), "tip": Color("cfe59b")},
	"rose": {"blue": Color("e98ba0"), "breast": Color("f9c1b4"), "belly": Color("fcf0e8"), "wing": Color("c4637f"), "tip": Color("fbd9dc")},
	"violet": {"blue": Color("9674c8"), "breast": Color("d0aee2"), "belly": Color("f3ebf8"), "wing": Color("6f519f"), "tip": Color("dccbf0")},
}
static var _dyes := {}


static func feathers(look: Dictionary) -> Dictionary:
	if COATS.has(look.get("coat", "")):
		return COATS[look.coat]
	var out := {}
	for part: String in ["blue", "breast", "belly", "wing", "tip"]:
		out[part] = Palette.color("bird_" + part)
	return out


## Rounder and finer than the little birds that hop about: this one is seen
## close by, and its wings move slowly enough to look at.
func _build_bird() -> void:
	_worn = Pets.look(Pets.GUIDE)
	_model = shape(_worn)
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	_wings.assign([_model.get_node("WingL"), _model.get_node("WingR")])


## The bird itself, life size, for the air and for the pets page.
static func shape(look: Dictionary) -> Node3D:
	var bird := Node3D.new()
	bird.name = "Bluebird"
	var body := Node3D.new()
	body.name = "Body"
	bird.add_child(body)
	MeshKit.sphere(body, 0.07, Vector3(0, 0.08, 0.004), "bird_blue", Vector3(0.96, 0.93, 1.26), 16, 9)
	MeshKit.sphere(body, 0.056, Vector3(0, 0.142, -0.05), "bird_blue", Vector3.ONE, 16, 9)
	MeshKit.sphere(body, 0.057, Vector3(0, 0.072, -0.036), "bird_breast", Vector3(0.95, 0.97, 1.02), 14, 8)
	MeshKit.sphere(body, 0.04, Vector3(0, 0.056, 0.022), "bird_belly", Vector3(1.12, 0.94, 1.3), 12, 7)
	var beak := MeshKit.cone(body, 0.013, 0.032, Vector3(0, 0.137, -0.114), "gold", 8)
	beak.rotation.x = -PI / 2.0
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.031, 0.152, -0.09)
		MeshKit.sphere(body, 0.0105, eye, "hair_black", Vector3.ONE, 8, 5)
		MeshKit.sphere(body, 0.0036, eye + Vector3(0.002 * side, 0.0045, -0.0085), "white", Vector3.ONE, 6, 4)
		MeshKit.sphere(body, 0.012, Vector3(side * 0.041, 0.133, -0.083), "cheek", Vector3(0.7, 0.62, 0.8), 8, 4)
	# A fan of three tail feathers.
	for k: float in [-1.0, 0.0, 1.0]:
		var feather := MeshKit.sphere(body, 0.026, Vector3(k * 0.018, 0.088 - absf(k) * 0.002, 0.104), "bird_wing" if k != 0.0 else "bird_blue", Vector3(0.62, 0.2, 1.75), 10, 5)
		feather.rotation = Vector3(-0.3, k * 0.34, 0)
	var cloth := str(look.get("extra", ""))
	if cloth.is_empty():
		cloth = str(look.get("ribbon", "")) # everyone wears one at Christmas
	if not cloth.is_empty():
		# A little scarf against the cold, one end flying out behind.
		var roll := TorusMesh.new()
		roll.inner_radius = 0.037
		roll.outer_radius = 0.067
		roll.rings = 20
		roll.ring_segments = 8
		var wound := MeshInstance3D.new()
		wound.mesh = roll
		wound.material_override = Palette.mat(cloth)
		wound.position = Vector3(0, 0.121, -0.0445)
		wound.rotation.x = -0.416 # low at the throat, high at the nape
		body.add_child(wound)
		for k in 4:
			var end := MeshKit.box(body, Vector3(0.026, 0.007, 0.031), Vector3(0.012 + k * 0.007, 0.152 + k * 0.0045 - k * k * 0.0012, 0.022 + k * 0.027), "cloth_cream" if k == 2 else cloth)
			end.rotation = Vector3(-0.16 + k * 0.1, 0.24, 0.12)
	_dye(body, look)
	PetModel._one_finish(body)
	StaticBatch.merge(body, INF)
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "WingL" if side < 0 else "WingR"
		pivot.position = Vector3(0.05 * side, 0.106, -0.004)
		pivot.rotation.z = side * 0.12
		bird.add_child(pivot)
		# Three feathers, the longest in front, paler at the tips.
		for f: Array in [[0.052, 0.0, 1.0, "bird_wing"], [0.046, 0.021, 0.86, "bird_blue"], [0.036, 0.038, 0.68, "bird_wing"]]:
			var feather := MeshKit.sphere(pivot, 0.03, Vector3(side * float(f[0]), 0, f[1]), f[3], Vector3(1.95 * float(f[2]), 0.2, 0.72), 12, 5)
			feather.rotation.y = -side * (0.16 + float(f[1]) * 9.0)
		var tip := MeshKit.sphere(pivot, 0.016, Vector3(side * 0.099, 0.001, 0.014), "bird_tip", Vector3(1.5, 0.3, 0.86), 10, 5)
		tip.rotation.y = -side * 0.2
		_dye(pivot, look)
		PetModel._one_finish(pivot)
		StaticBatch.merge(pivot, INF)
	Style.no_snow(bird, true)
	for mi: MeshInstance3D in bird.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() != body:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bird


## Every blue feather in the colour of its coat.
static func _dye(part: Node3D, look: Dictionary) -> void:
	var coat := str(look.get("coat", ""))
	if not COATS.has(coat):
		return
	for name_of: String in COATS[coat]:
		var plain := Palette.mat("bird_" + name_of)
		var key := coat + name_of
		if not _dyes.has(key):
			_dyes[key] = Style.flat(COATS[coat][name_of])
		for mi: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			if mi.material_override == plain:
				mi.material_override = _dyes[key]


## A few soft specks of light left behind in the air.
func _build_wake() -> void:
	_trail = CPUParticles3D.new()
	_trail.name = "Wake"
	_trail.amount = 14
	_trail.lifetime = 1.5
	_trail.local_coords = false
	_trail.position = Vector3(0, 0.2, 0.25)
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail.emission_sphere_radius = 0.1
	_trail.direction = Vector3(0, -1, 0)
	_trail.spread = 80.0
	_trail.initial_velocity_min = 0.02
	_trail.initial_velocity_max = 0.14
	_trail.gravity = Vector3(0, -0.12, 0)
	_trail.scale_amount_min = 0.5
	_trail.scale_amount_max = 1.0
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var speck := QuadMesh.new()
	speck.size = Vector2(0.17, 0.17)
	var round_light := GradientTexture2D.new()
	round_light.width = 32
	round_light.height = 32
	round_light.fill = GradientTexture2D.FILL_RADIAL
	round_light.fill_from = Vector2(0.5, 0.5)
	round_light.fill_to = Vector2(0.5, 0.0)
	round_light.gradient = Gradient.new()
	round_light.gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.45, 1.0])
	round_light.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0)])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = round_light
	speck.material = mat
	_trail.mesh = speck
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.94, 0.7, 0.0), Color(1.0, 0.94, 0.7, 0.75), Color(0.9, 0.96, 1.0, 0.0)])
	_trail.color_ramp = fade
	_trail.emitting = false
	_trail.add_to_group(DrawAhead.GROUP)
	add_child(_trail)


## The child the bird leads, if a game is running.
func _player() -> Node3D:
	var world := get_tree().get_first_node_in_group("world")
	if world == null:
		return null
	return world.get("player") as Node3D


## A tap already has a destination. A game in the square has its own clues.
func _busy(p: Node3D) -> bool:
	return Interaction.playing() or (p is Player and (p as Player).approaching())


## The first job not done yet (empty when there is none).
static func next_job() -> Dictionary:
	if SaturdayPlan.available():
		var stop := SaturdayPlan.current()
		return {} if stop.get("fact") == SaturdayPlan.MUSIC else stop
	return TodaysWork.next_in(TodaysWork.today())


## The words of a job or a prompt worth matching ("Plant beans" -> plant, beans).
static func _words(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var clean := text.to_lower()
	for ch in [".", ",", "!", "?", "'s", "'"]:
		clean = clean.replace(ch, " ")
	for w in clean.split(" ", false):
		if w.length() >= 3 and not STOP_WORDS.has(w):
			out.append(w.trim_suffix("s") if w.length() > 4 else w)
	return out


## How well a prompt fits a job: the same picture counts most, then each
## shared word. 0 means no match.
static func match_score(job_data: Dictionary, prompt: String, own_icon := "") -> int:
	var score := 0
	if PromptIcons.for_prompt(prompt, own_icon) == str(job_data.get("icon", "")):
		score += 3
	var prompt_words := _words(prompt)
	for w in _words(str(job_data.get("text", ""))):
		if prompt_words.has(w):
			score += 2
	return score


## Extra words for a place, as letters name them ("by the coop at home").
const PLACE_WORDS := {
	"home": ["house", "kitchen", "coop", "door", "jug"],
	"farmlands": ["farm", "hannah"],
	"farmhouse": ["farm", "hannah"],
	"village_bakery": ["bakery"],
	"village_workshop": ["workshop", "amos"],
	"valley": ["meadow", "pond", "sheepfold", "riverbank", "fishing"],
	"chapel": ["grove"],
}


## The words naming the place `node` stands in (its region's id and name).
static func place_words(node: Node) -> PackedStringArray:
	var n := node
	while n != null and not (n is Region):
		n = n.get_parent()
	if n == null:
		return PackedStringArray()
	var r := n as Region
	var out := _words(r.region_id.replace("_", " ") + " " + r.display_name)
	for w: String in PLACE_WORDS.get(r.region_id, []):
		out.append(w)
	return out


## When a friend comes for supper, their outdoor job is still waiting.
## They return to the same spot as soon as the child steps outside.
## Greeting and giving flowers happen right at the table.
static func _after_supper(it: Interactable, job_data: Dictionary) -> bool:
	if not it.enabled or it.guide_jobs.is_empty() or not it.is_inside_tree() or not it.get_parent().is_in_group("at_supper"):
		return false
	var key := str(job_data.get("activity", ""))
	if key.is_empty():
		key = str(job_data.get("fact", ""))
	return not key.ends_with(".greeted_day") and key in it.guide_jobs


## The place to go for `job_data`: the best-matching thing the child can
## use, the nearest of equals. Null when nothing fits.
static func find_spot(job_data: Dictionary, from: Vector3) -> Interactable:
	var best: Interactable = null
	var best_score := -1
	var best_d := INF
	var key := str(job_data.get("activity", ""))
	if key.is_empty():
		key = str(job_data.get("fact", ""))
	var giving := key == "play.gift_day" and Gifts.count() > 0
	for it: Interactable in Interaction._all:
		if not is_instance_valid(it) or not (it.is_available() or _after_supper(it, job_data)):
			continue
		# Use the actual job when known. Guessing from a shared picture can
		# otherwise send a child to pet the dog instead of playing with Rosie.
		if giving:
			if it.gift_name.is_empty():
				continue
		elif not key.is_empty() and key != it.get_meta(&"activity", "") and key not in it.guide_jobs:
			continue
		var s := match_score(job_data, it.shown_prompt(), it.icon)
		if key.is_empty() and s < 2:
			continue
		# A spot in the place the letter names counts for more.
		var place := place_words(it)
		for w in _words(str(job_data.get("where", ""))):
			if place.has(w):
				s += 4
				break
		var d := from.distance_to(it.global_position)
		if s > best_score or (s == best_score and d < best_d):
			best = it
			best_score = s
			best_d = d
	if best == null:
		return null
	# Room floors are off the map. Lead to the door the child can use
	# from here before trying to walk to anything on the other side.
	var tree := best.get_tree()
	var destination := best.get_parent() as RoomRegion
	var exit := room_exit(tree, from)
	if exit:
		return best if exit.get_parent() == destination else exit
	if destination:
		return tree.get_first_node_in_group("room_door_" + destination.region_id) as Interactable
	return best


static func room_exit(tree: SceneTree, from: Vector3) -> Interactable:
	for exit: Interactable in tree.get_nodes_in_group("room_exits"):
		var room := exit.get_parent() as RoomRegion
		var local := room.to_local(from)
		if room.area.grow(0.5).has_point(Vector2(local.x, local.z)):
			return exit
	return null


## Stand on the threshold, inside the fold, beside the crate or atop the
## arch. A landmark is a place to walk to, even before its jobs have opened.
static func landmark_point(id: String) -> Vector3:
	match id:
		"mill":
			return Vector3(-21, 0, Terrain.river_z(-21) + Terrain.river_half_width(-21, false) + 3.65)
		"sheep":
			return Vector3(25.6, 0, -22.5)
		"fish":
			return Vector3(-32.4, 0, Terrain.river_z(-32.5) - Terrain.river_half_width(-32.5, true) - .7)
		"bridge":
			return Vector3(5.5, .92, Terrain.RIVER_Z)
	return Vector3.INF


func active_landmark() -> String:
	return _landmark


## The map can ask while the village is paused. Bake the real route only
## when the child chooses the bird.
func can_guide_to_landmark(id: String) -> bool:
	var p := _player() as Player
	if not p or not Settings.get_value("guide_bird") or p.on_parade or _busy(p):
		return false
	var seek := get_tree().get_first_node_in_group("hide_and_seek") as HideAndSeek
	if (seek and seek.playing) or get_tree().has_group("leading_parade"):
		return false
	var goal := landmark_point(id)
	return goal.is_finite() and _flat(goal - p.global_position).length() > LANDMARK_REACH


func guide_to_landmark(id: String) -> bool:
	if not GameState.is_exploring() or not can_guide_to_landmark(id):
		return false
	var p := _player()
	var exit := room_exit(get_tree(), p.global_position)
	var continuing := id == _landmark
	hide_now()
	if not continuing:
		_quiet_job = next_job()
	if exit and p.global_position.distance_to(exit.global_position) <= exit.reach:
		# Already on the step. Wait for the child to use the door.
		_landmark = id
		target = exit
		_last_player = p.global_position
		get_tree().call_group("main", "show_caption", tr(exit.shown_prompt()))
		return true
	if not _plan(p.global_position, exit, landmark_point(id)):
		return false
	_landmark = id
	target = exit
	_begin(p, false)
	if not continuing:
		_invite()
	return true


## Keep the map's choice across a menu or the actual step through an exit.
## Never show a straight line from the room's separate floor to the valley.
func _wait_for_door() -> bool:
	var p := _player() as Player
	if not p or not Settings.get_value("guide_bird") or Interaction.playing():
		hide_now()
		return true
	if GameState.mode() == GameState.Mode.MENU:
		return true
	if not GameState.is_exploring() or (p._pending_use and p._pending_use != target):
		hide_now()
		return true
	if not is_instance_valid(target):
		return false
	if p.global_position.distance_to(target.global_position) <= target.reach or p._pending_use == target:
		if visible:
			visible = false
			_ribbon.clear()
			_trail.emitting = false
		_last_player = p.global_position
		return true
	if not visible or p.global_position.distance_to(_last_player) > 12.0:
		if not guide_to_landmark(_landmark):
			hide_now()
		return true
	return false


## The first invitation to a job chimes once. Subsequent idle reminders
## quietly draw the trail, unless the child explicitly asks for help.
func show_way(requested := false, to := {}) -> bool:
	if not Settings.get_value("guide_bird") or not GameState.is_exploring():
		return false
	var p := _player()
	if p == null or _busy(p):
		return false
	var j := next_job() if to.is_empty() else to
	if j.is_empty() or (not requested and (j == _quiet_job or not _landmark.is_empty())):
		return false
	var spot := find_spot(j, p.global_position)
	# The first letter asks the child to find Miriam. Her conversation
	# starts planting, and the line to the row would go through her.
	if Days.current_day == 1 and spot and spot.get_meta(&"activity", "") == "garden_bean_row":
		var miriam := get_tree().get_first_node_in_group("npc_miriam") as NPC
		if miriam and miriam.talk.is_available() and Gifts.count() == 0:
			spot = miriam.talk
	var leading := is_leading()
	if not spot or not _plan(p.global_position, spot):
		return false
	_quiet_job = {}
	_landmark = ""
	job = j
	target = spot
	_begin(p, leading)
	if requested or not _greeted.has(j.text):
		_greeted[j.text] = true
		_invite()
	return true


func _begin(p: Node3D, leading: bool) -> void:
	_jobs_seen_day = Days.current_day
	_shown = 0.0
	_leaving = 0.0
	_lost = 0
	_last_player = p.global_position
	visible = true
	if not leading:
		_come(p)


func _invite() -> void:
	ToyPiano.play_note(get_tree(), 84, "bells")
	get_tree().create_timer(0.12).timeout.connect(func() -> void: ToyPiano.play_note(get_tree(), 88, "bells"))
	# Keep the short caption above the action. An overhead bubble
	# covered the line when facing back towards the cottage door.
	var named := Pets.is_named(Pets.GUIDE)
	get_tree().call_group("main", "show_named_caption", tr("Follow %s!") % Pets.display_name(Pets.GUIDE) if named else tr("Follow me!"),
		tr("Follow %s!") % Pets.spoken_name(Pets.GUIDE) if named else tr("Follow me!"), 2.5)


## At night, when the child asks: the way home to bed (the badge in the
## corner). It never offers this by itself.
func show_home() -> bool:
	return show_way(true, {"text": "Rest until morning", "where": "at home", "icon": "moon", "fact": BED})


func _plan(from: Vector3, spot: Interactable, point := Vector3.INF) -> bool:
	var goal := spot.global_position if spot else point
	var reach := spot.reach if spot else LANDMARK_REACH
	if not _ribbon.plan(from, goal, reach):
		return false
	_destination = goal
	_planned = 0.0
	_astray = 0.0
	_along = 0.0
	var length := _ribbon.path.get_baked_length()
	# Leave some room in front of a neighbour's face.
	_end = maxf(0.0, length - (0.88 if spot and not spot.gift_name.is_empty() else 0.0))
	if is_leading():
		_change_course()
	else:
		_flight = 0.0
		_pace = 0.0
		_slip = Vector3.ZERO
		_slip_speed = Vector3.ZERO
		_fly(0.0, Vector3.ZERO)
	if length > reach or _flat(goal - from).length() > reach:
		return true
	if not is_leading(): # already there: nothing to show
		_ribbon.clear()
	return false


## A new way while it is already flying: keep the place and the speed it
## has, and let the difference ease away. Only when something solid stands in
## between does it start again beside the child.
func _change_course() -> void:
	var path := _ribbon.path
	var near := 0.0
	var best := INF
	var s := 0.0
	while s <= minf(path.get_baked_length(), 8.0):
		var gap := _flat(path.sample_baked(s) - global_position).length_squared()
		if gap < best:
			best = gap
			near = s
		s += 0.25
	if best > 16.0 or _walled(global_position, _seat(near)):
		_flight = 0.0
		_pace = 0.0
		_slip = Vector3.ZERO
		_slip_speed = Vector3.ZERO
		var p := _player()
		if p:
			_come(p)
		return
	_flight = near
	_slip = global_position - _seat(near) - Vector3.UP * _rise()
	_slip_speed = _going - _ahead(near) * _pace


## It comes from beside the child's shoulder, small at first, and swings out
## to its place ahead.
func _come(p: Node3D) -> void:
	if Settings.get_value("reduced_motion"):
		_grow = 1.0
		_model.scale = Vector3.ONE * SIZE
		return
	_grow = 0.0
	_wait = 0.0
	_waited = 0.0
	_stroke = 0.7
	var side := p.global_basis.x if p.is_inside_tree() else Vector3.RIGHT
	_slip = p.global_position + Vector3.UP * 1.72 + side * 0.34 - _seat(0.0)
	_slip_speed = Vector3.UP * 0.5
	_yaw = atan2(-_ahead(0.0).x, -_ahead(0.0).z)
	_turning = 0.0
	_model.scale = Vector3.ONE * 0.01
	_fly(0.0, Vector3.ZERO)


## Calling from the letter should always give a useful answer, even if the
## child is already standing by the work.
func guide_from_letter() -> void:
	if show_way(true):
		return
	var j := next_job()
	if not j.is_empty():
		get_tree().call_group("main", "show_caption", "%s %s." % [tr(j["text"]), tr(j["where"])])


## Gone at once: a menu, a talk, a door, the end of the day.
func hide_now() -> void:
	_landmark = ""
	target = null
	job = {}
	visible = false
	_ribbon.clear()
	_trail.emitting = false
	_leaving = 0.0
	_going = Vector3.ZERO
	_walk = Vector3.ZERO


func is_leading() -> bool:
	return visible and (target != null or not _landmark.is_empty()) and _leaving == 0.0


func _process(delta: float) -> void:
	if not _landmark.is_empty() and _wait_for_door():
		return
	_t += delta
	var p := _player()
	if p == null or not GameState.is_exploring() or not Settings.get_value("guide_bird") or _busy(p):
		if visible:
			hide_now()
		_idle = 0.0
		# Don't mistake the distance marched for crossing a room doorway.
		if p and GameState.is_exploring():
			_last_player = p.global_position
		return
	_check += delta
	# A room door takes the child to a separate floor. Resolve this side's
	# destination right away, without flying across the gap or calling again.
	var here := p.global_position
	var step := here - _last_player if _last_player != Vector3.INF else Vector3.ZERO
	if step.length() > 12.0 and (visible or _rest > 0):
		hide_now()
		show_way()
		step = Vector3.ZERO
	if visible and step.length() > 0.02:
		_shown = 0.0
	_watch_child(p, delta)
	var due := _check >= 0.5
	if due:
		_check = 0.0
	if not visible:
		return
	if _leaving > 0.0:
		_leave(delta)
		return
	_shown += delta
	_planned += delta
	if _landmark.is_empty() and (not is_instance_valid(target) or not (target.is_available() or _after_supper(target, job)) or (due and job.get("fact") != BED and next_job() != job)):
		_fly_off(0.0)
		return
	_along = _progress(here)
	if _should_replan(here, delta) and not _plan(here, target, _destination):
		# Off the walking map for a moment (a hop onto a kerb): keep the way
		# it has and look again soon. Lost for longer, it says goodbye.
		_planned = 0.0
		_lost += 1
		if _lost > 4:
			_fly_off()
			return
	var path := _ribbon.path
	# Never stop at a wall just because the job is close on the other side.
	var reach := target.reach if target else LANDMARK_REACH
	var goal := target.global_position if target else _destination
	if path.get_baked_length() - _along <= reach and _flat(goal - here).length() <= reach:
		_fly_off()
		return
	# Keep helping on long walks so the route doesn't vanish mid-journey.
	if _shown > GIVE_UP:
		_fly_off()
		return
	_fly(delta, step / delta if delta > 0.0 else Vector3.ZERO)


## How far along the way the child has come. Only look near the last place:
## at a sharp bend the nearest point can be round the corner, and the bird
## would be flung from one side to the other.
func _progress(here: Vector3) -> float:
	var path := _ribbon.path
	var length := path.get_baked_length()
	var best := _along
	var nearest := INF
	var s := maxf(0.0, _along - 1.5)
	while s <= minf(length, _along + 3.0):
		var gap := _flat(path.sample_baked(s) - here).length_squared()
		if gap < nearest:
			nearest = gap
			best = s
		s += 0.25
	var a := path.sample_baked(maxf(0.0, best - 0.25))
	var b := path.sample_baked(minf(length, best + 0.25))
	var leg := _flat(b - a)
	if leg.length_squared() < 0.0001:
		return best
	var t := clampf(_flat(here - a).dot(leg) / leg.length_squared(), 0.0, 1.0)
	return lerpf(maxf(0.0, best - 0.25), minf(length, best + 0.25), t)


## A child never walks exactly along a line, and the trail bends over to
## where they are. A new way is only needed when they have really gone
## another way, when something solid stands between, or when the one they
## are looking for has wandered off.
func _should_replan(here: Vector3, delta: float) -> bool:
	var path := _ribbon.path
	var aside := _flat(here - path.sample_baked(_along)).length()
	_astray = _astray + delta if aside > STRAY else 0.0
	if _planned < 0.6:
		return false
	_lost = 0 if aside < STRAY else _lost
	if aside > STRAY * 1.8 or _astray > 0.5:
		return true
	if aside > 0.7 and _walled(here + Vector3.UP * 0.6, path.sample_baked(minf(_along + 0.5, path.get_baked_length())) + Vector3.UP * 0.6):
		return true
	return target != null and target.global_position.distance_to(_destination) > maxf(0.72, (path.get_baked_length() - _along) * 0.1)


## Whether a wall or a fence stands between two points.
func _walled(a: Vector3, b: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(a, b, MeshKit.LAYER_OBSTACLE)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Where it flies at `s` metres along the way: a steady height over steps and
## stones, from the middle of the ground around it.
func _seat(s: float) -> Vector3:
	var path := _ribbon.path
	var length := path.get_baked_length()
	var at := path.sample_baked(clampf(s, 0.0, length), true)
	var ground := 0.0
	for k in range(-2, 5):
		ground += path.sample_baked(clampf(s + k * 0.32, 0.0, length)).y
	at.y = ground / 7.0 + HOVER
	return at


## The way it faces at `s`, taken over a stretch so that bends are easy.
func _ahead(s: float) -> Vector3:
	var path := _ribbon.path
	var length := path.get_baked_length()
	var dir := _flat(path.sample_baked(minf(s + 0.7, length)) - path.sample_baked(maxf(minf(s, length) - 0.35, 0.0)))
	return dir.normalized() if dir.length_squared() > 0.0001 else -global_basis.z


## Its gentle rise and fall.
func _rise() -> float:
	return sin(_wave) * lerpf(0.1, 0.05, _wait)


## Fly along the actual bends, a few steps ahead of the child. Flying
## straight to a look-ahead point would cut the corner through a wall.
func _fly(delta: float, child: Vector3) -> void:
	var path := _ribbon.path
	var length := path.get_baked_length()
	_lead_point = path.sample_baked(minf(_end, _along + AHEAD))
	var p := _player()
	var feet := p.global_position if p else path.sample_baked(_along)
	if Settings.get_value("reduced_motion"):
		_flight = minf(_end, _along + AHEAD)
		global_position = _seat(_flight)
		rotation.y = atan2(-_ahead(_flight).x, -_ahead(_flight).z)
		_model.rotation = Vector3.ZERO
		_model.scale = Vector3.ONE * SIZE
		_set_wings(0.12)
		_trail.emitting = false
		_light_way(length, feet, delta)
		return
	delta = minf(delta, 0.1)
	_walk = _walk.lerp(_flat(child), 1.0 - exp(-9.0 * delta))
	var walking := smoothstep(0.4, 1.8, _walk.length())
	_wait = move_toward(_wait, 1.0 - walking, delta / (0.5 if walking > 0.5 else 1.3))
	_waited = _waited + delta if _wait > 0.9 else 0.0
	# Fly on while the child walks. When they stop, come back a little, look
	# at them, and now and then lead a step forward: come along!
	var lead := AHEAD + maxf(0.0, _walk.dot(_ahead(_along))) * EASE
	lead -= 0.75 * smoothstep(0.3, 1.0, _wait)
	var beckon := fposmod(_waited, 4.6) - 3.2
	if _waited > 0.0 and beckon > 0.0:
		lead += 1.15 * sin(PI * beckon / 1.4)
	var eased := _damp(_flight, minf(_end, _along + lead), _pace, EASE, delta, TOP_SPEED)
	_flight = clampf(eased.x, 0.0, length)
	_pace = eased.y
	for axis in 3:
		var left := _damp(_slip[axis], 0.0, _slip_speed[axis], 0.5, delta)
		_slip[axis] = left.x
		_slip_speed[axis] = left.y
	_wave = fposmod(_wave + delta * TAU * lerpf(0.6, 0.32, _wait), TAU)
	var was := global_position
	global_position = _seat(_flight) + _slip + Vector3.UP * _rise()
	if delta > 0.0:
		_going = (global_position - was) / delta
	_face(feet, delta)
	_flap(delta)
	_grow = minf(1.0, _grow + delta / 0.55)
	_model.scale = Vector3.ONE * SIZE * maxf(0.01, 1.0 - pow(1.0 - _grow, 3.0))
	_trail.emitting = delta > 0.0 and _grow > 0.4
	_light_way(length, feet, delta)


## The light runs past the bird and thins out, so the way goes on.
func _light_way(length: float, feet: Vector3, delta: float) -> void:
	var far := minf(_flight + PAST, length + 0.2)
	_ribbon.show_between(_along, far, clampf(far - _flight, 0.5, PAST), feet, delta)


## Turn smoothly, lean into the bend, nose up when rising.
func _face(feet: Vector3, delta: float) -> void:
	var look := _ahead(_flight)
	if _pace < -0.35 or (_wait > 0.55 and _pace < 0.45):
		var back := _flat(feet - global_position)
		if back.length() > 0.3:
			look = back.normalized()
	var want := _yaw + wrapf(atan2(-look.x, -look.z) - _yaw, -PI, PI)
	var eased := _damp(_yaw, want, _turning, 0.42, delta, 4.0)
	_yaw = eased.x
	_turning = eased.y
	rotation.y = _yaw
	var speed := clampf(_flat(_going).length() / 2.5, 0.0, 1.0)
	_bank = lerpf(_bank, clampf(_turning * 0.2, -0.5, 0.5) * speed, 1.0 - exp(-7.0 * delta))
	var curious := 0.16 * sin(_t * 0.9) * _wait
	var nose := clampf(_going.y * 0.4, -0.25, 0.3) + 0.2 * _wait
	_model.rotation = Vector3(lerp_angle(_model.rotation.x, nose, 1.0 - exp(-6.0 * delta)), 0.0, _bank + curious)


## A few soft strokes to climb, then a glide on open wings. Hovering, the
## wings keep a slow, even beat.
func _flap(delta: float) -> void:
	var effort := lerpf(smoothstep(-0.5, 0.45, cos(_wave)), 0.72, _wait)
	effort = maxf(effort, smoothstep(3.9, 5.2, absf(_pace)))
	effort = maxf(effort, 1.0 - _grow)
	_stroke = lerpf(_stroke, lerpf(0.07, 0.66, effort), 1.0 - exp(-6.0 * delta))
	_beat = fposmod(_beat + delta * lerpf(10.0, 16.0, effort), TAU)
	_set_wings(0.2 + _stroke * sin(_beat))


func _set_wings(up: float) -> void:
	if _wings.size() == 2:
		_wings[0].rotation.z = -up
		_wings[1].rotation.z = up


## Critically damped easing: [value, speed] after `delta`, never overshooting.
static func _damp(value: float, goal: float, speed: float, time: float, delta: float, top := INF) -> Vector2:
	if delta <= 0.0:
		return Vector2(value, speed)
	var w := 2.0 / time
	var x := w * delta
	var k := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := value - goal
	if top < INF:
		change = clampf(change, -top * time, top * time)
	var push := (speed + w * change) * delta
	return Vector2(value - change + (change + push) * k, (speed - w * push) * k)


## Goodbye: the light melts away and the bird turns once, up and out of sight.
## A flutter on the spot can't take it through a wall.
func _fly_off(rest := REST) -> void:
	_landmark = ""
	_rest = rest
	if Settings.get_value("reduced_motion"):
		hide_now()
	else:
		_leaving = 0.0001


func _leave(delta: float) -> void:
	_leaving += delta
	var part := clampf(_leaving / LEAVE, 0.0, 1.0)
	global_position.y += delta * 1.3 * (1.0 - part)
	rotation.y += delta * TAU / LEAVE * 1.5 * (1.0 - part)
	_wait = 0.0
	_beat = fposmod(_beat + delta * 19.0, TAU)
	_stroke = lerpf(_stroke, 0.7, 1.0 - exp(-8.0 * delta))
	_set_wings(0.25 + _stroke * sin(_beat))
	_model.scale = Vector3.ONE * SIZE * maxf(0.01, 1.0 - smoothstep(0.5, 1.0, part))
	_trail.emitting = part < 0.6
	_ribbon.melt(delta)
	if part >= 1.0:
		hide_now()


## Calls the bird when the letter has just been read, or when the child has
## stood still a while with work left.
func _watch_child(p: Node3D, delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	var here := p.global_position
	var moved := _last_player == Vector3.INF or here.distance_to(_last_player) > 0.05
	_last_player = here
	if visible:
		_idle = 0.0
		return
	# A parent lesson can end before the day's first trail. Give the
	# ribbon its own quiet moment. An explicit call still works at once.
	if _check >= 0.5 and get_tree().has_group("celebration"):
		_idle = 0.0
		return
	if _jobs_seen_day != Days.current_day and _check >= 0.5 and not TodaysWork.today().is_empty():
		_jobs_seen_day = Days.current_day
		_idle = 0.0
		if show_way():
			return
	_idle = 0.0 if moved else _idle + delta
	if _idle > IDLE_SECONDS and _rest == 0.0:
		_idle = 0.0
		var main := get_tree().get_first_node_in_group("main") as Main
		if AudioService.is_speaking():
			return
		if main and main.hud and not main.hud.caption_text().is_empty():
			return
		show_way()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
