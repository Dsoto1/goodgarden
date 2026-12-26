extends RefCounted
## The coloured threads, picture window and belongings follow the owner.
## The order on both sheets is the six permanent village door numbers,
## followed by the bakery and workshop. No viewport behind the glass.
const Craft := preload("res://scripts/world/village_keepsake.gd")
const SILL := ["yellow","blue","red","corner","wool","river","bakery","workshop"]
const TRIM := ["pine","way_blue","awning_red","way_plum","enamel_dark","awning_blue","way_russet","way_pine"]
const FOLD := ["way_pine","felt_blue","way_russet","cloth_purple","enamel","way_blue","awning_red","pine"]


static func decorate(parent: RoomRegion, n: int) -> void:
	var shop := n>6
	# The shops live across several outdoor batch cells. Bake their small
	# carvings together, separate from the pictures and the living flowers.
	var room := Node3D.new()
	parent.add_child(room)
	var half := 5. if shop else 4.5
	var tint: String = TRIM[n-1]
	var x: float = [-.5,.72,-.52,.58,.48,-.57,-2.47,-1.76][n-1]
	var centre := Vector3(1.36 if n==7 else 0.,.025,.54)
	var width := 3.24 if n==7 else 3.59
	picture(parent,n,centre,Vector3.RIGHT*width,Vector3.FORWARD*3.45,"room_rugs")
	for s in [-1,1]:
		for j in 16:
			MeshKit.box(room,Vector3(.087,.017,.116),centre+Vector3((j-7.5)*width/16,0,s*1.77),"cloth_cream")
		if shop:
			MeshKit.box(room,Vector3(.155,.75,6.97),Vector3(s*(half-.05),.38,0),"wood")
			MeshKit.box(room,Vector3(.18,.115,7.),Vector3(s*(half-.08),.81,0),"wood_dark")
			MeshKit.box(room,Vector3(.47,.025,.106),Vector3(.19*s,.07,2.99),"cloth_cream",false,s*.60)
	if shop:
		MeshKit.box(room,Vector3(1.82,.024,.84),Vector3(0,.025,2.97),"pine")
	MeshKit.box(room,Vector3(half*2,.78,.16),Vector3(0,.39,-3.44),"wood")
	MeshKit.box(room,Vector3(half*2,.13,.24),Vector3(0,.814,-3.39),"wood_dark")
	MeshKit.box(room,Vector3(half*2,.11,.16),Vector3(0,3.23,-3.42),"wood")
	var window := Vector3(x,2.05,-3.34)
	picture(parent,n,window,Vector3.RIGHT*2.31,Vector3.UP*2.114,"room_views")
	_window(room,n,window)
	var box := MeshInstance3D.new()
	box.name = "WindowFlowers"
	box.position = window + Vector3(0,-1.05,.19)
	box.rotation.x = -.27
	box.scale = Vector3.ONE * 1.14
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	StaticBatch.mark_live(box)
	parent.add_child(box)
	(parent.get_parent() as World).friendships.indoor_box(SILL[n-1],box)
	if n==7:
		_oven(room)
	elif n==8:
		_tool_wall(room)
	else:
		# One piece of work left out, opposite a shelf of supplies.
		for s in [-1,1]:
			_sconce(room,Vector3(s*4.14,2.24,-1.32),s)
			preload("res://scripts/world/hearth.gd").lamp(parent,Vector3(s*4.08,2.24,-1.32),.58)
		var side := -signf(x)
		var spot := Vector3(side*2.71,2.06,-3.23)
		_sample(room,n,spot)
		var shelf := Vector3(-side*3.06,1.58,-3.18)
		MeshKit.box(room,Vector3(1.92,.13,.56),shelf,"wood_dark")
		for j in [-1,0,1]:
			supply(room,n,shelf+Vector3(.55*j,.07,0),j+1)
			if j:
				MeshKit.box(room,Vector3(.104,.336,.26),shelf+Vector3(.655*j,-.199,-.093),tint).rotation.x=-.56
	if shop:
		StaticBatch.bake_accessories(room)
		StaticBatch.mark_live(room)


