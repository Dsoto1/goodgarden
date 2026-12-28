class_name StoneSkipping
extends Node3D
## Skipping stones on the river below the village. The child throws a flat
## stone and it skips across the water, plip, plip, plip, leaving rings,
## and the caption counts the skips (and says when it's their best ever,
## kept as the fact "play.best_skips"; there's no score beyond that). The
## first throw of the day, Pip comes over from the square to have a go too.
## Built by the village region; positions are the village's own.

## Where the pile of flat stones sits on the bank.
const SPOT := Vector3(8.0, 0, 9.4)
## How likely each number of skips is (1 to 7): mostly three or four.
const SKIP_WEIGHTS := [1, 2, 4, 4, 3, 2, 1]
const COUNT_WORDS := ["", "One skip", "Two skips", "Three skips", "Four skips", "Five skips", "Six skips", "Seven skips"]
## The stone flies toward the camera, and all but its first skip would be off
## the bottom of the picture. While it goes, the view rises over the water.
const WATCH := {"pitch": 38.0, "distance": 11.0, "height": 0.6, "beyond": Vector3(0, 0, 3.4)}
const LINGER := 1.2 # seconds the view stays after the last skip

var friends: HideAndSeek
var _rng := RandomNumberGenerator.new()
var _busy := false
var _watch_left := 0.0 # seconds more to look at the water
var _watch_from := Vector3.ZERO # where the child stands meanwhile


func build(with_friends: HideAndSeek) -> void:
	friends = with_friends
	_rng.randomize()
	set_process(false) # only while watching a stone
	for k in 5:
		var s := MeshKit.sphere(self, 0.09, SPOT + Vector3(-0.15 + (k % 3) * 0.14, 0.03 + (k / 3) * 0.04, -0.05 + (k / 3) * 0.08), "stone", Vector3(1, 0.32, 0.8), 8, 3)
		s.rotation.y = k * 0.7
	var use := Interactable.create(self, SPOT + Vector3(0, 0, -0.6), "Skip a stone", throw_stone, 0.5, 0.8)
	use.round_thing(SPOT + Vector3(0, 0.05, 0), Vector2(0.5, 0.1))
	use.reach = 1.8
	use.guide_jobs.append("play.skipped_day")


## How many skips this throw makes.
func roll_skips() -> int:
	var total := 0
	for w: int in SKIP_WEIGHTS:
		total += w
	var roll := _rng.randi_range(1, total)
	for i in SKIP_WEIGHTS.size():
		roll -= int(SKIP_WEIGHTS[i])
		if roll <= 0:
			return i + 1
	return 3


## The child throws: returns how many skips.
func throw_stone() -> int:
	if _busy:
		return 0
	_busy = true
	var player := get_tree().get_first_node_in_group("player") as Player
	if _watch(player):
		var over := Terrain.river_z(player.global_position.x) - player.global_position.z
		player.rotation.y = atan2(0.0, -over) # face the water
	var from := player.model.hand_position() if player else to_global(SPOT + Vector3(0, 0.9, 0))
	var n := roll_skips()
	var best := int(WorldState.get_fact("play.best_skips", 0))
	WorldState.set_fact("play.skipped_day", Days.current_day) # ticks a letter's "skip stones" job
	if n > best:
		WorldState.set_fact("play.best_skips", n)
	_skip(from, n, func() -> void:
		_busy = false
		_watch_left = minf(_watch_left, LINGER)
		if not _at_bank():
			return
		var line := tr(str(COUNT_WORDS[n])) + "! " + "Plip! ".repeat(n).strip_edges()
		if n > best and best > 0:
			line += " " + tr("That's your best ever!")
		_say(line, 3.5)
		# Let the count be read first: Pip's words take its place.
		get_tree().create_timer(3.0).timeout.connect(_pip_joins))
	return n


## A stone may still be in the air when the child chooses something else.
## Keep Pip with the parade and save his turn for a later throw.
func _at_bank(player: Player = null) -> bool:
	if not GameState.is_exploring() or Interaction.playing():
		return false
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
	if player == null or player.approaching() or player.walk_goal() != null:
		return false
	return player.global_position.distance_to(to_global(SPOT)) <= 3.0


