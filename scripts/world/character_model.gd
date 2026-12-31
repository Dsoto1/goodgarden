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
##   skirt, apron, vest, belt, collar, shoes, hat (straw|cap|scarf|hood|bobble|kerchief),
##   hat_color, hat_band, scarf, backpack, carry (basket), height (1.0 = adult),
##   head_scale, build (width), age (child|adult|elder), freckles, glasses
##
## Expressions are named moods (see MOODS); dialogue lines may set one.

const MOODS := {
	"smile": {"curve": 1.0, "open": 0.0, "lift": 0.0, "tilt": 0.0, "squint": 0.0, "narrow": 0.0},
	"joy": {"curve": 1.6, "open": 0.35, "lift": 0.01, "tilt": 0.0, "squint": 0.45, "narrow": 0.0},
	"delighted": {"curve": 1.4, "open": 0.2, "lift": 0.008, "tilt": 0.04, "squint": 0.13, "narrow": 0.0},
	"gentle": {"curve": 0.6, "open": 0.0, "lift": 0.004, "tilt": 0.12, "squint": 0.2, "narrow": 0.1},
	"concern": {"curve": -0.6, "open": 0.0, "lift": 0.006, "tilt": 0.35, "squint": 0.0, "narrow": 0.15},
	"wonder": {"curve": 0.2, "open": 0.7, "lift": 0.018, "tilt": 0.0, "squint": 0.0, "narrow": 0.45},
	"thinking": {"curve": 0.2, "open": 0.0, "lift": 0.004, "tilt": -0.2, "squint": 0.15, "narrow": 0.3},
}

const B := BodyMesh.Bone
const Props := preload("res://scripts/world/character_props.gd")
const Manner := preload("res://scripts/world/villager_motion.gd")
const Rest := preload("res://scripts/world/rest_pose.gd")
const HOLD_ARM := 0.75
const SEAT_OFFSET := 0.094 # bottom of the trousers to the hip joint, in unscaled metres
const CROWN := 0.03 # the middle of the head, a little behind the head bone
var personality: Manner
## The gardener borrows a friend's sign for one beat, with a separate clock.
var _echo: Manner

var _skeleton: Skeleton3D
var _head: Node3D
var _chest: Node3D
var _look := {}
var _season := ""
var _warm := false # dressed for Christmas Mode
var _crown: Node3D # ears, hair and hat, in one mesh
var _wear: Node3D # collar, buttons, bag and scarf, in one mesh
var _build := 1.0
var _face_ink: ShaderMaterial
var _hem: ShaderMaterial
var _flowers := false
var _conversation_turn := 0.0
## Current and target expression: mouth curve and openness, brow lift and
## tilt (inner ends up = concern), and a happy squint.
var _expr := {"curve": 1.0, "open": 0.0, "lift": 0.0, "tilt": 0.0, "squint": 0.0, "narrow": 0.0}
var _expr_target := _expr.duplicate()
var _phase := 0.0
var _time := 0.0
var _quiet_time := 0.0
var _blink := 2.0
var _talk := 0.0
var _gesture := 0.0
var _look_target: Variant = null # Vector3 in world space, or null
var _glance_point: Vector3
var _glance_left := 0.0
var _carrying := false
var _head_yaw := 0.0
var _height := 1.0
var _perch := -1.0 # the top of the hair or hat, measured when a bird first asks
var _seat := 0.0 # hip height above the feet while sitting, in metres; 0 = standing
var _settle := 0.0
var _on_ground := false
var _held: Node3D
var _r_hand: Node3D
var _head_pitch := 0.0
var _out_of_range_squared := INF


