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


static func make(parent: Node3D, at: Vector3, what: String, room_id: String, seed_value: int, village := false) -> Node3D:
	var toy := new()
	toy.name = "Discovery"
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
		for i in 3:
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
	_pose(false)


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
			MeshKit.sphere(item,.146,Vector3.UP*.20,"cloth_gold")
			MeshKit.sphere(item,.115,Vector3.UP*.36,"cloth_gold")
			for s in [-1,1]:
				MeshKit.sphere(item,.018,Vector3(.053*s,.38,.1),"dark")
			MeshKit.sphere(item,.04,Vector3(0,.34,.117),"hair_red",Vector3(1,.7,1.32))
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
		for i in count:
			var spoke := Node3D.new()
			spoke.rotation.z = i*TAU/count
			moving.add_child(spoke)
			MeshKit.box(spoke,Vector3(.058,.57,.08),Vector3.UP*.285,"wood_dark")
			MeshKit.box(spoke,Vector3(.21,.43 if sails else .12,.11),Vector3(.09 if sails else 0,.37 if sails else .53,0),"cloth_cream" if sails else accent)
	MeshKit.sphere(moving,.088,Vector3.BACK*.083,"gold")


func _turn() -> void:
	step = (step+1)%3
	WorldState.set_fact(key, step)
	SaveService.autosave()
	var animate := not bool(Settings.get_value("reduced_motion"))
	var line: String = TOYS[kind][1]
	if keepsake:
		keepsake.pose(step, animate)
		line = Keepsake.LINES[kind][step]
	else:
		_pose(animate)
	get_tree().call_group("main","show_caption",tr(line),2.7)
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
		moving.scale=Vector3.ONE*(.46+.44*step)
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
