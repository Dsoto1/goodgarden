class_name Interactable
extends Area3D
## Something the child can approach and use: a letter, a garden bed, a person,
## a shelf. Keyboard/gamepad use the nearest one; mouse/touch can tap it
## directly and the avatar walks over first. Usable things a few steps away
## glow softly along their edges (an animal's outline, a soft light behind a
## person or a workbench), and the one in reach also shows a small picture of
## what a tap does (FocusBadge). Once something has been done today, it stops glowing
## until tomorrow, though it can still be used, so the HUD stays nearly empty.

signal triggered

## Verb phrase for the prompt, e.g. "Read the letter".
@export var prompt := "Look"
## Horizontal distance from which the child can use it.
@export var reach := 2.0
## A plaything among things to do: the grass round it belongs to them.
var leaves_room := false
## A bench, a chair, a tuft to sit on. Only a tap on the seat itself means it:
## one beside it, or on the ground there, is about walking on.
var is_seat := false
@export var enabled := true
## The prompt's picture (an Icon kind); "" picks one from the words.
var icon := ""
## Additional activity ids or facts this spot helps with. A workbench can
## serve several different letters, even when their words and pictures differ.
var guide_jobs: Array[String] = []
## WorldState conditions that must hold for this to be offered.
var conditions: Array = []
## Someone who can be given flowers (their name): while the child carries a
## bunch, tapping them gives it instead (see Gifts).
var gift_name := "":
	set(value):
		gift_name = value
		if not value.is_empty() and not has_node("NeighbourReaction"):
			var reaction := preload("res://scripts/world/neighbour_reaction.gd").new()
			reaction.name = "NeighbourReaction"
			add_child(reaction)
## What happens on use. Regions assign this when they build the object.
var action: Callable
## Optional point the camera frames during an activity started here.
var focus_point: Vector3
## Long objects like beds are reached from either aisle, never along the row.
var approach_axis := Vector3.ZERO

var _marker: Node3D
var _marker_height := 1.6
var _radius := 0.8
var _highlighted := false
var _nearby := false
var _touched := false
## The glow: overlay on an animal's own meshes, or a halo behind anything else.
var _glowing := false
var _bright := false # answering a finger (see answer)
## Untyped on purpose: an animal may be rebuilt (and its meshes freed)
## while it glows, and a freed object must never be cast to a type.
var _glow_meshes: Array = []
var _halo: MeshInstance3D
var _halo_size := Vector3.ONE
var _opening: Tween
## The thing this spot is for, when the child stands beside it (see
## round_thing): its middle, seen from the spot, and its width and height.
var _thing := Vector3.ZERO
var _thing_size := Vector2.ZERO
## A glow lying flat round something on a wall (see on_wall), shown instead
## of the soft light, which would stand on the floor by the child.
var own_glow: Node3D
var _wall_light: ShaderMaterial
var _wall_size := Vector2.ZERO
## Parts of it to tap, beside or instead of the thing itself (see tap_box), and
## an animal's body. Both are boxes in their own space.
var _parts: Array[AABB] = []
var _body := AABB()
## Each prompt and the day it was last used (see done_today). An animal says
## something else for a moment when it may come home (PetInvite), and must
## still remember its pat afterwards.
var _used := {}
var _starts_activity := -1 # -1 unknown, then 0 or 1
var _leaving := false
## Whether it glows a few steps away. A friend in hiding doesn't: the light
## would give the hiding place away, so it waits until the child is beside them.
var from_afar := true
## Whether the facts in guide_jobs say it is done for today. Animals clear
## this: petting one cow should not stop the others glowing.
var done_from_jobs := true
## At most this many meshes glow on one animal (biggest first).
const GLOW_MESHES_MAX := 6
const _GLOW_SHADER := preload("res://shaders/offer_glow.gdshader")
const _HALO_SHADER := preload("res://shaders/offer_halo.gdshader")
static var _glow_mats := {} # [pulse, whole, bright] -> ShaderMaterial
## How far the soft light reaches past the edges of a thing, in metres.
const HALO_REACH := 0.4
static var _halo_mats := {} # [pulse, behind furniture, bright] -> ShaderMaterial
static var _halo_quad: QuadMesh


