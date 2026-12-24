extends Node3D
## A small working model on a real table. No separate activity panel or
## per-frame animation. A visit remembers the last of three poses.
const TOYS := {
	"honey": ["Fill the honey jars", "Honey for the next family!", "heart"],
	"supper": ["Set out the bread", "There’s room for a friend.", "bread"],
	"basket": ["Wind the wool", "One more ball of soft wool.", "sheep"],
	"wheat": ["Gather the grain", "The miller can make flour with this.", "bread"],
	"chime": ["Play the little bells", "Hear the bells answer each other.", "bells"],
	"clock": ["Wind the clock", "Tick, tock! Where did the little hand go?", "sun"],
	"quilt": ["Turn the quilt squares", "Look how the pattern changes!", "paint"],
	"boat": ["Raise a sail", "A little wind will take us home.", "boat"],
	"sails": ["Turn the sails", "The wind turns the millstones.", "mill"],
	"wheel": ["Turn the water wheel", "The river helps grind the grain.", "water"],
	"bloom": ["Tend the little pot", "A flower for the windowsill.", "flower"],
	"chick": ["Call the chicks", "Peep, peep! Who is in the straw?", "hen"],
	"lantern": ["Light the lantern", "A light to guide a traveller home.", "lantern"],
	"candle": ["Light a candle", "Who would you like to pray for today?", "cross"],
	"pearl": ["Look inside the shells", "A pearl, smooth as a raindrop.", "water"],
	"stars": ["Find the stars", "A little more light in the sky.", "star"],
	"crystal": ["Polish the stones", "See the colours inside the rock!", "wonder"],
}

const Keepsake := preload("res://scripts/world/village_keepsake.gd")
var keepsake: Keepsake
var kind: String
var key: String
var step: int
var accent: String
var moving: Node3D
var use: Interactable
var animation: Tween
var notes: Tween
var _flour: MeshInstance3D
var _room: int
var flower := ""

const CALLS := {
	7: ["Three buds, tucked in tight.", "A bee has found the first flower!", "A bouquet for the windowsill!"],
	8: ["The sails turn the stones.", "The wind caught the sails!", "Feel how fine the flour is."],
	9: ["The stream keeps flowing.", "Splash! The wheel is turning!", "The river helped us grind the grain."],
	10: ["One tiny peep.", "Two little heads!", "Three chicks, all snug together."],
	12: ["Another sheaf of wheat!", "Golden grain goes in.", "Soft white flour comes out!"],
	16: ["Where did the other chicks go?", "Here comes a speckled friend!", "Three hungry beaks!"],
}


static func make(parent: Node3D, at: Vector3, what: String, room_id: String, seed_value: int, village := false) -> Node3D:
	var toy := new()
	toy.name = "Discovery"
	toy._room = seed_value
	toy.kind = what
	toy.key = "discovery.room." + room_id
	toy.step = posmod(int(WorldState.get_fact(toy.key, 0)), 3)
	toy.position = at
	toy.accent = ["cloth_red","pine","felt_blue","hair_red"][seed_value % 4]
	parent.add_child(toy)
	toy._build(village)
	return toy


