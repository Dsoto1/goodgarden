class_name Crib
extends Node3D
## The manger scene beside the chapel at Christmas: painted wooden figures
## under a little thatched roof, with one warm light. A tap brings the camera
## close and reads two sentences, and "Away in a Manger" plays as the child
## leaves. Like the chapel's own telling (content/activities/nativity.json) it
## keeps to Luke 2: Mary, Joseph and the baby, the shepherds and an angel.

## In the chapel yard under the big tree, beside the path to the pier, and clear
## of the yellow flowers that grow there after the Mustard Seed story.
const AT := Vector3(-8.6, 0, 5.5)
const SEEN := "christmas.crib_seen"
const BLUE := Color("3d6fb3")
const BROWN := Color("8c5f3c")
const TAN := Color("cda874")
const GREEN := Color("5d8f58")
const SKIN := Color("d3a077")
const SKIN_DARK := Color("b98558")
const HAIR := Color("4a3426")
const STRAW := Color("e0bd62")

var use: Interactable
var _world: World


static func make(chapel: Region) -> Crib:
	var it := Crib.new()
	it.name = "Crib"
	it.position = AT
	it._world = chapel.get_parent() as World
	chapel.add_child(it)
	it._build()
	return it


func _build() -> void:
	var t := Trimmings.new()
	_stable(t)
	_manger(t, Vector3(0, 0.1, 0.18))
	_mary(t, Transform3D(Basis(Vector3.UP, 0.75), Vector3(-0.52, 0.1, 0.02)))
	_joseph(t, Transform3D(Basis(Vector3.UP, -0.6), Vector3(0.53, 0.1, -0.02)))
	_shepherd(t, Transform3D(Basis(Vector3.UP, 0.8), Vector3(-1.16, 0, 0.86)), TAN, Trimmings.CREAM, 1.0)
	_shepherd(t, Transform3D(Basis(Vector3.UP, -0.75).scaled(Vector3.ONE * 0.86), Vector3(1.2, 0, 0.84)), GREEN, Color("c9584a"), -1.0)
	for sheep: Array in [[-0.62, 0.98, 0.5, 1.0], [0.66, 1.02, 2.4, 0.86], [1.62, 0.5, 2.9, 0.95]]:
		_sheep(t, Transform3D(Basis(Vector3.UP, sheep[2]).scaled(Vector3.ONE * float(sheep[3])), Vector3(sheep[0], 0, sheep[1])))
	ChristmasTree.ornament(t, 10, Transform3D(Basis.from_scale(Vector3.ONE * 1.35), Vector3(0, 2.2, 0.62)))
	StaticBatch.mark_live(t.finish(self))
	var l := FairyLights.new()
	l.name = "FairyLights"
	add_child(l)
	l.along(PackedVector3Array([Vector3(-1.44, 1.26, 0.74), Vector3(0, 1.99, 0.74), Vector3(1.44, 1.26, 0.74)]), 0.27, FairyLights.WARM, 0.8)
	l.glow(Vector3(0, 0.56, 0.3), Color("ffdc93"), 3.4)
	l.light()
	MeshKit.solid(self, Vector3(2.7, 1.4, 1.5), Vector3(0, 0.7, 0.2), 0.0, MeshKit.LAYER_CHARACTER)
	# The child stands to one side, so the baby stays in sight.
	use = Interactable.create(self, Vector3(1.75, 0, 1.6), "Look at the manger", look, 0.9, 1.6)
	use.icon = "star"
	use.reach = 2.0
	use.round_thing(Vector3(0, 0.95, 0.4), Vector2(2.6, 1.9))


func look() -> void:
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	_world.player.model.hide()
	var note := preload("res://scripts/ui/friendship_note.gd").new()
	note.closed.connect(_leave)
	note.accepted.connect(func() -> void:
		note.closed.disconnect(_leave)
		note.closed.connect(_leave.bind(false))
		note._close()
		if GameState.is_exploring():
			get_tree().call_group("main", "start_activity_here", "nativity", global_position + Vector3.UP * 0.56))
	get_tree().call_group("main", "add_overlay", note)
	AudioService.play("page")
	_frame.call_deferred(note)
	note.read(tr("The first Christmas"), tr("Mary laid Jesus in a manger. What brought the shepherds running through the night?"), tr("The Christmas story"), "book")
	if not WorldState.has_fact(SEEN):
		WorldState.set_fact(SEEN, Days.current_day)
		Journal.add("found", tr("I looked at the manger by the chapel, with Mary, Joseph and baby Jesus."), "christmas_crib")


