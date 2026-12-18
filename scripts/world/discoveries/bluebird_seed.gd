extends Node3D
## A seed from the fig visitor. Nothing occupies a crop bed or has a deadline.
## The pots are rebuilt from dates so a long absence never loses the flowers.

const Flowers := preload("res://scripts/world/discoveries/blue_flowers.gd")
const Garden := preload("res://scripts/world/friendship_garden.gd")
const Note := preload("res://scripts/ui/friendship_note.gd")
const FIGS := "kindness.figs_day"
const BLOOM := "kindness.bloom_day"
const CUTTING := "kindness.cutting_day"
const PATCH := Vector3(7.62, 0, -3.27)
const COTTAGE := Vector3(-5.86, 0, -23.92)
const BAKERY := Vector3(-0.55, 0, -36.79)

@onready var world := get_parent() as World
var patch: Interactable
var cottage: Interactable
var bakery: Interactable
var note: Note
var _looking: Interactable
var _pin: Node3D


func _ready() -> void:
	name = "BlueFlowers"
	WorldState.fact_changed.connect(_changed)
	Days.day_started.connect(_morning)
	_morning(Days.current_day)


func _exit_tree() -> void:
	# The cutting is worn by Miriam, who can outlive this set of pots.
	if is_instance_valid(_pin):
		_pin.queue_free()


## A garden from before the seed was introduced has a shared basket
## but no date. Let the child find the seed on their first walk back.
static func stage() -> int:
	var bloom := int(WorldState.get_fact(BLOOM, 0))
	if bloom > 0:
		return clampi(3 + Days.current_day - bloom, 1, 3)
	return -1 if int(WorldState.get_fact(FIGS, 0)) >= Days.current_day else 0


static func clue() -> String:
	var shared := int(WorldState.get_fact(CUTTING, 0))
	if shared > 0:
		if Days.current_day >= shared + 3:
			return TranslationServer.translate("A bluebird, a gardener and a baker. Look for blue petals at the bakery door.")
		if Days.current_day >= shared + 2:
			return TranslationServer.translate("New flowers at Miss Miriam’s thatched cottage! Who else is new on the garden fence?")
		return TranslationServer.translate("Find Miss Miriam’s thatched cottage on the village path to the chapel.")
	match stage():
		0: return TranslationServer.translate("What did the bluebird leave in the little pot beside your four garden beds?")
		1, 2: return TranslationServer.translate("Look in the little pot by your garden beds. What will grow from the bluebird’s seed?")
		3: return TranslationServer.translate("Your pot is full of blue flowers. Miss Miriam has a question for you.")
	return TranslationServer.translate("You shared your figs. Who is waiting on the fence beside your four garden beds?")


func _changed(key: String, value: Variant) -> void:
	if not is_inside_tree() or key not in [FIGS, BLOOM, CUTTING]:
		return
	_morning(Days.current_day)
	# Only a real conversation is a gift. Rehydrating facts is silent.
	if key == CUTTING and value != null and Dialogue.active_id == "miriam":
		_gave()


func _morning(day: int) -> void:
	if not is_inside_tree():
		return
	var shared := int(WorldState.get_fact(CUTTING, 0))
	var age := day - shared if shared > 0 else -1
	# Only point at a new discovery. The postcard keeps its clue for later.
	var seed_day := int(WorldState.get_fact(FIGS, 0)) + 1
	var new_gift := (stage() == 0 and day == seed_day) or (age < 0 and day == int(WorldState.get_fact(BLOOM, 0)))
	patch = _place(patch, PATCH, -112, stage(), new_gift)
	cottage = _place(cottage, COTTAGE, 94, -1 if age < 1 else (2 if age == 1 else 3), age == 2)
	bakery = _place(bakery, BAKERY, 0, 3 if age >= 3 else -1, age == 3)
	# A cutting tucked into her apron, on the opposite side from a gift pin.
	if is_instance_valid(_pin) and age != 0:
		_pin.queue_free()
		_pin = null
	if age == 0 and not _pin and world.npcs.has("miriam"):
		_pin = Flowers.cutting()
		world.npcs.miriam.model.wear_cutting(_pin)