func _build(village: bool) -> void:
	# In room coordinates so the artwork can change size independently.
	# Accept taps anywhere on the tabletop or on a tall working model.
	var aisle := Vector3(position.x, 0, position.z + .76)
	use = Interactable.create(get_parent(), aisle, TOYS[kind][0], _turn, .46, 1.55)
	use.tap_box(position, Vector3(3.12, .64, 1.08))
	use.tap_box(position + Vector3.UP * .64, Vector3(1.6, 1.36, 1.0))
	use.icon = TOYS[kind][2]
	use.reach = 1.65
	if village:
		keepsake = Keepsake.place(self, Vector3.ZERO, kind, step)
		use.tap_box(position + Vector3.UP*1.49, Vector3(1.81,.79,1.03))
		return
	MeshKit.cylinder(self,.64,.67,.072,Vector3.UP*.038,"wood_dark",24)
	MeshKit.cylinder(self,.61,.63,.042,Vector3.UP*.091,"wood_light",24)
	moving = Node3D.new()
	add_child(moving)
	if kind in ["sails","wheel","clock"]:
		_rotor()
	elif kind == "quilt":
		moving.position = Vector3(0,.51,0)
		for x in 3:
			for y in 3:
				var patch := Vector3((x-1)*.31,(y-1)*.31,0)
				MeshKit.box(moving,Vector3(.3,.3,.06),patch,accent if (x+y)%2 else "cloth_cream")
				MeshKit.box(moving,Vector3(.18,.18,.04),patch+Vector3.BACK*.04,"pine" if x==0 and y==2 else ("cloth_gold" if x==y else "cloth_blue"),false).rotation.z=PI/4
	elif kind == "boat":
		MeshKit.box(self,Vector3(1.0,.21,.36),Vector3.UP*.22,"wood")
		MeshKit.cylinder(self,.024,.024,.96,Vector3.UP*.68,"wood_dark")
		for side in [-1,1]:
			for j in 6:
				var width := .47-.061*j
				MeshKit.box(moving, Vector3(width,.104,.08), Vector3(side*(.04+width*.5),.28+.099*j,0), accent if side > 0 else "cloth_cream")
	elif kind == "bloom":
		MeshKit.cylinder(self,.32,.23,.38,Vector3.UP*.30,"hair_red",14)
		MeshKit.cylinder(self,.35,.35,.07,Vector3.UP*.47,"cloth_gold",14)
		MeshKit.cylinder(self,.31,.31,.01,Vector3.UP*.51,"soil_dark",14)
		moving.position.y=.5
		flower = SeedGarden.last_flower() if _room == 7 else ""
		if not flower.is_empty():
			# Only one copy of the garden sculpture. Reuse its baked mesh.
			var garden := get_parent().get_parent().get_node("SeedGarden") as SeedGarden
			garden._draw_plant(moving,flower,3)
		for i in (3 if flower.is_empty() else 0):
			var stem := Vector3((i-1)*.21,.32 if i==1 else .2,0)
			MeshKit.cylinder(moving,.019,.019,stem.y,stem*.5+Vector3.RIGHT*stem.x*.5,"pine",6)
			MeshKit.sphere(moving,.07,stem,"cloth_gold")
			for j in 6:
				var petal := Vector3(.084,0,0).rotated(Vector3.BACK,j*PI/3)
				MeshKit.sphere(moving,.054,stem+petal,["flower_pink","flower_yellow","flower_white"][i])
	else:
		for i in 3:
			var base := Vector3((i-1)*.397,.12,.04 if i==1 else -.06)
			var item := Node3D.new()
			item.position=base
			moving.add_child(item)
			_piece(item,base,i)
	if CALLS.has(_room):
		_finish_country_toy()
	_pose(false)


func _finish_country_toy() -> void:
	if kind in ["wheel","sails"]:
		# The sack has the same stitched wheat mark here and at Tobias's.
		var grain := preload("res://scripts/world/country_interior.gd").new()
		grain.sack(Vector3(.803,0,.03),.68,grain.PINE)
		_flour = grain.finish(self,"MillFlour")
		_check_sack(Days.current_day)
		Days.day_started.connect(_check_sack)
		_flour.add_to_group(DrawAhead.GROUP)
		use.prompt = "Grind some flour"
		use.tap_box(position + Vector3.UP*1.49, Vector3(1.81,.79,1.03))
	if kind=="bloom" and flower.is_empty():
		for side in [-1,1]:
			MeshKit.sphere(moving,.146,Vector3(.22*side,.104,.03),"pine",Vector3(1,.36,.56)).rotation.z=.41*side
		var bee := Vector3(.256,.448,.073)
		MeshKit.sphere(moving,.057,bee,"cloth_gold",Vector3(1.48,1,1))
		MeshKit.sphere(moving,.061,bee,"dark",Vector3(.38,1,1))
		for side in [-1,1]:
			MeshKit.sphere(moving,.049,bee+Vector3(.042*side,.063,0),"cloth_cream",Vector3(.68,1,.49))
	if kind=="chick":
		for chick in moving.get_children():
			StaticBatch.bake_accessories(chick)
	elif flower.is_empty():
		StaticBatch.bake_accessories(moving)
	# Keep the working part separate from its pedestal.
	var base := Node3D.new()
	add_child(base)
	for child in get_children():
		if child is MeshInstance3D and child != _flour:
			child.reparent(base,false)
	StaticBatch.bake_accessories(base)