## The whole stable, from the straw to the angel on the roof, in the room the
## card leaves above it: large letters and a wide screen make a tall card.
func _frame(note: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(note) or note.is_queued_for_deletion():
		return
	const TALL := 3.0
	const WIDE := 3.7
	var view := note.get_viewport_rect().size
	var free := clampf((note.get_child(0) as Control).position.y / view.y, 0.2, 0.75)
	var high := maxf(TALL / free, WIDE * view.y / view.x) # metres from the picture's top to its bottom
	var middle := global_position + Vector3(0, TALL * 0.5 - 0.08, 0.3)
	var distance := high * 0.5 / tan(deg_to_rad(_world.rig.camera.fov) * 0.5)
	_world.rig.focus_on(middle + Vector3.DOWN * high * (1.0 - free) * 0.5, distance, 9.0, 0.0, middle + Vector3.BACK)


func _leave(carol := true) -> void:
	_world.player.model.show()
	_world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)
	if carol:
		get_tree().call_group("music", "play_now", "manger")


# --- The stable -----------------------------------------------------------------------

static func _stable(t: Trimmings) -> void:
	t.box(Vector3(0, 0.05, 0.05), Vector3(2.5, 0.1, 1.3), Trimmings.WOOD_DARK)
	t.ball(Vector3(0, 0.08, 0.1), 0.5, STRAW, Vector3(2.2, 0.12, 1.05))
	for i in 7:
		var x := -1.05 + 0.35 * i
		t.box(Vector3(x, 0.68, -0.5), Vector3(0.33, 1.2 + 0.5 * (1.0 - absf(x) / 1.4), 0.05), Trimmings.WOOD if i % 2 else Trimmings.WOOD.lightened(0.1))
	for s: float in [-1.0, 1.0]:
		t.box(Vector3(s * 1.16, 0.58, -0.22), Vector3(0.05, 1.0, 0.52), Trimmings.WOOD)
		t.stick(Vector3(s * 1.16, 0, 0.6), Vector3(s * 1.16, 1.32, 0.6), 0.055, Trimmings.WOOD_DARK, 0.9, 0.0, 8)
		t.stick(Vector3(s * 1.16, 0.95, 0.6), Vector3(s * 0.86, 1.3, 0.6), 0.035, Trimmings.WOOD_DARK, 1.0, 0.0, 6)
		# Two layers of thatch, with snow lying on them.
		var slope := Basis(Vector3.BACK, -s * 0.47)
		t.box(Vector3(s * 0.74, 1.63, 0.08), Vector3(1.68, 0.09, 1.32), Color("c9a45c"), slope, 1.0)
		t.box(Vector3(s * 0.79, 1.55, 0.08), Vector3(1.62, 0.07, 1.24), Color("a8803f"), slope)
	t.stick(Vector3(-1.2, 1.28, 0.6), Vector3(1.2, 1.28, 0.6), 0.045, Trimmings.WOOD_DARK, 1.0, 0.0, 8)
	t.stick(Vector3(0, 1.28, 0.6), Vector3(0, 1.9, 0.6), 0.04, Trimmings.WOOD_DARK, 1.0, 0.0, 8)