func build(look: Dictionary) -> CharacterModel:
	var h: float = look.get("height", 1.0)
	var w: float = look.get("build", 1.0)
	_look = look
	var child := _is_child()
	if look.has("person"):
		personality = Manner.new(look.person)
		set_expression("smile")
	var body := Node3D.new()
	body.scale = Vector3.ONE * h
	_height = h
	add_child(body)
	var skin: String = look.get("skin", "skin_1")

	# One smooth skinned body (see BodyMesh); clothes are colour regions on it.
	_skeleton = BodyMesh.make_skeleton(w, child)
	body.add_child(_skeleton)
	var mesh := MeshInstance3D.new()
	mesh.name = "Body"
	mesh.mesh = BodyMesh.build(look, w)
	mesh.material_override = Style.material("cloth", {"wrap": 0.4, "rim_strength": 0.12, "snow_cover": 0.0})
	if look.has("skirt") or look.has("apron") or look.get("shirt") == "monk_brown":
		_hem = mesh.material_override
	_skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	mesh.skin = _skeleton.create_skin_from_rest_transforms()

	_chest = _attach("chest")
	_build = w
	_wear = Node3D.new()
	_chest.add_child(_wear)
	_r_hand = _attach("r_hand")
	if look.get("carry", "") == "basket":
		_carrying = true
		Props.basket(_r_hand)

	# Head: big and friendly (bigger still for children), riding the head bone.
	_head = Node3D.new()
	_head.position.y = -0.02
	_head.scale = Vector3.ONE * float(look.get("head_scale", 1.22 if child else 1.05))
	# A rounder, broader silhouette for the little ones. Hair and specs
	# ride the same transform. Keep eye and perch heights in world space.
	if child:
		_head.scale.x *= 1.055
		_head.scale.z *= 1.025
	_attach("head").add_child(_head)
	_crown = Node3D.new()
	_head.add_child(_crown)
	_blink = randf_range(1.0, 4.0)
	StaticBatch.bake_accessories(_r_hand)
	# The skull has its own animated shader. Keep it out of the static
	# batches and shared material cache so everyone can smile independently.
	_face(look, skin, child, preload("res://scripts/world/villager_faces.gd").FACES.get(look.get("person", ""), {}))
	dress()
	if look.get("own_clothes", false):
		Days.day_started.connect(_morning)
	add_to_group(&"wardrobe")
	return self


## Christmas Mode was switched on or off (ChristmasTown goes round): a warm hat
## and a scarf, or back to what they always wear.
func change_clothes() -> void:
	if _warm != Christmas.on():
		dress()


func _morning(_day: int) -> void:
	if _season != accessory_season():
		dress()


static func accessory_season() -> String:
	if Christmas.on():
		return "Christmas"
	return "Rain" if Days.raining() else Days.season()


## Clothes that are made already: what was put on -> the two finished meshes
## (weakly held, so they go with the last one to wear them) and the height of
## the head. Fifty-four people share some thirty looks, and a portrait of the
## child is the same child: nobody need have their hair done twice.
static var _wardrobe := {}
static var _own := [] # the gardener's last two, kept for the next portrait


## Puts on the clothes that ride on the bones: ears, hair and hat on the head,
## and collar, bag and scarf on the chest.
func dress() -> void:
	_warm = Christmas.on()
	var look := Christmas.dressed(_look)
	if look.get("own_clothes", false):
		_season = accessory_season()
	for holder: Node3D in [_crown, _wear]:
		for old in holder.get_children():
			old.free()
	var key := "%s %s %s" % [look, _season, _build]
	var made: Array = _wardrobe.get(key, [])
	if made.is_empty() or made[0].get_ref() == null or made[1].get_ref() == null:
		_make_clothes(look)
		made = [weakref(_finished(_crown)), weakref(_finished(_wear)), _perch]
		if _wardrobe.size() > 150: # trying things on at the mirror
			for old: String in _wardrobe.keys():
				if _wardrobe[old][0].get_ref() == null:
					_wardrobe.erase(old)
		_wardrobe[key] = made
	else:
		_wrap(_crown, made[0].get_ref())
		_wrap(_wear, made[1].get_ref())
		_perch = made[2]
	if look.get("own_clothes", false):
		_own.append([_finished(_crown), _finished(_wear)])
		if _own.size() > 2:
			_own.pop_front()
	for holder: Node3D in [_crown, _wear]:
		var painted := holder.get_node_or_null("Batched") as MeshInstance3D
		if painted:
			painted.material_override.set_shader_parameter("tailored", true)
	# Far off, a whole person is a few pixels: on tablets, skip drawing them there.
	var far: float = Quality.value("character_range")
	if far > 0.0:
		# Leave room for the head, shoes and the renderer's 2 m margin.
		_out_of_range_squared = (far + 5.0) * (far + 5.0)
		for g in find_children("*", "GeometryInstance3D", true, false):
			var gi := g as GeometryInstance3D
			if gi.visibility_range_end == 0.0:
				gi.visibility_range_end = far
				gi.visibility_range_end_margin = 2.0


