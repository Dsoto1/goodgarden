extends Node
## The morning after a gift. Rebuild from the child's journal, including on
## Continue (no day_started signal). Nothing here is on the jobs list.

const Garden := preload("res://scripts/world/friendship_garden.gd")
const Baker := preload("res://scripts/world/friendship_bread.gd")
const Note := preload("res://scripts/ui/friendship_note.gd")
const MIRIAM := "Miss Miriam"
const TOBIAS := "Mr. Tobias"
const BOX := GardenRegion.FLOWER_BOX
const STAND := Vector3(1.3, 0.1, 2.45)
const TABLE := Vector3(1.6, 0.867, -0.76)
const WATERED := "friendship.watered"
const SHARED := "friendship.shared_day"

@onready var world := get_parent() as World
var flowers: Interactable
var bread: Interactable
var plate: Node3D
var note: Note
var stage := 0
var count := 0
var _first := 0
var _latest := {}
var _bed: Node3D
var _delay := Timer.new()


func _ready() -> void:
	Gifts.restore_sizes()
	_delay.one_shot = true
	add_child(_delay)
	_delay.timeout.connect(_remember)
	Interaction.focus_changed.connect(_approach)
	Interaction.interacted.connect(func(_it: Interactable) -> void: _delay.stop())
	Days.day_started.connect(_morning)
	_morning(Days.current_day)


func _morning(day: int) -> void:
	_delay.stop()
	_latest.clear()
	_first = 0
	count = 0
	var garden_key := Gifts.journal_key(MIRIAM)
	for e in Journal.entries():
		var when := int(e.day)
		if when < 1 or when >= day or e.kind != "work" or not str(e.ref).begins_with("gift_"):
			continue
		var key := str(e.ref).trim_suffix("_%d" % when)
		_latest[key] = maxi(when, int(_latest.get(key, 0)))
		if key == garden_key:
			_first = when if _first == 0 else mini(when, _first)
			count = mini(Gifts.MAX, count + Gifts.bunch_size(e))
	_grow()
	_deliver()


func _last(who: String) -> int:
	return int(_latest.get(Gifts.journal_key(who), 0))


## Resting alone brings the garden to full flower. A drink of water can
## bring the next bloom early. A second gift never resets a grown plant.
func _grow() -> void:
	if is_instance_valid(flowers):
		flowers.free()
	stage = 0
	if _first == 0:
		return
	stage = mini(3, Days.current_day - _first + int(WorldState.get_fact(WATERED, false)))
	flowers = Interactable.create(world.regions.garden, BOX + Vector3(0.28, 0.16, 0),
			"Look at our flowers", _open_flowers, 0.59, 1.18)
	flowers.reach = 1.4
	flowers.icon = "flower"
	if _last(MIRIAM) == Days.current_day - 1:
		HappeningHints.register(flowers, "flower")
	_bed = Node3D.new()
	flowers.add_child(_bed)
	_bed.position = BOX - flowers.position
	_bed.rotation.y = PI / 2
	MeshKit.solid(_bed, Vector3(0.96, 0.34, 0.46), Vector3.UP * 0.17)
	Garden.plant(_bed, stage, count)


## One basket can wait through any number of missed mornings. A gift made
## today still gets its own reply tomorrow, even if the child shares now.
func _deliver() -> void:
	if is_instance_valid(bread):
		bread.free()
	if is_instance_valid(plate):
		plate.free()
	var shared := int(WorldState.get_fact(SHARED, 0))
	if shared == Days.current_day:
		plate = Node3D.new()
		plate.name = "BreadForSupper"
		plate.position = TABLE
		world.regions.home.add_child(plate)
		Baker.share(plate)
	elif _last(TOBIAS) > 0 and _last(TOBIAS) >= shared:
		bread = Interactable.create(world.regions.home, STAND + Vector3(0, 0.32, -0.27),
				"Read the baker's note", _open_bread, 0.5, 0.86)
		bread.reach = 1.36
		bread.icon = "bread"
		var stool := Node3D.new()
		stool.position = STAND - bread.position
		bread.add_child(stool)
		MeshKit.solid(stool, Vector3(0.64, 0.53, 0.45), Vector3.UP * 0.265)
		Baker.delivery(stool)


func morning_line() -> String:
	if is_instance_valid(bread) and _last(TOBIAS) == Days.current_day - 1:
		return tr("Can you smell fresh bread?")
	if _first == Days.current_day - 1 and _first > 0:
		return tr("Miss Miriam left a surprise by the garden gate.")
	return ""