func _place(it: Interactable, at: Vector3, yaw: float, growth: int, hint: bool) -> Interactable:
	if growth < 0:
		if it:
			if _looking == it:
				dismiss()
			it.free()
		return null
	if not it:
		it = Interactable.create(self, at, "Look at the blue flowers", Callable(), 0.43, 1.23)
		it.action = _open.bind(it)
		it.reach = 1.42
		it.icon = "flower"
	if it.get_meta("growth", -1) != growth:
		it.set_meta("growth", growth)
		var old := it.get_node_or_null("BlueFlowers")
		if old:
			old.free()
		var plant := Flowers.pot(growth)
		plant.rotation_degrees.y = yaw
		if at == BAKERY:
			Garden.add_bee(plant, Vector3(0.346, 0.803, 0.119))
		it.add_child(plant)
	if hint and not it.is_in_group(HappeningHints.GROUP):
		HappeningHints.register(it, "flower")
	elif not hint and it.is_in_group(HappeningHints.GROUP):
		it.remove_from_group(HappeningHints.GROUP)
	it.prompt = ["Look by the blue feather", "Water the seed", "Look at the little shoot", "Look at the blue flowers"][growth]
	if at == PATCH and growth == 3 and not WorldState.has_fact(CUTTING):
		it.prompt = "Read Miss Miriam’s note"
	return it


func _open(it: Interactable) -> void:
	if not GameState.is_exploring() or note:
		return
	_looking = it
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	world.player.stop()
	world.player.model.hide()
	var yaw: float = it.get_node("BlueFlowers").rotation_degrees.y
	var large := UiStyle.text_scale() > 1.25
	var centre := it.global_position + Vector3.UP * 0.46
	var aim := centre - Vector3.UP * (0.51 if large else 0.29)
	var cut := centre + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw)) * 0.67
	world.rig.focus_on(aim, 2.36 if large else 1.94, 21.0, yaw, cut)
	note = Note.new()
	note.closed.connect(dismiss)
	note.accepted.connect(_accept)
	get_tree().call_group("main", "add_overlay", note)
	AudioService.play("page")
	_read()


func dismiss() -> void:
	if not note:
		return
	if not note.is_queued_for_deletion():
		AudioService.stop_narration()
		note.queue_free()
	note = null
	_looking = null
	world.player.model.show()
	world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)


func _read() -> void:
	if _looking == bakery:
		note.read(tr("From Mr. Tobias"), tr("Miss Miriam shared a stem with me. Now the bees visit before I’ve baked my first loaf!"))
	elif _looking == cottage:
		if cottage.get_meta("growth") == 2:
			note.read(tr("From Miss Miriam"), tr("A new leaf! I tucked your cutting here, where the morning sun falls."))
		else:
			note.read(tr("From Miss Miriam"), tr("Your flowers grew by my door. I saved a stem for Mr. Tobias at the bakery."))
	elif WorldState.has_fact(CUTTING):
		note.read(tr("The bluebird’s flowers"), clue())
	else:
		match stage():
			0: note.read(tr("A blue feather"), tr("There’s a seed under this feather! Shall we tuck it into the soil?"), tr("Plant the seed"), "seedling")
			1: note.read(tr("Tucked in"), tr("The seed is snug in the soil. A little water will help it wake up."), tr("Water the seed"), "water")
			2: note.read(tr("A tiny shoot"), tr("Little green leaves! Let’s see what opens in the morning."))
			3: note.read(tr("From Miss Miriam"), tr("May I grow a flower from one little stem? Yours will keep blooming."), tr("Share a cutting"), "flower")


func _accept() -> void:
	if _looking != patch or not note or GameState.mode() != GameState.Mode.REFLECTION or WorldState.has_fact(CUTTING):
		return
	match stage():
		0:
			WorldState.set_fact(BLOOM, Days.current_day + 2)
			Journal.add("found", tr("I planted a seed the bluebird left beside my garden."), "bluebird_seed")
			AudioService.play("pet")
		1:
			WorldState.set_fact(BLOOM, Days.current_day + 1)
			if not Settings.get_value("reduced_motion"):
				Garden.sprinkle(patch.get_node("BlueFlowers"), note.closed, true)
			AudioService.play("pet")
		3:
			WorldState.set_fact(CUTTING, Days.current_day)
			_gave()
			return
		_:
			return
	_read()
	SaveService.autosave()


func _gave() -> void:
	Journal.add("found", tr("I shared a cutting of my blue flowers with Miss Miriam."), "blue_cutting")
	if note:
		note.read(tr("From Miss Miriam"), tr("Thank you! In two mornings, look for blue at my thatched cottage on the path to the chapel."))
		var gift := Flowers.cutting()
		var plant := patch.get_node("BlueFlowers")
		plant.add_child(gift)
		gift.position = Vector3(0.45, 0.32, 0.03)
		gift.rotation.z = -0.33
		note.closed.connect(gift.queue_free)
		if not Settings.get_value("reduced_motion"):
			gift.create_tween().tween_property(gift, "position", gift.position, 0.64).from(Vector3(0.03, 0.39, 0.04)).set_trans(Tween.TRANS_SINE)
	AudioService.play("pet")
	SaveService.autosave()