static func create(parent: Node3D, pos: Vector3, prompt_text: String, on_use: Callable, radius := 0.8, marker_height := 1.6) -> Interactable:
	var it := Interactable.new()
	it.prompt = prompt_text
	it.action = on_use
	it.position = pos
	parent.add_child(it)
	it.set_shape(radius, marker_height)
	return it


func _ready() -> void:
	collision_layer = MeshKit.LAYER_INTERACTABLE
	collision_mask = 0
	monitoring = false
	monitorable = true
	Interaction.register(self)
	if focus_point == Vector3.ZERO:
		focus_point = global_position


func _enter_tree() -> void:
	_leaving = false


func _exit_tree() -> void:
	# Leaving the world: no glow may start now (unregistering clears the
	# focus, which would otherwise ask for one and add a halo mid-exit).
	_leaving = true
	Interaction.unregister(self)
	_set_glow(false)


func set_shape(radius: float, marker_height: float) -> void:
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = radius
	shape.shape = s
	shape.position.y = radius * 0.6
	add_child(shape)
	_marker_height = marker_height
	_radius = radius
	# Where the picture of what a tap does floats (FocusBadge).
	_marker = Node3D.new()
	_marker.name = "Marker"
	_marker.position.y = marker_height
	add_child(_marker)


## Keep the walking destination in the aisle while the tap volume
## follows the visible object. The empty floor stays available for walking.
func tap_box(center_in_parent: Vector3, size: Vector3) -> void:
	_parts.append(AABB(center_in_parent - position - size / 2.0, size))
	_solid(center_in_parent, size)


