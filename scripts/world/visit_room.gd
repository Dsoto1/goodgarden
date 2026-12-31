extends RoomRegion
## A little cutaway with a clear centre aisle, a seat and a working object.
## The child can leave the room changed and find it that way next time.
const DiscoveryToy := preload("res://scripts/world/discovery_toy.gd")
const Decor := preload("res://scripts/world/village_interior.gd")
const Country := preload("res://scripts/world/country_interior.gd")
const PAINT := ["cloth_red", "pine", "felt_blue", "cloth_blue", "hair_red", "cloth_green"]
const AFTER := {
	"sails": ["sack", "wood_bucket", "food_bread_round"], "wheel": ["sack", "barrel", "food_loaf"],
	"wheat": ["sack", "crate_open", "food_bread_round"], "chick": ["wood_bucket", "sack", "bowl"],
	"boat": ["rope_coil", "sea_chest", "scroll"], "pearl": ["sea_chest", "rope_coil", "clay_vase"],
	"lantern": ["firewood", "wood_chest", "scroll"], "chime": ["bookshelf", "plant", "book_stack"],
	"candle": ["bookcase_tall", "book_stand", "book"], "bloom": ["plant", "wood_bucket", "clay_vase"],
	"clock": ["bookshelf", "wood_chest", "book_stack"], "honey": ["apple_barrel", "apple_crate", "food_honey"],
	"supper": ["barrel", "crate_carrots", "food_loaf"], "quilt": ["bed", "wood_chest", "book"],
	"basket": ["wood_chest", "bed", "bowl"], "stars": ["bookcase_tall", "wood_chest", "scroll"],
	"crystal": ["barrel", "crate_open", "clay_vase"],
}
var number: int
var kind: String
# Low objects get an illustrated easel. Tall ones leave the painting on the wall.
const EASELS := [1,5,10,13,15,16,23,25,32,35,41,43,48]
# Motif underfoot and view through the window. Negative views are the
# farmhouse sheet. Keep the tents, cavern and churches open to the light.
const ROOMS := {
	13:[5,-6], 14:[7,-5], 15:[8,-4], 17:[6,6], 21:[1,-1], 22:[2,4],
	23:[6,6], 24:[3,6], 25:[6,2], 26:[6,6], 27:[4,6], 28:[4,2],
	29:[3,3], 30:[2,4], 31:[1,-1], 32:[7,1], 33:[3,8], 34:[4,4],
	35:[5,3], 37:[4,4], 38:[4,2], 39:[2,4], 40:[8,8], 41:[1,1],
	42:[7,-2], 43:[6,6], 44:[7,-3], 45:[7,7], 46:[8,6], 47:[1,3],
	48:[7,5], 49:[4,2], 50:[4,4], 51:[2,-1], 52:[3,3], 59:[1,-1],
}
var ground: RID # the walking map of these rooms
var toy: Node3D
var way_out: Interactable


func add_discovery_zone(center: Vector3, size: Vector3) -> Zone:
	# A room doesn't unlock early travel on the child's map.
	return add_place_zone(region_id, center, size)


func add_camera_zone(center: Vector3, size: Vector3, framing: Dictionary) -> Zone:
	framing.room_center = global_position + Vector3(0, .94, .13)
	framing.pitch = 42.0
	framing.distance = 11.94
	framing.fov = 43.0
	return super.add_camera_zone(center, size, framing)