func _open() -> void:
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	world.player.model.hide()
	note = Note.new()
	note.closed.connect(_leave)
	get_tree().call_group("main", "add_overlay", note)
	AudioService.play("page")


func _leave() -> void:
	world.player.model.show()
	world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)


func _open_flowers() -> void:
	_open()
	var centre := _bed.global_position + Vector3.UP * 0.56
	var large := UiStyle.text_scale() > 1.25
	var aim := centre + Vector3(0.1, -0.48 if large else -0.32, 0)
	world.rig.focus_on(aim, 2.42 if large else 2.09, 19.0, 101.0, centre + Vector3.RIGHT * 0.38)
	var words := tr("I planted your flower by the gate. Shall we give it a drink?") if count == 1 else tr("I planted your flowers by the gate. Shall we give them a drink?")
	if stage == 3:
		words = tr("Look how our flowers grew! Can you find the little bee?")
		if Days.snow() > 0.0 or Days.raining():
			words = tr("Our flowers are all snug together. Can you find two pink ones?")
	elif Days.raining():
		words = tr("The rain is watering our flowers. I love the sound it makes!")
	elif WorldState.get_fact(WATERED, false):
		words = tr("You watered our flowers. Can you spot the new white one?")
	else:
		note.accepted.connect(_water, CONNECT_ONE_SHOT)
		note.read(tr("From Miss Miriam"), words, tr("Water the flowers"), "water")
		return
	note.read(tr("From Miss Miriam"), words)


func _water() -> void:
	WorldState.set_fact(WATERED, true)
	Journal.add("found", tr("I watered the flowers Miss Miriam planted for us."), "friendship_flowers")
	stage += 1
	_bed.get_node("FriendshipGarden").free()
	var animate: bool = not Settings.get_value("reduced_motion")
	Garden.plant(_bed, stage, count, animate)
	if animate:
		_sprinkle()
	AudioService.play("pet")
	var words := tr("Two more flowers opened! One is blue and one is white.")
	if stage == 3:
		words = tr("A bee found our flowers! Look by the tall pink one.") if Days.snow() <= 0.0 else tr("Look how tall our pink flower grew!")
	note.read(tr("Our little garden"), words)
	SaveService.autosave()


func _open_bread() -> void:
	_open()
	var centre: Vector3 = world.regions.home.global_position + STAND + Vector3.UP * 0.7
	var large := UiStyle.text_scale() > 1.25
	var aim := centre + Vector3(0, -0.21 if large else -0.16, 0.11)
	world.rig.focus_on(aim, 1.6 if large else 1.4, 27.0, -12.0, centre + Vector3.BACK * 0.32)
	var words := tr("Your flowers made me smile. I baked this loaf for you to share.")
	if WorldState.has_fact(SHARED):
		words = tr("I thought of you as I kneaded the dough. Save me a crust!")
	note.accepted.connect(_share, CONNECT_ONE_SHOT)
	note.read(tr("From Mr. Tobias"), words, tr("Share the bread"), "bread")


func _share() -> void:
	WorldState.set_fact(SHARED, Days.current_day)
	Journal.add("found", tr("I put Mr. Tobias's bread on our table to share."), "friendship_bread")
	_deliver()
	var centre := plate.global_position
	world.rig.focus_on(centre + Vector3(0, -0.08, 0.14), 1.38, 48.0, 10.0, centre + Vector3.BACK * 0.3)
	AudioService.play("place")
	note.read(tr("At the supper table"), tr("Three slices to share. Who would you like to sit beside?"))
	SaveService.autosave()


