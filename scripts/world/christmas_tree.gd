class_name ChristmasTree
extends Node3D
## The big tree on the village square. Beside it stands a crate with a dozen
## ornaments, and the child hangs them one tap at a time. Each one brings the
## next line of "Jingle Bells", so the twelfth finishes both the tune and the
## tree: the star lights up, and from then on a tap makes the lights dance.
## What hangs is kept in the child's garden (Christmas.HUNG).

const HEIGHT := 5.6
const REACH := 1.75
const TIERS := 8
const BOUGHS := 22
## Each ornament and where it goes: how far up the tree (0 to 1), and how far
## round from the front (radians). All on the side the child sees.
const ORNAMENTS := [
	["red bauble", 0.24, -0.25], ["bell", 0.24, 0.55], ["gingerbread man", 0.36, -0.75], ["little lamb", 0.35, 0.12],
	["mitten", 0.36, 0.95], ["heart", 0.47, -0.32], ["candy cane", 0.47, 0.5], ["drum", 0.47, -1.15],
	["bluebird", 0.58, 0.05], ["snowflake", 0.59, 0.85], ["angel", 0.60, -0.75], ["gold star", 0.71, 0.3],
]
## Where the crate stands and where the child does, seen from the trunk: left
## of the merry-go-round that comes here after a chapel story.
const CRATE := Vector3(-1.5, 0, 1.4)
const STAND := Vector3(-1.65, 0, 2.15)
## In front of the tree the camera stands back, so all of it is in the picture.
const VIEW := {"distance": 10.0, "pitch": 11.5, "height": 2.65}

## On the narrow strip behind the spruce, look over its top. The main
## road retains its low view to Bellhaven, and the tree still faces south.
const BEHIND := {"pitch": 39.0, "height": 2.0, "distance": 8.5, "beyond": Vector3(0, 0, -1.65)}

var use: Interactable
var lights: FairyLights
var _hung: Node3D
var _crate: Node3D
var _star: FairyLights
var _busy := false


func build() -> void:
	var t := Trimmings.new()
	t.spruce(Vector3.ZERO, HEIGHT, REACH, TIERS, BOUGHS)
	# A row of small balls and lights is on it already: a bare tree
	# would look forgotten, and there is still plenty of room.
	lights = FairyLights.new()
	lights.name = "Lights"
	add_child(lights)
	var k := 0
	for tip: Array in Trimmings.spruce_tips(REACH / HEIGHT, TIERS, BOUGHS):
		var at := (tip[0] as Vector3) * HEIGHT
		lights.bulb(at + Vector3(0, 0.02, 0), FairyLights.MERRY[k % 4], 1.0, k)
		if k % 5 == 2:
			t.ball(at + Vector3(0, -0.1, 0), 0.085, Trimmings.MERRY[(k / 5) % 5])
		k += 1
	lights.light()
	t.star(Vector3(0, HEIGHT + 0.2, 0), 0.42)
	# Presents round the foot, for the whole village.
	t.present(Vector3(0.62, 0, 0.98), Vector3(0.52, 0.4, 0.44), 0.25, Trimmings.RED, Trimmings.GOLD)
	t.present(Vector3(0.06, 0, 1.12), Vector3(0.36, 0.5, 0.36), -0.3, Trimmings.BLUE, Trimmings.CREAM)
	t.present(Vector3(1.12, 0, 0.72), Vector3(0.4, 0.3, 0.42), -0.5, Trimmings.CREAM, Trimmings.RED)
	t.present(Vector3(0.68, 0.4, 0.94), Vector3(0.3, 0.24, 0.28), 0.7, Trimmings.HOLLY, Trimmings.GOLD)
	_draw_crate(t)
	StaticBatch.mark_live(t.finish(self))
	_star = FairyLights.new()
	_star.name = "Star"
	add_child(_star)
	_star.glow(Vector3(0, HEIGHT + 0.2, 0.1), Color("ffdf94"), 6.5)
	_star.light()
	# It keeps to the flour cart's footprint, so the way round is as before.
	MeshKit.solid(self, Vector3(1.4, 1.1, 2.0), Vector3(0.1, 0.55, 0.55), -0.2)
	_hung = Node3D.new()
	_hung.name = "Hung"
	add_child(_hung)
	_crate = Node3D.new()
	_crate.name = "Waiting"
	add_child(_crate)
	_frame(Vector3(-0.5, 1, 2.2), Vector3(4.2, 3, 2.3), VIEW)
	_frame(Vector3(0, 1, -3.7), Vector3(3.7, 3, 6), BEHIND)
	use = Interactable.create(self, STAND, "", tapped, 0.9, 2.4)
	use.reach = 2.6
	use.round_thing(Vector3(0, 1.7, 0.9), Vector2(2.7, 3.0))
	sync()