func build() -> void:
	var special := Country.TRIM.has(number)
	var tint: String = Country.TRIM[number] if special else PAINT[number % PAINT.size()]
	if number in ROOMS:
		tint = Decor.TRIM[ROOMS[number][0]-1]
	if number in [13,15]:
		tint = "awning_red"
	var side := 1.0 if number % 2 else -1.0
	var church := kind == "candle"
	var country := kind in ["wheat", "sails", "wheel", "chick", "lantern"]
	wall_color = "stone" if church or kind == "crystal" else "wood" if country else "plaster_warm"
	floor_color = "stone" if church or kind in ["boat", "pearl"] else "wood_light"
	if special:
		wall_color = "stone" if number == 9 else "wood" if number in [12,16] else "plaster_warm"
		if number == 9:
			floor_color = "stone"
	room(Vector2(9, 7), "outside_%d" % number, "Go back outside")
	for child in get_children():
		if child.is_in_group("room_exits"):
			way_out = child
			way_out.icon = "door"
			way_out.triggered.connect(func() -> void: SaveService.autosave.call_deferred())
	# A woven mat showing the opening in the low wall.
	_mat(Vector3(0, 0.025, 2.97), 1.82, .84, "pine")
	for direction: int in [-1, 1]:
		MeshKit.box(self, Vector3(.47,.025,.106), Vector3(.19*direction,.07,2.99), "cloth_cream", false, direction*.60)
	var village := number >= 1 and number <= 6
	var cavern := number == 18
	if village:
		tint = Decor.TRIM[number-1]
		Decor.decorate(self, number)
	elif special:
		Country.new().decorate(self, number)
	else:
		_back_wall(tint, side, cavern, church)
	var suite: Array = AFTER[kind]
	if number == 59:
		suite = ["bed", "bookshelf", "book"]
		_herbs()
	if number in [13,15]:
		suite = ["sack","crate_carrots","bowl"]
	if not special:
		Props.place(self, suite[0], Vector3(-3.32*side,0,-2.32), 0.0)
		Props.place(self, suite[1], Vector3(3.35*side,0,-2.26), -.32*side)
	for s: int in [-1,1]:
		if not village and not special:
			Props.place(self, "wall_lantern", Vector3(s*4.13,2.03,-.14), -s*PI/2)
			preload("res://scripts/world/hearth.gd").lamp(self,Vector3(s*4.04,2.13,-.14),.66)
		MeshKit.box(self,Vector3(.13,.74,6.9),Vector3(s*4.45,.38,0),"wood")
		MeshKit.box(self,Vector3(.17,.11,6.96),Vector3(s*4.4,.8,0),"wood_dark")
		for z in [-2.8,1.48,3.39]:
			MeshKit.box(self,Vector3(.18,3.4,.18),Vector3(s*4.39,1.7,z),"wood_dark")
		if church or cavern or special:
			continue
		Props.place(self, "wall_shelf_long", Vector3(s*4.26,1.16,-.08), -s*PI/2)
		for j in 3:
			if village:
				Decor.supply(self, number, Vector3(s*4.13,1.28,(j-1)*.57), j)
				continue
			var at := Vector3(s*4.09,1.28,(j-1)*.56)
			if j == 1:
				CraftedProps.flower_pot(self,at,"flower_pink" if side*s>0 else "flower_yellow",.74)
			elif kind in ["basket","chick","supper","wheat","honey"]:
				Decor.supply(self, 1 if kind=="honey" else 6, at, j)
			else:
				Decor.supply(self,3 if kind=="quilt" else 6 if kind in ["pearl","boat","bloom"] else 4, at, j)
	if church:
		for s: int in [-1,1]:
			for row in 2:
				RestSpots.garden_bench(self, Vector3(s*2.65,0,.22+row*1.38), PI)
	else:
		RestSpots.furniture(self,"chair",Vector3(-2.77*side,0,.1),side*PI/2)
	if not church and not special:
		Props.place(self,"table_low",Vector3(-3.28*side,0,1.54),.14)
		CraftedProps.flower_pot(self,Vector3(-3.28*side,.45,1.54),"flower_yellow",1.42)
		if country or cavern:
			Props.place(self,"firewood",Vector3(3.4*side,0,1.89),.22,1.23)
		else:
			Props.place(self,"cabinet",Vector3(3.89*side,0,1.96),-side*PI/2)
			if village:
				Decor.supply(self, number, Vector3(3.73*side,1.02,1.96), 0)
			else:
				Decor.supply(self, 2, Vector3(3.73*side,1.02,1.96), 0)
	if number in ROOMS:
		Decor.picture(self,ROOMS[number][0],Vector3(0,.025,.49),Vector3.RIGHT*3.52,Vector3.FORWARD*3.45,"room_rugs")
	elif not village and not special:
		_mat(Vector3(0,.024,.28), 4.25, 3.2, tint)
	var desk := Vector3(0 if church else side*.55,0,-1.52 if church else -1.05)
	if kind in ["honey","chick","basket","clock","bloom","crystal","pearl"]:
		MeshKit.solid(self,Vector3(1.9,.79,1.04),desk+Vector3.UP*.4)
		MeshKit.cylinder(self,.5,.63,.128,desk+Vector3.UP*.064,"wood_dark",16)
		MeshKit.cylinder(self,.244,.35,.65,desk+Vector3.UP*.435,"wood",12)
		for ring in [[1.04,.695,tint],[1.12,.758,"wood_dark"],[1.09,.807,"wood_light"]]:
			MeshKit.cylinder(self,ring[0],ring[0],.066,desk+Vector3.UP*ring[1],ring[2],24).scale.z=.65
	else:
		Props.place(self,"long_table",desk)
		MeshKit.box(self,Vector3(1.55,.044,.84),desk+Vector3.UP*.81,tint)
		for s: int in [-1,1]:
			MeshKit.box(self, Vector3(.063,.05,.84), desk+Vector3(s*.69,.812,0), "cloth_gold")
			if not village and not special:
				var at := desk+Vector3(1.16*s,.82,0)
				if kind in ["supper","wheat","sails","wheel"]:
					CraftedProps.bread_basket(self,at,.4*s,4).scale = Vector3.ONE*.69
				elif kind in ["chime","quilt","stars","candle"]:
					Decor.supply(self,3 if kind=="quilt" else 4,at,s+1)
				else:
					Props.place(self,suite[2],at,.4*s,.85)
	if number in EASELS:
		# Stand the watercolour behind the work, pitched towards the child.
		var centre := desk + Vector3(0,1.866,-.44)
		var up := Vector3.UP.rotated(Vector3.RIGHT,-.34)
		MeshKit.box(self,Vector3(1.41,1.41,.09),centre-Vector3.RIGHT.cross(up)*.058,"wood_dark").rotation.x=-.34
		Decor.picture(self, DiscoveryToy.Pages.ROOMS[number][1]+1, centre, Vector3.RIGHT*1.29,up*1.29,"visit_art",4,4)
	toy = DiscoveryToy.make(self,desk+Vector3.UP*.84,kind,region_id,number,village)
	if number in EASELS:
		toy.use.tap_box(desk+Vector3(0,1.866,-.44),Vector3(1.43,1.42,.63))
	toy.scale = Vector3(1.25,1.25,1.25)
	StaticBatch.merge(self, INF)
	# Bake only these four walls and their furniture. Parsing the whole
	# valley on every visit would undo the saving from on-demand rooms.
	var walk := NavigationMesh.new()
	walk.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	walk.geometry_collision_mask = MeshKit.LAYER_GROUND | MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE
	walk.agent_height = 1.25
	walk.agent_radius = .25
	walk.agent_max_climb = .25
	walk.filter_baking_aabb = AABB(Vector3(-4.1,-1,-3.1),Vector3(8.2,5,6.2))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(walk,source,self)
	NavigationServer3D.bake_from_source_geometry_data(walk,source)
	var nav := NavigationRegion3D.new()
	nav.navigation_mesh = walk
	nav.set_navigation_map(ground)
	add_child(nav)


