class_name ChristmasHome
extends Node3D
## Christmas in the child's own house: a small tree by the bookshelf,
## stockings on the bed, garlands along the wall, and a present that is new
## every morning. The first one holds a warm red hat, worn at once; each one
## after that holds an ornament for the little tree, and when the tree is
## full, a gingerbread friend to eat. In the yard a snowman waits for a wave.
## Everything stands where nobody walks: see Room and the yard's paths.

const TREE := Vector3(.82, .1, -2.18)
const TREE_HEIGHT := 1.78
const TREE_REACH := .62
const TIERS := 6
const BOUGHS := 14
const BOX := Vector3(-.22, .1, -1.74)
const BOX_SIZE := Vector3(.53,.43,.48)
const STAND := Vector3(-.24, 0, -1.11)
const SNOWMAN := Vector3(-3.55, 0, 4.0) # by the path, and not behind the letterbox
## Where the ornaments go on the little tree, in the order they are given:
## [ornament (ChristmasTree.ORNAMENTS), how high (0 to 1), how far round].
const GIVEN := [
	[7, 0.3, 0.5], [3, 0.42, -0.35], [5, 0.3, -0.75], [8, 0.55, 0.3], [2, 0.42, 0.95], [9, 0.55, -0.7],
	[1, 0.3, -0.1], [10, 0.68, -0.1], [4, 0.42, 0.25], [0, 0.55, 0.85], [6, 0.68, 0.7], [11, 0.68, -0.8]]
const PAPERS := [[Trimmings.RED, Trimmings.GOLD], [Trimmings.BLUE, Trimmings.CREAM], [Trimmings.HOLLY, Trimmings.RED], [Trimmings.CREAM, Trimmings.RED]]

var carol: Interactable
var _tune: Tween
var present: Interactable
var snowman: Snowman
var _home: Region
var _tree: Node3D
var _lights: FairyLights
var _hung: Node3D
var _box: Node3D
var _lid: Node3D
var _opened := false # the box as it stands


static func make(home: Region) -> ChristmasHome:
	var it := ChristmasHome.new()
	it.name = "ChristmasHome"
	it._home = home
	home.add_child(it)
	it._build()
	return it


func _build() -> void:
	var t := Trimmings.new()
	_lights = FairyLights.new()
	_lights.name = "FairyLights"
	_little_tree(t)
	_wall(t)
	for x: float in [-3.36, -2.64]:
		t.stocking(Vector3(x, 0.74, -0.86), 0.46, Basis.IDENTITY, Trimmings.RED if x < -3.0 else Trimmings.HOLLY)
	StaticBatch.mark_live(t.finish(self))
	add_child(_lights)
	_lights.light()
	_hung = Node3D.new()
	_hung.name = "Hung"
	add_child(_hung)
	_hang_all()
	# The child walks round the tree; it hides only the wall behind it.
	MeshKit.solid(self, Vector3(0.5, 1.2, 0.5), TREE + Vector3(0, 0.6, 0), 0.0, MeshKit.LAYER_CHARACTER)
	carol = Interactable.create(self, TREE + Vector3(0,0,.79), "Play the tree bells", _play_carol, .37, 1.83)
	carol.icon = "bells"
	carol.tap_box(TREE + Vector3.UP*.99, Vector3(1.17,2.14,1.01))
	carol.reach = 1.62
	present = Interactable.create(self, STAND, "Open your present", _open, .4, 1.2)
	present.icon = "present"
	present.reach = 1.5
	present.once_a_day = Christmas.PRESENT
	present.round_thing(BOX + Vector3(0, 0.2, 0), Vector2(.68, .65))
	_wrap()
	Days.day_started.connect(func(_d: int) -> void: _wrap())
	snowman = Snowman.make(self, SNOWMAN, 1.2, -0.35)
	snowman.greetable(Vector3(0.35, 0, 1.0))


# --- The little tree ------------------------------------------------------------------