## Raises the view over the water, if the child is standing here to see it.
func _watch(player: Player) -> bool:
	if player == null or not _at_bank(player):
		return false
	if _watch_left <= 0.0:
		get_tree().call_group("camera_rig", "push_zone", WATCH)
	_watch_left = 8.0 # until the stone has sunk
	_watch_from = player.global_position
	set_process(true)
	return true


## The view goes back to following the child, at once if they walk off.
func _process(delta: float) -> void:
	_watch_left -= delta
	var player := get_tree().get_first_node_in_group("player") as Player
	if _watch_left <= 0.0 or player == null or player.global_position.distance_to(_watch_from) > 0.4:
		_watch_left = 0.0
		set_process(false)
		get_tree().call_group("camera_rig", "pop_zone", WATCH)


## The first throw of the day, Pip runs over to try too.
func _pip_joins() -> void:
	if not is_instance_valid(friends) or friends.playing or not _at_bank() or int(WorldState.get_fact("play.pip_skipped_day", -1)) == Days.current_day:
		return
	WorldState.set_fact("play.pip_skipped_day", Days.current_day)
	var pip := friends.friends[0]
	pip.visit(to_global(SPOT + Vector3(0.9, 0, 0.2)), 25.0, 0.2)
	_say(tr("Pip: Ooh, skipping stones! Wait for me!"), 3.0)
	_pip_throw_when_here(pip, 40)


## Pip throws once he has reached the bank (or gives up waiting after a while).
func _pip_throw_when_here(pip: Wanderer, tries: int) -> void:
	if not is_instance_valid(pip) or not is_instance_valid(friends) or friends.playing or not _at_bank():
		return
	var at := to_global(SPOT + Vector3(0.9, 0, 0.2))
	if tries > 0 and Vector2(pip.global_position.x - at.x, pip.global_position.z - at.z).length() > 1.0:
		get_tree().create_timer(0.5).timeout.connect(_pip_throw_when_here.bind(pip, tries - 1))
		return
	pip.pause_for(4.0)
	var his := roll_skips()
	_watch(get_tree().get_first_node_in_group("player") as Player)
	_skip((pip.model as CharacterModel).hand_position(), his, func() -> void:
		_watch_left = minf(_watch_left, LINGER)
		if _at_bank():
			_say(tr("Pip: %s! Can you do more? Let's both try again!") % tr(str(COUNT_WORDS[his])), 4.0))


## A stone from `from` that skips `n` times across the river, then sinks.
func _skip(from: Vector3, n: int, done: Callable) -> void:
	var water := Terrain.RIVER_LEVEL + 0.02
	var across := Vector3(from.x, 0, Terrain.river_z(from.x)) - Vector3(from.x, 0, from.z)
	var dir := across.normalized() if across.length() > 0.1 else Vector3(0, 0, -1)
	dir = dir.rotated(Vector3.UP, _rng.randf_range(-0.35, 0.35))
	var stone := MeshKit.sphere(self, 0.07, Vector3.ZERO, "stone", Vector3(1, 0.32, 0.8), 8, 3)
	stone.top_level = true
	stone.global_position = from
	var tw := stone.create_tween()
	var at := from
	var hop := 2.4
	for i in n:
		var land := Vector3(at.x, water, at.z) + dir * hop
		var peak := (at + land) / 2.0 + Vector3(0, 0.35 + hop * 0.12, 0)
		var t := 0.22 + hop * 0.06
		tw.tween_property(stone, "global_position", peak, t * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(stone, "global_position", land, t * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(_ring.bind(land))
		at = land
		hop *= 0.68
	tw.tween_property(stone, "global_position", at + dir * 0.3 + Vector3(0, -0.25, 0), 0.35)
	tw.tween_callback(func() -> void:
		stone.queue_free()
		done.call())


## A ring spreading on the water where the stone touched, and a plip.
func _ring(at: Vector3) -> void:
	ToyPiano.play_at(self, "plop", 8.0)
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.16
	mesh.outer_radius = 0.2
	mesh.rings = 20
	mesh.ring_segments = 4
	ring.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.top_level = true
	add_child(ring)
	ring.global_position = at + Vector3(0, 0.01, 0)
	ring.scale = Vector3(1, 0.15, 1)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(4.0, 0.15, 4.0), 1.0)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 1.0)
	tw.tween_callback(ring.queue_free)


func _say(text: String, seconds := 4.0) -> void:
	get_tree().call_group("main", "show_caption", text, seconds)