static func _sconce(room: Node3D, at: Vector3, side: int) -> void:
	MeshKit.box(room,Vector3(.46,.084,.116),at+Vector3(.195*side,-.254,0),"way_slate")
	MeshKit.cylinder(room,.165,.174,.375,at,"lantern")
	MeshKit.cylinder(room,.053,.239,.167,at+Vector3.UP*.26,"way_slate")
	MeshKit.cylinder(room,.217,.165,.079,at+Vector3.DOWN*.209,"way_honey")
	MeshKit.sphere(room,.068,at+Vector3.UP*.372,"gold")
	for s in [-1,1]:
		MeshKit.cylinder(room,.023,.023,.407,at+Vector3(.122*s,0,.119),"way_slate")


## The sheets of pictures stay once a room has shown one: let go with the
## room, a sheet was unpacked again at the next door (100 ms in a browser).
static var _sheets := {}


static func _sheet(sheet: String) -> Texture2D:
	if not _sheets.has(sheet):
		_sheets[sheet] = load("res://assets/storybook/"+sheet+".webp")
	return _sheets[sheet]


static func picture(room: RoomRegion, n: int, at: Vector3, across: Vector3, up: Vector3, sheet: String, columns := 4, rows := 2) -> void:
	var tile := Vector2((n-1)%columns, (n-1)/columns)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal := across.cross(up).normalized()
	for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.DOWN,Vector2.RIGHT,Vector2.ONE]:
		st.set_normal(normal)
		# Inset two texels so mip filtering won't borrow a neighbour's trim.
		st.set_uv((tile+Vector2(.01,.01)+uv*.98)/Vector2(columns,rows))
		st.add_vertex(at+across*(uv.x-.5)+up*(.5-uv.y))
	var picture := MeshInstance3D.new()
	picture.name = "Room_" + sheet.replace("room_", "")
	picture.mesh = st.commit()
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	picture.material_override = Style.flat(Color.WHITE, {
		"use_texture": true, "albedo_texture": _sheet(sheet), "wrap":.46,
	})
	room.add_child(picture)


static func _window(room: Node3D, n: int, at: Vector3) -> void:
	var colour: String = TRIM[n-1]
	MeshKit.box(room,Vector3(2.5,2.32,.111),at+Vector3.FORWARD*.087,"wood_dark")
	MeshKit.box(room,Vector3(1.4,.176,.32),at+Vector3(0,-1.056,.212),colour)
	MeshKit.box(room,Vector3(3.18,.144,.44),at+Vector3(0,-1.13,.064),"wood_light")
	MeshKit.box(room,Vector3(3.24,.083,.35),at+Vector3(0,-1.213,.043),"wood_dark")
	MeshKit.box(room,Vector3(3.48,.071,.07),at+Vector3(0,1.192,.18),"wood_dark")
	MeshKit.box(room,Vector3(2.38,.055,.074),at+Vector3(0,.667,.057),"wood_light")
	for s in [-1,1]:
		MeshKit.box(room,Vector3(.066,2.14,.088),at+Vector3(.802*s,0,.053),"wood_light")
		MeshKit.sphere(room,.095,at+Vector3(s*1.79,1.192,.18),"gold")
		for j in 3:
			var fold: String = colour if j%2==0 else FOLD[n-1]
			var dx := 1.21+.134*j
			MeshKit.cylinder(room,.187,.099,1.472,at+Vector3(s*(dx-.128),.432,.143+.041*j),fold).rotation.z=.155*s
			MeshKit.cylinder(room,.093,.204,.792,at+Vector3(s*(dx-.065),-.66,.144+.042*j),fold).rotation.z=-.17*s
		MeshKit.box(room,Vector3(.547,.098,.305),at+Vector3(s*1.325,-.277,.205),"gold").rotation.z=s*.16
		MeshKit.sphere(room,.071,at+Vector3(s*1.172,-.39,.395),"flower_yellow")
		MeshKit.cylinder(room,.038,.087,.18,at+Vector3(s*1.172,-.511,.393),"gold")