static func _finished(holder: Node3D) -> Mesh:
	var made := holder.get_node_or_null("Batched") as MeshInstance3D
	return made.mesh if made else null


static func _wrap(holder: Node3D, mesh: Mesh) -> void:
	if mesh == null:
		return
	var made := MeshInstance3D.new()
	made.name = "Batched"
	made.mesh = mesh
	made.material_override = StaticBatch.baked_material()
	holder.add_child(made)


func _make_clothes(look: Dictionary) -> void:
	var skin: String = look.get("skin", "skin_1")
	var clothes := Node3D.new()
	if _is_child():
		# Fit the straps, buttons and bag to the same cut as the shirt.
		clothes.scale.y = BodyMesh.CHILD_LENGTH
	_wear.add_child(clothes)
	preload("res://scripts/world/character_clothes.gd").dress(look, clothes)
	if look.has("backpack"):
		Props.backpack(clothes, look["backpack"], _season)
	if look.has("scarf"):
		Props.scarf(clothes, look["scarf"], _build)

	for side: float in [-1.0, 1.0]:
		MeshKit.sphere(_crown, 0.041, Vector3(side * 0.163, 0.104, 0.0), skin, Vector3(0.68, 1.0, 0.88))
		MeshKit.sphere(_crown, 0.023, Vector3(side * 0.175, 0.104, -0.021), skin, Vector3(0.45, 1.0, 0.51)).material_override = Style.flat(Palette.color(skin).darkened(0.16))
	var person: String = look.get("person", "")
	var portrait: Dictionary = preload("res://scripts/world/villager_faces.gd").FACES.get(person, {})
	var nose_scale: Vector3 = portrait.get("nose", Vector3(1.10, 0.81, 1.0))
	var nose := MeshKit.sphere(_crown, 0.021, Vector3(0, 0.084, -0.162), skin, nose_scale, 14, 8)
	nose.material_override = Style.flat(Palette.color(skin).lerp(Color("ce714c"), 0.25), {"wrap": 0.4, "rim_strength": 0.08})
	if person == "tobias":
		# A little flour on the baker's nose.
		MeshKit.sphere(nose, 0.008, Vector3(0.004, 0.009, -0.017), "flour", Vector3(1.13, 0.59, 0.43)).rotation.x = 0.41
		MeshKit.sphere(nose, 0.003, Vector3(-0.006, 0.005, -0.019), "flour")
	if look.get("glasses", false):
		_glasses(person)
	preload("res://scripts/world/character_hair.gd").style(_crown, look)
	Props.hat(_crown, look)
	# For the child, before the hat is merged: a browser can't measure it after.
	_perch = _head_top() if look.get("own_clothes", false) else -1.0
	for holder: Node3D in [_crown, _wear]:
		StaticBatch.bake_accessories(holder)


func _is_child() -> bool:
	return float(_look.get("height", 1.0)) < 0.92 or _look.has("gender")


## A node that follows one bone of the skeleton.
func _attach(bone: String) -> Node3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	_skeleton.add_child(att)
	return att


