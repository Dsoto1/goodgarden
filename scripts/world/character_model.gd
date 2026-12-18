class_name CharacterModel
extends Node3D
## Storybook person: the custom protagonist and NPC style called for by
## ART_DIRECTION (big friendly heads, readable faces, simple clothes). The body
## is one smooth skinned mesh (BodyMesh) on a small skeleton, so limbs bend at
## blended joints; the head, hair, hats and accessories ride on bones.
## Animation is procedural. Faces -Z.
##
## A "look" is plain data (see content/world/characters.json):
##   skin, hair, hair_style (short|tousled|curly|bun|braid|long|bald|cropped),
##   beard (color), eyes (iris colour), shirt, sleeves (long|short), pants,
##   skirt, apron, vest, belt, collar, shoes, hat (straw|cap|scarf|hood),
##   hat_color, hat_band, backpack, carry (basket), height (1.0 = adult),
##   head_scale, build (width), age (child|adult|elder), freckles, glasses
##
## Expressions are named moods (see MOODS); dialogue lines may set one.

const MOODS := {
	"smile": {"curve": 1.0, "open": 0.0, "lift": 0.0, "tilt": 0.0, "squint": 0.0, "narrow": 0.0},
	"joy": {"curve": 1.6, "open": 0.35, "lift": 0.01, "tilt": 0.0, "squint": 0.45, "narrow": 0.0},
	"gentle": {"curve": 0.6, "open": 0.0, "lift": 0.004, "tilt": 0.12, "squint": 0.2, "narrow": 0.1},
	"concern": {"curve": -0.6, "open": 0.0, "lift": 0.006, "tilt": 0.35, "squint": 0.0, "narrow": 0.15},
	"wonder": {"curve": 0.2, "open": 0.7, "lift": 0.018, "tilt": 0.0, "squint": 0.0, "narrow": 0.45},
	"thinking": {"curve": 0.2, "open": 0.0, "lift": 0.004, "tilt": -0.2, "squint": 0.15, "narrow": 0.3},
}

const B := BodyMesh.Bone
const Props := preload("res://scripts/world/character_props.gd")
## Sitting and holding poses (radians).
const SIT_THIGH := 1.45
const SIT_KNEE := -1.45
const HOLD_ARM := 0.75

var _skeleton: Skeleton3D
var _head: Node3D
var _chest: Node3D
var _build := 1.0
var _face_ink: ShaderMaterial
var _flowers := false
var _conversation_turn := 0.0
## Current and target expression: mouth curve and openness, brow lift and
## tilt (inner ends up = concern), and a happy squint.
var _expr := {"curve": 1.0, "open": 0.0, "lift": 0.0, "tilt": 0.0, "squint": 0.0, "narrow": 0.0}
var _expr_target := _expr.duplicate()
var _phase := 0.0
var _time := 0.0
var _blink := 2.0
var _talk := 0.0
var _gesture := 0.0
var _look_target: Variant = null # Vector3 in world space, or null
var _glance_point: Vector3
var _glance_left := 0.0
var _carrying := false
var _head_yaw := 0.0
var _height := 1.0
var _seat := 0.0 # hip height above the feet while sitting, in metres; 0 = standing
var _held: Node3D
var _r_hand: Node3D
var _head_pitch := 0.0


