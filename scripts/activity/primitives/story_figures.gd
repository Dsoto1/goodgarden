extends ActivityStep
## Story manipulation/retelling primitive, used for Atrium Scripture materials
## and later for any told story (letters, local legends, history).
##
## Reflection by design: no correctness checks, no timers, no score. The
## narration moves the figures the way a guide would; the child may move them
## at any time, lay figures down or stand them up with a tap, hear any part
## again, sit with the wondering questions, and retell freely.
##
## Config:
##   places: [{"label", "pos": [x,y], "kind": "city"|"inn"|"field"|"house"|"fold"|"hills"|"sea"|"hillside"|"pasture"|"rocks"|"thorns"|"tomb"}]  fixed scenery
##   road: [[x,y], ...]                 path drawn on the felt
##   figures: [{"id", "label", "color", "shape"?, "accent"?, "kind"?}]  kind: shared by look-alike figures
##   box: [x, y, w, h]                  material box where figures rest
##   segments: [{"text", "scripture"?: {"reference", "text"}, "reveal": [ids], "hide": [ids], "into": {id: id}, "show": {id: {"pos": [x,y], "lying": bool}}}]
##                                      "hide" returns a figure to the box (the seed
##                                      gives way to the grown plant); "into" takes it
##                                      out of sight inside another figure (Noah's
##                                      family into the ark), and a later "reveal"
##                                      brings it out from there
##   landscape on a segment sets the scenery until the next cue.
##   wonderings: [String]               open questions; never answered or checked
##   reference: String                  e.g. "Luke 10:25-37"
## Result: {"retell_seconds": int}

enum Phase { STORY, WONDER, RETELL }

const Scenery := preload("res://scripts/activity/atrium_art.gd")
const GalileeBoat := preload("res://scripts/activity/galilee_boat.gd")
const Stage := preload("res://scripts/activity/story_stage.gd")
const StorySounds := preload("res://scripts/activity/story_sounds.gd")
const Beginnings := preload("res://scripts/activity/stages/beginnings.gd")
const Galilee := preload("res://scripts/activity/stages/galilee.gd")
const Mercy := preload("res://scripts/activity/stages/mercy.gd")
const Growth := preload("res://scripts/activity/stages/growth.gd")
const Keepsake := preload("res://scripts/world/regions/chapel_keepsake.gd")

## The scenery _draw() knows; "label" is words alone. The content validator
## checks stories against this list.
const PLACE_KINDS := ["city", "inn", "house", "field", "fold", "sea", "hillside", "pasture", "hills", "rocks", "thorns", "tomb", "label"]

var figures: Dictionary = {} # id -> DragPiece
var _segment := -1
var _wonder := 0
var _phase := Phase.STORY
var _retell_start := 0
var _retell_part := -1
var scripture: Dictionary = {}
var force_reading := false
var _history: Array[Dictionary] = []
var _destinations: Dictionary = {}
var _light := 0.0
var _light_change: Tween
var _water: AudioStreamPlayer
var _swell: Tween
var _boat: GalileeBoat
var _stage: Stage
var _moment := ""
var _elapsed := 0.0
var _response: Dictionary = {}
var _before_response: Dictionary = {}
var _reading_time := 0.0
var _heard_voice := false
var _sound: StorySounds


func supports_reset() -> bool:
	return false


func supports_hint() -> bool:
	return false


func _build() -> void:
	var box := _box_rect()
	var defs: Array = config.get("figures", [])
	for i in defs.size():
		var f: Dictionary = defs[i]
		var data := {"label": tr(str(f.get("label", ""))), "color": f.get("color", "cloth_cream")}
		if f.has("shape"):
			data["shape"] = f["shape"]
		if f.has("accent"):
			data["accent"] = f["accent"]
		# Figures that look alike (a flock's sheep) may share a kind, so any of
		# them fits any of their places in the box.
		var p := DragPiece.create("figure:%s" % f.get("kind", f["id"]), match_size(), data)
		p.home = box.position + Vector2((i + 0.5) * box.size.x / defs.size(), box.size.y / 2.0) - p.size / 2.0
		p.position = p.home
		p.visible = false
		p.tapped.connect(func(piece: DragPiece) -> void: piece.set_lying(not piece.lying))
		p.dropped.connect(func(_piece: DragPiece) -> void: AudioService.play("place"))
		add_child(p)
		figures[f["id"]] = p
	var story := str(context.get("activity_id", ""))
	match story:
		"calming_storm":
			_boat = GalileeBoat.new()
			add_child(_boat)
			_boat.setup(figures, config.segments, reduced_motion)
		"creation", "noah", "nativity", "empty_tomb":
			_stage = Beginnings.new()
		"fishers", "five_thousand", "jesus_and_children", "zacchaeus":
			_stage = Galilee.new()
		"good_shepherd", "lost_sheep", "good_samaritan", "forgiving_father":
			_stage = Mercy.new()
		"sower", "mustard_seed", "leaven":
			_stage = Growth.new()
	if _stage:
		_sound = StorySounds.new()
		add_child(_sound)
		add_child(_stage)
		_stage.setup(story, figures, config.segments, reduced_motion)
	_next_segment()


