extends Node3D
## A basket hung from the rail. One tap shares a treat with one friend.
## No clock, prompt sequence, score or race to the gate. Only an offered
## snack needs to check whether the animal has reached it.

const OFFER := {
	"pig": ["Share an apple", "Crunch! A happy snuffle in the grass."],
	"cow": ["Share sweet hay", "She curls her tongue around the hay."],
	"horse": ["Share a carrot", "A soft nose, then a very loud crunch!"],
}

var _kind := ""
var _guests: Array[Wanderer] = []
var _serving := 0
var _visitor: Wanderer
var _mouthful: Node3D
var _spot: Interactable
var _toss: Tween


static func place(region: Region, at: Vector3, kind: String, guests: Array[Wanderer], turn := 0.0) -> void:
	var bin := new()
	bin.name = "Snack_" + kind
	bin._kind = kind
	bin._guests = guests
	bin.position = at
	bin.rotation.y = turn
	region.add_child(bin)
	bin._build()


func _build() -> void:
	set_process(false)
	# A woven basket hanging on the outside of the rail. Put the target
	# on the walking side so a tap never leads round into the paddock.
	var p := Vector3(-.36, .76, 0)
	var basket := Node3D.new()
	add_child(basket)
	MeshKit.cylinder(basket, .40, .32, .45, p, "wood_light", 10)
	for i in 4:
		MeshKit.cylinder(basket, .342 + .024*i, .342 + .024*i, .044, p + Vector3.UP * (-.20 + .137*i), "way_honey", 10)
	for side: float in [-1, 1]:
		MeshKit.box(basket, Vector3(.39,.065,.08), p + Vector3(.32,.08,side * .18), "leather")
	for i in 3:
		var morsel := Node3D.new()
		basket.add_child(morsel)
		morsel.position = p + Vector3(-.08 if i != 1 else .06,.27 if i != 1 else .39,(i-1)*.20)
		morsel.rotation = Vector3((i-1)*.5, i * 1.8, .15)
		_food(morsel)
	StaticBatch.bake_accessories(basket)
	_mouthful = Node3D.new()
	add_child(_mouthful)
	_food(_mouthful)
	StaticBatch.bake_accessories(_mouthful)
	_mouthful.hide()
	_spot = Interactable.create(self, Vector3(-.85,0,0), OFFER[_kind][0], _share, .55, 1.39)
	_spot.round_thing(p + Vector3.UP * .12, Vector2(.85,.93))
	_spot.icon = {"pig": "apple", "cow": "wheat", "horse": "heart"}[_kind]
	_spot.from_afar = false


func _food(parent: Node3D) -> void:
	match _kind:
		"pig":
			MeshKit.sphere(parent, .166, Vector3.ZERO, "awning_red", Vector3(1,.93,1), 9, 4)
			MeshKit.cylinder(parent, .013, .017, .112, Vector3(0,.15,0), "trunk", 5)
			MeshKit.sphere(parent, .09, Vector3(.069,.19,0), "sprout", Vector3(1,.34,.64), 6, 3)
		"cow":
			for i in 9:
				MeshKit.cylinder(parent, .031, .022, .36 + .045*(i % 3), Vector3((i/3-1)*.043,0,(i%3-1)*.046), "flower_yellow" if i%2 else "roof_thatch", 5).rotation.z = (i - 4)*.093
			MeshKit.cylinder(parent, .123, .12, .06, Vector3.ZERO, "pine", 8)
		"horse":
			MeshKit.cylinder(parent, .102, .025, .39, Vector3.ZERO, "ginger_fur", 8)
			for i in 3:
				MeshKit.sphere(parent, .06, Vector3(.046*(i-1),.27,0), "sprout" if i==1 else "leaf", Vector3(.8,2.3,.62), 6, 3).rotation.z = (1-i)*.68


func _share() -> void:
	if _visitor:
		return
	_visitor = _guests[_serving % _guests.size()]
	_serving += 1
	var snack := Vector3(1.16, .13, -.10)
	var nose := {"horse": 1.29, "cow": 1.29, "pig": .86}
	_visitor.visit(to_global(snack + Vector3(float(nose[_kind]), -.13, -.08)), 26.0, .09, 1.35 / _visitor.speed)
	_mouthful.show()
	_mouthful.rotation = Vector3.ZERO
	AudioService.play("place")
	if Settings.get_value("reduced_motion"):
		_mouthful.position = snack
	else:
		_mouthful.position = Vector3(-.34,1.15,0)
		_toss = create_tween()
		_toss.tween_property(_mouthful, "position", Vector3(.35,1.59,-.04), .25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_toss.tween_property(_mouthful, "position", snack, .36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_toss.parallel().tween_property(_mouthful, "rotation:z", PI * .5, .35)
	set_process(true)


func _process(_delta: float) -> void:
	if _visitor.is_visiting():
		if _toss and _toss.is_running():
			return
		if _visitor.global_position.distance_to(to_global(Vector3(2.26,0,-.18))) > .6:
			return
		AnimalMoments.wiggle(_visitor.model, _kind)
		AnimalMoments.hearts(_visitor, Vector3.UP * AnimalMoments._marker_height(_visitor))
		SoundSpot.once(_visitor, _kind, Vector3.UP * .44, 13.0, -5.0)
		var child := get_tree().get_first_node_in_group("player") as Node3D
		if GameState.is_exploring() and child and child.global_position.distance_to(global_position) < 5.0:
			get_tree().call_group("main", "show_caption", tr(OFFER[_kind][1]), 2.7)
	_mouthful.hide()
	_visitor = null
	set_process(false)