# The daily present and the music are independent. Children can keep
# playing the tree, even after collecting every ornament.
func _play_carol() -> void:
	var tunes := [["joy","Joy to the World",8,0],["silent","Silent Night",8,-2],["noel","The First Noel",9,0]]
	var i := posmod(int(WorldState.get_fact("christmas.home_carol",0)), tunes.size())
	var song: Array = tunes[i]
	var score: Array = MusicBox.CAROLS[song[0]]
	if _tune:
		_tune.kill()
	_tune = create_tween()
	var count := 0
	for pair: Array in score[2]:
		if pair[0] < 0:
			continue
		_tune.tween_callback(ToyPiano.play_note.bind(get_tree(),int(pair[0])+song[3],"bells"))
		_tune.tween_interval(clampf(float(pair[1])*60.0/score[0],.18,.62))
		count += 1
		if count == song[2]:
			break
	if not Settings.get_value("reduced_motion"):
		_lights.dance(3.2)
	HeartPuffs.burst(self,to_global(TREE + Vector3.UP*1.74),"sparkle",4)
	get_tree().call_group("main","show_caption",tr(song[1]),3.1)
	WorldState.set_fact("christmas.home_carol",(i+1)%tunes.size())
	SaveService.autosave()


func _little_tree(t: Trimmings) -> void:
	t.spruce(TREE + Vector3(0, 0.12, 0), TREE_HEIGHT, TREE_REACH, TIERS, BOUGHS, false)
	# It stands in a red bucket.
	t.stick(TREE, TREE + Vector3(0, 0.25, 0), 0.15, Trimmings.RED, 1.25, 0.0, 14)
	t.stick(TREE + Vector3(0, 0.22, 0), TREE + Vector3(0, 0.255, 0), 0.196, Trimmings.CREAM, 1.0, 0.0, 14)
	t.star(TREE + Vector3(0, TREE_HEIGHT + 0.17, 0.0), 0.14)
	var k := 0
	for tip: Array in Trimmings.spruce_tips(TREE_REACH / TREE_HEIGHT, TIERS, BOUGHS):
		if absf(float(tip[2])) < 1.9: # the back is against the wall
			_lights.bulb(TREE + Vector3(0, 0.13, 0) + (tip[0] as Vector3) * TREE_HEIGHT, FairyLights.MERRY[k % 4], 0.55, k)
		k += 1
	_lights.glow(TREE + Vector3(0, TREE_HEIGHT + 0.17, 0.06), Color("ffdf94"), 1.9)


func _place(i: int) -> Transform3D:
	var want: Array = GIVEN[i]
	var best := Vector3.ZERO
	var nearest := INF
	for tip: Array in Trimmings.spruce_tips(TREE_REACH / TREE_HEIGHT, TIERS, BOUGHS):
		var off := absf((tip[0] as Vector3).y - float(want[1])) * 5.0 + absf(angle_difference(float(tip[2]), float(want[2])))
		if off < nearest:
			nearest = off
			best = tip[0]
	var way := atan2(best.x, best.z)
	return Transform3D(Basis(Vector3.UP, way * 0.5) * Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3.ONE * 0.5),
			TREE + Vector3(0, 0.12, 0) + best * TREE_HEIGHT + Vector3(sin(way) * 0.05, -0.07, cos(way) * 0.05 + 0.03))


## How many ornaments hang on the little tree: one for each present after the
## first, which held the hat.
static func given() -> int:
	return clampi(presents() - 1, 0, GIVEN.size())


static func presents() -> int:
	return int(WorldState.get_fact(Christmas.PRESENTS, 0))


func _hang_all() -> void:
	for c in _hung.get_children():
		_hung.remove_child(c)
		c.queue_free()
	var t := Trimmings.new()
	for i in given():
		ChristmasTree.ornament(t, GIVEN[i][0], _place(i))
	if not t.is_empty():
		StaticBatch.mark_live(t.finish(_hung))


# --- The room ----------------------------------------------------------------------------

## Garlands in three loops along the wall above the shelf and the window.
func _wall(t: Trimmings) -> void:
	var from := Vector3(-1.86, 2.38, -2.76)
	for i in 3:
		var a := from + Vector3(1.7 * i, 0, 0)
		var loop := Trimmings.swag(a, a + Vector3(1.7, 0, 0), 0.24, 12)
		t.garland(loop, 0.075)
		_lights.along(loop, 0.3, FairyLights.WARM, 0.62)
	for i in 4:
		t.bow(from + Vector3(1.7 * i, 0.03, 0.08), 0.34)