func _mat(pos: Vector3, width: float, depth: float, color: String) -> void:
	MeshKit.box(self, Vector3(width,.024,depth), pos, color)
	for s: int in [-1,1]:
		MeshKit.box(self,Vector3(width-.16,.012,.055),pos+Vector3(0,.016,s*(depth*.5-.09)),"cloth_gold")
		for i in 11:
			MeshKit.box(self,Vector3(.07,.019,.12),pos+Vector3((i-5)*width/12,0,s*(depth*.5+.05)),"cloth_cream")
		if depth > 1.0:
			for i in 6:
				var a := i*PI/3
				var flower := pos+Vector3(s*.86,.021,.37)
				MeshKit.sphere(self,.155,flower+Vector3(.23,0,0).rotated(Vector3.UP,a),"cloth_cream",Vector3(1,.042,1))
			MeshKit.cylinder(self,.158,.158,.017,pos+Vector3(s*.86,.022,.37),"cloth_gold",14)
			for j in 7:
				MeshKit.box(self,Vector3(.16,.012,.16),pos+Vector3(s*1.8,.018,(j-3)*.38),"cloth_cream",false,PI/4)



## Miriam saves her herbs by the window. Three tied bunches hang upside
## down to dry, ready for tea.
func _herbs() -> void:
	var rack := Node3D.new()
	add_child(rack)
	MeshKit.box(rack,Vector3(1.74,.088,.15),Vector3(3.12,2.16,-3.06),"wood_dark")
	for i in 3:
		var knot := Vector3(2.66+i*.47,2.12,-3.03)
		MeshKit.cylinder(rack,.042,.048,.26,knot,"way_honey",6)
		for j in 3:
			var at := knot + Vector3((j-1)*.106,-.38-i*.047,.02)
			MeshKit.cylinder(rack,.012,.024,.54,at+Vector3(0,.047,0),"pine",5).rotation.z = (j-1)*.32
			MeshKit.sphere(rack,.083,at+Vector3(0,-.18,.014),["leaf","cloth_purple","flower_pink"][i],Vector3(.83,1.83,.81),6,3)
			MeshKit.sphere(rack,.078,at,"sprout",Vector3(.82,1.56,.66),6,3).rotation.z = .68
	StaticBatch.bake_accessories(rack)