static func match_size() -> Vector2:
	return Vector2(56, 96)


func handoff() -> Array[DragPiece]:
	_release_figures()
	var out: Array[DragPiece] = []
	for id: String in figures:
		var p: DragPiece = figures[id]
		p.visible = true
		out.append(p)
	return out


func _segments() -> Array:
	return config.get("segments", [])


## Save the child's arrangement before the next movement. If a figure is
## still travelling, remember where it was headed, not a midair position.
func _remember() -> void:
	var frame := {}
	for id: String in figures:
		var p: DragPiece = figures[id]
		var moving: Tween = p.get_meta(&"move_tween") if p.has_meta(&"move_tween") else null
		var pos := p.position
		if moving and moving.is_valid():
			pos = _destinations.get(p, pos)
		# Going back to the command restores the wave where it was before
		# the calm. Keep a new placement if the child picked it up again.
		if pos == p.home and _before_response.has(id):
			pos = _before_response[id]
		var inside := bool(p.get_meta(&"inside", false))
		frame[id] = {
			"position": pos, "lying": p.lying, "visible": p.visible and not inside,
			"inside": inside, "host": p.get_meta(&"host", ""), "leaf": p.data.get("leaf", true),
		}
	_history.append(frame)


func _back() -> void:
	if _phase == Phase.WONDER and _wonder > 0:
		_wonder -= 1
		_show_wondering()
		return
	if _phase == Phase.STORY:
		if _history.is_empty():
			return
		var frame: Dictionary = _history.pop_back()
		for id: String in figures:
			var p: DragPiece = figures[id]
			p.stop_move()
			p.position = frame[id].position
			p.set_lying(frame[id].lying)
			p.visible = frame[id].visible
			p.set_meta(&"inside", frame[id].inside)
			p.set_meta(&"host", frame[id].host)
			if p.data.has("leaf"):
				p.data.leaf = frame[id].leaf
				p.queue_redraw()
	_phase = Phase.STORY
	_segment -= 1
	_set_landscape()
	_present_segment()


func _move(p: DragPiece, destination: Vector2, duration: float) -> void:
	_destinations[p] = destination
	tween_to(p, destination, duration)


func _next_segment() -> void:
	if _segment >= 0 and _segment + 1 < _segments().size():
		_remember()
	_segment += 1
	if _segment >= _segments().size():
		_begin_wondering()
		return
	_set_landscape()
	var seg: Dictionary = _segments()[_segment]
	for id: String in seg.get("reveal", []):
		if figures.has(id):
			_bring_out(figures[id])
	_return_pieces(seg.get("hide", []))
	var show: Dictionary = seg.get("show", {})
	for id: String in show:
		if figures.has(id):
			var p: DragPiece = figures[id]
			var spot: Dictionary = show[id]
			_move(p, vec(spot.get("pos")) - p.size / 2.0, 0.9)
			p.set_lying(bool(spot.get("lying", false)))
			if spot.has("leaf"):
				p.data.leaf = spot.leaf
				p.queue_redraw()
	var into: Dictionary = seg.get("into", {})
	for id: String in into:
		var host_id := str(into[id])
		if figures.has(id) and figures.has(host_id):
			# Where the host is going this part, or where it stands.
			var host: DragPiece = figures[host_id]
			var spot := host.position
			if show.has(host_id):
				spot = vec(show[host_id].get("pos")) - host.size / 2.0
			_go_inside(figures[id], host_id, spot)
	_present_segment()