func build(look: Dictionary) -> CharacterModel:
	var h: float = look.get("height", 1.0)
	var w: float = look.get("build", 1.0)
	var child := h < 0.92 or look.has("gender")
	var body := Node3D.new()
	body.scale = Vector3.ONE * h
	_height = h
	add_child(body)
	var skin: String = look.get("skin", "skin_1")

	# One smooth skinned body (see BodyMesh); clothes are colour regions on it.
	_skeleton = BodyMesh.make_skeleton(w)
	body.add_child(_skeleton)
	var mesh := MeshInstance3D.new()
	mesh.name = "Body"
	mesh.mesh = BodyMesh.build(look, w)
	mesh.material_override = Style.material("solid", {"use_vertex_color": true, "wrap": 0.45, "rim_strength": 0.1, "snow_cover": 0.0})
	_skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	mesh.skin = _skeleton.create_skin_from_rest_transforms()

	_chest = _attach("chest")
	_build = w
	preload("res://scripts/world/character_clothes.gd").dress(look, _chest)
	if look.has("backpack"):
		Props.backpack(_chest, look["backpack"])
	_r_hand = _attach("r_hand")
	if look.get("carry", "") == "basket":
		_carrying = true
		Props.basket(_r_hand)

	# Head: big and friendly (bigger still for children), riding the head bone.
	_head = Node3D.new()
	_head.position.y = -0.02
	_head.scale = Vector3.ONE * float(look.get("head_scale", 1.25 if child else 1.05))
	_attach("head").add_child(_head)
	for side: float in [-1.0, 1.0]:
		MeshKit.sphere(_head, 0.041, Vector3(side * 0.163, 0.104, 0.0), skin, Vector3(0.68, 1.0, 0.88))
		MeshKit.sphere(_head, 0.023, Vector3(side * 0.175, 0.104, -0.021), skin, Vector3(0.45, 1.0, 0.51)).material_override = Style.flat(Palette.color(skin).darkened(0.16))
	var nose := MeshKit.sphere(_head, 0.021, Vector3(0, 0.084, -0.162), skin, Vector3(1.10, 0.81, 1.0), 14, 8)
	nose.material_override = Style.flat(Palette.color(skin).lerp(Color("ce714c"), 0.25), {"wrap": 0.4, "rim_strength": 0.08})
	if look.get("glasses", false):
		_glasses()
	preload("res://scripts/world/character_hair.gd").style(_head, look)
	Props.hat(_head, look)
	_blink = randf_range(1.0, 4.0)
	for part: Node3D in [_head, _chest, _r_hand]:
		StaticBatch.bake_accessories(part)
	# The skull has its own animated shader. Keep it out of the static
	# batches and shared material cache so everyone can smile independently.
	_face(look, skin, child)
	# Far off, a whole person is a few pixels: on tablets, skip drawing them there.
	var far: float = Quality.value("character_range")
	if far > 0.0:
		for g in find_children("*", "GeometryInstance3D", true, false):
			var gi := g as GeometryInstance3D
			if gi.visibility_range_end == 0.0:
				gi.visibility_range_end = far
				gi.visibility_range_end_margin = 2.0
	return self


## A node that follows one bone of the skeleton.
func _attach(bone: String) -> Node3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	_skeleton.add_child(att)
	return att


## Round enamel frames with a brass bridge. The slight wrap follows the
## cheeks and leaves the eyes clear when the child turns to a neighbour.
func _glasses() -> void:
	var frame := TorusMesh.new()
	frame.inner_radius = 0.051
	frame.outer_radius = 0.061
	frame.rings = 36
	frame.ring_segments = 8
	MeshKit.capsule(_head, 0.0048, 0.031, Vector3(0, 0.138, -0.181), "gold", Vector3(0, 0, PI / 2.0))
	for s: float in [-1.0, 1.0]:
		var ring := MeshInstance3D.new()
		ring.mesh = frame
		ring.material_override = Palette.mat("enamel_dark")
		ring.position = Vector3(s * 0.066, 0.134, -0.168)
		ring.rotation = Vector3(PI / 2.0, -s * 0.23, 0)
		ring.scale.z = 0.92
		_head.add_child(ring)
		# A tiny glint on the sunward edge of both rims.
		MeshKit.sphere(ring, 0.003, Vector3(0.028, -0.0045, -0.0485), "glass_blue", Vector3(2.6, 0.49, 0.77)).rotation.y = -PI / 6.0
		var hinge := Vector3(s * 0.124, 0.144, -0.154)
		var ear := Vector3(s * 0.177, 0.136, 0.006)
		var arm := MeshKit.capsule(_head, 0.0055, hinge.distance_to(ear) + 0.01, hinge.lerp(ear, 0.5), "enamel_dark")
		arm.quaternion = Quaternion(Vector3.UP, (ear - hinge).normalized())
		MeshKit.sphere(_head, 0.009, hinge, "enamel_dark", Vector3(1.17, 1.0, 1.0))
		MeshKit.sphere(_head, 0.0053, hinge + Vector3.FORWARD * 0.007, "glass_gold")


func _face(look: Dictionary, skin: String, child: bool) -> void:
	var skull := MeshKit.sphere(_head, 0.17, Vector3(0, 0.12, 0), skin, Vector3(1, 1.06, 0.98), 32 if child else 24, 18 if child else 14)
	skull.name = "Skull"
	var brows := Palette.color(look.get("brows", look.get("hair", "hair_brown")))
	_face_ink = Style.material("face", {
		"albedo_color": Palette.color(skin), "wrap": 0.4, "rim_strength": 0.08,
		"iris": Palette.color(look.get("eyes", "iris_brown")),
		"brow": brows.lerp(Color("43241e"), 0.42), "child": child,
		"lash_sweep": look.get("gender", "") == "girl",
		"freckles": look.get("freckles", false), "glasses": look.get("glasses", false),
		"bearded": look.has("beard"), "face_range": Quality.value("face_range"),
	})
	skull.material_override = _face_ink


func eye_height() -> float:
	return (1.42 + 0.133 * _head.scale.y) * _height + (_seat - 0.8 * _height if _seat > 0 else 0.0)