## A small pour with a fixed spout during the stream. Drops travel in arcs
## into the soil. Closing the note removes the whole effect at once.
func _sprinkle() -> void:
	var pour := Node3D.new()
	_bed.add_child(pour)
	note.closed.connect(pour.queue_free)
	var can := CraftedProps.watering_can(pour, Vector3(0.8, 0.88, 0.16), PI / 2)
	can.scale = Vector3.ONE * 0.84
	can.rotation_order = EULER_ORDER_ZXY
	var tilt := 0.98
	var tip := can.position + CraftedProps.CAN_TIP.rotated(Vector3.UP, PI / 2).rotated(Vector3.BACK, tilt) * can.scale
	var t := pour.create_tween().set_parallel()
	t.tween_property(can, "position:y", can.position.y, 0.32).from(1.56)
	t.tween_property(can, "rotation:z", tilt, 0.32).set_trans(Tween.TRANS_SINE)
	for i in 30:
		var drop := MeshKit.sphere(pour, 0.015, tip, "glass_blue", Vector3(0.86, 1.5, 0.86), 6, 3)
		drop.hide()
		var delay := 0.32 + float(i) * 0.029
		var fall := Vector3(-0.13 - 0.12 * sin(i * 1.7), 0, 0.078 * cos(i * 2.3))
		t.tween_callback(drop.show).set_delay(delay)
		t.tween_method(func(u: float) -> void:
			drop.position = tip + fall * u + Vector3.DOWN * (tip.y - 0.34) * u * u,
			0.0, 1.0, 0.37).set_delay(delay)
		t.tween_callback(drop.hide).set_delay(delay + 0.37)
	t.tween_property(can, "rotation:z", 0.0, 0.32).set_delay(1.22)
	t.tween_property(can, "position:y", 1.85, 0.48).set_delay(1.38)
	t.chain().tween_callback(pour.queue_free)


## A small memory when the child lingers beside a friend. Never insert a
## turn into a conversation, interrupt a task or speak over another line.
const MEMORIES := {
	MIRIAM: "I planted your flowers just inside the garden gate. Come and see!",
	TOBIAS: "I left a little something by your door. Follow your nose!",
	"Mrs. Ruth": "I pressed your flower in my book. It keeps my place!",
	"Mr. Amos": "I carved your flower into the handle of my favourite spoon.",
	"Mrs. Greta": "I put your flower by the cinnamon. What a lovely smell!",
	"Brother Elias": "I drew your flower in the corner of a page. I put a tiny bee beside it.",
	"Captain Mara": "Your flower sailed with me all the way across the bay!",
	"Mr. Finn": "I showed your flower to the ducks. One quacked twice!",
	"Mrs. Hannah": "I found a petal from your flower in the henhouse!",
	"Mr. Silas": "I kept a petal from your flower in my hat. It came up the hill with me.",
	"Pip": "A butterfly landed right on your flower. I hardly dared to breathe!",
	"Rosie": "I wore your flower in my hair until bedtime.",
	"Tom": "I drew a bee as big as my hand beside your flower!",
	"the woodcutter": "Your flower rode home on top of my bundle of sticks.",
	"the drover": "My ewe sniffed your flower and sneezed. So did I!",
	"the fisher girl": "I showed Mr. Finn your flower. He tucked it in my hat.",
	"the pedlar": "I found a ribbon just the colour of your flower!",
	"the pilgrim": "I remembered you in my prayers when I saw your flower.",
	"the shepherd boy": "My dog fell asleep with his nose beside your flower.",
	"the watchtower keeper": "A swallow came to see your flower on my windowsill.",
}


func _approach(target: Interactable) -> void:
	_delay.stop()
	if target and MEMORIES.has(target.gift_name) and _last(target.gift_name) > 0:
		_delay.start(0.7)


func _remember() -> void:
	var target := Interaction.focused
	if not GameState.is_exploring() or not is_instance_valid(target) or not target.is_available() or Gifts.count() > 0:
		return
	var who := target.gift_name
	var key := "friendship.heard." + who.to_snake_case()
	if _last(who) == 0 or not MEMORIES.has(who) or WorldState.has_fact(key) or Gifts.received(who) > 0:
		return
	var main := get_tree().get_first_node_in_group("main") as Main
	if not main or not main.hud:
		return
	# The HUD reads the action prompt first. Give the child the chance
	# to hear it all, even with a slower speech rate.
	if AudioService.is_speaking() or not main.hud.caption_text().is_empty():
		_delay.start(0.5)
		return
	var line := tr(MEMORIES[who])
	if who == TOBIAS and not is_instance_valid(bread):
		line = tr("Do you like the crust? It's my favourite part!")
	elif who == MIRIAM and WorldState.get_fact(WATERED, false):
		line = tr("I saw you gave our flowers a drink. We're gardeners together!")
	WorldState.set_fact(key, true)
	var reaction := target.get_node_or_null("NeighbourReaction")
	if reaction:
		reaction.remember(line)
	main.show_caption("%s: %s" % [Gifts.speaker(who), line], 4.5)
