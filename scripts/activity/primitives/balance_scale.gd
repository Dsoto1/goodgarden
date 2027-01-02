extends ActivityStep
## Measure primitive: a balance scale. A weight sits in one pan; the child
## adds scoops to the other until the beam hangs level. Heavier, lighter and
## "the same" are visible before a child can count the dots.
##
## Control of error: the beam itself tips toward the heavier side, so the
## child can see whether to add a scoop or take one out.
##
## Config:
##   weight: int            what the weight in the left pan weighs, in small scoops (default 4)
##   scoops: [{"kind": "flour_scoop", "weight": 1, "count": 3}, ...]
##                          the supply; big scoops weigh more, so the child may
##                          overshoot and take one out (default: weight + 2 small scoops)
##   weight_label, supply_label: text
## Feedback keys: "heavy" (too many), "all_good".
## Result: {"scoops": int}

const ScalesArt := preload("res://scripts/activity/scales_art.gd")
const PIVOT := Vector2(466, 122)
const ARM := 240.0
const HANG := 162.0

var pan: DropSlot
var pieces: Array[DragPiece] = []
var _weight := 4
var _angle := 0.0
var _supply := Vector2(772, 455)
var _art: ScalesArt
var _hinting := false


func _build() -> void:
	_weight = int(config.get("weight", 4))
	_art = ScalesArt.new()
	_art.build(PIVOT, ARM, HANG, _supply, _weight, config, context.get("activity_id", ""))
	add_child(_art)
	_art.left.position = _pan_center(-1., 0.)
	_art.right.position = _pan_center(1., 0.)
	pan = DropSlot.create("scoop", Vector2(200, 120))
	pan.capacity = 99
	pan.show_outline = false
	pan.set_center(_pan_center(1.0, 0.0))
	add_child(pan)
	var specs: Array = config.get("scoops", [{"kind": "flour_scoop", "weight": 1, "count": _weight + 2}])
	var total := 0
	for spec: Dictionary in specs:
		total += int(spec.get("count", 1))
	var i := 0
	for spec: Dictionary in specs:
		for k in int(spec.get("count", 1)):
			var w := int(spec.get("weight", 1))
			var p := DragPiece.create(str(spec.get("kind", "flour_scoop")), Vector2(44 if w == 1 else 54, 43), {"painting": _art.scoop, "plain": true})
			p.set_meta(&"weight", w)
			# Two even rows, including the largest older work set.
			var columns := maxi(1, ceili(total / 2.0))
			var across := mini(columns, total - (i / columns) * columns)
			var gap := minf(72, 384.0 / columns)
			p.home = _supply + Vector2((i % columns - (across - 1) * .5) * gap, (i / columns - .5) * 54.0) - p.size / 2.0
			i += 1
			p.position = p.home
			p.dropped.connect(_on_dropped)
			p.grabbed.connect(_on_grabbed)
			add_child(p)
			pieces.append(p)
	set_process(true)
	queue_redraw()


## Where a pan hangs, for side -1 (left) or 1 (right), with the beam at `angle`.
func _pan_center(side: float, angle: float) -> Vector2:
	return PIVOT + Vector2(side * ARM, 0).rotated(angle) + Vector2(0, HANG)


## What is in the pan, in small scoops.
func load_weight() -> int:
	var w := 0
	for p in pan.contents:
		w += int(p.get_meta(&"weight", 1))
	return w


func _target_angle() -> float:
	# Positive turns the beam clockwise: the right (scoop) side goes down.
	return clampf((load_weight() - _weight) * 0.11, -0.3, 0.3)


func _process(delta: float) -> void:
	super(delta)
	var goal := _target_angle()
	if absf(goal - _angle) < 0.001:
		return
	_angle = goal if reduced_motion else lerpf(_angle, goal, minf(delta * 5.0, 1.0))
	_art.beam.rotation = _angle
	_art.left.position = _pan_center(-1., _angle)
	_art.right.position = _pan_center(1., _angle)
	pan.set_center(_art.right.position)
	_layout()
	if _hinting:
		queue_redraw()


func reset_step() -> void:
	pan.contents.clear()
	for p in pieces:
		p.placed_in = null
		tween_to(p, p.home)
	prompt_changed.emit(tr(str(config.get("prompt", ""))))
	queue_redraw()


func show_hint() -> void:
	super.show_hint()
	_hinting = true
	queue_redraw()


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in == pan:
		pan.take(p)
		_layout()


func _on_dropped(p: DragPiece) -> void:
	if not pan.near(p.center(), snap_tolerance * 0.6):
		tween_to(p, p.home)
		return
	pan.put(p)
	AudioService.play("place")
	_hinting = false
	_layout()
	var n := load_weight()
	if n == _weight:
		for q in pieces:
			q.draggable = false
		say("all_good", "The beam is level. Both sides weigh the same!")
		AudioService.play("step")
		finish({"scoops": pan.contents.size()})
	elif n > _weight:
		observed.emit("overfilled", {"step": config.get("id", "")})
		say("heavy", "Now the scoop side is lower. It's too heavy. Take one out.")
	queue_redraw()


func _layout() -> void:
	var c := pan.center()
	var columns := 4 if pan.contents.size() > 9 else 3
	var spacing := 33. if pan.contents.size() > 12 else 44.
	for i in pan.contents.size():
		var row := i / columns
		var across := mini(columns, pan.contents.size() - row * columns)
		var at := c + Vector2((i % columns - (across - 1) * .5) * 54., -28. - row * spacing)
		pan.contents[i].set_center(at)


func _draw() -> void:
	if _hinting:
		draw_arc(pan.center() + Vector2.UP * 30, 117, 0, TAU, 44, Color("fff5af"), 7., true)