## Low on the apron, clear of the collar and any flowers on the other side.
func wear_cutting(pin: Node3D) -> void:
	_chest.add_child(pin)
	pin.position = Vector3(0.105 * _build, -0.13, -0.187 * _build)
	pin.rotation = Vector3(0.1, PI, 0.15)
	pin.scale = Vector3.ONE * 0.52


func hold_gift(n: int) -> void:
	var old := _chest.get_node_or_null("GiftFlowers")
	if old:
		old.free()
	if n > 0:
		var pin := Node3D.new()
		pin.name = "GiftFlowers"
		_chest.add_child(pin)
		pin.position = Vector3(-0.105 * _build, 0.014, -0.158 * _build)
		Props.flowers(pin, n, true)


## The same blooms leave the child's hand and settle into the recipient's
## buttonhole. The pin owns the tween so another gift can safely replace it.
func receive_from(giver: CharacterModel) -> void:
	var pin := _chest.get_node_or_null("GiftFlowers") as Node3D
	if not pin or Settings.get_value("reduced_motion"):
		return
	var origin := giver._r_hand.global_position + Vector3.UP * 0.1
	var buttonhole := pin.position
	pin.global_position = origin
	pin.create_tween().tween_method(func(t: float) -> void:
		var arc := 4.0 * t * (1.0 - t)
		pin.position = _chest.to_local(origin + Vector3.UP * arc * 0.27).lerp(buttonhole, t)
		pin.scale = Vector3.ONE * (1.0 + arc * 0.36)
	, 0.0, 1.0, 0.43).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func hold_flowers(n: int) -> void:
	var old := _r_hand.get_node_or_null("Flowers")
	if old:
		old.free()
	_flowers = n > 0
	if _flowers:
		var bunch := Node3D.new()
		bunch.name = "Flowers"
		_r_hand.add_child(bunch)
		Props.flowers(bunch, n, false)


## Sits down with the hips `seat_height` metres above the feet (e.g. on a
## crate), or stands up again with 0.
func sit(seat_height: float) -> void:
	_seat = seat_height


## Holds `item` in the right hand, pointing forward (null puts it away). The
## item keeps its own orientation relative to the body, so a long thing such
## as a rod stays steady while the hand moves it.
func hold(item: Node3D) -> void:
	if _held and is_instance_valid(_held):
		_held.queue_free()
	_held = item
	if item:
		item.top_level = true
		add_child(item)


## Turns the head toward a world point (e.g. the child during conversation).
func look_at_point(point: Variant) -> void:
	_look_target = point


## Notice a nearby sound without changing course or delaying a conversation.
func glance_at(point: Vector3, seconds: float) -> void:
	_glance_point = point
	_glance_left = seconds


## Turn the shoulders slightly towards the open side of a conversation
## while still looking across at the other person.
func conversation_turn(angle: float) -> void:
	_conversation_turn = angle


## 0..1 how much the character is speaking; drives mouth and hands.
func set_talking(amount: float) -> void:
	_talk = amount


## Sets the facial expression by mood name (see MOODS); eases into it.
func set_expression(mood: String) -> void:
	_expr_target = MOODS.get(mood, MOODS["smile"]).duplicate()


## Raises the near arm in a small greeting or explaining gesture (0..1).
func gesture(amount: float) -> void:
	_gesture = clampf(amount, 0.0, 1.0)