func _solid(center_in_parent: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = center_in_parent - position
	add_child(shape)


## For something hung on a wall, with the child standing on the floor before
## it: a soft gold edge round the thing itself, and the picture over it.
## `middle` is in the parent's space, `yaw` the way the wall faces (0 = +z).
func on_wall(middle: Vector3, size: Vector2, yaw := 0.0) -> void:
	const REACH := 0.22
	var quad := QuadMesh.new()
	quad.size = size + Vector2.ONE * REACH * 2.0
	_wall_light = ShaderMaterial.new()
	_wall_light.shader = preload("res://shaders/wall_glow.gdshader")
	_wall_light.set_shader_parameter("page", size / 2.0)
	_wall_light.set_shader_parameter("reach", REACH)
	var glow := MeshInstance3D.new()
	glow.name = "WallGlow"
	glow.mesh = quad
	glow.material_override = _wall_light
	glow.position = middle - position + Vector3(0, 0, 0.012).rotated(Vector3.UP, yaw)
	glow.rotation.y = yaw
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.visible = false
	glow.add_to_group(DrawAhead.GROUP)
	add_child(glow)
	own_glow = glow
	_wall_size = size
	_marker.position = middle - position + Vector3(0, size.y / 2.0 + 0.05, 0)


## For a thing the child stands beside (a table, a basket, a tree): the soft
## light shows round the thing itself rather than over the spot to stand on,
## the picture floats over it, clear of a child in front of it, and a tap on
## it counts: the ground behind a bird feeder's roof is metres away.
## `middle` is in the parent's space. Not `tappable`: where friends sit round
## it, so a tap meant for one of them isn't caught by the table.
func round_thing(middle: Vector3, size: Vector2, tappable := true) -> void:
	_thing = middle - position
	_thing_size = size
	_marker.position = Vector3(_thing.x, maxf(_thing.y + size.y / 2.0 + 0.2, 1.05), _thing.z)
	if tappable:
		_solid(middle, Vector3(size.x + 0.2, size.y + 0.2, 0.3))


## What the prompt button says now ("Give the flowers" while carrying some).
func shown_prompt() -> String:
	if not gift_name.is_empty() and Gifts.count() > 0:
		return Gifts.PROMPT
	return prompt


func is_available() -> bool:
	return enabled and is_visible_in_tree() and WorldState.matches(conditions) and not used_today()


## A WorldState fact for things that are only worth doing once a day (a
## friend's hello): once used, it isn't offered again until tomorrow, so the
## same line doesn't pop up every time the child walks by. Giving flowers
## to that friend still works.
var once_a_day := ""


func used_today() -> bool:
	if once_a_day.is_empty() or (not gift_name.is_empty() and Gifts.count() > 0):
		return false
	return int(WorldState.get_fact(once_a_day, 0)) == Days.current_day


## Done for today: used already (a hello, the grain scattered, the picnic
## joined), or its job's fact or activity was finished today. A friend whose
## hands are still empty of flowers is not done while the child carries some.
## Done things can still be used (petting again is fine); they just stop
## glowing and lose their picture until tomorrow.
func done_today() -> bool:
	var today := Days.current_day
	if not gift_name.is_empty() and Gifts.count() > 0:
		return Gifts.received(gift_name) > 0
	return used_today() or int(_used.get(prompt, -1)) == today or _job_done(today)


## Remembers it was used today (a tap does this; so does opening a garden
## again later the same day).
func mark_used() -> void:
	_used[prompt] = Days.current_day


func _job_done(today: int) -> bool:
	if not done_from_jobs:
		return false
	var activity := str(get_meta(&"activity", ""))
	if not activity.is_empty() and _key_done(activity, today):
		return true
	return guide_jobs.any(func(key: String) -> bool: return _key_done(key, today))


## The job here is finished for today (the hens are fed), so the big button
## at the bottom of the screen rests as well: nothing asks the child to do it
## twice. A tap on the thing itself still works. Petting, sitting down again
## and people to talk to keep their button.
func finished_today() -> bool:
	return gift_name.is_empty() and _job_done(Days.current_day) and not is_offered()


static func _key_done(key: String, today: int) -> bool:
	var fact := "activity.%s.last_day" % key
	if not WorldState.has_fact(fact):
		if not key.ends_with("_day"):
			return false
		fact = key
	var v: Variant = WorldState.get_fact(fact)
	return (v is int or v is float) and int(v) == today


## Worth pointing out now: usable, and either not done today or the next
## step of today's letter (a friend already greeted may still have a job).
func is_offered() -> bool:
	return is_available() and (not done_today() or is_next())


## What today's letter asks for next.
func is_next() -> bool:
	var frame := Engine.get_process_frames()
	if frame != _step_frame:
		_step_frame = frame
		_step = TodaysWork.next_in(TodaysWork.today())
	return not _step.is_empty() and TodaysWork.is_step(self, _step)


## Today's next job, worked out once a frame however many things ask.
static var _step := {}
static var _step_frame := -1


func trigger() -> void:
	if not once_a_day.is_empty():
		WorldState.set_fact(once_a_day, Days.current_day)
	# Activities count as done when finished (ActivityRunner), not when a
	# child opens one and goes back.
	if not _opens_activity():
		mark_used()
	triggered.emit()
	if action.is_valid():
		action.call()
	_show_marker()


func _opens_activity() -> bool:
	if _starts_activity < 0:
		_starts_activity = 1 if has_meta(&"activity") else 0
		for key in guide_jobs:
			if Content.get_activity(key) != null:
				_starts_activity = 1
	return _starts_activity == 1


func set_highlighted(on: bool) -> void:
	_highlighted = on
	_show_marker()


## Something usable a few steps away glows softly, so the child can see
## from afar what there is to do (Interaction.update_focus).
func set_nearby(on: bool) -> void:
	_nearby = on
	_show_marker()


## The child's finger is on it, or the child is on the way: it lights up at
## once and brighter, whether or not it is done for today.
func answer(on: bool) -> void:
	if on != _touched:
		_touched = on
		_show_marker()


func has_marker() -> bool:
	return _marker != null


## Glowing now (nearby or in reach, and on offer today).
func is_marked() -> bool:
	return _glowing


## Where the picture of what a tap does floats, in world space.
func marker_position() -> Vector3:
	return _marker.global_position if _marker else global_position + Vector3.UP * _marker_height


func _show_marker() -> void:
	if _marker == null:
		return
	_set_glow((_touched or (_highlighted or _nearby) and is_offered()) and not _leaving and is_inside_tree())
	if _glowing and _touched != _bright:
		_bright = _touched
		_brighten()


## An animal glows along its own outline; a person or anything else gets a
## soft light behind it.
func _set_glow(on: bool) -> void:
	if on == _glowing:
		return
	_glowing = on
	_bright = false
	if is_instance_valid(own_glow):
		own_glow.visible = on
		_wall_light.set_shader_parameter("pulse", 0.0 if Settings.get_value("reduced_motion") else 1.0)
		_wall_light.set_shader_parameter("strength", 0.6)
		return
	if not on:
		for v: Variant in _glow_meshes:
			if not is_instance_valid(v):
				continue
			var mi := v as GeometryInstance3D
			var refs := int(mi.get_meta(&"glow_refs", 1)) - 1
			if refs > 0:
				mi.set_meta(&"glow_refs", refs)
			else:
				mi.remove_meta(&"glow_refs")
				mi.material_overlay = null
		_glow_meshes.clear()
		if is_instance_valid(_halo):
			_halo.visible = false
		return
	var pulse: bool = not Settings.get_value("reduced_motion")
	var body := _animal()
	if body:
		var found: Array = []
		for mi: GeometryInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if mi.is_visible_in_tree() and not is_ancestor_of(mi) and (mi.material_overlay == null or mi.has_meta(&"glow_refs")):
				var box := mi.get_aabb().size * mi.global_basis.get_scale()
				found.append([box.x * box.y + box.y * box.z + box.x * box.z, mi])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for pair: Array in found.slice(0, GLOW_MESHES_MAX):
			var mi: GeometryInstance3D = pair[1]
			mi.set_meta(&"glow_refs", int(mi.get_meta(&"glow_refs", 0)) + 1)
			mi.material_overlay = _glow_material(pulse, Style.stays_whole(mi), false)
			_glow_meshes.append(mi)
		if not _glow_meshes.is_empty():
			return
	_light_behind()


func _light_behind() -> void:
	if not is_instance_valid(_halo):
		# One shared square; the node's scale sizes the glow (see the shader).
		if _halo_quad == null:
			_halo_quad = QuadMesh.new()
		_halo = MeshInstance3D.new()
		_halo.name = "Glow"
		_halo.mesh = _halo_quad
		var body := _animal()
		if body:
			var size := _body_box(body).size * body.global_basis.get_scale()
			_halo.scale = Vector3((size.x + size.z) / 2.0 + 0.8, size.y + 0.6, size.y * 0.55)
		elif _thing_size == Vector2.ZERO: # a person, or something right here
			var tall := clampf(_marker_height - 0.35, 0.4, 2.0)
			_halo.scale = Vector3(maxf(_radius * 2.2, tall * 0.9) + 0.4, tall + 0.45, tall / 2.0 + 0.225)
		else:
			_halo.position = Vector3(_thing.x, 0, _thing.z)
			_halo.scale = Vector3(_thing_size.x + HALO_REACH * 2.0, _thing_size.y + HALO_REACH * 2.0, maxf(_thing.y, 0.05))
		_halo_size = _halo.scale
		_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_halo.extra_cull_margin = 2.0
		add_child(_halo)
	_halo.material_override = _halo_material(not _bright and not Settings.get_value("reduced_motion"), _thing_size != Vector2.ZERO, _bright)
	_halo.visible = true


## The light answers a finger: stronger and steady, and behind an animal as
## well, opening a little. Back to its quiet self afterwards.
func _brighten() -> void:
	var calm: bool = Settings.get_value("reduced_motion")
	if is_instance_valid(own_glow):
		_wall_light.set_shader_parameter("pulse", 0.0 if _bright or calm else 1.0)
		_wall_light.set_shader_parameter("strength", 1.15 if _bright else 0.6)
		return
	for v: Variant in _glow_meshes:
		if is_instance_valid(v):
			(v as GeometryInstance3D).material_overlay = _glow_material(not _bright and not calm, Style.stays_whole(v), _bright)
	if _bright or _glow_meshes.is_empty():
		_light_behind()
	elif is_instance_valid(_halo):
		_halo.visible = false
	if _bright and not calm:
		if _opening:
			_opening.kill()
		_opening = create_tween().set_trans(Tween.TRANS_SINE)
		_opening.tween_property(_halo, "scale", _halo_size * Vector3(1.2, 1.12, 1.0), 0.12).set_ease(Tween.EASE_OUT)
		_opening.tween_property(_halo, "scale", _halo_size, 0.3)


## The animal this belongs to (null for people and scenery). An animal is a
## few hundred triangles, so drawing it once more for its outline is cheap. A
## person is some fifteen thousand, so people get the light behind them, as
## scenery does: two triangles.
func _animal() -> Node3D:
	var w := get_parent() as Wanderer
	if w and w.model and not (w.model is CharacterModel):
		return w.model
	return null


## The outline of light, for DrawAhead.
static func glow_sample() -> MeshInstance3D:
	var sample := MeshInstance3D.new()
	sample.mesh = BoxMesh.new()
	sample.material_override = _glow_material(true, false, false)
	return sample


static func halo_sample() -> MeshInstance3D:
	var sample := MeshInstance3D.new()
	sample.mesh = QuadMesh.new()
	sample.material_override = _halo_material(true, false, false)
	return sample


static func _glow_material(pulse: bool, whole: bool, bright: bool) -> ShaderMaterial:
	var key := [pulse, whole, bright]
	if not _glow_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _GLOW_SHADER
		m.set_shader_parameter("pulse", 1.0 if pulse else 0.0)
		m.set_shader_parameter("stays_whole", whole)
		if bright:
			m.set_shader_parameter("strength", 1.15)
			m.set_shader_parameter("edge", 0.85)
		_glow_mats[key] = m
	return _glow_mats[key]


## Behind a piece of furniture the light stands a little further back, or
## it would lie across the table top, and it is a little stronger: from above,
## the thing itself hides most of it.
static func _halo_material(pulse: bool, behind: bool, bright: bool) -> ShaderMaterial:
	var key := [pulse, behind, bright]
	if not _halo_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _HALO_SHADER
		m.set_shader_parameter("pulse", 1.0 if pulse else 0.0)
		if behind:
			m.set_shader_parameter("push", 0.3)
			m.set_shader_parameter("reach", HALO_REACH)
			m.set_shader_parameter("glow_color", Color(1.0, 0.92, 0.66))
			m.set_shader_parameter("edge_color", Color(1.0, 0.8, 0.38))
			m.set_shader_parameter("strength", 0.85)
			m.set_shader_parameter("falloff", 1.2)
		if bright:
			m.set_shader_parameter("strength", 1.2)
			m.set_shader_parameter("falloff", 1.2)
		_halo_mats[key] = m
	return _halo_mats[key]


## The middle of what one sees of it, in world space.
func middle() -> Vector3:
	if is_instance_valid(own_glow):
		return own_glow.global_position
	if _thing_size != Vector2.ZERO:
		return to_global(_thing)
	return global_position + Vector3.UP * _tall() / 2.0


## How tall a person or anything else right here looks. The marker floats
## over their head, but halfway up a door.
func _tall() -> float:
	return 2.1 if is_door() else clampf(_marker_height - 0.35, 0.4, 2.0)


## Where one sees it on the screen, a patch for each of its parts: what a
## finger can aim at (Interaction.near_tap).
func patches(camera: Camera3D) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if is_instance_valid(own_glow):
		var half := _wall_size / 2.0
		_patch(found, camera, own_glow.global_transform * AABB(Vector3(-half.x, -half.y, 0), Vector3(_wall_size.x, _wall_size.y, 0.0)))
	elif _thing_size != Vector2.ZERO:
		_upright(found, camera, _thing_size)
	for part in _parts:
		_patch(found, camera, global_transform * part)
	if own_glow == null and _thing_size == Vector2.ZERO and _parts.is_empty():
		var body := _animal()
		if body:
			_patch(found, camera, body.global_transform * _body_box(body))
		else: # a person, or something right here
			_upright(found, camera, Vector2(_radius * 1.3, _tall()))
	if _highlighted and _glowing and not camera.is_position_behind(marker_position()): # the picture over it
		var picture := camera.unproject_position(marker_position() + Vector3.UP * FocusBadge.RISE)
		found.append(Rect2(picture, Vector2.ZERO).grow(FocusBadge.EDGE * UiStyle.text_scale() / 2.0))
	return found


static func _patch(found: Array[Rect2], camera: Camera3D, box: AABB) -> void:
	var corners := PackedVector3Array()
	for k in 8:
		corners.append(box.get_endpoint(k))
	_around(found, camera, corners)


## Something that looks the same from every side.
func _upright(found: Array[Rect2], camera: Camera3D, size: Vector2) -> void:
	var at := middle()
	var side := camera.global_basis.x * size.x / 2.0
	var up := Vector3.UP * size.y / 2.0
	_around(found, camera, [at - side - up, at + side - up, at - side + up, at + side + up])


static func _around(found: Array[Rect2], camera: Camera3D, corners: PackedVector3Array) -> void:
	var patch := Rect2()
	for k in corners.size():
		if camera.is_position_behind(corners[k]):
			return
		var p := camera.unproject_position(corners[k])
		patch = Rect2(p, Vector2.ZERO) if k == 0 else patch.expand(p)
	found.append(patch)


## An animal's body in its own space, worked out once.
func _body_box(body: Node3D) -> AABB:
	if _body.size == Vector3.ZERO:
		var back := body.global_transform.affine_inverse()
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh and mi.is_visible_in_tree() and not is_ancestor_of(mi):
				var part := back * mi.global_transform * mi.get_aabb()
				# A mesh that hangs on bones may lie anywhere: its bones tell.
				var bones := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
				if bones and bones.get_bone_count() > 0:
					var to := back * bones.global_transform
					part = AABB(to * bones.get_bone_global_pose(0).origin, Vector3.ZERO)
					for k in bones.get_bone_count():
						part = part.expand(to * bones.get_bone_global_pose(k).origin)
					part = part.grow(0.08)
				_body = part if _body.size == Vector3.ZERO else _body.merge(part)
	return _body


## Doors need a tap on the door itself (see Interaction.near_tap), so that
## walking past never goes in by surprise. A tap near the way back out of a
## room, or near the ship's plank, is enough.
func is_door() -> bool:
	return prompt.begins_with("Go in")


## Where the avatar should stand to use this, approaching from `from`.
func approach_point(from: Vector3) -> Vector3:
	if not approach_axis.is_zero_approx():
		var side := 1.0 if (from - global_position).dot(approach_axis) >= 0.0 else -1.0
		return global_position + approach_axis * side * reach * 0.7
	var to := from - global_position
	to.y = 0.0
	if to.length() < 0.01:
		to = Vector3(0, 0, 1)
	return global_position + to.normalized() * minf(reach * 0.7, to.length())