func _piece(item: Node3D, base: Vector3, i: int) -> void:
	var paint: String = [accent,"cloth_gold","cloth_blue"][i]
	match kind:
		"chime":
			MeshKit.cylinder(item,.083,.175,.25,Vector3.UP*.23,"gold",12)
			MeshKit.cylinder(item,.03,.042,.16,Vector3.UP*.39,paint)
			MeshKit.sphere(item,.056,Vector3.UP*.08,"wood_dark")
		"lantern", "candle":
			var h := .51 if i==1 else .35
			MeshKit.cylinder(self,.085,.105,h,base+Vector3.UP*h*.5,"cloth_cream",10)
			if kind=="lantern":
				MeshKit.cone(self,.18,.15,base+Vector3.UP*(h+.32),paint)
				for side in [-1,1]:
					MeshKit.cylinder(self,.014,.014,.31,base+Vector3(side*.12,h+.11,0),"wood_dark")
			MeshKit.sphere(item,.091,Vector3.UP*(h+.1),"lantern",Vector3(1,1.64,1))
		"chick":
			MeshKit.cylinder(self,.2,.12,.135,base+Vector3.UP*.06,"roof_thatch",12)
			var fluff := "cloth_cream" if _room==16 and i==1 else "cloth_gold"
			MeshKit.sphere(item,.161,Vector3.UP*.23,fluff)
			MeshKit.sphere(item,.123,Vector3.UP*.39,fluff)
			for s: int in [-1,1]:
				MeshKit.sphere(item,.076,Vector3(s*.139,.236,0),"hair_red" if _room==16 else "cloth_cream",Vector3(.56,1,1.23))
			MeshKit.sphere(item,.056,Vector3(.02,.503,0),"hair_red",Vector3(.61,.89,1))
			for s in [-1,1]:
				MeshKit.sphere(item,.018,Vector3(.057*s,.414,.111),"dark")
			MeshKit.sphere(item,.04,Vector3(0,.378,.123),"hair_red",Vector3(1,.7,1.32))
		"crystal":
			MeshKit.sphere(self,.16,base+Vector3.UP*.11,"stone")
			MeshKit.cylinder(item,.09,.13,.38,Vector3.UP*.26,paint,5)
			MeshKit.cone(item,.104,.24,Vector3.UP*.57,paint,5)
		"stars":
			MeshKit.box(self,Vector3(.4,.67,.09),base+Vector3.UP*.33,"felt_blue")
			for j in 4:
				MeshKit.box(item,Vector3(.047,.34,.054),Vector3(0,.43 if i==1 else .26,.07),"lantern").rotation.z=j*PI/4
		"basket":
			MeshKit.sphere(item,.18,Vector3.UP*.23,paint)
			for j in 3:
				MeshKit.cylinder(item,.185,.185,.016,Vector3.UP*(.19+j*.04),"cloth_cream",12)
		"pearl":
			MeshKit.sphere(self,.194,base+Vector3.UP*.062,"cloth_red",Vector3(1,.38,1))
			MeshKit.sphere(item,.117,Vector3.UP*.205,"cloth_cream")
		"wheat":
			for j in 4:
				var stem:=Vector3(.075*(j-1.5),0,0)
				MeshKit.cylinder(item,.013,.017,.4,stem+Vector3.UP*.2,"pine",5)
				MeshKit.sphere(item,.048,stem+Vector3.UP*(.42+.07*(j%2)),"cloth_gold",Vector3(1,2.73,1))
		_:
			Props.place(item,"food_honey" if kind=="honey" else "food_bread_round",Vector3.ZERO,i*.45,.83)