func picture_page() -> String:
	if _phase != Phase.STORY or _segment < 0 or _segment >= _segments().size():
		return ""
	return str(_segments()[_segment].get("picture", ""))


func _present_segment() -> void:
	if _boat:
		_boat.present(_segment, _light)
	if _stage:
		_sound.stop()
		_stage.present(_segment, _light)
	_tell(_segments()[_segment])
	_before_response.clear()
	_moment = str(_segments()[_segment].get("moment", ""))
	_response = _segments()[_segment].get("after_reading", {})
	_reading_time = 0.0
	_heard_voice = false
	var last := _segment == _segments().size() - 1
	var actions := []
	if _segment > 0:
		actions.append({"label": tr("Back"), "icon": "back", "callback": _back})
	actions.append({"label": tr("Wonder") if last else tr("Continue"), "icon": "wonder" if last else "next", "callback": _next_segment, "primary": true})
	actions_changed.emit(actions)


func _return_pieces(ids: Array) -> void:
	for id: String in ids:
		var piece: DragPiece = figures.get(id)
		if piece and not piece.dragging:
			_move(piece, piece.home, 0.6)
			piece.set_lying(false)


## An illustration can answer the last words without turning the page for
## the child. The voice runs at the device's own speed. Silent readers get
## a short pause, and opening Scripture suspends the cue.
func _process(delta: float) -> void:
	super(delta)
	if is_done or _phase == Phase.RETELL or GameState.mode() == GameState.Mode.MENU:
		return
	if _stage and visible:
		_stage.advance(delta)
	if not reduced_motion and (_boat or context.get("activity_id") == "noah"):
		var frame := int(_elapsed * 30)
		_elapsed += delta
		if frame != int(_elapsed * 30):
			if _boat:
				_boat.elapsed = _elapsed
			if _light > 0.0:
				queue_redraw()
	if _phase == Phase.STORY and (not _moment.is_empty() or not _response.is_empty()):
		_reading_time += delta
		if AudioService.is_speaking():
			_heard_voice = true
		elif _heard_voice or _reading_time >= 3.5:
			_respond()


func _respond() -> void:
	if _stage:
		_stage.respond()
		_sound.answer(_moment)
	_moment = ""
	if not _response.is_empty():
		_transition_to(float(_response.landscape), 2.2)
		for id: String in _response.get("hide", []):
			_before_response[id] = figures[id].position
		_return_pieces(_response.get("hide", []))
		_response = {}


## Moves a figure onto another and then out of sight, as if going in.
func _go_inside(p: DragPiece, host_id: String, spot: Vector2) -> void:
	p.set_meta(&"inside", true)
	p.set_meta(&"host", host_id)
	p.set_lying(false)
	_move(p, spot, 0.6)
	if reduced_motion:
		p.visible = false
		return
	# Rewinding or bringing the figure out cancels this arrival too.
	var move: Tween = p.get_meta(&"move_tween")
	move.tween_callback(func() -> void: p.visible = false)


## Shows a figure; one that went inside another comes out where that one
## is now (the family steps out of the ark where it came to rest).
func _bring_out(p: DragPiece) -> void:
	if p.get_meta(&"inside", false):
		p.stop_move()
		var host: DragPiece = figures.get(str(p.get_meta(&"host", "")))
		if host:
			p.position = host.position
	p.set_meta(&"inside", false)
	p.visible = true


func _tell(part: Dictionary, force := false) -> void:
	scripture = part.get("scripture", {})
	# The workspace reads the prompt once, including on manual replay.
	force_reading = force
	prompt_changed.emit(tr(str(part["text"])))
	force_reading = false


func _begin_wondering() -> void:
	if _stage:
		_sound.stop()
		_stage.finish_page()
	_phase = Phase.WONDER
	_wonder = 0
	_show_wondering()


func _show_wondering() -> void:
	var wonderings: Array = config.get("wonderings", [])
	if _wonder >= wonderings.size():
		_begin_retell()
		return
	scripture = {}
	prompt_changed.emit(tr(str(wonderings[_wonder])))
	actions_changed.emit([
		{"label": tr("Back"), "icon": "back", "callback": _back},
		{"label": tr("Wonder some more") if _wonder < wonderings.size() - 1 else tr("Tell it myself"), "icon": "wonder" if _wonder < wonderings.size() - 1 else "talk", "callback": func() -> void:
			_wonder += 1
			_show_wondering(), "primary": true},
	])


