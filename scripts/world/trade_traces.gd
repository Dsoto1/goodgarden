extends RefCounted
## A little flour carried out of the bakery on Tobias's boots, and curls
## from Amos's plane. Both doorsteps share a single shadowless surface.

class DryGround extends MeshInstance3D:
	func _ready() -> void:
		Days.day_started.connect(_weather)
		Settings.changed.connect(_setting)
		_weather()

	func _weather(_day := 0) -> void:
		visible = Days.snow() <= 0.0 and not Days.raining()

	func _setting(key: String) -> void:
		if key == Christmas.KEY:
			_weather()


static func build(region: Region) -> void:
	var brush := SurfaceTool.new()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	brush.set_normal(Vector3.UP)
	# A short, fading pair and a half. Keep each print entirely on the
	# packed earth, 12 mm above PathKit's 30 mm lift.
	_print(brush, Vector3(-8.19, .042, -9.52), .18, Color("fff5e0"))
	_print(brush, Vector3(-7.74, .042, -9.16), .65, Color("f9e7ca"))
	_print(brush, Vector3(-7.69, .042, -8.65), .35, Color("e3c39d"))
	# The left front leg of the workbench, below the saw. The standing
	# child, the broken window and the path to the door all have space.
	var leg := Vector3(10.0, .009, -9.62)
	_curl(brush, leg + Vector3(-.14, 0, .18), .47, .097)
	_curl(brush, leg + Vector3(.21, 0, .32), -.53, .074)
	_curl(brush, leg + Vector3(.35, 0, .09), .18, .058)
	for chip: Vector3 in [Vector3(-.3, 0, .4), Vector3(.02, 0, .49), Vector3(.12, 0, .12), Vector3(.49, 0, .25)]:
		_dab(brush, leg + chip, Vector2(.075, .024), chip.x * 6., Color("efa758"), 4)
	var marks := DryGround.new()
	marks.name = "TradeTraces"
	brush.index()
	marks.mesh = brush.commit()
	marks.material_override = Style.material("solid", {"use_vertex_color": true})
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	region.add_child(marks)


static func _print(brush: SurfaceTool, at: Vector3, turn: float, colour: Color) -> void:
	var step := Vector3.BACK.rotated(Vector3.UP, turn)
	_dab(brush, at + step * .071, Vector2(.098, .116), turn, colour, 9)
	_dab(brush, at - step * .126, Vector2(.073, .058), turn, colour, 6)
	_dab(brush, at + Vector3(.145, 0, -.023), Vector2(.018, .024), turn, colour, 4)
	_dab(brush, at + Vector3(-.13, 0, .05), Vector2(.026, .017), turn, colour, 4)


static func _dab(brush: SurfaceTool, at: Vector3, size: Vector2, turn: float, colour: Color, sides: int) -> void:
	var prev := Vector3.RIGHT.rotated(Vector3.UP, turn) * size.x
	for i in range(1, sides + 1):
		var a := TAU * i / sides
		var next := Vector3(cos(a) * size.x, 0, sin(a) * size.y).rotated(Vector3.UP, turn)
		brush.set_color(colour)
		brush.add_vertex(at)
		brush.set_color(colour.darkened(.16))
		brush.add_vertex(at + prev)
		brush.add_vertex(at + next)
		prev = next


## A thin ribbon lying flat at one end and rolling in on itself. Colour
## both faces so the hollow stays dark under its sunlit rim.
static func _curl(brush: SurfaceTool, at: Vector3, turn: float, r: float) -> void:
	var along := Vector3.RIGHT.rotated(Vector3.UP, turn)
	var side := Vector3.BACK.rotated(Vector3.UP, turn) * r * .5
	var prev := at - along * r * 1.56
	for i in 13:
		var a := i * .69
		var next := at + Vector3.UP * r + (along * sin(a) - Vector3.UP * cos(a)) * r * (1.0 - i * .058)
		var sun := Color("ffcf76").lerp(Color("ac572a"), .36 + .28 * cos(a))
		for face: float in [1., -1.]:
			var w := side * face
			brush.set_normal(w.cross(next - prev).normalized())
			brush.set_color(sun if face > 0 else sun.darkened(.31))
			brush.add_vertex(prev - w)
			brush.add_vertex(next - w)
			brush.add_vertex(prev + w)
			brush.add_vertex(prev + w)
			brush.add_vertex(next - w)
			brush.set_color(sun.lightened(.21))
			brush.add_vertex(next + w)
		prev = next
