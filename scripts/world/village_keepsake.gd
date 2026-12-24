extends MeshInstance3D
## Bake a single surface per state on demand, including legacy partial work.
var kind: String
var step := -1
var motion: Tween
var poses := {}


static func place(parent: Node3D, at: Vector3, what: String, initial: int):
	var toy := new()
	toy.name = "Keepsake"
	toy.kind = what
	toy.position = at
	toy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	toy.material_override = StaticBatch.baked_material()
	parent.add_child(toy)
	toy.pose(initial, false)
	return toy


func pose(next: int, animate: bool) -> void:
	step = next
	if not poses.has(step):
		var parts := Node3D.new()
		_model(parts)
		StaticBatch.bake_accessories(parts)
		poses[step] = parts.get_child(0).mesh
		parts.free()
	mesh = poses[step]
	if motion:
		motion.kill()
	rotation = Vector3.ZERO
	if animate:
		motion = create_tween()
		rotation.z = -.09 if step % 2 else .09
		motion.tween_property(self, "rotation:z", 0., .44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _model(p: Node3D) -> void:
	if kind == "bakery":
		_rolls(p)
		return
	if kind == "workshop":
		_nest(p)
		return
	MeshKit.cylinder(p,.62,.67,.085,Vector3.UP*.042,"wood_dark",20)
	MeshKit.cylinder(p,.61,.62,.045,Vector3.UP*.105,"gold",20)
	MeshKit.cylinder(p,.57,.58,.02,Vector3.UP*.135,"enamel" if kind == "boat" else "way_pine",20)
	match kind:
		"honey":
			for i in 2:
				jar(p,Vector3((i-.5)*.65,.15,0),step>i)
			MeshKit.cylinder(p,.026,.026,.91,Vector3(.03,.165,.34),"wood_light").rotation.z=PI/2
			for i in 4:
				MeshKit.cylinder(p,.076,.076,.04,Vector3(.28+i*.061,.165,.34),"way_honey").rotation.z=PI/2
		"chime":
			for s in [-1,1]:
				MeshKit.cylinder(p,.047,.065,.96,Vector3(.71*s,.58,0),"wood_dark")
				MeshKit.sphere(p,.092,Vector3(.71*s,1.1,0),"gold")
			MeshKit.box(p,Vector3(1.54,.094,.087),Vector3.UP*1.02,"way_blue")
			for i in 3:
				var hang := Node3D.new()
				p.add_child(hang)
				hang.position = Vector3((i-1)*.47,.99,0)
				hang.rotation.z = .39 if step==i else 0.
				MeshKit.cylinder(hang,.019,.019,.27,Vector3.DOWN*.13,"wood")
				bell(hang,Vector3.DOWN*.28,1.0-i*.13,"flower_yellow" if i==step else "cloth_gold")
			_note(p,Vector3((step-1)*.47,1.22,0))
		"quilt":
			var frame := Node3D.new()
			p.add_child(frame)
			frame.position.y = .73
			frame.rotation.x = -.38
			MeshKit.box(frame,Vector3(1.29,1.27,.1),Vector3.ZERO,"way_russet")
			for x in [-1,0,1]:
				for y in [-1,0,1]:
					var at := Vector3(x*.37,y*.37,.061)
					var sewn: bool = (x*y != 0 or step==2 or (step==1 and x==y))
					MeshKit.box(frame,Vector3(.356,.356,.045),at,"cloth_cream" if sewn else "cloth_red")
					MeshKit.box(frame,Vector3(.231,.231,.034),at+Vector3.BACK*.03,("gold" if x==y else "pine") if sewn else "way_russet").rotation.z=PI/4
		"clock":
			MeshKit.box(p,Vector3(.98,1.04,.43),Vector3.UP*.654,"way_russet")
			_roof(p,1.31,"way_blue")
			dial(p,Vector3(0,.546,.24),.357,step)
			MeshKit.box(p,Vector3(.32,.32,.08),Vector3(0,1.08,.225),"wood" if step==0 else "dark")
			for i in 4:
				MeshKit.box(p,Vector3(.038,.249,.04),Vector3(0,1.08,.28),"gold" if step else "wood_light").rotation.z=i*PI/4
		"basket":
			for s in [-1,1]:
				MeshKit.sphere(p,.24,Vector3(.47*s,.34,.045),"awning_red" if s<0 else "bird_blue")
				MeshKit.cylinder(p,.247,.247,.073,Vector3(.47*s,.34,.045),"cloth_cream").rotation.z=s*.52
			MeshKit.cylinder(p,.413,.32,.284,Vector3(0,.244,0),"wood",16)
			for i in 4:
				MeshKit.cylinder(p,.354+.02*i,.35+.02*i,.031,Vector3(0,.148+i*.076,0),"wood_light",16)
			MeshKit.sphere(p,.209,Vector3(0,.396,0),"cloth_gold")
			if step:
				for j in 6:
					MeshKit.box(p,Vector3(.326,.09,.077),Vector3(0,.45-j*.08,.417),"awning_red" if j%3 else "cloth_cream")
		"boat":
			MeshKit.box(p,Vector3(1.26,.21,.4),Vector3.UP*.298,"way_russet")
			MeshKit.box(p,Vector3(1.43,.056,.445),Vector3.UP*.427,"cloth_gold")
			MeshKit.cylinder(p,.025,.038,1.02,Vector3.UP*.847,"wood_dark")
			MeshKit.box(p,Vector3(.362,.146,.054),Vector3(.18,1.3,.01),"awning_red")
			for i in step:
				for j in 7:
					var width := (.54-j*.07)*(1.+.12*i)
					MeshKit.box(p,Vector3(width,.11,.075),Vector3((width*.5+.042)*(1-2*i),.51+j*.101,.094*sin(j*.5)),"cloth_cream" if i==1 or j%3 else "awning_red")


static func jar(p: Node3D, at: Vector3, full: bool) -> void:
	MeshKit.cylinder(p,.241,.238,.467,at+Vector3.UP*.237,"cloth_gold" if full else "cloth_cream",10)
	MeshKit.cylinder(p,.22,.282,.104,at+Vector3.UP*.495,"awning_red" if full else "enamel",10)
	MeshKit.cylinder(p,.254,.254,.04,at+Vector3.UP*.416,"gold",10)
	MeshKit.box(p,Vector3(.211,.21,.04),at+Vector3(0,.229,.226),"cloth_cream" if full else "gold").rotation.z=PI/4


static func bell(p: Node3D, at: Vector3, size: float, colour: String) -> void:
	MeshKit.sphere(p,.135*size,at,colour)
	MeshKit.cylinder(p,.135*size,.211*size,.255*size,at+Vector3.DOWN*.123*size,colour,12)
	MeshKit.cylinder(p,.219*size,.23*size,.04*size,at+Vector3.DOWN*.259*size,"way_honey",12)
	MeshKit.sphere(p,.085*size,at+Vector3.DOWN*.302*size,"gold")


static func _note(p: Node3D, at: Vector3) -> void:
	MeshKit.sphere(p,.1,at,"way_blue",Vector3(1.3,.85,.58))
	MeshKit.box(p,Vector3(.054,.267,.048),at+Vector3(.099,.116,0),"way_blue")


static func dial(p: Node3D, at: Vector3, radius: float, time: int) -> void:
	for i in 2:
		var r := radius*(1.-.13*i)
		MeshKit.cylinder(p,r,r,.069,at+Vector3.BACK*.04*i,"gold" if i==0 else "cloth_cream",20).rotation.x=PI/2
	for i in 4:
		MeshKit.sphere(p,.033,at+Vector3.BACK*.079+Vector3.UP.rotated(Vector3.BACK,i*PI/2)*radius*.73,"wood_dark")
	for a: float in [0.,(time+1)*1.53]:
		MeshKit.box(p,Vector3(.054,radius*.68,.042),at+Vector3.BACK*.104+Vector3.UP.rotated(Vector3.BACK,a)*radius*.31,"dark").rotation.z=a


func _rolls(p: Node3D) -> void:
	MeshKit.box(p,Vector3(1.48,.082,.79),Vector3.ZERO,"wood_dark")
	MeshKit.box(p,Vector3(1.35,.025,.72),Vector3.UP*.053,"cloth_cream")
	for i in 3:
		var at := Vector3((i-1)*.434,.14,-.098 if i==1 else .076)
		MeshKit.sphere(p,.253,at,"plaster" if step==1 else "cloth_gold",Vector3(.85,.59 if step==1 else .93,1.2))
		for j in 2:
			MeshKit.box(p,Vector3(.245,.027,.054),at+Vector3(0,.144 if step==1 else .224,(j-.5)*.166),"wood_light" if step==1 else "way_honey",false,.32)
	if step==0:
		for edge in [-1,1]:
			MeshKit.box(p,Vector3(.12,.087,.844),Vector3(.65*edge,.09,0),"awning_red")


func _nest(p: Node3D) -> void:
	MeshKit.box(p,Vector3(1.22,.093,.787),Vector3.UP*.05,"wood_dark")
	MeshKit.box(p,Vector3(.773,.812,.56),Vector3.UP*.485,"cloth_gold")
	MeshKit.cylinder(p,.19,.19,.044,Vector3(0,.582,.29),"soil_dark",14).rotation.x=PI/2
	MeshKit.cylinder(p,.056,.056,.255,Vector3(0,.31,.404),"wood_dark").rotation.x=PI/2
	if step:
		_roof(p,1.076,"way_pine")
	if step==2:
		MeshKit.cylinder(p,.18,.14,.106,Vector3(.391,.133,.323),"roof_thatch",12)
		for i in 2:
			MeshKit.sphere(p,.066,Vector3(.325+.128*i,.202,.33),"cloth_cream",Vector3(1,1.32,1))


static func _roof(p: Node3D, y: float, colour: String) -> void:
	for s in [-1,1]:
		MeshKit.box(p,Vector3(.825,.138,.751),Vector3(s*.309,y-.11,0),colour).rotation.z=-s*.516