# --- The present --------------------------------------------------------------------------

func _wrap() -> void:
	var opened := int(WorldState.get_fact(Christmas.PRESENT, 0)) == Days.current_day
	if _box and opened == _opened:
		return
	_opened = opened
	if _box:
		remove_child(_box)
		_box.queue_free()
	_box = Node3D.new()
	_box.name = "Present"
	_box.position = BOX
	_box.rotation.y = 0.28
	add_child(_box)
	var colours: Array = PAPERS[presents() % PAPERS.size()] if not opened else PAPERS[maxi(presents() - 1, 0) % PAPERS.size()]
	var paper: Color = colours[0]
	var ribbon: Color = colours[1]
	var s := BOX_SIZE
	var t := Trimmings.new()
	if opened:
		# An open box with tissue paper peeping out.
		for side: float in [-1.0, 1.0]:
			t.box(Vector3(side * (s.x / 2.0 - 0.012), s.y / 2.0, 0), Vector3(0.024, s.y, s.z), paper)
			t.box(Vector3(0, s.y / 2.0, side * (s.z / 2.0 - 0.012)), Vector3(s.x, s.y, 0.024), paper)
			t.box(Vector3(0, s.y / 2.0, side * (s.z / 2.0 - 0.006)), Vector3(0.085, s.y + 0.004, 0.024), ribbon)
		t.box(Vector3(0, 0.02, 0), Vector3(s.x - 0.03, 0.03, s.z - 0.03), Trimmings.CREAM)
		for k in 7:
			var a := TAU * k / 7.0
			t.ball(Vector3(sin(a) * 0.12, s.y - 0.05, cos(a) * 0.1), 0.075, Trimmings.CREAM.lerp(paper, 0.12 * (k % 2)), Vector3(1.1, 0.8, 1.1))
	else:
		t.box(Vector3(0, s.y / 2.0, 0), s, paper)
		t.box(Vector3(0, s.y / 2.0, 0), Vector3(s.x * 0.2, s.y + 0.002, s.z + 0.012), ribbon)
		t.box(Vector3(0, s.y / 2.0, 0), Vector3(s.x + 0.012, s.y + 0.002, s.z * 0.2), ribbon)
	StaticBatch.mark_live(t.finish(_box, "Box"))
	_lid = Node3D.new()
	_lid.name = "Lid"
	_box.add_child(_lid)
	var top := Trimmings.new()
	top.box(Vector3(0, 0.04, 0), Vector3(s.x + 0.03, 0.08, s.z + 0.03), paper.darkened(0.08))
	top.box(Vector3(0, 0.04, 0), Vector3(s.x * 0.2, 0.088, s.z + 0.04), ribbon)
	top.box(Vector3(0, 0.04, 0), Vector3(s.x + 0.04, 0.088, s.z * 0.2), ribbon)
	top.bow(Vector3(0, 0.12, 0.02), 0.34, Basis(Vector3.RIGHT, -0.85), ribbon)
	StaticBatch.mark_live(top.finish(_lid, "Lid"))
	_lid.transform = _lid_off() if opened else Transform3D(Basis.IDENTITY, Vector3(0, s.y - 0.02, 0))


## Where the lid ends up: leaning against the box, bow to the front.
static func _lid_off() -> Transform3D:
	return Transform3D(Basis(Vector3.FORWARD, 0.95), Vector3(-0.36, 0.13, 0.05))