func _back_wall(tint: String, side: float, cavern: bool, church: bool) -> void:
	for x: int in [-4,-2,0,2,4]:
		MeshKit.box(self, Vector3(.13,3.45,.13), Vector3(x,1.72,-3.43), "wood_dark")
	MeshKit.box(self, Vector3(9,.15,.18), Vector3(0,.85,-3.4), "wood_dark")
	var camp := number in [11, 19]
	for x: int in [-3,-1,1,3]:
		if cavern:
			for i in 5:
				MeshKit.sphere(self,.89,Vector3(x+.61*sin(i+x),.4+i*.62,-3.05),"stone_dark" if i%2 else "stone",Vector3(1.27,1,.45),6,4)
			continue
		if abs(x)==1 and number in ROOMS:
			continue
		if x == -3*side:
			continue
		window(Vector3(x,2.03,-3.36),Vector2(1.32,1.55))
		for dx: int in [-1,1]:
			MeshKit.box(self,Vector3(.17,1.84,.13), Vector3(x+dx*.78,2.03,-3.26),tint)
		MeshKit.box(self,Vector3(1.86,.12,.34),Vector3(x,1.17,-3.19),"wood")
		if church:
			MeshKit.box(self,Vector3(.12,1.4,.1),Vector3(x,2.03,-3.23),"gold")
			MeshKit.box(self,Vector3(.73,.12,.1),Vector3(x,2.24,-3.23),"gold")
		else:
			CraftedProps.flower_pot(self,Vector3(x+.36,1.23,-3.15),"flower_yellow" if x > 0 else "flower_pink",.67)
	if number in ROOMS:
		_view(ROOMS[number][1],tint,side)
	if not cavern and not camp and number not in EASELS:
		var centre := Vector3(-3*side,2.23,-3.29)
		MeshKit.box(self,Vector3(1.64,1.64,.078),centre,"wood_dark")
		Decor.picture(self, DiscoveryToy.Pages.ROOMS[number][1]+1,centre+Vector3.BACK*.047,Vector3.RIGHT*1.5,Vector3.UP*1.5,"visit_art",4,4)
	if church:
		MeshKit.box(self, Vector3(.14,2.18,.14), Vector3(0,2.1,-3.16), "gold")
		MeshKit.box(self, Vector3(1.13,.14,.14), Vector3(0,2.53,-3.16), "gold")
		for i in 2:
			Props.place(self, "candle_stand", Vector3(-1.87 if i==0 else 1.87,0,-1.53))
	elif camp:
		for s in [-1,1]:
			MeshKit.box(self,Vector3(.17,5,.15),Vector3(s*1.7,1.72,-2.72),"wood_dark").rotation.z=s*.82
			Props.place(self,"bedroll",Vector3(s*2.62,0,-1.15),PI/2)
	elif kind in ["boat","pearl","lantern"] or number==23:
		for i in 11:
			MeshKit.box(self,Vector3(.32,.39,.07),Vector3((i-5)*.64,2.81+.015*pow(i-5,2),-2.98),[tint,"cloth_cream","cloth_red"][i%3]).rotation.z=.16*(i%3-1)

## One painted opening replaces a pair of panes. No extra light, collision,
## second camera or separate scene behind the glass.
func _view(view: int, tint: String, side: float) -> void:
	var centre := Vector3(-.36*side,2.13,-3.23)
	var width := 2.42
	Decor.picture(self,absi(view),centre,Vector3.RIGHT*width,Vector3.UP*2.31,
		"country_views" if view < 0 else "room_views",3 if view < 0 else 4)
	for s: int in [-1,1]:
		MeshKit.box(self,Vector3(2.74,.126,.19),centre+Vector3(0,1.17*s,.035),"wood_dark")
		var edge := centre+Vector3(1.25*s,0,.034)
		MeshKit.box(self,Vector3(.148,2.31,.17),edge,"wood_dark")
		if number in [13,15]:
			var gate := edge+Vector3(.53*s,0,.04)
			MeshKit.box(self,Vector3(.914,2.24,.085),gate,tint)
			for dir: int in [-1,1]:
				MeshKit.box(self,Vector3(.086,2.24,.039),gate+Vector3(0,0,.089),"cloth_cream").rotation.z=.358*dir
		elif number in [14,17,23,26,42,44,45]:
			for i in 4:
				MeshKit.box(self,Vector3(.16,2.27,.12),edge+Vector3((i*.164+.154)*s,0,.03),tint if i%2 else "wood")
		else:
			for i in 3:
				MeshKit.box(self,Vector3(.182,2.33,.137),edge+Vector3((i-1)*.154,0,.16),tint if i!=1 else "cloth_cream").rotation.z=-.071*s
			MeshKit.box(self,Vector3(.51,.097,.212),edge+Vector3(0,-.34,.22),"cloth_gold")
	if number in EASELS:
		var place := Vector3(-3*side,2.08,-3.19)
		if number in [13,15]:
			for s in [-1,1]:
				MeshKit.box(self,Vector3(.15,2.36,.15),place+Vector3(0,0,.16),"wood_dark").rotation.z=s*.65
		else:
			MeshKit.box(self,Vector3(1.52,.094,.44),place+Vector3.DOWN*.49,"wood")
			for i in 3:
				Decor.supply(self,1 if number in [32,41] else 6,place+Vector3((i-1)*.447,-.44,.036),i)
