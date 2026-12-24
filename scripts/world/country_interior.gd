extends Trimmings
## The six cutaways share the doorway, work table and walking map. All
## architectural detail, right down to the seeds, goes into one static mesh.
## Each is made at the first visit and kept, for it is most of the wait at the
## door; StaticBatch leaves it as it is.
const Frames := preload("res://scripts/world/village_interior.gd")
const TRIM := {7:"pine", 8:"way_blue", 9:"enamel_dark", 10:"awning_red", 12:"way_russet", 16:"way_plum"}
const PAINT := {7:Color("246451"), 8:Color("305583"), 9:Color("136368"), 10:Color("ae3e35"), 12:Color("974023"), 16:Color("693754")}
const HONEY := Color("d18a3c")
const SKY := Color("a8d6dc")
const ROSE := Color("ec6580")
static var _joinery := {} # room number -> its mesh

var trim: Color


func decorate(room: RoomRegion, n: int) -> void:
	trim = PAINT[n]
	var tile := [7,8,9,10,12,16].find(n)+1
	var x := 0.0 if n in [7,10,16] else (-1.73 if n==9 else 1.73)
	var light := Vector3(x,2.06,-3.30)
	Frames.picture(room, tile, light, Vector3.RIGHT*2.52, Vector3.UP*2.32, "country_views", 3)
	if not _joinery.has(n):
		_build(n, light)
		var made := finish(room, "CountryJoinery")
		_joinery[n] = made.mesh
		StaticBatch.mark_live(made)
		return
	var again := MeshInstance3D.new()
	again.name = "CountryJoinery"
	again.mesh = _joinery[n]
	again.material_override = paint()
	room.add_child(again)
	StaticBatch.mark_live(again)


func _build(n: int, light: Vector3) -> void:
	box(Vector3(0,.45,-3.39), Vector3(8.92,.9,.16), trim)
	box(Vector3(0,.88,-3.27), Vector3(8.95,.11,.22), WOOD_DARK)
	for s: int in [-1,1]:
		box(light+Vector3(1.30*s,0,.04),Vector3(.14,2.52,.17),trim)
		box(light+Vector3(1.219*s,0,.088),Vector3(.037,2.29,.1),GOLD)
		box(light+Vector3(0,1.20*s,.04),Vector3(2.71,.13,.16),trim)
		# Recessed wood panels along the two cutaway walls.
		for j in 6:
			var at := Vector3(s*4.34,.43,-2.51+j*1.03)
			box(at,Vector3(.105,.64,.95),trim)
			box(at-Vector3.RIGHT*s*.063,Vector3(.04,.46,.73),WOOD)
		# One hooded lamp under each wall plate, painted instead of
		# casting extra shadows over the table and the children.
		box(Vector3(4.36*s,3.33,0),Vector3(.183,.166,6.96),WOOD_DARK)
		var lamp := Vector3(4.063*s,2.09,-.68)
		box(lamp+Vector3(.14*s,.27,0),Vector3(.46,.089,.085),WOOD_DARK)
		stick(lamp-Vector3.UP*.18,lamp+Vector3.UP*.18,.151,Color("ffdf85"),.89)
		stick(lamp+Vector3.UP*.18,lamp+Vector3.UP*.315,.206,trim,.24)
		stick(lamp-Vector3.UP*.245,lamp-Vector3.UP*.178,.126,WOOD_DARK,1.45)
		ball(lamp-Vector3.UP*.291,.072,GOLD)
		for z in [-2.6,1.39]:
			var post := Vector3(4.28*s,1.72,z)
			box(post,Vector3(.16,3.49,.18),trim)
			box(post+Vector3.UP*1.43,Vector3(.24,.14,.31),GOLD)
			for direction: int in [-1,1]:
				box(post+Vector3(0,1.209,direction*.34),Vector3(.124,.14,1.04),WOOD_DARK,Basis(Vector3.RIGHT,-direction*.78))
	box(light+Vector3(0,-1.17,.18), Vector3(2.97,.12,.48), WOOD)
	match n:
		7: _glasshouse()
		8: _sail_loft()
		9: _millrace()
		10,16: _roost(n==16)
		12: _granary()
	_runner(n)


