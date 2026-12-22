extends "res://scripts/world/story_discovery.gd"
## One fig at a time. Moving the basket is optional. The fruit waits in
## the grass for as long as a child needs, and a full basket can be shared.

const Visitor := preload("res://scripts/world/discoveries/garden_bluebird.gd")
const SPOTS := {
	"zacchaeus": {
		"pos": Vector3(-9.2, 0, 2.7), "prompt": "Catch the figs", "icon": "tree",
		"action": "Shake the tree", "tap_size": 0.32,
		"lawn": Rect2(-1.35, 0.05, 2.7, 1.25),
		"focus": Vector3(0, 0.83, 0.14), "camera": Vector3(2.84, 12, 4), "radius": 0.92,
		"hint": "Walk from home to the orchard. Look up where a little ladder leans against a tree."
	},
}

const STEMS := [
	Vector3(-0.61, 1.38, 0.39), Vector3(-0.32, 1.18, 0.4),
	Vector3(-0.05, 1.43, 0.39), Vector3(0.24, 1.26, 0.39),
	Vector3(0.53, 1.46, 0.4)
]
const BASKET_Z := 0.69
const DROP_SECONDS := 1.75
const RIM := 0.27

var _crown: Node3D
var _basket: Node3D
var _figs: Array[Node3D] = []
var _gift: Node3D
var _dish: Node3D
var _guest: Visitor.Bluebird
var _tip: Label
var _caught: Array[int] = []
var _falling := -1
var _grounded := false
var _caught_at := -10.0
var _shared := false


func _group(at: Vector3, parent: Node3D = self) -> Node3D:
	var part := Node3D.new()
	part.position = at
	parent.add_child(part)
	return part


func _build() -> void:
	var roots := _group(Vector3.ZERO)
	MeshKit.cylinder(roots, 0.079, 0.137, 1.24, Vector3(0, 0.62, 0), "trunk")
	_crown = _group(Vector3.UP * 0.78)
	for side in [-1, 1]:
		MeshKit.cylinder(_crown, 0.047, 0.071, 0.68, Vector3(side * 0.219, 0.245, 0), "wood").rotation.z = -side * 0.84
	for i in 6:
		MeshKit.sphere(_crown, 0.34, Vector3(0.54 * cos(i * 1.19), 0.61 + 0.28 * sin(i * 1.19), 0), "leaf" if i % 2 else "leaf_light", Vector3(1.1, 0.84, 1.1))
	# Keep the feet behind the basket along the full length of its travel.
	var ladder := _group(Vector3(-0.45, 0, 0.30), roots)
	ladder.rotation.x = -0.21
	for side in [-1, 1]:
		MeshKit.cylinder(ladder, 0.027, 0.036, 1.19, Vector3(side * 0.17, 0.59, 0), "wood_light")
	for i in 5:
		MeshKit.box(ladder, Vector3(0.39, 0.044, 0.052), Vector3.UP * (0.16 + i * 0.22), "wood")
	StaticBatch.bake_accessories(roots, true)
	StaticBatch.bake_accessories(_crown, true)

	# The same actual fruits move from their stems into the basket.
	for i in STEMS.size():
		var fig := _group(STEMS[i])
		MeshKit.sphere(fig, 0.094, Vector3.ZERO, "cloth_purple", Vector3(1, 1.1, 1))
		MeshKit.sphere(fig, 0.06, Vector3(0, 0.078, 0), "cloth_purple")
		MeshKit.sphere(fig, 0.068, Vector3(0.035, 0.115, 0.012), "leaf_light", Vector3(1, 0.42, 0.6)).rotation.z = 0.4
		MeshKit.sphere(fig, 0.017, Vector3(-0.046, 0.033, 0.073), "bean_flower")
		StaticBatch.bake_accessories(fig)
		_figs.append(fig)
	_basket = _group(Vector3(0.48, 0, BASKET_Z))
	MeshKit.cylinder(_basket, 0.275, 0.175, 0.235, Vector3.UP * 0.12, "wood_light", 12)
	for i in 4:
		var r := 0.2 + 0.03 * i
		MeshKit.cylinder(_basket, r, r, 0.022, Vector3.UP * (0.041 + 0.065 * i), "bread", 12)
	MeshKit.cylinder(_basket, 0.263, 0.263, 0.013, Vector3.UP * 0.251, "wood_dark", 12)
	for i in 12:
		var angle := TAU * (i + 0.5) / 12
		var edge := Vector3(0.262 * sin(angle), 0.266, 0.262 * cos(angle))
		MeshKit.box(_basket, Vector3(0.149, 0.031, 0.036), edge, "wood_light").rotation.y = angle
	MeshKit.cylinder(_basket, 0.239, 0.21, 0.053, Vector3.UP * 0.118, "enamel_dark", 12)
	for side in [-1, 1]:
		MeshKit.sphere(_basket, 0.111, Vector3(side * 0.28, 0.2, 0), "bread", Vector3(0.79, 0.35, 0.44))
	StaticBatch.bake_accessories(_basket)
	_gift = _group(Vector3.ZERO)
	for side in [-1, 1]:
		MeshKit.sphere(_gift, 0.101, Vector3(side * 0.075, 0, 0), "cloth_red", Vector3(1, 0.63, 0.35)).rotation.z = side * 0.38
		MeshKit.box(_gift, Vector3(0.058, 0.127, 0.022), Vector3(side * 0.044, -0.052, 0), "cloth_red").rotation.z = side * 0.54
	MeshKit.sphere(_gift, 0.046, Vector3(0, 0, 0.02), "glass_gold")
	StaticBatch.bake_accessories(_gift)
	# When the basket is shared, a bluebird comes down for a taste.
	_dish = _group(Vector3(0.77, 0, 0.16))
	MeshKit.cylinder(_dish, 0.225, 0.156, 0.11, Vector3.UP * 0.066, "enamel", 12)
	MeshKit.cylinder(_dish, 0.23, 0.23, 0.023, Vector3.UP * 0.125, "glass_gold", 12)
	for i in 4:
		MeshKit.sphere(_dish, 0.08, Vector3(0.107 * cos(i * PI / 2), 0.16, 0.107 * sin(i * PI / 2)), "cloth_purple")
	StaticBatch.bake_accessories(_dish)
	_guest = Visitor.Bluebird.new()
	_guest.rotation.y = -2.88
	add_child(_guest)


