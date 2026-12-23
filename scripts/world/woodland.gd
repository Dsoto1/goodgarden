extends RefCounted
## Shared, vertex-painted silhouettes. One surface per tree or drift of
## flowers, even for the hanging sprays. Local +X is the long bough.

const BARK := Color("794736")
const MOSS := Color("528041")
const HONEY := Color("f8ae39")
const PETALS := [Color("fff1df"), Color("f37264"), Color("94a1f5"), Color("ffce46")]

var _st := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func _start(number: int) -> void:
	_rng.seed = number
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finish(sway: float, crown := 0., hedge_leaves := false) -> ArrayMesh:
	var mesh := _st.commit()
	mesh.surface_set_material(0, Style.material("foliage", {
		"use_vertex_color": true, "crown_reach": crown, "up_normals": crown == 0. and not hedge_leaves, "hedge_leaves": hedge_leaves,
		"alpha_cut": 0., "wrap": .51, "sway": sway, "root_shade": .72,
	}))
	return mesh


func _point(p: Vector3, n: Vector3, colour: Color) -> void:
	_st.set_normal(n)
	_st.set_color(colour)
	_st.add_vertex(p)


func _stroke(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	var n := (c-a).cross(b-a).normalized()
	_point(a,n,colour.darkened(.22))
	_point(b,n,colour)
	_point(c,n,colour.lightened(.15))


# Tapered stem or limb, with a band of warm reflected light.
func _twig(a: Vector3, b: Vector3, width: float, end: float, tint: Color, count := 5) -> void:
	var along := a.direction_to(b)
	var left := along.cross(Vector3.BACK if absf(along.z) < .85 else Vector3.UP).normalized()
	var side := along.cross(left)
	for i in count:
		var u := TAU*i/count
		var v := TAU*(i+1)/count
		var x := left*cos(u) + side*sin(u)
		var y := left*cos(v) + side*sin(v)
		var ink := tint.lerp(Color("f9b853"), .18*maxf(0., x.x))
		_stroke(a+width*x,b+end*x,a+width*y,ink)
		_stroke(a+width*y,b+end*x,b+end*y,ink)


func _leaf(p: Vector3, v: Vector3, w: float, colour: Color) -> void:
	var edge := Vector3(-v.z,0,v.x).normalized()*w
	var heart := p+v*.44+Vector3.UP*w*.56
	_stroke(p,heart+edge,p+v,colour)
	_stroke(p,p+v,heart-edge,colour.darkened(.16))


func _bloom(p: Vector3, radius: float, hue: Color, count: int, phase: float) -> void:
	# Cupped petals, tipped toward the light and visible from above.
	var y := Vector3(0,.72,-.694)
	var out := Vector3(0,.694,.72)
	for i in count:
		var a := phase + TAU*i/count
		var ray := Vector3.RIGHT*cos(a)+y*sin(a)
		var side := (Vector3.RIGHT*sin(a)-y*cos(a))*radius*.42
		var lip := p+(ray*.68+out*.24)*radius
		var tip := p+(ray+out*.18)*radius
		_stroke(p,lip-side,lip+side,hue)
		_stroke(lip-side,tip,lip+side,hue)
		_stroke(p+out*.36*radius,p+(ray*.34+out*.18)*radius+side*.58,
			p+(ray*.34+out*.18)*radius-side*.58,HONEY)


func _spray(at: Vector3, size: float, kind: int, full: bool) -> void:
	var a := _rng.randf_range(0.,TAU)
	var lean := Vector3(cos(a),0,sin(a))
	var head := at + (Vector3.UP + lean*.23)*size
	_twig(at,head,.032*size,.021*size,MOSS,3)
	for i in (5 if full else 2):
		var axis := lean.rotated(Vector3.UP,i*2.4)
		_leaf(at+Vector3.UP*.054*i*size,(axis*.59+Vector3.UP*(.26+.08*i))*size,
			.13*size,Color("76a445") if i%2 else Color("397946"))
	_bloom(head,size*(.335 if full else .285),PETALS[kind],7 if kind == 0 else 5,a)


func flowers(kind: int, pickable: bool) -> ArrayMesh:
	_start(137+kind)
	# Keep gift clumps tall and distinct from the little meadow flowers.
	for i in (8 if pickable else 4):
		var angle := i*2.4
		var r := sqrt(float(i))*(.158 if pickable else .204)
		var size := _rng.randf_range(.31,.56) if pickable else _rng.randf_range(.155,.29)
		var hue := kind%4 if i%3 else (kind+1)%4
		_spray(Vector3(cos(angle),0,sin(angle))*r,size,hue,pickable)
	return _finish(.87)


# Flattened, interlocking leaf masses with a shaded underside and a sunlit fringe.
func _crown(p: Vector3, scale: Vector3, colour: Color) -> void:
	var rings := [PackedVector3Array(), PackedVector3Array()]
	for layer in 2:
		for i in 7:
			var a := TAU*(i+.4*layer)/7. + p.z
			var radius := _rng.randf_range(.81,1.13)*(1.-layer*.18)
			var h := -.41+.97*layer+_rng.randf_range(-.18,.18)
			rings[layer].append(p+Vector3(cos(a)*radius,h,sin(a)*radius)*scale)
	var top := p + Vector3(.08,1.,-.15)*scale
	var bottom := p - Vector3.UP*scale.y*.8
	var shadow := colour.lerp(Color("134248"),.52)
	var light := colour.lerp(Color("e7d851"),.39)
	for i in 7:
		var j := (i+1)%7
		var points := [rings[0][i],rings[0][j],rings[1][i],rings[1][j],top,bottom]
		for k: int in [0,1,2, 2,1,3, 2,3,4, 1,0,5]:
			var v: Vector3 = points[k]
			var n := ((v-p)/scale).normalized()
			_point(v,n,shadow.lerp(light,clampf(.4+.65*n.y+.18*n.x,0.,1.)))


# Share the rings through the bends of the trunk. Use an unbroken strip
# of ochre down the sunny face, with a cool stain around the roots.
func _trunk() -> void:
	var tiers := [Vector4(0,-.31,0,.75), Vector4(-.05,.77,0,.48),
		Vector4(-.24,1.63,0,.38), Vector4(-.13,2.24,.03,.36),
		Vector4(.34,3.34,.05,.41), Vector4(-.68,5.56,.04,.15)]
	for j in range(tiers.size()-1):
		var lo: Vector4 = tiers[j]
		var hi: Vector4 = tiers[j+1]
		var a := Vector3(lo.x,lo.y,lo.z)
		var b := Vector3(hi.x,hi.y,hi.z)
		for i in 9:
			var u := TAU*i/9.
			var v := TAU*(i+1)/9.
			var left := Vector3(cos(u),0,sin(u))
			var right := Vector3(cos(v),0,sin(v))
			for k: int in [0,1,2, 2,1,3]:
				var n := left if k%2 == 0 else right
				var point := a+n*lo.w if k < 2 else b+n*hi.w
				var light := .11 + .07*sin((i+k%2)*2.79) + .1*n.x
				var ink := BARK.lerp(Color("ffbf6a"),light).darkened(.19 if point.y < .8 else 0.)
				_point(point,n,ink)


func tree(detailed: bool) -> ArrayMesh:
	_start(614)
	_trunk()
	var fork := Vector3(.34,3.54,.05)
	for i in 6:
		var v := Vector3(cos(i*1.05),0,sin(i*1.05))
		_twig(Vector3.UP*.63,v*1.22,.26,.04,BARK)
		if not detailed and i%2:
			continue
		_crown(v*.86+Vector3.UP*(.25+.13*sin(i*3.)),Vector3(.85,.65,.68),MOSS)
		for j in 3:
			var fern := v.rotated(Vector3.UP,.36*j)
			_leaf(fern*.95,fern*.8+Vector3.UP*(.78+.21*j),.18,Color("aacc49"))
		if detailed:
			_spray(v*1.47,.58+.12*sin(i*1.36),i%4,false)
	for tip: Vector3 in [Vector3(3.3,4.95,.52), Vector3(-2.35,4.62,.53), Vector3(.5,5.1,-1.95)]:
		var bend := Vector3(tip.x*.53,3.62,tip.z*.58)
		_twig(fork-Vector3.UP*.48,bend+.08*(bend-fork),.285,.193,BARK)
		_twig(bend-.09*(tip-bend),tip,.23,.078,BARK)
		_crown(tip,Vector3(1.68,1.13,1.52),Color("509043"))
		if detailed:
			_crown(tip+Vector3(-.47,.79,.27),Vector3(1.56,1.,1.36),Color("87ae45"))
	_crown(Vector3(-.36,5.88,.63),Vector3(2.41,1.62,1.97),Color("579950"))
	_crown(Vector3(.62,6.67,.14),Vector3(1.88,1.41,1.58),Color("a6be56"))
	_crown(Vector3(.68,4.82,1.61),Vector3(1.75,1.05,1.32),Color("3e8546"))
	# Trailing clusters of blue and violet bells hang below the bough.
	if not detailed:
		return _finish(.38,3.45)
	for i in 14:
		var a := TAU*i/14.
		var stem := Vector3(1.36+2.06*cos(a),4.91,1.1+1.19*sin(a))
		for k in _rng.randi_range(5,9):
			var end := stem+Vector3(.057*cos(k*2.4),-.152,.054*sin(k*2.4))
			var colour := Color("85ad42") if k < 2 else Color("9570dd").lightened(.073*(k-2))
			var w := .212-.014*k
			# Overlapping bells open at the bottom. Alternate the lobes.
			for j in 3:
				var angle := TAU*j/3.+k*1.3
				var along := Vector3(cos(angle),0,sin(angle))
				var side := Vector3(-along.z,0,along.x)*w*.72
				var lip := end+along*w
				_stroke(stem,lip+side,lip-side,colour)
				_stroke(lip-side,lip+side,lip-Vector3.UP*w*.58,colour.lightened(.12))
			stem = end
	for i in 30:
		var x := _rng.randf_range(-3.55,4.32)
		var start := Vector3(x,4.55+.47*sin(x*1.74)+_rng.randf_range(-.14,.32),1.32)
		_leaf(start,Vector3(.32*cos(i),-.32,.23),.15,Color("a3bc43") if i%3 else MOSS)
	return _finish(.38,3.45)


func hedge() -> ArrayMesh:
	_start(855)
	# Half the tangled hedge, mirrored at the seam, growing into the
	# permanent trees. Keep the centre low enough to see the spires.
	for i in 9:
		var p := Vector3(i*.44,.22+float(i)*.035+.1*sin(1.9*i),.09*sin(i*2.1))
		_crown(p,Vector3(.62,.43+.066*i,.73),MOSS if i%2 else Color("378353"))
		_crown(p+Vector3(.14,-.12,.41),Vector3(.52,.47,.51),Color("4a883a"))
		for j in 3:
			var flower := p+Vector3(j*.15,.19+i*.05-.13*j,.47+.16*j)
			_spray(flower,_rng.randf_range(.24,.57),[0,2,1,3][(j+i)%4],true)
	return _finish(.66,0.,true)