## Round enamel frames with a brass bridge. The slight wrap follows the
## cheeks and leaves the eyes clear when the child turns to a neighbour.
func _glasses(person: String) -> void:
	var brass := person in ["elias", "pilgrim", "copyist"]
	var oval := person in ["greta", "market_granny"]
	var enamel := Palette.mat("enamel_dark")
	if brass or oval:
		enamel = Style.flat(Color("b87936") if brass else Color("722849"))
	var frame := TorusMesh.new()
	frame.inner_radius = 0.054 if brass else 0.051
	frame.outer_radius = 0.061
	frame.rings = 36
	frame.ring_segments = 8
	var height := 0.129 if _is_child() else (0.131 if brass else 0.134)
	MeshKit.capsule(_crown, 0.0048, 0.031, Vector3(0, height + 0.004, -0.181), "gold", Vector3(0, 0, PI / 2.0))
	for s: float in [-1.0, 1.0]:
		var ring := MeshInstance3D.new()
		ring.mesh = frame
		ring.material_override = enamel
		ring.position = Vector3(s * 0.066, height, -0.168)
		ring.rotation = Vector3(PI / 2.0, -s * 0.23, 0)
		ring.scale.z = 0.76 if oval else 0.92
		if oval:
			ring.rotate_z(s * 0.09)
		_crown.add_child(ring)
		# A tiny glint on the sunward edge of both rims.
		MeshKit.sphere(ring, 0.003, Vector3(0.028, -0.0045, -0.0485), "glass_gold" if brass or oval else "glass_blue", Vector3(2.6, 0.49, 0.77)).rotation.y = -PI / 6.0
		var hinge := Vector3(s * 0.124, height + (0.015 if oval else 0.01), -0.154)
		var ear := Vector3(s * 0.177, 0.136, 0.006)
		var arm := MeshKit.capsule(_crown, 0.0055, hinge.distance_to(ear) + 0.01, hinge.lerp(ear, 0.5), "enamel_dark")
		arm.quaternion = Quaternion(Vector3.UP, (ear - hinge).normalized())
		arm.material_override = enamel
		MeshKit.sphere(_crown, 0.009, hinge, "enamel_dark", Vector3(1.17, 1.0, 1.0)).material_override = enamel
		MeshKit.sphere(_crown, 0.0053, hinge + Vector3.FORWARD * 0.007, "glass_gold")


func _face(look: Dictionary, skin: String, child: bool, portrait: Dictionary) -> void:
	var detailed := child or portrait.has("face")
	var skull := MeshKit.sphere(_head, 0.17, Vector3(0, 0.12, 0), skin, Vector3(1, 1.06, 0.98), 32 if detailed else 24, 18 if detailed else 14)
	skull.name = "Skull"
	var brows := Palette.color(look.get("brows", look.get("hair", "hair_brown")))
	var glasses: bool = look.get("glasses", false)
	var beard := look.has("beard")
	_face_ink = Style.material("face", {
		"albedo_color": Palette.color(skin), "wrap": 0.53, "rim_strength": 0.17,
		"iris": Palette.color(look.get("eyes", "iris_brown")),
		"brow": brows.lerp(Color("502417"), 0.60), "child": child,
		"lash_sweep": portrait.get("lashes", look.get("gender", "") == "girl"),
		"freckles": look.get("freckles", false), "glasses": glasses,
		"bearded": beard, "face_range": Quality.value("face_range"),
		"silhouette": portrait.get("face", Vector3(1.055, 0.92, -4) if child else Vector3(1, 1, 0)),
		"eye_shape": portrait.get("eyes", Vector4(62, 36, 33, 2) if child else Vector4(64, 30, 32, 0)),
		"brow_shape": portrait.get("brows", Vector4(61 if glasses else 53, 7, 5.5, 1)),
		"smile_shape": portrait.get("smile", Vector4(33 if beard else 40, 12, 0, 0)),
		"smile_lines": portrait.get("lines", 0.0),
		"cheek_wash": portrait.get("blush", 0.76 if child else 0.54),
		"beauty_mark": look.get("person") == "ruth",
	})
	skull.material_override = _face_ink