static func _manger(t: Trimmings, at: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		for lean: float in [-1.0, 1.0]:
			t.stick(at + Vector3(s * 0.2, 0, lean * 0.13), at + Vector3(s * 0.2, 0.34, -lean * 0.15), 0.022, Trimmings.WOOD_DARK, 1.0, 0.0, 6)
		t.box(at + Vector3(0, 0.27, s * 0.115), Vector3(0.6, 0.15, 0.03), Trimmings.WOOD.lightened(0.12), Basis(Vector3.RIGHT, s * 0.5))
	t.ball(at + Vector3(0, 0.29, 0), 0.16, STRAW, Vector3(1.85, 0.5, 0.95))
	for k in 9:
		var a := TAU * k / 9.0
		t.stick(at + Vector3(cos(a) * 0.2, 0.31, sin(a) * 0.08), at + Vector3(cos(a) * 0.33, 0.37 + 0.03 * (k % 2), sin(a) * 0.17), 0.012, STRAW, 0.4, 0.0, 4)
	# Baby Jesus, wrapped in cloths.
	t.ball(at + Vector3(0.05, 0.385, 0.03), 0.085, Trimmings.CREAM, Vector3(1.75, 0.8, 0.95))
	t.ball(at + Vector3(-0.14, 0.41, 0.03), 0.062, SKIN)
	t.ball(at + Vector3(-0.155, 0.415, 0.022), 0.064, Trimmings.CREAM, Vector3(0.9, 1.05, 1.02))
	for x: float in [0.0, 0.09]:
		t.box(at + Vector3(x, 0.39, 0.03), Vector3(0.018, 0.145, 0.172), Color("d9c9a8"), Basis(Vector3.BACK, 0.35))


# --- The figures, facing +Z ---------------------------------------------------------------

## Adds `o` to `t`, moved into place.
static func _set_down(t: Trimmings, o: Trimmings, at: Transform3D) -> void:
	t.put([o._points, o._normals, o._colours], at)


## A round painted head with two dark eyes and a small nose, `r` across.
static func _head(o: Trimmings, at: Vector3, r: float, skin: Color) -> void:
	o.ball(at, r, skin)
	for s: float in [-1.0, 1.0]:
		o.ball(at + Vector3(s * r * 0.36, r * 0.05, r * 0.9), r * 0.13, HAIR)
		o.ball(at + Vector3(s * r * 0.56, -r * 0.27, r * 0.74), r * 0.17, Color("e08f78"), Vector3(1, 0.8, 0.5))
	o.ball(at + Vector3(0, -r * 0.1, r * 0.98), r * 0.12, skin.darkened(0.08))


static func _mary(t: Trimmings, at: Transform3D) -> void:
	# She kneels beside the manger, her hands together.
	var o := Trimmings.new()
	o.stick(Vector3.ZERO, Vector3(0, 0.4, 0), 0.19, BLUE, 0.5, 0.0, 14)
	o.ball(Vector3(0, 0.06, 0.08), 0.17, BLUE, Vector3(1.05, 0.45, 1.25))
	o.stick(Vector3(0, 0.03, 0.12), Vector3(0, 0.36, 0.1), 0.075, Trimmings.CREAM, 0.7, 0.0, 10)
	_head(o, Vector3(0, 0.49, 0.02), 0.092, SKIN)
	o.ball(Vector3(0, 0.505, -0.018), 0.108, BLUE, Vector3(1.0, 1.0, 0.92))
	o.ball(Vector3(0, 0.4, -0.05), 0.13, BLUE, Vector3(1.0, 0.9, 0.7))
	for s: float in [-1.0, 1.0]:
		o.stick(Vector3(s * 0.11, 0.33, 0.05), Vector3(s * 0.02, 0.3, 0.17), 0.036, BLUE, 0.85, 0.0, 7)
	o.ball(Vector3(0, 0.31, 0.185), 0.034, SKIN)
	_set_down(t, o, at)


static func _joseph(t: Trimmings, at: Transform3D) -> void:
	var o := Trimmings.new()
	o.stick(Vector3.ZERO, Vector3(0, 0.56, 0), 0.17, BROWN, 0.58, 0.0, 14)
	o.stick(Vector3(0, 0.27, 0), Vector3(0, 0.31, 0), 0.142, Trimmings.CREAM, 1.0, 0.0, 14)
	_head(o, Vector3(0, 0.655, 0.02), 0.096, SKIN)
	o.ball(Vector3(0, 0.6, 0.05), 0.085, HAIR, Vector3(1.0, 0.72, 0.85)) # beard
	o.ball(Vector3(0, 0.675, -0.018), 0.106, HAIR, Vector3(1.0, 1.0, 0.9))
	o.stick(Vector3(0.2, 0, 0.06), Vector3(0.2, 0.86, 0.06), 0.017, Trimmings.WOOD_DARK, 0.9, 0.0, 6)
	o.stick(Vector3(0.11, 0.47, 0.02), Vector3(0.195, 0.43, 0.06), 0.038, BROWN, 0.85, 0.0, 7)
	o.ball(Vector3(0.2, 0.43, 0.065), 0.034, SKIN)
	o.stick(Vector3(-0.11, 0.46, 0.03), Vector3(-0.03, 0.4, 0.14), 0.038, BROWN, 0.85, 0.0, 7)
	o.ball(Vector3(-0.02, 0.4, 0.15), 0.034, SKIN)
	_set_down(t, o, at)


## A shepherd in a head cloth, with a crook at `side` (1 left hand, -1 right).
static func _shepherd(t: Trimmings, at: Transform3D, robe: Color, cloth: Color, side: float) -> void:
	var o := Trimmings.new()
	o.stick(Vector3.ZERO, Vector3(0, 0.52, 0), 0.165, robe, 0.6, 0.0, 14)
	o.stick(Vector3(0, 0.25, 0), Vector3(0, 0.29, 0), 0.142, Trimmings.WOOD_DARK, 1.0, 0.0, 14)
	_head(o, Vector3(0, 0.62, 0.02), 0.094, SKIN_DARK)
	o.ball(Vector3(0, 0.64, -0.018), 0.107, cloth, Vector3(1.0, 1.0, 0.9))
	o.ball(Vector3(0, 0.53, -0.06), 0.11, cloth, Vector3(1.0, 1.0, 0.55))
	o.stick(Vector3(0, 0.665, 0.0), Vector3(0, 0.69, 0.0), 0.109, Trimmings.WOOD_DARK, 0.97, 0.0, 14)
	var hand := Vector3(-side * 0.2, 0.42, 0.07)
	o.stick(Vector3(hand.x, 0, hand.z), Vector3(hand.x, 0.8, hand.z), 0.016, Trimmings.WOOD, 1.0, 0.0, 6)
	for k in 5: # the crook of his staff
		var a := PI * k / 5.0
		var b := PI * (k + 1) / 5.0
		o.stick(Vector3(hand.x - side * 0.055 * (1.0 - cos(a)), 0.8 + 0.055 * sin(a), hand.z), Vector3(hand.x - side * 0.055 * (1.0 - cos(b)), 0.8 + 0.055 * sin(b), hand.z), 0.016, Trimmings.WOOD, 1.0, 0.0, 6)
	o.stick(Vector3(-side * 0.1, 0.44, 0.02), hand, 0.037, robe, 0.85, 0.0, 7)
	o.ball(hand, 0.033, SKIN_DARK)
	o.stick(Vector3(side * 0.1, 0.43, 0.03), Vector3(side * 0.02, 0.36, 0.14), 0.037, robe, 0.85, 0.0, 7)
	o.ball(Vector3(side * 0.01, 0.36, 0.15), 0.033, SKIN_DARK)
	_set_down(t, o, at)


static func _sheep(t: Trimmings, at: Transform3D) -> void:
	var o := Trimmings.new()
	const DARK := Color("6b5548")
	for p: Array in [[0.0, 0.2, -0.07, 0.115], [0.0, 0.21, 0.07, 0.115], [0.06, 0.24, 0.0, 0.09], [-0.06, 0.24, 0.0, 0.09], [0.0, 0.28, 0.0, 0.085]]:
		o.ball(Vector3(p[0], p[1], p[2]), p[3], Trimmings.CREAM)
	o.ball(Vector3(0, 0.29, 0.19), 0.062, DARK, Vector3(0.85, 0.95, 1.15))
	o.ball(Vector3(0, 0.345, 0.165), 0.05, Trimmings.CREAM)
	for s: float in [-1.0, 1.0]:
		o.ball(Vector3(s * 0.062, 0.31, 0.165), 0.026, DARK, Vector3(1.4, 0.6, 0.7))
		for z: float in [-0.09, 0.09]:
			o.stick(Vector3(s * 0.055, 0, z), Vector3(s * 0.055, 0.14, z), 0.02, DARK, 1.0, 0.0, 6)
	_set_down(t, o, at)
