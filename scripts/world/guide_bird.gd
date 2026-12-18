class_name GuideBird
extends Node3D
## A little bluebird draws the walkable way to the current job. The child
## can stop, turn back, or ask again from the letter at any time.

const Ribbon := preload("res://scripts/world/guide_ribbon.gd")
const IDLE_SECONDS := 9.0
const AHEAD := 3.2
const GIVE_UP := 45.0
const REST := 30.0
const STOP_WORDS := ["with", "the", "your", "some", "from", "into", "them", "their", "this", "that", "for", "and"]

var target: Interactable
var job: Dictionary = {}
var _model: Node3D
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
var _destination := Vector3.ZERO
var _end := 0.0
var _greeted := {}
var _lead_point := Vector3.ZERO


func _ready() -> void:
	add_to_group("guide_bird")
	top_level = true
	_model = AnimalModel.make("bird")
	_model.scale = Vector3.ONE * 3.0
	add_child(_model)
	_ribbon = Ribbon.new()
	_ribbon.name = "GoldenThread"
	add_child(_ribbon)
	MeshKit.sphere(_model, 0.054, Vector3(0, 0.075, -0.043), "cloth_cream", Vector3(0.93, 1.0, 1.12))
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.028, 0.15, -0.089)
		MeshKit.sphere(_model, 0.009, eye, "hair_black")
		MeshKit.sphere(_model, 0.003, eye + Vector3(0.003 * side, 0.004, -0.007), "white")
		MeshKit.sphere(_model, 0.026, Vector3(side * 0.017, 0.09, 0.089), "felt_blue", Vector3(0.8, 0.4, 2.0)).rotation.x = -0.36
		var pivot := Node3D.new()
		pivot.position = Vector3(0.05 * side, 0.1, 0.0)
		_model.add_child(pivot)
		var wing := MeshKit.sphere(pivot, 0.047, Vector3(0.041 * side, 0, 0.018), "awning_blue", Vector3(1.31, 0.29, 0.97))
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wings.append(pivot)
	_trail = CPUParticles3D.new()
	_trail.amount = 40
	_trail.lifetime = 1.1
	_trail.local_coords = false
	_trail.direction = Vector3(0, -1, 0)
	_trail.spread = 60.0
	_trail.initial_velocity_min = 0.05
	_trail.initial_velocity_max = 0.3
	_trail.gravity = Vector3(0, -0.4, 0)
	_trail.scale_amount_min = 0.5
	_trail.scale_amount_max = 1.0
	var spark := QuadMesh.new()
	spark.size = Vector2(0.06, 0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	spark.material = mat
	_trail.mesh = spark
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.92, 0.55, 1.0))
	fade.set_color(1, Color(1.0, 0.98, 0.85, 0.0))
	_trail.color_ramp = fade
	_trail.emitting = false
	add_child(_trail)
	visible = false
	Interaction.interacted.connect(func(_it: Interactable) -> void: _idle = 0.0)
	Days.day_started.connect(func(_d: int) -> void:
		_jobs_seen_day = -1
		_greeted.clear()
		_rest = 0.0
		hide_now())


## The child the bird leads, if a game is running.
func _player() -> Node3D:
	var world := get_tree().get_first_node_in_group("world")
	if world == null:
		return null
	return world.get("player") as Node3D


## The first job not done yet (empty when there is none).
static func next_job() -> Dictionary:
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
	for exit: Interactable in tree.get_nodes_in_group("room_exits"):
		var room := exit.get_parent() as RoomRegion
		var local := room.to_local(from)
		if room.area.grow(0.5).has_point(Vector2(local.x, local.z)):
			return best if room == destination else exit
	if destination:
		return tree.get_first_node_in_group("room_door_" + destination.region_id) as Interactable
	return best


## The first invitation to a job chimes once. Subsequent idle reminders
## quietly draw the trail, unless the child explicitly asks for help.
func show_way(requested := false) -> bool:
	if not Settings.get_value("guide_bird") or not GameState.is_exploring():
		return false
	var p := _player()
	if p == null:
		return false
	var j := next_job()
	if j.is_empty():
		return false
	var spot := find_spot(j, p.global_position)
	# The first letter asks the child to find Miriam. Her conversation
	# starts planting, and the line to the row would go through her.
	if Days.current_day == 1 and spot and spot.get_meta(&"activity", "") == "garden_bean_row":
		var miriam := get_tree().get_first_node_in_group("npc_miriam") as NPC
		if miriam and miriam.talk.is_available() and Gifts.count() == 0:
			spot = miriam.talk
	if not spot or not _plan(p.global_position, spot):
		return false
	job = j
	target = spot
	_jobs_seen_day = Days.current_day
	_shown = 0.0
	_leaving = 0.0
	_last_player = p.global_position
	visible = true
	if requested or not _greeted.has(j.text):
		_greeted[j.text] = true
		ToyPiano.play_note(get_tree(), 84, "bells")
		get_tree().create_timer(0.12).timeout.connect(func() -> void: ToyPiano.play_note(get_tree(), 88, "bells"))
		# Keep the short caption above the action. An overhead bubble
		# covered the line when facing back towards the cottage door.
		get_tree().call_group("main", "show_caption", tr("Follow me!"), 2.5)
	return true