func eye_height() -> float:
	var eyes := _skeleton.get_bone_global_rest(B.HEAD).origin.y + _head.position.y + (0.126 if _is_child() else 0.131) * _head.scale.y
	if _seat > 0.0:
		return _seat + (eyes - _skeleton.get_bone_rest(B.HIPS).origin.y) * _height
	return eyes * _height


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
	_settle = 1.0 if seat_height > 0.0 else 0.0
	_on_ground = seat_height > 0.0 and seat_height < 0.2
	if _hem:
		_hem.set_shader_parameter("support", _seat / _height - SEAT_OFFSET)
	if _settle == 0.0 and _skeleton:
		_skeleton.set_bone_pose_rotation(B.L_HAND, Quaternion.IDENTITY)


## The seat's top is measured from the model root. The hips rest just
## above it, in the same proportion as the seat of BodyMesh's trousers.
## Use the same eased amount as the model's movement onto or off the seat.
func seat_pose(surface_height: float, ground: bool, amount: float) -> void:
	if amount <= 0.0:
		sit(0.0)
		return
	_settle = minf(amount, 1.0)
	_on_ground = ground
	var standing := _skeleton.get_bone_rest(B.HIPS).origin.y * _height
	_seat = lerpf(standing, surface_height + SEAT_OFFSET * _height, _settle)
	if _hem:
		_hem.set_shader_parameter("support", surface_height / _height * smoothstep(0.0, 0.75, _settle))


## Anchor a kite string or a skipping stone to the child's actual grip.
func hand_position() -> Vector3:
	# BoneAttachment3D follows just after the animation step. Read this
	# frame's wrist directly so the kite stays attached during a greeting.
	return _skeleton.to_global(_skeleton.get_bone_global_pose(B.R_HAND).origin)


## Where a little bird rides: on top of the hair or the hat (see PetFollower).
## On a shoulder her hair hid it from the play camera, whichever way she faced.
func perch_position() -> Vector3:
	if _perch < 0.0:
		_perch = _head_top()
	return _skeleton.to_global(_skeleton.get_bone_global_pose(B.HEAD) * (_head.transform * Vector3(0, _perch, CROWN)))


## The highest point near the middle of the head, in the head's own space.
func _head_top() -> float:
	var top := 0.0
	for part: MeshInstance3D in _head.find_children("*", "MeshInstance3D", true, false):
		var xform := part.transform # in the head's space, whether or not it is in the world yet
		var holder := part.get_parent() as Node3D
		while holder != _head:
			xform = holder.transform * xform
			holder = holder.get_parent() as Node3D
		for s in part.mesh.get_surface_count() if part.mesh else 0:
			var arrays := part.mesh.surface_get_arrays(s)
			if arrays.is_empty(): # the browser won't read a model back
				continue
			for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				var at := xform * v
				if Vector2(at.x, at.z - CROWN).length() < 0.06:
					top = maxf(top, at.y)
	return (top if top > 0.1 else 0.39) - 0.025 # settled in a little, not hovering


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
	if personality and mood == "smile":
		mood = personality.rest
	_expr_target = MOODS.get(mood, MOODS["smile"]).duplicate()


func greet() -> void:
	if personality and not Settings.get_value("reduced_motion"):
		personality.greet()


func echo_greeting(friend: CharacterModel) -> void:
	if personality or not friend.personality or _seat > 0 or _flowers or _held:
		return
	_echo = Manner.new(friend.personality.person)
	_echo.greet()
	glance_at(friend.global_position + Vector3.UP * friend.eye_height(), 1.5)


## Raises the near arm in a small greeting or explaining gesture (0..1).
func gesture(amount: float) -> void:
	_gesture = clampf(amount, 0.0, 1.0)


## A held object can have its own world transform and still needs the hand.
func beyond_draw_range() -> bool:
	if not personality or _held or is_inf(_out_of_range_squared) or not is_inside_tree():
		return false
	var camera := get_viewport().get_camera_3d()
	return camera != null and global_position.distance_squared_to(camera.global_position) > _out_of_range_squared