## Today's present: the lid pops off and what was inside floats up.
func _open() -> void:
	var n := presents()
	WorldState.set_fact(Christmas.PRESENTS, n + 1)
	ToyPiano.play_fun(get_tree(), "clap")
	var from := _lid.transform
	_opened = false
	_wrap()
	var above := to_global(BOX + Vector3(0, 0.55, 0))
	HeartPuffs.burst(self, above, "sparkle", 3)
	if not Settings.get_value("reduced_motion"):
		var off := _lid.transform
		_lid.transform = from
		var hop := create_tween()
		hop.tween_method(func(v: float) -> void:
			_lid.transform = from.interpolate_with(off, v).translated(Vector3(0, sin(v * PI) * 0.45, 0)), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	if n == 0:
		_hat()
	elif n <= GIVEN.size():
		_ornament(n - 1)
	else:
		_gingerbread()


func _hat() -> void:
	WorldState.set_fact("player.hat", "bobble")
	_say(tr("A warm red hat, just for you! Merry Christmas!"), tr("I opened my first Christmas present: a warm red hat!"), "christmas_hat")
	AudioService.play("celebrate")
	var t := Trimmings.new()
	Trimmings._bobble(t, Vector3(0, -0.05, 0), 0.17, Trimmings.RED)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	await _float_up(t, func() -> Vector3: return player.global_position + Vector3(0, 1.12, 0))
	if is_instance_valid(player):
		player.refresh_look()
		HeartPuffs.burst(self, player.global_position + Vector3(0, 1.4, 0.2), "sparkle", 3)


func _ornament(i: int) -> void:
	var what := tr(str(ChristmasTree.ORNAMENTS[GIVEN[i][0]][0]))
	_say(tr("For your own little tree: the %s!") % what, "", "")
	for k in 3:
		_ring([64, 67, 72][k], 0.12 * k)
	var t := Trimmings.new()
	ChristmasTree.ornament(t, GIVEN[i][0], Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3.ZERO))
	var to := to_global(_place(i).origin)
	await _float_up(t, func() -> Vector3: return to)
	if not is_inside_tree():
		return
	_hang_all()
	HeartPuffs.burst(self, to + Vector3(0, 0.05, 0.2), "sparkle", 2)
	_lights.dance(2.0)
	if given() == GIVEN.size():
		_say(tr("Your little tree is full. How it shines!"), tr("My own little Christmas tree is finished."), "christmas_little_tree")
		AudioService.play("celebrate")


func _gingerbread() -> void:
	_say(tr("A gingerbread friend, still warm. Yum!"), "", "")
	for k in 3:
		_ring([67, 71, 74][k], 0.12 * k)
	var t := Trimmings.new()
	ChristmasTree.ornament(t, 2, Transform3D(Basis.from_scale(Vector3.ONE * 0.7), Vector3.ZERO))
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		await _float_up(t, func() -> Vector3: return player.global_position + Vector3(0, 0.95, 0.1))


func _ring(midi: int, after: float) -> void:
	get_tree().create_timer(maxf(after, 0.01)).timeout.connect(func() -> void:
		if is_inside_tree():
			ToyPiano.play_note(get_tree(), midi, "bells"))


func _say(words: String, journal: String, ref: String) -> void:
	get_tree().call_group("main", "show_caption", words, 5.0)
	if not journal.is_empty():
		Journal.add("found", journal, ref)


## What was in the box rises out of it, turns once so the child can see it,
## and goes where it belongs (`target`, in the world).
func _float_up(t: Trimmings, target: Callable) -> void:
	var mesh := t.finish(self, "Surprise")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var from := to_global(BOX + Vector3(0, 0.3, 0))
	var up := to_global(BOX + Vector3(0, 0.95, 0.15))
	if Settings.get_value("reduced_motion"):
		mesh.global_position = up
		await get_tree().create_timer(0.9).timeout
	else:
		mesh.global_position = from
		mesh.scale = Vector3.ONE * 0.3
		var rise := create_tween()
		rise.tween_property(mesh, "global_position", up, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.parallel().tween_property(mesh, "scale", Vector3.ONE * 1.25, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.parallel().tween_property(mesh, "rotation:y", TAU, 1.1).set_trans(Tween.TRANS_SINE)
		await rise.finished
		if not is_instance_valid(mesh):
			return
		var there := create_tween()
		there.tween_method(func(v: float) -> void:
			var at := up.lerp(target.call(), v) + Vector3(0, sin(v * PI) * 0.3, 0)
			mesh.global_position = at
			mesh.scale = Vector3.ONE * lerpf(1.25, 0.9, v), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
		await there.finished
	if is_instance_valid(mesh):
		mesh.queue_free()