func _runner(n: int) -> void:
	var center := Vector3(0,.024,.41)
	var wide := 2.04 if n in [8,10,16] else 1.78
	box(center,Vector3(wide*2,.018,3.24),trim)
	for s: int in [-1,1]:
		box(center+Vector3(0,.013,s*1.52),Vector3(wide*2,.013,.058),GOLD)
		box(center+Vector3(s*(wide-.12),.013,0),Vector3(.048,.012,2.98),CREAM)
		for i in 16:
			box(center+Vector3((i-7.5)*wide/8,0,s*1.67),Vector3(.117,.02,.13),CREAM)
		for i in 9:
			var spot := center+Vector3((wide-.34)*s,.014,(i-4)*.311)
			box(spot,Vector3(.134,.012,.134),GOLD if i%2 else CREAM,Basis(Vector3.UP,PI/4))
		# Mirror a sprig of wheat, leaves or feather barbs in the weave.
		var base := center+Vector3(.56*s,.016,.95)
		for j in 5:
			var stitch := base+Vector3(.092*s*j,0,-.22*j)
			for k: int in [-1,1]:
				box(stitch+Vector3(.134*k,.001*j,0),Vector3(.103,.008,.247),GOLD if n in [8,12] else SKY if n==9 else ROSE if n==7 else HONEY,Basis(Vector3.UP,.74*k-.31*s))
		box(base+Vector3(.18*s,.01,-.44),Vector3(.044,.009,1.18),CREAM,Basis(Vector3.UP,-.39*s))


func _plant(at: Vector3, scale: float, bloom: Color) -> void:
	var top := at+Vector3.UP*.43*scale
	stick(at,top,.195*scale,Color("b64d32"),1.39,0,10)
	stick(top-Vector3.UP*.097*scale,top,.293*scale,HONEY,1,0,10)
	for j in 5:
		var angle := j*2.4
		var d := Vector3(cos(angle),0,sin(angle))
		var bud := top+(d*.29+Vector3.UP*(.29+.23*(j%2)))*scale
		stick(top,bud,.026*scale,PINE_DARK)
		ball((top+bud)*.5+d*.073*scale,.114*scale,PINE_LIGHT if j%2 else PINE,Vector3(1,.45,1.7),0,Basis(Vector3.UP,-angle+1.57),6)
		ball(bud,.129*scale,bloom,Vector3.ONE,0,Basis.IDENTITY,7)
		ball(bud+Vector3(0,.057,.089)*scale,.058*scale,GOLD)


func _glasshouse() -> void:
	for s: int in [-1,1]:
		# Fanlights, painted rafters and two long propagation benches.
		var at := Vector3(2.84*s,1.90,-3.36)
		box(at,Vector3(2.64,2.12,.1),SKY)
		for i in 5:
			box(at+Vector3(.65*(i-2),0,.092),Vector3(.074,2.24,.1),trim)
		for y in [1.94,2.96]:
			box(Vector3(2.84*s,y,-3.25),Vector3(2.68,.093,.09),trim)
		stick(Vector3(4.3*s,2.76,-3.11),Vector3(0,3.71,-3.11),.111,trim)
		box(Vector3(s*2.9,1.04,-2.88),Vector3(2.61,.154,.77),WOOD)
		for i in 3:
			_plant(Vector3(s*(2.09+.812*i),1.12,-2.84),.78+.25*(i%2),[ROSE,CREAM,GOLD][i])
		for i in 10:
			ball(Vector3(s*(1.54+.23*i),3.1+.25*cos(i*.61),-2.98),.159,PINE if i%2 else PINE_LIGHT,Vector3(1,1.47,.72),0,Basis(Vector3.BACK,sin(i*2.)),6)
		for i in 2:
			box(Vector3((2.1+i*1.58)*s,.5,-2.83),Vector3(.14,1.,.18),WOOD_DARK)
			_plant(Vector3(s*(3.71-i*.33),0,1.67+i*.54),1.27-i*.43,CREAM if i else ROSE)