static func supply(room: Node3D, n: int, at: Vector3, index: int) -> void:
	var tint: String = [TRIM[n-1],"cloth_gold",FOLD[n-1]][index]
	match n:
		1: Craft.jar(room,at,index!=1)
		2,4:
			for i in 3:
				var h := .34+.084*((i+index)%3)
				var book := at+Vector3((i-1)*.137,h*.5,0)
				MeshKit.box(room,Vector3(.13,h,.294),book,[tint,"cloth_red","wood_dark"][i])
				MeshKit.box(room,Vector3(.142,.039,.304),book+Vector3.UP*h*.27,"cloth_cream")
		3:
			for y in [0.,.42]:
				MeshKit.cylinder(room,.201,.201,.053,at+Vector3.UP*(y+.028),"wood_dark")
			MeshKit.cylinder(room,.161,.161,.4,at+Vector3.UP*.235,tint)
			MeshKit.cylinder(room,.167,.167,.039,at+Vector3.UP*.226,"cloth_cream")
		5:
			MeshKit.sphere(room,.227,at+Vector3.UP*.21,tint)
			MeshKit.cylinder(room,.233,.233,.087,at+Vector3.UP*.21,"cloth_cream").rotation.z=.46*index
		6:
			MeshKit.cylinder(room,.088,.139,.62,at+Vector3.UP*.316,tint)
			MeshKit.cylinder(room,.081,.081,.13,at+Vector3.UP*.646,"wood_dark")
			MeshKit.cylinder(room,.124,.131,.177,at+Vector3.UP*.242,"cloth_cream")


static func _sample(room: Node3D, n: int, at: Vector3) -> void:
	MeshKit.box(room,Vector3(2.06,.102,.128),at+Vector3.UP*.87,"wood_dark")
	match n:
		1: # Beeswax comb, with a few empty cells.
			for row in [-1,0,1]:
				for col in 3-abs(row):
					var cell := at+Vector3((col-1+.5*abs(row))*.561,.487*row,0)
					for k in 2:
						var r := .315-.066*k
						var shade := "way_honey" if col==1 and row else "flower_yellow"
						var wax := MeshKit.cylinder(room,r,r,.11,cell+Vector3.BACK*.069*k,"cloth_gold" if k==0 else shade,6)
						wax.rotation.x=PI/2
		2:
			for i in [-1,0,1]:
				var h: float = .459+.192*i
				MeshKit.cylinder(room,.028,.028,h,at+Vector3(i*.567,.848-h*.5,0),"gold")
				Craft.bell(room,at+Vector3(i*.567,.848-h,0),1.26,"cloth_gold")
		3,5:
			for i in 5:
				for j in 5:
					var square := at+Vector3((i-2)*.32,(j-2)*.317,0)
					var diamond: int = abs(i-2)+abs(j-2)
					var stripe: int = (i+j)%3 if n==5 else diamond%3
					MeshKit.box(room,Vector3(.319,.316,.075),square,[TRIM[n-1],"cloth_cream","cloth_gold"][stripe])
					if j==0:
						MeshKit.box(room,Vector3(.09,.15,.053),square+Vector3.DOWN*.201,"cloth_cream")
		4:
			MeshKit.box(room,Vector3(.74,1.95,.18),at+Vector3.DOWN*.172,"way_honey")
			MeshKit.box(room,Vector3(.515,.976,.088),at+Vector3(0,-.57,.102),"soil_dark")
			MeshKit.box(room,Vector3(.056,.82,.077),at+Vector3(-.11,-.505,.219),"gold").rotation.z=-.26
			MeshKit.cylinder(room,.199,.199,.083,at+Vector3(-.2,-.902,.224),"gold",12).rotation.x=PI/2
			Craft.dial(room,at+Vector3(0,.297,.153),.622,2)
		6:
			for j in 8:
				var a := j*PI/4
				MeshKit.box(room,Vector3(.085,.864,.074),at+Vector3.UP.rotated(Vector3.BACK,a)*.459,"wood_dark").rotation.z=a
				MeshKit.box(room,Vector3(.541,.105,.125),at+Vector3.UP.rotated(Vector3.BACK,a+.3927)*.601,"way_honey").rotation.z=a+.3927
			MeshKit.cylinder(room,.199,.199,.188,at,"gold",12).rotation.x=PI/2