## Call every frame with the current ground speed (m/s). Drives the skeleton.
func animate(delta: float, speed: float, reduced_motion := false) -> void:
	_time += delta
	var walk := clampf(speed / 2.6, 0.0, 1.0)
	if walk > 0.05:
		_phase += delta * (5.0 + speed * 2.2)
	var s := sin(_phase)
	# Legs swing from the hip; the knee bends back on the forward swing.
	for i in 2:
		var dir := 1.0 if i == 0 else -1.0
		var thigh := B.L_THIGH if i == 0 else B.R_THIGH
		_pose(thigh, Vector3(s * 0.55 * walk * dir, 0, 0))
		_pose(thigh + 1, Vector3(-maxf(0.0, -s * dir) * 0.9 * walk - 0.04, 0, 0))
		_pose(thigh + 2, Vector3(maxf(0.0, s * dir) * 0.3 * walk, 0, 0))
	if _seat > 0.0:
		for thigh: int in [B.L_THIGH, B.R_THIGH]:
			var splay := -0.12 if thigh == B.L_THIGH else 0.12
			_pose(thigh, Vector3(SIT_THIGH, 0, splay))
			_pose(thigh + 1, Vector3(SIT_KNEE, 0, 0))
			_pose(thigh + 2, Vector3(0.1, 0, 0))
	# Arms swing opposite the legs with soft elbows; the right arm may gesture or carry.
	for i in 2:
		var dir := -1.0 if i == 0 else 1.0
		var arm := B.L_ARM if i == 0 else B.R_ARM
		var out := -0.1 if i == 0 else 0.1
		var swing := s * 0.45 * walk * dir
		var arm_x := swing
		var elbow := 0.15 + 0.25 * walk
		var wave_arm := 0 if _carrying or _held or _flowers else 1
		if i == wave_arm and _gesture > 0.01 and not reduced_motion:
			arm_x = lerpf(swing, 0.83, _gesture)
			elbow = lerpf(elbow, 1.44, _gesture)
			out *= 1.0 + 3.6 * _gesture
		elif i == 1 and _held:
			arm_x = HOLD_ARM
			elbow = 0.7
		elif i == 1 and (_carrying or _flowers):
			arm_x = 0.17 + swing * 0.2
			elbow = 0.59 if _flowers else 0.29
			out = 0.20
		_pose(arm, Vector3(arm_x, 0, out))
		_pose(arm + 1, Vector3(elbow, 0, 0))
		# Keep the basket level and tilt the bouquet towards its recipient.
		if i == 1 and (_carrying or _flowers):
			_pose(B.R_HAND, Vector3(-arm_x - elbow - (0.34 if _flowers else 0.0), 0, -out))
		elif i == 1:
			_pose(B.R_HAND, Vector3.ZERO)
	var motion := 0.0 if reduced_motion else 1.0
	var breath := sin(_time * 1.8) * motion
	var bob := absf(s) * 0.025 * walk * motion + breath * 0.005
	_pose(B.SPINE, Vector3(-0.055 * walk, s * 0.095 * walk, -0.032 * cos(_phase) * walk) * motion)
	_pose(B.CHEST, Vector3(breath * 0.013, _conversation_turn * 0.45, 0))
	var hip_y := 0.8 + bob if _seat <= 0.0 else _seat / _height
	_skeleton.set_bone_pose_position(B.HIPS, Vector3(0, hip_y, 0))
	if _held:
		_held.global_transform = Transform3D(global_transform.basis * Basis.from_euler(Vector3(0.38, 0, 0)), _r_hand.global_position)
	# Head: gentle idle look-around, or toward a target.
	var yaw := sin(_time * 0.55) * 0.2 * (1.0 - walk) * motion
	var pitch := 0.0
	var target: Variant = _look_target
	if _glance_left > 0.0:
		_glance_left -= delta
		if not reduced_motion and _talk == 0.0 and GameState.is_exploring():
			target = _glance_point
		else:
			_glance_left = 0.0
	if target != null:
		var to: Vector3 = (target as Vector3) - (global_position + Vector3.UP * eye_height())
		var local := global_transform.basis.inverse() * to
		yaw = clampf(atan2(-local.x, -local.z), -0.9, 0.9)
		pitch = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.4, 0.4)
	yaw += _conversation_turn * 0.55
	pitch += (walk * 0.07 + sin(_time * 6.0) * _talk * 0.035) * motion
	_head_yaw = lerp_angle(_head_yaw, yaw, minf(delta * 4.0, 1.0))
	_head_pitch = lerpf(_head_pitch, pitch, minf(delta * 4.0, 1.0))
	_pose(B.NECK, Vector3(_head_pitch * 0.4, _head_yaw * 0.4, 0))
	var tilt := (float(_expr["tilt"]) * 0.32 + 0.035 * breath) * motion
	_pose(B.HEAD, Vector3(_head_pitch * 0.6, _head_yaw * 0.6, tilt))
	_blink -= delta
	var blink := 0.0 if reduced_motion else 1.0 - smoothstep(0.032, 0.102, absf(_blink))
	if _blink < -0.11:
		_blink = randf_range(2.0, 5.0)
	for k: String in _expr:
		_expr[k] = lerpf(float(_expr[k]), float(_expr_target[k]), minf(delta * 7.0, 1.0))
	var speech := _talk * (0.42 + 0.32 * sin(_time * 15.0) + 0.18 * sin(_time * 23.0)) * motion
	var opening := maxf(speech, float(_expr["open"]))
	_face_ink.set_shader_parameter("mood", Vector4(_expr["curve"], opening, _expr["lift"] * 1000.0, _expr["tilt"]))
	var glance := clampf((_head_yaw - yaw) * 10.0 + _conversation_turn * 7.0, -6.0, 6.0)
	_face_ink.set_shader_parameter("eyes", Vector4(_expr["squint"], _expr["narrow"], blink, glance))


func _pose(bone: int, euler: Vector3) -> void:
	_skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(euler))