func _wheel(at: Vector3, radius: float, paddles: bool) -> void:
	for j in 16:
		var turn := Basis(Vector3.BACK,j*TAU/16)
		var rim := at+turn.y*radius
		box(rim,Vector3(.425,.15,.18)*radius,WOOD_DARK,turn)
		box(rim+turn.y*.11*radius,Vector3(.16,.19,.59 if paddles else .15)*radius,HONEY,turn)
		if j%2==0:
			box(at+turn.y*.5*radius,Vector3(.09,1,.12)*radius,WOOD,turn)
			ball(rim+Vector3.BACK*.122,.047,GOLD)
	stick(at-Vector3.BACK*.52,at+Vector3.BACK*.2,radius*.22,trim)
	stick(at,at+Vector3.BACK*.25,radius*.129,GOLD)


func _sail_loft() -> void:
	for s: int in [-1,1]:
		# Faceted tower ribs lean in towards the cap.
		stick(Vector3(s*4.13,0,-2.53),Vector3(3.31*s,3.62,-3.09),.18,WOOD_DARK)
		stick(Vector3(s*4.21,1.93,-2.88),Vector3(2.94*s,3.43,-3.05),.12,trim)
		box(Vector3(s*3.72,2.27,-3.18),Vector3(1.28,2.04,.21),WOOD,Basis(Vector3.UP,-.70*s))
		for j in 2:
			sack(Vector3(s*(3.56-.64*j),0,1.74+j*.43),.91-j*.21,trim)
	box(Vector3(-1.74,3.31,-3.12),Vector3(3.9,.25,.39),trim)
	_wheel(Vector3(-2.12,1.94,-2.85),1.05,false)
	_wheel(Vector3(-.56,1.23,-2.83),.45,false)


func _millrace() -> void:
	var at := Vector3(2.08,1.73,-2.73)
	for j in 13:
		var turn := Basis(Vector3.BACK,(j-6)*PI/13)
		box(at+turn.y*1.67,Vector3(.389,.37,.49),Color("b3947d") if j%2 else Color("e5d0aa"),turn)
	_wheel(at,1.14,true)
	box(Vector3(2,.39,-2.63),Vector3(4.2,.68,1.17),WOOD_DARK)
	box(Vector3(2,.75,-2.64),Vector3(4,.05,1.04),Color("56bbc3"))
	for i in 9:
		box(Vector3(.34+i*.406,.79,-2.51+.24*sin(i*2.3)),Vector3(.284,.023,.057),CREAM)
	for i in 3:
		sack(Vector3(-3.64+.55*(i%2),0,1.5+i*.44),.95-i*.13,trim)
	_plant(Vector3(3.41,0,1.84),1.06,SKY)


func _granary() -> void:
	# Twin grain hoppers narrowing to their brass sluices.
	for i in 2:
		var x := -3.05+i*1.76
		for s: int in [-1,1]:
			box(Vector3(x+s*.82,1.72,-3.21),Vector3(.15,3.44,.18),WOOD_DARK)
		var at := Vector3(x,1.25,-2.97)
		stick(at,at+Vector3.UP*1.09,.24,HONEY,3.,0,8)
		stick(at,at+Vector3.UP*.19,.28,trim)
		stick(at+Vector3.UP,at+Vector3.UP*1.71,.71,WOOD,1,0,8)
		for y in [1.06,1.61]:
			stick(at+Vector3.UP*y,at+Vector3.UP*(y+.08),.735,GOLD,1,0,8)
		sack(Vector3(x,0,-2.58),1.08,trim)
		sack(Vector3(3.65-i*.56,0,1.67+i*.56),.91-i*.22,trim)
	box(Vector3(-2.21,3.24,-3.03),Vector3(4.34,.26,.61),trim)
	for j in 12:
		var angle := (j-5.5)*.059
		var start := Vector3(-3.54+.08*(j%3),0,1.76+.21*sin(j))
		var top := start+Vector3(sin(angle)*1.36,1.22+.15*cos(j),0)
		stick(start,top,.037,HONEY)
		stick(top,top+Vector3(sin(angle)*.4,.4,0),.094,GOLD,.14)
	stick(Vector3(-3.48,.32,1.76),Vector3(-3.48,.47,1.76),.272,RED)


