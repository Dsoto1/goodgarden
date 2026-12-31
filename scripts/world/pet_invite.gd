class_name PetInvite
extends RefCounted
## "Come home with me": one tap, no box. After the child pets an animal whose
## kind is not home yet, a little picture bubble (the cottage with a heart)
## rises beside it for about eight seconds. Meanwhile the animal's own prompt
## (or a short-lived one) says "Come home with me" with the same picture, and
## one tap invites it: it hops, the bubble floats off toward home and one
## caption says where it will wait. Ignored, the bubble fades and nothing
## changes. It never nags: at most once a visit (here, once in a while and
## once each day).

const SECONDS := 8.0
const AGAIN_AFTER_MS := 45000
const PROMPT := "Come home with me"
const SIZE := 1.25 # about as big as the usual picture from the play camera
## The one line after inviting; a neighbour's young one comes with a blessing.
const CAPTIONS := {
	"bunny": "The bunny will wait for you in your pen.",
	"bird": "The little bird will wait for you in your pen.",
	"lamb": "The shepherd says a lamb may live with you. It will wait in your pen.",
	"puppy": "The neighbours say a puppy may live with you. It will wait in your pen.",
	"calf": "The farmer says a little calf can come home. Look in your pen!",
	"foal": "The farmer says the foal can come home. Look in your pen!",
	"piglet": "The neighbours say a piglet may live with you. It will wait in your pen.",
}

static var _offered := {} # kind -> [day, msec]
static var _live := {} # kind -> bubble node


## Whether the bubble may show for `kind` now.
static func can_offer(kind: String) -> bool:
	if not kind in Pets.PEN_KINDS or Pets.is_home(kind) or _live.has(kind) and is_instance_valid(_live[kind]):
		return false
	var last: Array = _offered.get(kind, [-1, -AGAIN_AFTER_MS - 1])
	return int(last[0]) != Days.current_day or Time.get_ticks_msec() - int(last[1]) > AGAIN_AFTER_MS


## Offers `kind` from the animal `holder`. `use` is the animal's own
## interactable, if it has one (a pat); otherwise a short-lived one is made.
static func offer(kind: String, holder: Node3D, height: float, use: Interactable = null) -> bool:
	if not can_offer(kind) or not holder.is_inside_tree():
		return false
	_offered[kind] = [Days.current_day, Time.get_ticks_msec()]
	var bubble := _bubble(holder, Vector3(0, height + 0.3, 0))
	# A pat just before a parade mustn't leave an invitation floating
	# above the dog after the child has already chosen another game.
	Interaction.play_changed.connect(bubble.hide, CONNECT_ONE_SHOT)
	_live[kind] = bubble
	var own := use == null
	if own:
		use = Interactable.create(holder, Vector3.ZERO, PROMPT, Callable(), 0.7, height)
		use.reach = 1.8
	var keep := [use.prompt, use.icon, use.action]
	use.prompt = PROMPT
	use.icon = "come_home"
	use.action = func() -> void:
		_accept(kind, holder, bubble)
		_restore(use, keep, own)
	Interaction.focus_changed.emit(Interaction.focused)
	# Weak references: the animal, its prompt or the bubble may be gone by then.
	var use_ref: WeakRef = weakref(use)
	var bubble_ref: WeakRef = weakref(bubble)
	var timer := holder.get_tree().create_timer(SECONDS)
	timer.timeout.connect(func() -> void:
		var u := use_ref.get_ref() as Interactable
		if u and u.prompt == PROMPT:
			_restore(u, keep, own)
		var b := bubble_ref.get_ref() as Node3D
		if b and not b.is_queued_for_deletion():
			_fade(b)
		if _live.get(kind) == b:
			_live.erase(kind))
	return true


static func _restore(use: Interactable, keep: Array, own: bool) -> void:
	if not is_instance_valid(use):
		return
	if own:
		use.queue_free()
		return
	use.prompt = keep[0]
	use.icon = keep[1]
	use.action = keep[2]
	Interaction.focus_changed.emit(Interaction.focused)


static func _accept(kind: String, holder: Node3D, bubble: Node3D) -> void:
	_live.erase(kind)
	if not Pets.invite(kind):
		return
	var still: bool = Settings.get_value("reduced_motion")
	var model: Node3D = (holder as Wanderer).model if holder is Wanderer else holder
	if model is FarmAnimal:
		(model as FarmAnimal).hop()
	elif not holder.has_meta(&"keep_still"):
		AnimalMoments.wiggle(model)
	AudioService.play("pet")
	if is_instance_valid(bubble):
		var home := holder.get_tree().get_first_node_in_group("pet_pen") as Node3D
		if home and not still:
			var tw := bubble.create_tween()
			tw.tween_property(bubble, "global_position", home.global_position + Vector3(0, 3.0, 0), 1.6).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(bubble, "scale", Vector3.ONE * 0.4, 1.6)
			tw.tween_callback(bubble.queue_free)
		else:
			bubble.queue_free()
	holder.get_tree().call_group("main", "show_caption", TranslationServer.translate(str(CAPTIONS.get(kind, ""))), 4.0)
	SaveService.autosave()


## A round white bubble with a little cottage and a heart, facing the camera.
## It stands in for the usual picture (FocusBadge), so there is only ever one.
static func _bubble(holder: Node3D, pos: Vector3) -> Node3D:
	var b := Node3D.new()
	b.name = "ComeHomeBubble"
	b.position = pos
	b.set_script(preload("res://scripts/world/face_camera.gd")) # before it joins the scene, or it never turns
	holder.add_child(b)
	MeshKit.sphere(b, 0.19, Vector3.ZERO, "flour", Vector3(1, 1, 0.25), 12, 6)
	MeshKit.sphere(b, 0.04, Vector3(-0.13, -0.2, 0), "flour", Vector3.ONE, 6, 3)
	MeshKit.box(b, Vector3(0.16, 0.11, 0.03), Vector3(0, -0.04, 0.05), "plaster_warm")
	var roof := MeshKit.box(b, Vector3(0.15, 0.15, 0.03), Vector3(0, 0.04, 0.045), "roof_red")
	roof.rotation.z = PI / 4.0
	roof.scale = Vector3(1, 1, 1)
	HeartPuffs.still(b, Vector3(0, -0.045, 0.08), 0.42)
	for mi in b.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.scale = Vector3.ONE * SIZE
	if not Settings.get_value("reduced_motion"):
		b.scale = Vector3.ONE * 0.05
		b.create_tween().tween_property(b, "scale", Vector3.ONE * SIZE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return b


static func _fade(b: Node3D) -> void:
	if Settings.get_value("reduced_motion"):
		b.queue_free()
		return
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * 0.05, 0.4)
	tw.tween_callback(b.queue_free)


## Forget offers (a new garden, or tests).
static func reset() -> void:
	_offered.clear()
	_live.clear()