func _release_figures() -> void:
	if _boat:
		_boat.release()
	if _stage:
		_sound.stop()
		_stage.release()


func _begin_retell() -> void:
	_release_figures()
	_phase = Phase.RETELL
	_retell_start = Time.get_ticks_msec()
	_retell_part = -1
	scripture = {}
	_history.clear()
	for id: String in figures:
		_bring_out(figures[id])
	Keepsake.watch(figures)
	say("retell", "Now the story pieces are yours. Move them and tell the story your way. You can go back to any part.")
	_retell_actions()


func _revisit(direction: int) -> void:
	_retell_part = posmod(_retell_part + direction, _segments().size())
	_tell(_segments()[_retell_part], true)
	_retell_actions()


func _retell_actions() -> void:
	# Revisit the words and Scripture without touching the child's scene.
	var actions := []
	if _retell_part >= 0:
		actions.append({"label": tr("Back"), "icon": "back", "callback": _revisit.bind(-1)})
	var next := (_retell_part + 1) % _segments().size()
	actions.append({"label": tr("Part %d") % (next + 1), "icon": "book", "callback": _revisit.bind(1)})
	actions.append({"label": tr("Put away"), "icon": "box", "callback": put_away, "primary": true})
	actions_changed.emit(actions)


## Ends the work with the material. Available at any time from the workspace.
func put_away() -> void:
	_release_figures()
	var seconds := 0
	if _phase == Phase.RETELL:
		seconds = int((Time.get_ticks_msec() - _retell_start) / 1000.0)
		observed.emit("retold", {"seconds": seconds})
	actions_changed.emit([])
	var result := {"retell_seconds": seconds}
	if _phase == Phase.RETELL and Keepsake.arranged(figures):
		result["keepsake"] = Keepsake.capture(str(context["activity_id"]), figures)
	finish(result)


func _box_rect() -> Rect2:
	var b: Array = config.get("box", [220, 380, 560, 150])
	return Rect2(b[0], b[1], b[2], b[3])


func _draw() -> void:
	Scenery.new().paint(self, config, str(context.get("activity_id", "")), _light, _elapsed)
	BoardArt.wood_box(self, _box_rect())


func _set_landscape() -> void:
	# Cues live with the words that introduce them. Going back finds
	# the preceding cue even when a passage spans several parts.
	var target := 0.0
	for i in range(_segment, -1, -1):
		if _segments()[i].has("landscape"):
			target = float(_segments()[i].landscape)
			break
	_transition_to(target, 0.9)


func _transition_to(target: float, duration: float) -> void:
	if context.get("activity_id", "") in ["calming_storm", "noah"]:
		_water_sound(target)
	if _light_change:
		_light_change.kill()
	if reduced_motion or _segment <= 0 or is_equal_approx(target, _light):
		_set_light(target)
		return
	_light_change = create_tween()
	_light_change.tween_method(_set_light, _light, target, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_light(value: float) -> void:
	_light = value
	if _stage:
		_stage.light = value
		_stage.queue_redraw()
	if _boat:
		_boat.wind = value
	queue_redraw()


## A soft wash under the voice. The water falls quiet with the story.
## The player belongs to the material so leaving never changes chapel audio.
func _water_sound(amount: float) -> void:
	if not _water:
		if amount <= 0.0:
			return
		var stream := AudioService.world_stream("river")
		if not stream:
			return
		_water = AudioStreamPlayer.new()
		_water.stream = stream
		_water.bus = "Ambience"
		_water.pitch_scale = 0.82
		_water.volume_db = -55.0
		add_child(_water)
		GameState.mode_changed.connect(func(mode: GameState.Mode) -> void:
			_water.stream_paused = mode == GameState.Mode.MENU)
	if _swell:
		_swell.kill()
	if amount > 0.0 and not _water.playing:
		_water.play()
	var level := lerpf(-26.0, -12.0, amount) if amount > 0.0 else -55.0
	_swell = create_tween()
	_swell.tween_property(_water, "volume_db", level, 1.1).set_trans(Tween.TRANS_SINE)
	if amount <= 0.0:
		_swell.tween_callback(_water.stop)