func sack(at: Vector3, size: float, band: Color) -> void:
	ball(at+Vector3.UP*.415*size,.416*size,Color("f6d89e"),Vector3(.93,1.11,.9),0,Basis.IDENTITY,10)
	stick(at+Vector3.UP*.744*size,at+Vector3.UP*.96*size,.132*size,CREAM,1.74,0,9)
	stick(at+Vector3.UP*.772*size,at+Vector3.UP*.85*size,.205*size,band)
	var badge := at+Vector3(0,.44,.35)*size
	ball(badge,.219*size,band,Vector3(1,1,.22),0,Basis.IDENTITY,10)
	for i in 3:
		for s: int in [-1,1]:
			ball(badge+Vector3(.05*s,(i-1)*.084,.052)*size,.047*size,GOLD,Vector3(.69,1.39,.53),0,Basis(Vector3.BACK,-.71*s),6)


func _roost(loft: bool) -> void:
	for s: int in [-1,1]:
		var x := 2.78*s
		if loft:
			# Gambrel rafters above a high loft with a ladder.
			stick(Vector3(4.25*s,1.52,-2.96),Vector3(3.33*s,3.32,-2.96),.15,CREAM)
			stick(Vector3(3.33*s,3.32,-2.96),Vector3(0,3.83,-2.96),.15,CREAM)
			box(Vector3(x,1.58,-2.69),Vector3(2.63,.18,1.23),trim)
			for k: int in [-1,1]:
				stick(Vector3(x+.99*k,0,-2.58),Vector3(x+.99*k,1.56,-2.58),.083,WOOD_DARK)
			var foot := Vector3(x,0,-1.11)
			for k: int in [-1,1]:
				var base := foot+Vector3.RIGHT*.34*k
				stick(base,base+Vector3(0,1.75,-1.02),.071,WOOD)
			for i in 6:
				box(foot+Vector3(0,.26,-.152)*(i+1),Vector3(.75,.086,.15),HONEY)
		else:
			for row in 2:
				var sill := Vector3(x,.47+row*1.22,-2.86)
				box(sill,Vector3(2.48,.13,1.),WOOD)
				for i in [-1,0,1]:
					box(sill+Vector3(1.18*i,.59,-.15),Vector3(.11,1.2,.76),trim)
				for i in 6:
					ball(sill+Vector3((i-2.5)*.403,1.05,.35),.229,trim,Vector3(1.07,.85,.66),0,Basis.IDENTITY,8)
			box(Vector3(x,2.92,-2.98),Vector3(2.68,.16,1.17),trim)
		for i in (2 if loft else 4):
			var nest := Vector3(x+.59*(-1 if i%2 else 1),1.79 if loft else .67+1.22*floori(i*.5),-2.67)
			stick(nest-Vector3.UP*.13,nest+Vector3.UP*.09,.302,HONEY,1.44,0,11)
			for j in 3:
				ball(nest+Vector3(.229*(j-1),.159,-.14 if j==1 else .045),.123,CREAM,Vector3(1,1.34,1),0,Basis.IDENTITY,7)
		var hay := Vector3(s*3.48,.33,1.94)
		box(hay,Vector3(1.17,.64,.8),HONEY)
		for j in [-1,1]:
			box(hay+Vector3.RIGHT*.31*j,Vector3(.065,.66,.83),trim)
			box(hay+Vector3.UP*.17*j,Vector3(1.19,.06,.81),GOLD)
