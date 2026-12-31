extends Node3D
## The material is the invitation. A full manger, a standing stook and
## a chick in the straw are the child's answers, visible all day long.
## Build one surface at a time. Nothing runs per frame or while the road is shut.

var _activity: String
var _picture: Node3D


static func place(holder: Node3D, at: Vector3, activity: String) -> void:
	var work := new()
	work.name = "FarmWork"
	work._activity = activity
	work.position = at
	work.rotation.y = PI
	StaticBatch.mark_live(work)
	holder.add_child(work)


func _ready() -> void:
	visibility_changed.connect(_sync)
	Days.day_started.connect(func(_day: int) -> void: _sync())
	WorldState.fact_changed.connect(func(key: String, _v: Variant) -> void:
		if key == _fact():
			_sync())
	_sync()


func _fact() -> String:
	return "places." + _activity + "_day"


func _sync() -> void:
	if not is_visible_in_tree() or not Roads.place_open("farmlands"):
		return
	var finished := int(WorldState.get_fact(_fact(), 0)) == Days.current_day
	var title := "Finished" if finished else "Waiting"
	if _picture and _picture.name == title:
		return
	if _picture:
		_picture.hide()
		_picture.queue_free()
	_picture = Node3D.new()
	_picture.name = title
	add_child(_picture)
	match _activity:
		"farm_feed":
			_manger(_picture, finished)
		"farm_sheaves":
			for i in 3:
				var sheaf := Node3D.new()
				_picture.add_child(sheaf)
				sheaf.position = Vector3((i-1)*.3, 0, .19 if i==1 else -.1)
				if finished:
					sheaf.rotation.z = (i-1)*.28
				else:
					sheaf.position = Vector3(-.45, .19 if i != 1 else .42, (i-1)*.17)
					sheaf.rotation.z = -PI*.5
				_bundle(sheaf)
		"farm_chick":
			_nest(_picture, finished)
	StaticBatch.bake_accessories(_picture, true)


static func _manger(p: Node3D, filled: bool) -> void:
	for side: int in [-1, 1]:
		for foot: int in [-1, 1]:
			MeshKit.box(p, Vector3(.12,.68,.09), Vector3(.46*side,.30,0), "wood_dark").rotation.x = foot*.72
		MeshKit.box(p, Vector3(1.22,.32,.07), Vector3(0,.43,.21*side), "wood_light").rotation.x = side*.42
		MeshKit.box(p, Vector3(1.3,.06,.08), Vector3(0,.58,.28*side), "wood")
		MeshKit.box(p, Vector3(.07,.32,.4), Vector3(.56*side,.42,0), "wood")
		MeshKit.sphere(p,.032,Vector3(.47*side,.44,.256),"leather")
	MeshKit.box(p, Vector3(1.18,.08,.31), Vector3(0,.3,0), "wood_dark")
	for i in 3:
		var x := (i-1)*.34
		if filled:
			MeshKit.sphere(p,.22,Vector3(x,.59,0),"roof_thatch",Vector3(1.0,.88,1.18))
			for j in 5:
				MeshKit.box(p,Vector3(.04,.045,.52),Vector3(x+(j-2)*.052,.77-absf(j-2)*.053,.035),"cloth_gold").rotation = Vector3(.14*j-.27, .22*(j-2), 0)
		else:
			var bale := Node3D.new()
			p.add_child(bale)
			bale.position = Vector3(x, .50, 0)
			bale.scale = Vector3.ONE*.72
			bale.rotation.z = .11*(1-i)
			_bundle(bale)


static func _bundle(p: Node3D) -> void:
	MeshKit.cylinder(p,.09,.16,.58,Vector3(0,.31,0),"roof_thatch",8)
	for i in 7:
		var ear := Node3D.new()
		p.add_child(ear)
		ear.position.y = .4
		ear.rotation = Vector3(.29 if i < 6 else 0., i*TAU/6.,0)
		MeshKit.cylinder(ear,.016,.022,.33,Vector3(0,.14,0),"leaf_autumn",5)
		MeshKit.sphere(ear,.063,Vector3(0,.37+.03*(i%3),0),"gold" if i%2==0 else "roof_thatch",Vector3(1,2.28,1),6,3)
	MeshKit.cylinder(p,.134,.14,.098,Vector3(0,.34,0),"cloth_red")
	MeshKit.box(p,Vector3(.07,.16,.045),Vector3(.06,.27,.15),"cloth_red").rotation.z = .64


static func _nest(p: Node3D, hatched: bool) -> void:
	MeshKit.cylinder(p,.43,.30,.36,Vector3(0,.2,0),"wood_light",12)
	for i in 3:
		MeshKit.cylinder(p,.35+i*.043,.35+i*.043,.036,Vector3(0,.11+i*.125,0),"wood",12)
	MeshKit.sphere(p,.46,Vector3(0,.41,0),"roof_thatch",Vector3(1,.32,1),10,4)
	for i in 12:
		var a := i*TAU/12
		MeshKit.box(p,Vector3(.32,.044,.054),Vector3(.36*sin(a),.51,.36*cos(a)),"cloth_gold",false,a+.21)
	for x: float in [-.23,.23]:
		MeshKit.sphere(p,.125,Vector3(x,.57,.07),"cloth_cream",Vector3(1,1.38,1))
	if not hatched:
		MeshKit.sphere(p,.16,Vector3(0,.68,-.065),"white",Vector3(1,1.34,1))
		return
	MeshKit.sphere(p,.22,Vector3(0,.66,-.09),"cloth_gold")
	MeshKit.sphere(p,.19,Vector3(0,.9,0),"gold")
	for side: int in [-1,1]:
		MeshKit.sphere(p,.029,Vector3(.084*side,.92,.16),"dark")
		MeshKit.sphere(p,.11,Vector3(.19*side,.71,-.07),"gold",Vector3(.6,.9,1.2))
	MeshKit.sphere(p,.067,Vector3(0,.86,.2),"awning_red",Vector3(1,.56,1.23),6,3)
