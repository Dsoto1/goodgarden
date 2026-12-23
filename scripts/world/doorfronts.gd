extends RefCounted
## Local +Z faces the child. The offset between the landing and the
## painted door is especially important on the two stepped porches.
const Art := preload("res://scripts/world/village_art.gd")
# In region space, "at" is clear ground. Back in the unturned model,
# "step" is that same spot and "base" is the foot of the painted panel.
const FRONTS := {
	12: { "at": Vector3(-18.71,0,-20.98), "yaw": 150, "step": Vector3(0,0,2.58), "base": Vector3(0,0,2.11), "panel": Vector2(1.1,1.71) },
	13: { "at": Vector3(12,0,-21.1), "yaw": 180, "step": Vector3(0,0,4.1), "base": Vector3(0,0,3.99), "panel": Vector2(3.2,2.57) },
	14: { "at": Vector3(20,0,-20.9), "yaw": 180, "step": Vector3(0,0,2.4), "base": Vector3(0,0,1.93), "panel": Vector2(1.37,2.24) },
	23: { "at": Vector3(-16.37,0,-4), "yaw": -65, "step": Vector3(-.7,0,3.39), "base": Vector3(-.7,1.02,1.62), "panel": Vector2(1.09,1.68) },
	27: { "at": Vector3(-10.86,0,-10.01), "yaw": -70, "step": Vector3(.63,0,2.77), "base": Vector3(.63,.9,1.13), "panel": Vector2(1.05,1.55) },
	39: { "at": Vector3(18.05,0,-17.41), "yaw": 0, "step": Vector3(0,0,4.05), "base": Vector3(0,0,3.41), "panel": Vector2(1.61,2.74) },
}


static func point(n: int, local: Vector3) -> Vector3:
	var f: Dictionary = FRONTS[n]
	return f.at + (local - f.step).rotated(Vector3.UP,deg_to_rad(f.yaw))


static func panel(n: int) -> Vector3:
	var f: Dictionary = FRONTS[n]
	return point(n,f.base+Vector3(0,f.panel.y*.5,.18))


static func target(d: Interactable, n: int) -> void:
	var f: Dictionary = FRONTS[n]
	var size: Vector2 = f.panel
	var middle := panel(n)
	d.round_thing(middle,size,false)
	# Chunky hit boxes across the door and stair treads, never a single
	# broad rectangle that takes taps meant for the neighbouring path.
	var across := Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(f.yaw)).abs()
	var depth := Vector3(across.z,0,across.x)
	d.tap_box(middle,across*(size.x+.16)+depth*.69+Vector3.UP*(size.y+.21))
	if n==23 or n==27:
		d.tap_box(f.at.lerp(middle,.43),Vector3(1.6,1.31,1.5))
	elif n==14:
		d.tap_box(middle+Vector3.UP*1.25,Vector3(.86,1.9,.68))


static func place(region: Region, n: int, model: String) -> void:
	var f: Dictionary = FRONTS[n]
	var yaw := deg_to_rad(f.yaw)
	Props.place(region,model,point(n,Vector3.ZERO),yaw)
	var frame := Node3D.new()
	frame.name = "Entrance%d" % n
	frame.position = point(n,f.base)
	frame.rotation.y = yaw
	region.add_child(frame)
	if n==13:
		# A low split gate, with daylight above it and the sliding doors open.
		for side in [-1,1]:
			for i in 4:
				MeshKit.box(frame,Vector3(.29,1.24,.119),Vector3(side*(.157+i*.308),.645,.042),"way_russet" if i%2 else "roof_red")
			for y in [.195,1.155]:
				MeshKit.box(frame,Vector3(1.217,.099,.086),Vector3(.63*side,y,.121),"wood_dark")
			MeshKit.box(frame,Vector3(1.364,.111,.066),Vector3(.63*side,.686,.119),"wood_light").rotation.z=-.698*side
			MeshKit.sphere(frame,.062,Vector3(.146*side,1.021,.194),"gold",Vector3.ONE,7,4)
		MeshKit.box(frame,Vector3(2.56,.113,.134),Vector3(0,1.278,.107),"wood_light")
		for s in [-1,1]:
			_light(frame,Vector3(1.19*s,2.26,.14))
		MeshKit.box(frame,Vector3(2.58,.04,.84),Vector3(0,.04,.31),"wood")
		for s in [-1,1]:
			MeshKit.box(frame,Vector3(.085,.04,.82),Vector3(.99*s,.081,.32),"cloth_gold")
		return
	if n==39:
		_gatehouse(frame)
	elif n==14:
		_hatch(frame)
	else:
		if n==23 or n==27:
			_stairs(frame,n==23)
		var dye := "way_pine" if n==12 else ("enamel_dark" if n==23 else "way_russet")
		var insert := Node3D.new()
		insert.scale = Vector3.ONE*(f.panel.y/2.32)
		frame.add_child(insert)
		Art.door(insert,0,dye,false)
		_light(frame,Vector3(-.751,1.421,.135))