static func _oven(room: Node3D) -> void:
	_sconce(room,Vector3(-.49,2.39,-3.21),-1)
	# A dark firebox behind the pale tray, edged in terracotta.
	MeshKit.cylinder(room,.71,.71,.062,Vector3(1.6,.852,-1.891),"way_honey",20).rotation.x=PI/2
	MeshKit.cylinder(room,.556,.556,.064,Vector3(1.6,.852,-1.837),"soil_dark",20).rotation.x=PI/2
	for angle in 9:
		var a := angle*PI/8
		MeshKit.box(room,Vector3(.195,.222,.183),Vector3(1.6,.871,-1.82)+Vector3.RIGHT.rotated(Vector3.BACK,a)*.643,"way_russet").rotation.z=a
	for row in 7:
		for col in 4:
			MeshKit.box(room,Vector3(.772,.405,.14),Vector3(.2+.814*col+.33*(row%2),.416+.435*row,-3.339),"way_russet" if row%3==0 else "roof_red")
	for x in [3.64,4.21]:
		MeshKit.box(room,Vector3(.087,1.74,.091),Vector3(x,2.056,-3.162),"wood_dark")
		MeshKit.cylinder(room,.303,.303,.085,Vector3(x,1.39,-3.149),"wood",12).rotation.x=PI/2
	for s in [-1,1]:
		for j in 3:
			var loaf := Vector3(4.66*s,1.591,.52+(j-1)*.54)
			MeshKit.sphere(room,.232,loaf,"cloth_gold",Vector3(1,.77,.96))
			MeshKit.box(room,Vector3(.187,.042,.071),loaf+Vector3.UP*.157,"wood",false,.3)
	MeshKit.box(room,Vector3(2.24,.049,.781),Vector3(-1.2,.817,0),"cloth_cream")
	for s in [-1,1]:
		MeshKit.box(room,Vector3(.111,.02,.79),Vector3(-1.2+s*.925,.85,0),"awning_red")


static func _tool_wall(room: Node3D) -> void:
	_sconce(room,Vector3(-4.64,2.3,-.8),-1)
	# A carved train waiting to have its wheels painted.
	MeshKit.box(room,Vector3(1.86,.085,.52),Vector3(3.738,.487,1.53),"wood_dark")
	for i in 3:
		var at := Vector3(3.153+i*.585,.684,1.53)
		MeshKit.box(room,Vector3(.52,.255,.288),at,["awning_red","enamel","cloth_gold"][i])
		for side in [-1,1]:
			MeshKit.cylinder(room,.115,.115,.093,at+Vector3(.172*side,-.132,.15),"way_slate").rotation.x=PI/2
		if i==0:
			MeshKit.cylinder(room,.085,.055,.237,at+Vector3(-.131,.22,0),"way_slate")
			MeshKit.box(room,Vector3(.278,.216,.299),at+Vector3(.14,.238,0),"way_pine")
	for i in 6:
		MeshKit.box(room,Vector3(.57,2.54,.117),Vector3(.695+.595*i,1.932,-3.366),"wood" if i%2 else "wood_dark")
	for i in 5:
		var at := Vector3(.958+i*.605,2.356,-3.159)
		MeshKit.box(room,Vector3(.093,1.14,.136),at,"wood_light")
		MeshKit.box(room,Vector3(.45 if i%2 else .23,.242 if i%2 else .646,.169),at+Vector3.UP*.268,"way_slate" if i%2 else "stone")
		MeshKit.box(room,Vector3(.124,.349,.147),at+Vector3.DOWN*.411,"awning_red" if i%2 else "way_pine")
	for i in 4:
		MeshKit.box(room,Vector3(.22,1.47+.3*i,.206),Vector3(-4.36+i*.24,1.25,-3.062),"wood" if i%2 else "wood_light").rotation.z=-.145