func _rotor() -> void:
	var c := Vector3.UP*.71
	MeshKit.box(self,Vector3(.24,.62,.2),Vector3.UP*.4,"wood_dark")
	moving.position=c+Vector3.BACK*.16
	if kind=="clock":
		for ring in [[.54,0.,"wood_dark"],[.49,.032,"cloth_cream"]]:
			MeshKit.cylinder(self,ring[0],ring[0],.12,c+Vector3.BACK*ring[1],ring[2],24).rotation.x=PI/2
		for i in 12:
			MeshKit.sphere(self,.035,c+Vector3(.414,0,.11).rotated(Vector3.BACK,i*PI/6),accent)
		MeshKit.box(moving,Vector3(.061,.38,.05),Vector3.UP*.15,accent)
		MeshKit.box(moving,Vector3(.29,.065,.06),Vector3.RIGHT*.125,"wood_dark")
	else:
		var sails := kind=="sails"
		var count := 4 if sails else 10
		if sails:
			MeshKit.cylinder(self,.19,.367,.85,Vector3(0,.54,-.118),"plaster_warm",10)
			MeshKit.cylinder(self,.033,.329,.367,Vector3(0,1.14,-.118),"awning_red" if _room==12 else "way_blue",10)
			MeshKit.box(self,Vector3(.192,.275,.082),Vector3(0,.257,.195),"wood_dark")
		for i in count:
			var spoke := Node3D.new()
			spoke.rotation.z = i*TAU/count
			moving.add_child(spoke)
			MeshKit.box(spoke,Vector3(.058,.57,.08),Vector3.UP*.285,"wood_dark")
			MeshKit.box(spoke,Vector3(.21,.43 if sails else .12,.11),Vector3(.09 if sails else 0,.37 if sails else .53,0),"cloth_cream" if sails else accent)
			if sails:
				MeshKit.box(spoke,Vector3(.21,.081,.124),Vector3(.09,.512,0),"awning_red" if _room==12 else "way_blue")
			else:
				MeshKit.box(spoke,Vector3(.358,.073,.066),Vector3(0,.461,.052),"wood")
	MeshKit.sphere(moving,.088,Vector3.BACK*.083,"gold")


func _check_sack(day: int) -> void:
	_flour.visible = int(WorldState.get_fact(key+".ground",-1)) == day


func _turn() -> void:
	step = (step+1)%3
	WorldState.set_fact(key, step)
	var first_grind := _flour != null and not _flour.visible
	if first_grind:
		_flour.show()
		WorldState.set_fact(key+".ground",Days.current_day)
		BakeryRoom.send_flour()
	SaveService.autosave()
	var animate := not bool(Settings.get_value("reduced_motion"))
	var line: String = TOYS[kind][1]
	if keepsake:
		keepsake.pose(step, animate)
		line = Keepsake.LINES[kind][step]
	else:
		_pose(animate)
	if CALLS.has(_room):
		line = "Look for your flour in the bakery tomorrow!" if first_grind else CALLS[_room][step]
	if not flower.is_empty():
		match step:
			0: line = "A tiny plant to tend."
			1: line = "A little water for the pot."
			2: line = tr("Just like the %s in your garden!") % tr(SeedGarden.crop_name(flower))
	get_tree().call_group("main","show_caption",tr(line),3.4 if first_grind else 2.7)
	if kind=="chick":
		AudioService.play("hens")
	elif kind in ["chime","clock","candle","stars","crystal"]:
		if notes:
			notes.kill()
		notes = create_tween()
		for n: int in [[60,64,67],[62,65,69],[67,71,72]][step]:
			notes.tween_callback(ToyPiano.play_note.bind(get_tree(),n,"bells"))
			notes.tween_interval(.19)
	else:
		AudioService.play("page")


func _pose(animate: bool) -> void:
	if animation:
		animation.kill()
	if kind in ["sails","wheel","clock","quilt"]:
		var turn := TAU/3 if kind != "quilt" else PI/2
		if animate:
			animation=create_tween()
			animation.tween_property(moving,"rotation:z", -turn*step - (TAU if step==0 or kind in ["sails","wheel"] else 0.),.91).set_trans(Tween.TRANS_SINE)
		else:
			moving.rotation.z=-turn*step
		return
	moving.position.y = .5 if kind == "bloom" else 0.0
	if kind=="boat":
		moving.position.y=.09*step
	elif kind=="bloom":
		var size := .46+.44*step
		if not flower.is_empty():
			size = (.35+.27*step)*(.77 if flower=="sunflower" else 1.)
		moving.scale=Vector3.ONE*size
	else:
		for i in moving.get_child_count():
			var item := moving.get_child(i) as Node3D
			item.visible = i<=step or kind=="chime"
			item.position.y=.28 if kind=="chime" and i==step else .12
	if animate:
		var end := moving.position.y
		moving.position.y = end+.13
		animation=create_tween()
		animation.tween_property(moving,"position:y",end,.42).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