static func _light(frame: Node3D, at: Vector3) -> void:
	# Solid brass and warm glass, batched with the wall. No local light.
	MeshKit.box(frame,Vector3(.078,.071,.48),at+Vector3(0,.216,-.162),"wood_dark")
	MeshKit.cylinder(frame,.132,.097,.301,at,"lantern",6)
	MeshKit.cylinder(frame,.052,.19,.132,at+Vector3.UP*.21,"way_slate",6)
	MeshKit.cylinder(frame,.145,.077,.082,at-Vector3.UP*.184,"way_slate",6)
	MeshKit.sphere(frame,.05,at+Vector3.UP*.302,"gold",Vector3.ONE,6,3)


static func _stairs(frame: Node3D, inn: bool) -> void:
	# The old top faces sample only a point in their texture. Solid wood
	# treads cover the steps, with a contrasting lip on each edge.
	var rise := 1.02 if inn else .9
	var run := 1.86 if inn else 1.71
	for i in 4:
		var top := -rise*i/4+.056
		var z := run*(i+.5)/4
		MeshKit.box(frame,Vector3(1.54,.281,run/4),Vector3(0,top-.14,z),"wood_dark")
		MeshKit.box(frame,Vector3(1.58,.061,run/4+.04),Vector3(0,top,z),"wood_light")
	for s in [-1,1]:
		MeshKit.cylinder(frame,.068,.085,.548,Vector3(.73*s,-rise+.354,run),"wood_dark")
		MeshKit.sphere(frame,.102,Vector3(.73*s,-rise+.67,run),"gold",Vector3.ONE,6,3)


static func _hatch(frame: Node3D) -> void:
	MeshKit.box(frame,Vector3(1.59,2.05,.45),Vector3(0,1,-.245),"wood_dark")
	MeshKit.box(frame,Vector3(1.64,.17,.41),Vector3(0,2.094,-.04),"wood_light")
	Art.door(frame,0,"way_pine",false)
	_light(frame,Vector3(.898,1.76,.04))
	# A little golden ear of wheat on the green door.
	MeshKit.box(frame,Vector3(.043,.65,.038),Vector3(0,.816,.251),"gold")
	for j in 3:
		for s in [-1,1]:
			MeshKit.sphere(frame,.077,Vector3(.085*s,.724+j*.13,.28),"flower_yellow",Vector3(.71,1.46,.52),6,3).rotation.z=-s*.8


static func _gatehouse(frame: Node3D) -> void:
	# Follow the pale paving along the wall to the tower and back.
	for i in 11:
		var stone := Vector3(-.194+.057*sin(i*2.6),.009,.64+i*.78)
		MeshKit.box(frame,Vector3(1.375,.039,.66),stone,"stone" if i%2 else "cobble",false,.041*sin(i))
	MeshKit.box(frame,Vector3(3.23,3.34,1.64),Vector3(0,1.66,-.911),"stone_dark")
	MeshKit.box(frame,Vector3(3.46,.176,1.86),Vector3(0,3.355,-.883),"wood_dark")
	MeshKit.roof(frame,3.77,.932,2.14,Vector3(0,3.902,-.867),"way_blue")
	var insert := Node3D.new()
	insert.scale = Vector3.ONE*1.18
	frame.add_child(insert)
	Art.door(insert,0,"way_blue",false)
	for s in [-1,1]:
		for j in 5:
			MeshKit.box(frame,Vector3(.341,.371,.41),Vector3(.946*s,.194+j*.388,0),"stone" if j%2 else "plaster")
		_light(frame,Vector3(1.326*s,2.049,.18))
	for j in 9:
		var a := PI*(j+.5)/9
		var key := j==4
		MeshKit.box(frame,Vector3(.446 if key else .354,.321,.462),Vector3.UP*1.915+Vector3.RIGHT.rotated(Vector3.BACK,a)*.948,"cloth_gold" if key else "stone").rotation.z=a
