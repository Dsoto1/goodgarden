class_name GuideBird
extends Node3D
## A little bluebird that shows the way to the next job. It comes when the
## letter has just been read, or when the child has stood still a while with
## work left, says "Follow me!", and flies a little ahead of the child toward
## the job, leaving a trail of sparkles. Near the job it perches above it and
## waits; once the child is there (or the job is done) it flies off. Grown-ups
## can turn it off ("guide_bird").

const IDLE_SECONDS := 9.0 # standing still this long with work left brings the bird
const AHEAD := 3.2 # metres in front of the child while leading
const ARRIVE := 3.0 # the child this close to the job: the bird has done its work
const GIVE_UP := 45.0 # seconds before the bird flies off if the child goes elsewhere
const REST := 30.0 # seconds after leaving before it comes again by itself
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
var _job_done := false
var _lead_point := Vector3.ZERO


func _ready() -> void:
	add_to_group("guide_bird")
	top_level = true
	_model = AnimalModel.make("bird")
	_model.scale = Vector3.ONE * 3.0
	add_child(_model)
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.05 * side, 0.1, 0.0)
		_model.add_child(pivot)
		var wing := MeshKit.box(pivot, Vector3(0.1, 0.012, 0.07), Vector3(0.05 * side, 0, 0), "cloth_blue")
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
	SpeechBubbles.register(self, "Little Bird", 0.05)
	Days.day_started.connect(func(_d: int) -> void:
		_jobs_seen_day = -1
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
	for j: Dictionary in TodaysWork.today():
		if not j["done"]:
			return j
	return {}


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
		if not is_instance_valid(it) or not it.is_available():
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


## Brings the bird to show the way to the next job. False when there is
## nothing to show (no job left, no place found, or the child is there already).
func show_way() -> bool:
	if not Settings.get_value("guide_bird") or not GameState.is_exploring():
		return false
	var p := _player()
	if p == null:
		return false
	var j := next_job()
	if j.is_empty():
		return false
	var spot := find_spot(j, p.global_position)
	if spot == null or _flat(spot.global_position - p.global_position).length() < ARRIVE + 1.0:
		return false
	job = j
	target = spot
	_lead_point = _waypoint(p.global_position, spot.global_position)
	_job_done = false
	_shown = 0.0
	_leaving = 0.0
	if not visible:
		global_position = p.global_position + Vector3(0.6, 2.4, 0.6)
		visible = true
	_trail.emitting = not Settings.get_value("reduced_motion")
	ToyPiano.play_note(get_tree(), 84, "bells")
	get_tree().create_timer(0.12).timeout.connect(func() -> void: ToyPiano.play_note(get_tree(), 88, "bells"))
	var words := TranslationServer.translate(str(j["text"]))
	get_tree().call_group("main", "show_caption", TranslationServer.translate("Little Bird: Follow me! %s") % words, 4.0)
	return true


## Follow the walking route out of the house and through gates. Going in
## a straight line to the bean row used to lead straight into a wall.
func _waypoint(from: Vector3, to: Vector3) -> Vector3:
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		var route := NavigationServer3D.map_get_path(map, from, to, true)
		var left := AHEAD
		var point := from
		for next: Vector3 in route:
			var distance := point.distance_to(next)
			if distance >= left:
				return point.move_toward(next, left)
			left -= distance
			point = next
		if route.size() > 1:
			return point
	return from.move_toward(to, AHEAD)


## Calling from the letter should always give a useful answer, even if the
## child is already standing by the work.
func guide_from_letter() -> void:
	if show_way():
		return
	var j := next_job()
	if not j.is_empty():
		get_tree().call_group("main", "show_caption", "%s %s." % [tr(j["text"]), tr(j["where"])])


## Flies off and hides.
func hide_now() -> void:
	target = null
	job = {}
	visible = false
	_trail.emitting = false
	_leaving = 0.0


func is_leading() -> bool:
	return visible and target != null and _leaving == 0.0


func _process(delta: float) -> void:
	_t += delta
	var p := _player()
	if p == null or not GameState.is_exploring():
		if visible:
			hide_now()
		_idle = 0.0
		return
	_check += delta
	_watch_child(p, delta)
	if not visible:
		_check = fmod(_check, 0.5) if _check >= 0.5 else _check
		return
	if _leaving > 0.0:
		_leaving += delta
		global_position += Vector3(0.0, 2.5, -2.0) * delta
		_flap(18.0)
		_check = 0.0
		if _leaving > 1.6:
			hide_now()
		return
	_shown += delta
	if _check >= 0.5:
		_job_done = TodaysWork.today().filter(func(j: Dictionary) -> bool: return j["text"] == job.get("text") and j["done"]).size() > 0
	if not is_instance_valid(target) or not target.is_available() or _job_done or _shown > GIVE_UP:
		_fly_off()
		return
	var to_target := _flat(target.global_position - p.global_position)
	var goal: Vector3
	if to_target.length() < ARRIVE + 2.5:
		# Perch just above the job and wait.
		goal = target.global_position + Vector3(0, 1.9 + sin(_t * 3.0) * 0.08, 0)
		if to_target.length() < ARRIVE:
			_fly_off()
			return
	else:
		if _check >= 0.5:
			_lead_point = _waypoint(p.global_position, target.global_position)
		goal = _lead_point + Vector3(0, 1.9 + sin(_t * 4.0) * 0.15, 0)
	var step := goal - global_position
	global_position += step * minf(delta * 2.6, 1.0)
	var heading := _flat(step)
	if heading.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z), minf(delta * 6.0, 1.0))
	_flap(16.0 if step.length() > 0.3 else 7.0)
	if _check >= 0.5:
		_check = 0.0


func _fly_off() -> void:
	_leaving = 0.001
	_trail.emitting = false
	_rest = REST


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
		show_way()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