func _plan(from: Vector3, spot: Interactable) -> bool:
	_destination = spot.global_position
	if not _ribbon.plan(from, _destination, spot.reach):
		return false
	var length := _ribbon.path.get_baked_length()
	if length <= spot.reach and _flat(_destination - from).length() <= spot.reach:
		return false
	# Rejoining the same path shouldn't send the bird back to the start.
	# After a door or teleport it appears on the new floor with the child.
	_flight = 0.0
	if is_leading():
		var near := _ribbon.path.get_closest_offset(global_position - Vector3.UP * 1.31)
		if near <= AHEAD + 0.8 and _flat(_ribbon.path.sample_baked(near) - global_position).length() < 0.52:
			_flight = near
	# Leave some room in front of a neighbour's face.
	_end = maxf(0.0, length - (0.88 if not spot.gift_name.is_empty() else 0.0))
	_model.scale = Vector3.ONE * 3.0
	_fly(0.0, 0.0)
	return true


## Calling from the letter should always give a useful answer, even if the
## child is already standing by the work.
func guide_from_letter() -> void:
	if show_way(true):
		return
	var j := next_job()
	if not j.is_empty():
		get_tree().call_group("main", "show_caption", "%s %s." % [tr(j["text"]), tr(j["where"])])


## Flies off and hides.
func hide_now() -> void:
	target = null
	job = {}
	visible = false
	_ribbon.hide()
	_trail.emitting = false
	_leaving = 0.0


func is_leading() -> bool:
	return visible and target != null and _leaving == 0.0


func _process(delta: float) -> void:
	_t += delta
	var p := _player()
	if p == null or not GameState.is_exploring() or not Settings.get_value("guide_bird"):
		if visible:
			hide_now()
		_idle = 0.0
		return
	_check += delta
	# A room door takes the child to a separate floor. Resolve this side's
	# destination right away, without flying across the gap or calling again.
	var here := p.global_position
	if _last_player != Vector3.INF and here.distance_to(_last_player) > 12.0 and (visible or _rest > 0):
		hide_now()
		show_way()
	if visible and here.distance_to(_last_player) > 0.02:
		_shown = 0.0
	_watch_child(p, delta)
	var due := _check >= 0.5
	if due:
		_check = 0.0
	if not visible:
		return
	if _leaving > 0.0:
		_leaving += delta
		# A short upward flutter in place cannot clip through a wall.
		global_position.y += 0.4 * delta
		_model.scale = Vector3.ONE * 3.0 * (1.0 - smoothstep(0.0, 0.48, _leaving))
		_flap(18.0)
		if _leaving >= 0.48:
			hide_now()
		return
	_shown += delta
	if not is_instance_valid(target) or not (target.is_available() or _after_supper(target, job)) or (due and next_job() != job):
		hide_now()
		_rest = 0.0
		return
	var path := _ribbon.path
	var along := path.get_closest_offset(here)
	if _flat(here - path.sample_baked(along)).length() > 0.72 or target.global_position.distance_to(_destination) > 0.72:
		if not _plan(here, target):
			hide_now()
			return
		along = 0.0
	# Never stop at a wall just because the job is close on the other side.
	if path.get_baked_length() - along <= target.reach and _flat(target.global_position - here).length() <= target.reach:
		_fly_off()
		return
	# Keep helping on long walks so the route doesn't vanish mid-journey.
	if _shown > GIVE_UP:
		_fly_off()
		return
	_fly(along, delta)


## Advance along the actual bends. Flying straight to an interpolated
## look-ahead point would cut the corner through the cottage wall.
func _fly(along: float, delta: float) -> void:
	var path := _ribbon.path
	var end := minf(_end, along + AHEAD)
	var quiet: bool = Settings.get_value("reduced_motion")
	_lead_point = path.sample_baked(end)
	_flight = end if quiet else move_toward(_flight, end, minf(delta, 0.1) * 5.6)
	var point := path.sample_baked(_flight)
	var tangent := _flat(path.sample_baked(_flight + 0.04) - path.sample_baked(maxf(_flight - 0.04, 0.0)))
	global_position = point + Vector3.UP * (1.31 if quiet else 1.31 + sin(_t * 4.0) * 0.075)
	if tangent.length_squared() > 0.0001:
		var yaw := atan2(-tangent.x, -tangent.z)
		rotation.y = yaw if quiet or delta == 0.0 else lerp_angle(rotation.y, yaw, minf(delta * 9.0, 1.0))
	_flap(0.0 if quiet else (16.0 if end - _flight > 0.1 else 8.0))
	_trail.emitting = not quiet
	_ribbon.draw_between(along + 0.18, _flight)


func _fly_off() -> void:
	_rest = REST
	_ribbon.hide()
	_trail.emitting = false
	if Settings.get_value("reduced_motion"):
		hide_now()
	else:
		_leaving = 0.001


func _flap(speed: float) -> void:
	var a := sin(_t * speed) * 0.7
	if _wings.size() == 2:
		_wings[0].rotation.z = a
		_wings[1].rotation.z = -a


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
	if _jobs_seen_day != Days.current_day and _check >= 0.5 and not TodaysWork.today().is_empty():
		_jobs_seen_day = Days.current_day
		_idle = 0.0
		if show_way():
			return
	_idle = 0.0 if moved else _idle + delta
	if _idle > IDLE_SECONDS and _rest == 0.0:
		_idle = 0.0
		var main := get_tree().get_first_node_in_group("main") as Main
		var seek := get_tree().get_first_node_in_group("hide_and_seek") as HideAndSeek
		if (seek and seek.playing) or AudioService.is_speaking():
			return
		if main and main.hud and not main.hud.caption_text().is_empty():
			return
		show_way()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