## Outside the picture, with room to spare for a long shadow and for a quick
## turn of the view: nobody has to be posed there.
func out_of_view() -> bool:
	if not personality or _held or not is_inside_tree():
		return false
	var view := get_viewport()
	var camera := view.get_camera_3d()
	if camera == null:
		return false
	const SPARE := 4.0 # metres
	var at := global_position * camera.global_transform # as the camera sees it
	var ahead := maxf(-at.z, 0.0) * tan(deg_to_rad(camera.fov) / 2.0)
	var size := view.get_visible_rect().size
	return at.z > SPARE or absf(at.y) > ahead + SPARE or absf(at.x) > ahead * size.x / size.y + SPARE


## Call every frame with the current ground speed (m/s). Drives the skeleton.
func animate(delta: float, speed: float, reduced_motion := false, quiet_outdoors := false) -> void:
	_time += delta
	if _echo and (reduced_motion or speed > 0.1 or _seat > 0 or _flowers or _held or _gesture > 0.0 or not GameState.is_exploring()):
		_echo = null
		_glance_left = 0.0
	var walk := clampf(speed / 2.6, 0.0, 1.0)
	var tempo := personality.tempo if personality else 1.0
	var stride := personality.stride if personality else 1.0
	var occupied := _carrying or _held != null or _flowers
	if personality:
		var idle := _seat <= 0 and speed < 0.1 and _look_target == null and _glance_left <= 0
		personality.step(delta, _time, walk, _talk, _gesture, reduced_motion, idle)
	elif _echo and not _echo.answer(delta):
		_echo = null
	var manner := personality if personality else _echo
	# Once per quiet pause, tip the chin into the breeze. A glance,
	# an invitation or a job gets the pose back on the very next tick.
	var chin := 0.0
	if quiet_outdoors and not reduced_motion and not occupied and not manner and speed < .1 \
			and _seat <= 0. and _glance_left <= 0. and _look_target == null \
			and _gesture <= 0. and _talk <= 0. and _conversation_turn == 0.:
		_quiet_time = minf(6., _quiet_time + delta)
		chin = smoothstep(3.8, 4.7, _quiet_time) * (1. - smoothstep(5., 6., _quiet_time))
	else:
		_quiet_time = 0.
	if walk > 0.05:
		_phase += delta * (5.0 + speed * 2.2) / stride * (1.1 if _height < 0.92 else 1.0)
	_blink -= delta
	var blink := 0.0 if reduced_motion else 1.0 - smoothstep(0.032, 0.102, absf(_blink))
	if _blink < -0.11:
		_blink = randf_range(2.0, 5.0)
	# The town, its routines and animation clocks keep running. Skip writing
	# bones and face uniforms for people nobody can see.
	if beyond_draw_range() or out_of_view():
		_glance_left = maxf(0.0, _glance_left - delta)
		return
	var s := sin(_phase)
	var forward := cos(_phase)
	# Swing one foot up as the other passes underneath the body. The
	# planted shoe stays almost flat, then rolls onto the toe behind.
	# Short, springy steps for children on the same walking clock.
	if _settle == 0.0:
		for i in 2:
			var dir := 1.0 if i == 0 else -1.0
			var thigh := B.L_THIGH if i == 0 else B.R_THIGH
			var step := s * dir
			var lift := maxf(0.0, forward * dir) * walk
			var hip := step * 0.48 * walk * stride + lift * (0.40 if _height < 0.92 else 0.32)
			var knee := -0.04 - 0.105 * step * step * walk - 0.94 * lift
			var roll := 0.14 if step > 0.0 else -0.35 * stride * stride
			var toe := roll * step * step * walk * walk - 0.22 * lift * walk
			_pose(thigh, Vector3(hip, 0, 0))
			_pose(thigh + 1, Vector3(knee, 0, 0))
			_pose(thigh + 2, Vector3(toe - hip - knee, 0, 0))
	# Arms swing opposite the legs with soft elbows; the right arm may gesture or carry.
	for i in 2:
		var dir := -1.0 if i == 0 else 1.0
		var arm := B.L_ARM if i == 0 else B.R_ARM
		var out := -0.1 if i == 0 else 0.1
		var swing := s * 0.45 * walk * dir
		var arm_x := swing
		var elbow := 0.15 + 0.25 * walk
		var wave_arm := 0 if occupied else 1
		if not personality and i == wave_arm and _gesture > 0.01 and not reduced_motion:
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
	var breath := sin(_time * 1.8 * tempo) * motion
	var bob := (0.006 - s * s * 0.044) * walk * walk * motion + breath * 0.005
	if manner and _seat <= 0.0:
		bob += manner.lift
	var bend := manner.lean if manner else 0.0
	_pose(B.SPINE, Vector3(-0.055 * walk + bend, s * 0.095 * walk, -0.032 * forward * walk) * motion)
	_pose(B.CHEST, Vector3(breath * 0.013, _conversation_turn * 0.45, 0))
	var hip_y := _skeleton.get_bone_rest(B.HIPS).origin.y + bob if _seat <= 0.0 else _seat / _height
	_skeleton.set_bone_pose_position(B.HIPS, Vector3(0, hip_y, 0))
	if _settle > 0.0:
		Rest.pose(self, hip_y, _on_ground, _settle, occupied, reduced_motion)
	if manner:
		manner.pose(self, occupied)
	if _held:
		_held.global_transform = Transform3D(global_transform.basis * Basis.from_euler(Vector3(0.38, 0, 0)), _r_hand.global_position)
	# Head: gentle idle look-around, or toward a target.
	var yaw := sin(_time * 0.55 * tempo) * 0.2 * (1.0 - walk) * motion
	var pitch := .17 * chin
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
	pitch += (walk * 0.07 + sin(_time * 6.0 * tempo) * _talk * 0.035) * motion
	if manner:
		pitch += manner.nod
	_head_yaw = lerp_angle(_head_yaw, yaw, minf(delta * 4.0, 1.0))
	_head_pitch = lerpf(_head_pitch, pitch, minf(delta * 4.0, 1.0))
	_pose(B.NECK, Vector3(_head_pitch * 0.4, _head_yaw * 0.4, 0))
	var tilt := (float(_expr["tilt"]) * 0.32 + 0.035 * breath + .06 * chin + 0.065 * _conversation_turn * (1.0 - _talk)) * motion
	if manner:
		tilt += manner.tilt
	_pose(B.HEAD, Vector3(_head_pitch * 0.6, _head_yaw * 0.6, tilt))
	for k: String in _expr:
		_expr[k] = lerpf(float(_expr[k]), float(_expr_target[k]), minf(delta * 7.0, 1.0))
	var speech := _talk * motion
	var syllable := 0.42 + 0.32 * sin(_time * 15.0 * tempo) + 0.18 * sin(_time * 23.0 * tempo)
	var opening := lerpf(float(_expr["open"]), maxf(0.0, syllable), speech)
	var mouth := Vector4(_expr["curve"], opening, _expr["lift"] * 1000.0, _expr["tilt"])
	var glance := clampf((_head_yaw - yaw) * 10.0 + _conversation_turn * 7.0, -6.0, 6.0)
	var eyes := Vector4(_expr["squint"], _expr["narrow"], blink, glance)
	if chin > 0.:
		eyes.x += .15 * chin
		mouth.x = minf(1.6, mouth.x + .28 * chin)
	if manner:
		mouth.x = minf(1.6, mouth.x + manner.smile)
		mouth.z += manner.brow
		eyes.x += manner.squint
	_face_ink.set_shader_parameter("mood", mouth)
	_face_ink.set_shader_parameter("eyes", eyes)


func _pose(bone: int, euler: Vector3) -> void:
	_skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(euler))