func _frame(at: Vector3, size: Vector3, framing: Dictionary) -> void:
	var near := Zone.create(self, at, size)
	near.player_entered.connect(func() -> void: get_tree().call_group("camera_rig", "push_zone", framing))
	near.player_exited.connect(func() -> void: get_tree().call_group("camera_rig", "pop_zone", framing))
	tree_exiting.connect(func() -> void: get_tree().call_group("camera_rig", "pop_zone", framing))


## What hangs on the tree, by name, oldest first.
static func hung() -> Array:
	var kept: Variant = WorldState.get_fact(Christmas.HUNG, [])
	return kept if kept is Array else []


static func finished() -> bool:
	return hung().size() >= ORNAMENTS.size()


## Shows the tree as this child has left it.
func sync() -> void:
	var up := hung()
	for holder: Node3D in [_hung, _crate]:
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	var on := Trimmings.new()
	var left := Trimmings.new()
	var waiting := 0
	for i in ORNAMENTS.size():
		if i < up.size():
			ornament(on, i, place_of(i))
		else:
			# What is still to hang lies ready in the crate.
			if waiting < 6:
				ornament(left, i, Transform3D(Basis(Vector3.RIGHT, -0.9) * Basis(Vector3.BACK, 0.7 * waiting) * Basis.from_scale(Vector3.ONE * 0.72),
						CRATE + Vector3(-0.2 + 0.2 * (waiting % 3), 0.42 + 0.02 * (waiting % 2), -0.1 + 0.2 * (waiting / 3))))
			waiting += 1
	for pair: Array in [[on, _hung], [left, _crate]]:
		if not (pair[0] as Trimmings).is_empty():
			(pair[0] as Trimmings).finish(pair[1]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.visible = finished()
	_offer(up.size())


## What a tap does next, once `n` of them hang.
func _offer(n: int) -> void:
	var done := n >= ORNAMENTS.size()
	use.prompt = "Make the lights dance" if done else "Hang the " + str(ORNAMENTS[n][0])
	use.icon = "star" if done else "bauble"


## Where ornament `i` hangs, in the tree's own space.
static func place_of(i: int) -> Transform3D:
	var want: Array = ORNAMENTS[i]
	var best := Vector3.ZERO
	var nearest := INF
	for tip: Array in Trimmings.spruce_tips(REACH / HEIGHT, TIERS, BOUGHS):
		var off := absf((tip[0] as Vector3).y - float(want[1])) * 5.0 + absf(angle_difference(float(tip[2]), float(want[2])))
		if off < nearest:
			nearest = off
			best = tip[0]
	var way := atan2(best.x, best.z)
	return Transform3D(Basis(Vector3.UP, way * 0.6), best * HEIGHT + Vector3(sin(way) * 0.1, -0.2, cos(way) * 0.1 + 0.06))


func tapped() -> void:
	if finished():
		_dance()
		return
	if _busy:
		return
	var up := hung().duplicate()
	var i := up.size()
	up.append(ORNAMENTS[i][0])
	_offer(up.size()) # first, because the button reads it when the fact changes
	WorldState.set_fact(Christmas.HUNG, up)
	_sing(i)
	if Settings.get_value("reduced_motion"):
		_arrived(i)
		return
	# It hops out of the crate and swings up to its bough.
	_busy = true
	var flying := Trimmings.new()
	ornament(flying, i, Transform3D.IDENTITY)
	var mesh := flying.finish(self, "Flying")
	var to := place_of(i)
	var from := Transform3D(Basis.IDENTITY, CRATE + Vector3(0, 0.6, 0))
	mesh.transform = from
	var fly := create_tween()
	fly.tween_method(func(v: float) -> void:
		var at := from.origin.lerp(to.origin, v) + Vector3(0, sin(v * PI) * 0.7, sin(v * PI) * 0.5)
		mesh.transform = Transform3D(to.basis.scaled(Vector3.ONE * lerpf(1.0, 1.35, sin(v * PI))), at), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fly.tween_callback(func() -> void:
		mesh.queue_free()
		_busy = false
		_arrived(i))


func _arrived(i: int) -> void:
	sync()
	HeartPuffs.burst(self, to_global(place_of(i).origin + Vector3(0, 0.1, 0.25)), "sparkle", 2)
	if not finished():
		return
	lights.dance(4.0)
	if not Settings.get_value("reduced_motion"):
		_star.scale = Vector3.ONE * 0.2
		create_tween().tween_property(_star, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		AudioService.play("celebrate")
		get_tree().call_group("main", "show_caption", tr("The tree is finished! Merry Christmas, everyone!"), 5.0))


func _dance() -> void:
	lights.dance(6.0)
	get_tree().call_group("music", "play_now", "jingle")


## Line `i` of the tune, on bells.
func _sing(i: int) -> void:
	var line: Array = LINES[i % LINES.size()]
	ToyPiano.play_note(get_tree(), int(line[0]), "piano")
	var when := 0.0
	for note: Array in line[1]:
		if when == 0.0:
			ToyPiano.play_note(get_tree(), note[0], "bells")
		else:
			get_tree().create_timer(when).timeout.connect(func() -> void:
				if is_inside_tree():
					ToyPiano.play_note(get_tree(), note[0], "bells"))
		when += float(note[1]) * 0.27


## "Jingle Bells" in twelve lines: a low note, then the tune ([note, beats]).
const LINES := [
	[60, [[64, 1], [64, 1], [64, 2]]], [60, [[64, 1], [64, 1], [64, 2]]], [60, [[64, 1], [67, 1], [60, 1.5], [62, 0.5], [64, 2]]],
	[65, [[65, 1], [65, 1], [65, 1.5], [65, 0.5]]], [60, [[65, 1], [64, 1], [64, 1], [64, 0.5], [64, 0.5]]],
	[67, [[64, 1], [62, 1], [62, 1], [64, 1], [62, 2], [67, 2]]],
	[60, [[64, 1], [64, 1], [64, 2]]], [60, [[64, 1], [64, 1], [64, 2]]], [60, [[64, 1], [67, 1], [60, 1.5], [62, 0.5], [64, 2]]],
	[65, [[65, 1], [65, 1], [65, 1.5], [65, 0.5]]], [60, [[65, 1], [64, 1], [64, 1], [64, 0.5], [64, 0.5]]],
	[67, [[67, 1], [67, 1], [65, 1], [62, 1], [60, 3]]],
]


# --- The ornaments, about a third of a metre big ------------------------------------------

func _draw_crate(t: Trimmings) -> void:
	for z: float in [-0.24, 0.24]:
		for y: float in [0.1, 0.27]:
			t.box(CRATE + Vector3(0, y, z), Vector3(0.78, 0.13, 0.04), Trimmings.WOOD)
	for x: float in [-0.37, 0.37]:
		for y: float in [0.1, 0.27]:
			t.box(CRATE + Vector3(x, y, 0), Vector3(0.04, 0.13, 0.48), Trimmings.WOOD)
	for x: float in [-0.35, 0.35]:
		t.box(CRATE + Vector3(x, 0.18, 0.265), Vector3(0.06, 0.34, 0.03), Trimmings.WOOD_DARK)
	t.box(CRATE + Vector3(0, 0.24, 0), Vector3(0.74, 0.16, 0.44), Trimmings.CREAM)


static func ornament(t: Trimmings, i: int, at: Transform3D) -> void:
	var o := Trimmings.new()
	# The thread it hangs by.
	o.stick(Vector3(0, 0.17, 0), Vector3(0, 0.27, 0), 0.008, Trimmings.GOLD, 1.0, 0.0, 4)
	match str(ORNAMENTS[i][0]):
		"red bauble":
			o.ball(Vector3.ZERO, 0.17, Trimmings.RED)
			o.stick(Vector3(0, -0.022, 0), Vector3(0, 0.022, 0), 0.174, Trimmings.GOLD, 1.0, 0.0, 16)
			o.stick(Vector3(0, 0.15, 0), Vector3(0, 0.2, 0), 0.045, Trimmings.GOLD, 1.0, 0.0, 8)
		"bell":
			o.bell(Vector3(0, 0.19, 0), 0.46)
			o.bow(Vector3(0, 0.17, 0.05), 0.2)
		"gingerbread man":
			const DOUGH := Color("b9743c")
			o.ball(Vector3(0, 0.1, 0), 0.085, DOUGH, Vector3(1, 1, 0.45))
			o.ball(Vector3(0, -0.05, 0), 0.1, DOUGH, Vector3(0.85, 1.05, 0.4))
			for s: float in [-1.0, 1.0]:
				o.ball(Vector3(s * 0.11, 0.0, 0), 0.065, DOUGH, Vector3(1.35, 0.7, 0.55), 0.0, Basis(Vector3.BACK, s * 0.35))
				o.ball(Vector3(s * 0.06, -0.17, 0), 0.07, DOUGH, Vector3(0.75, 1.25, 0.55), 0.0, Basis(Vector3.BACK, s * 0.25))
				o.ball(Vector3(s * 0.03, 0.115, 0.037), 0.012, Trimmings.COAL)
			for y: float in [-0.02, -0.08]:
				o.ball(Vector3(0, y, 0.04), 0.017, Trimmings.RED)
			o.stick(Vector3(-0.035, 0.072, 0.04), Vector3(0.035, 0.072, 0.04), 0.008, Trimmings.CREAM, 1.0, 0.0, 5)
		"little lamb":
			for p: Vector3 in [Vector3(-0.08, 0, 0), Vector3(0.06, 0.01, 0), Vector3(-0.01, 0.05, 0.02), Vector3(-0.01, -0.03, 0.03)]:
				o.ball(p, 0.1, Trimmings.CREAM)
			o.ball(Vector3(0.15, 0.06, 0.03), 0.062, Color("6b5548"), Vector3(1.05, 1, 0.9))
			o.ball(Vector3(0.12, 0.12, 0.03), 0.045, Trimmings.CREAM)
			for x: float in [-0.1, 0.07]:
				o.stick(Vector3(x, -0.17, 0.03), Vector3(x, -0.06, 0.03), 0.018, Color("6b5548"), 1.0, 0.0, 5)
			o.ball(Vector3(0.1, 0.0, 0.1), 0.026, Trimmings.GOLD)
		"mitten":
			o.ball(Vector3(0, -0.06, 0), 0.115, Trimmings.HOLLY, Vector3(0.9, 1.1, 0.5))
			o.ball(Vector3(0.11, -0.01, 0), 0.05, Trimmings.HOLLY, Vector3(0.8, 1.3, 0.8), 0.0, Basis(Vector3.BACK, -0.6))
			o.stick(Vector3(0, 0.02, 0), Vector3(0, 0.12, 0), 0.085, Trimmings.HOLLY, 0.95, 0.0, 10)
			o.stick(Vector3(0, 0.1, 0), Vector3(0, 0.18, 0), 0.105, Trimmings.CREAM, 1.0, 0.0, 10)
			o.ball(Vector3(0, -0.06, 0.055), 0.035, Trimmings.RED, Vector3(1, 1, 0.4))
		"heart":
			for s: float in [-1.0, 1.0]:
				o.ball(Vector3(s * 0.07, 0.05, 0), 0.105, Trimmings.RED, Vector3(1, 1, 0.55))
				o.stick(Vector3(0.0, -0.17, 0), Vector3(s * 0.075, 0.03, 0), 0.03, Trimmings.RED, 3.0, 0.0, 8)
			o.ball(Vector3(-0.08, 0.08, 0.055), 0.03, Color("f58a92"), Vector3(1.2, 0.8, 0.3), 0.0, Basis(Vector3.BACK, 0.6))
		"candy cane":
			o.cane(Vector3(-0.06, -0.2, 0), 0.42)
		"drum":
			o.stick(Vector3(0, -0.12, 0), Vector3(0, 0.1, 0), 0.14, Trimmings.RED, 1.0, 0.0, 14)
			for y: float in [-0.12, 0.1]:
				o.stick(Vector3(0, y - 0.018, 0), Vector3(0, y + 0.018, 0), 0.152, Trimmings.GOLD, 1.0, 0.0, 14)
			o.stick(Vector3(0, 0.115, 0), Vector3(0, 0.125, 0), 0.135, Trimmings.CREAM, 1.0, 0.0, 14)
			for k in 8:
				var a := TAU * k / 8.0
				var b := TAU * (k + 0.5) / 8.0
				o.stick(Vector3(sin(a) * 0.145, -0.1, cos(a) * 0.145), Vector3(sin(b) * 0.145, 0.08, cos(b) * 0.145), 0.008, Trimmings.CREAM, 1.0, 0.0, 4)
		"bluebird":
			o.ball(Vector3(0, -0.02, 0), 0.115, Trimmings.BLUE, Vector3(1.25, 0.95, 0.85))
			o.ball(Vector3(0.12, 0.07, 0), 0.078, Trimmings.BLUE)
			o.ball(Vector3(0.05, -0.05, 0.045), 0.085, Color("f0a35c"), Vector3(1.0, 0.8, 0.6))
			o.stick(Vector3(0.18, 0.065, 0), Vector3(0.235, 0.055, 0), 0.02, Trimmings.CARROT, 0.1, 0.0, 6)
			o.ball(Vector3(0.145, 0.095, 0.06), 0.012, Trimmings.COAL)
			o.box(Vector3(-0.18, 0.02, 0), Vector3(0.15, 0.03, 0.08), Color("2f5f9e"), Basis(Vector3.BACK, -0.3))
			o.ball(Vector3(-0.03, 0.0, 0.09), 0.07, Color("2f5f9e"), Vector3(1.3, 0.7, 0.3), 0.0, Basis(Vector3.BACK, -0.3))
		"snowflake":
			for k in 6:
				var turn := Basis(Vector3.BACK, PI / 3.0 * k)
				o.stick(Vector3.ZERO, turn * Vector3(0, 0.19, 0), 0.016, Trimmings.SNOW, 0.8, 0.0, 5)
				for s: float in [-1.0, 1.0]:
					o.stick(turn * Vector3(0, 0.1, 0), turn * Vector3(s * 0.06, 0.16, 0), 0.012, Trimmings.SNOW, 0.8, 0.0, 5)
			o.ball(Vector3.ZERO, 0.035, Color("9cc8ee"))
		"angel":
			o.stick(Vector3(0, -0.2, 0), Vector3(0, 0.07, 0), 0.12, Trimmings.CREAM, 0.3, 0.0, 12)
			o.ball(Vector3(0, 0.1, 0), 0.062, Color("f0c9a4"))
			o.ball(Vector3(0, 0.12, -0.012), 0.066, Color("a8703a"), Vector3(1.05, 0.9, 0.95))
			for s: float in [-1.0, 1.0]:
				o.ball(Vector3(s * 0.13, 0.03, -0.03), 0.1, Trimmings.SNOW, Vector3(1.05, 0.62, 0.22), 0.0, Basis(Vector3.BACK, s * 0.7))
				o.stick(Vector3(s * 0.05, 0.03, 0.02), Vector3(s * 0.01, -0.03, 0.09), 0.017, Trimmings.CREAM, 1.0, 0.0, 5)
			o.stick(Vector3(0, 0.19, 0), Vector3(0, 0.2, 0), 0.065, Trimmings.GOLD, 1.0, 0.0, 14)
		"gold star":
			o.star(Vector3(0, -0.01, 0), 0.2)
	t.put([o._points, o._normals, o._colours], at)