func _watch() -> void:
	super()
	if not _playing() or _tip:
		return
	_tip = UiStyle.label("", "SmallLabel")
	_tip.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tip.add_theme_stylebox_override("normal", UiStyle.card(Color("fffae9ed"), 14))
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().call_group("main", "add_overlay", _tip)
	_hint()


func _hint() -> void:
	_tip.text = tr("Look by your garden beds in the morning.") if _shared else tr("Slide the basket or tap a falling fig.")
	_tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 16)
	_tip.visible = _shared or not reduced


func _forms_memory() -> bool:
	# It is the invitation to the table that brings a guest home.
	return _shared


func _leave() -> void:
	if _tip:
		_tip.queue_free()
		_tip = null
	super()


func _reset_play() -> void:
	_caught.clear()
	_falling = -1
	_grounded = false
	_caught_at = -10
	_basket.position.x = 0.48
	_shared = false


func _available() -> Array[int]:
	var picks: Array[int] = []
	for i in STEMS.size():
		if i not in _caught:
			picks.append(i)
	return picks


func _targets() -> Array[Vector3]:
	if _falling >= 0:
		return [_figs[_falling].position]
	if _caught.size() == STEMS.size():
		return [_basket.position + Vector3.UP * RIM]
	var picks: Array[Vector3] = []
	for i in _available():
		picks.append(_figs[i].position)
	return picks


func _play(index: int) -> void:
	if _caught.size() == STEMS.size():
		_caught.clear()
		# Set the empty basket aside so the visitor and dish stay in view.
		_basket.position.x = -0.22
		_shared = true
		if not WorldState.get_fact(SHARED_FIGS, false):
			WorldState.set_fact("kindness.figs_day", Days.current_day)
		_hint()
		_echo("birds_peck")
		_primary.text = tr(_view.action)
	elif _falling >= 0:
		# The same large control can catch a falling fig or lift a resting one.
		_basket.position.x = STEMS[_falling].x
		_collect()
	else:
		var picks := _available()
		_falling = picks[clampi(index, 0, picks.size() - 1)]
		_shared = false
		_hint()
		_echo("rustling_figs")
		_primary.text = tr("Catch the fig")


func _collect() -> void:
	_caught.append(_falling)
	_falling = -1
	_grounded = false
	_caught_at = _time
	_echo("count_gifts")
	_primary.text = tr("Share the figs") if _caught.size() == STEMS.size() else tr(_view.action)


func _tap(point: Vector2) -> bool:
	if super(point):
		return true
	if not _playing():
		return false
	var camera := world.rig.camera
	var lower := camera.unproject_position(to_global(Vector3(0, 0.86, BASKET_Z))).y
	if point.y >= lower:
		_drag(point)
		return true
	return false


func _drag(point: Vector2) -> void:
	# Move along the basket's own plane, so a finger and the rim line up
	# at any window aspect. Crossing a fallen fig also scoops it up.
	var camera := world.rig.camera
	var ray := camera.project_ray_normal(point)
	var from := to_local(camera.project_ray_origin(point))
	if absf(ray.z) < 0.001:
		return
	_basket.position.x = clampf(from.x + ray.x * (BASKET_Z - from.z) / ray.z, -0.92, 0.92)
	_animate(_time, true)


func _animate(t: float, watching: bool) -> void:
	var shake := sin(play_age * 20) * (1.0 - beat(0.64)) if _falling >= 0 else 0.0
	_crown.rotation.z = sin(t * 1.5) * 0.027 + 0.092 * shake
	var elapsed := t - _caught_at
	var bump := 0.0 if reduced or elapsed < 0 else sin(PI * clampf(elapsed / 0.33, 0, 1))
	_basket.position.y = 0.055 * bump
	if _falling >= 0:
		_drop_fig()
	if _tip:
		_tip.visible = _shared or (not reduced and _caught.is_empty() and not _grounded)
	_gift.visible = watching and _caught.size() == STEMS.size()
	_gift.position = _basket.position + Vector3(0, 0.19, 0.271)
	_guest.visible = _shared
	_dish.visible = _shared
	if _shared:
		var flight := 1.0 - beat(0.94)
		_guest.position = Vector3(1.18 + 0.44 * flight, 1.36 * flight * flight, 0.08)
		var spread := smoothstep(0, 0.42, flight)
		_guest.pose(t, spread, 0.56 * (1.0 - spread) * maxf(0, sin(t * 4.7)))
	for i in STEMS.size():
		var fig := _figs[i]
		var slot := _caught.find(i)
		if slot >= 0:
			var offset := Vector3(0, 0.415, 0) if slot == 4 else Vector3(0.103 * (1 if slot % 2 else -1), 0.286, 0.097 * (1 if slot > 1 else -1))
			fig.position = _basket.position + offset
			fig.rotation.z = (slot - 2) * 0.24
		elif i != _falling:
			fig.position = _crown.transform * (STEMS[i] - _crown.position)
			fig.rotation.z = 0.16 * sin(t * 1.5 + i)


func _drop_fig() -> void:
	var stem: Vector3 = STEMS[_falling]
	if reduced:
		_basket.position.x = stem.x
		_collect()
		return
	var p := clampf((play_age - 0.28) / DROP_SECONDS, 0, 1)
	var pos := stem.lerp(Vector3(stem.x, 0.098, BASKET_Z), p * p)
	pos.z = lerpf(stem.z, BASKET_Z, smoothstep(0, 0.48, p))
	var fig := _figs[_falling]
	fig.position = pos
	fig.rotation.z = 2.6 * p
	if pos.y <= RIM + 0.06 and absf(pos.x - _basket.position.x) <= 0.31:
		_collect()
	elif p >= 1 and not _grounded:
		_grounded = true
		_primary.text = tr("Pick it up")
