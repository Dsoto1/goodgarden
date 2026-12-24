extends Node3D
## The cottage flower garden. Permanent woodwork, stones and border flowers
## share one mesh. Changing the child's colours only replaces the trim.

const Profile := preload("res://scripts/child_profile.gd")
const THEME := "garden.sign_design"
# The bluebird badge sits on the outer flower post. Keep the plaque
# outside the planting area and the lane back to the door.
const SIGN := Vector3(4.21, 0, SeedGarden.FRONT + .16)
const BOARD := Vector3(0, .82, 0)
const DESIGNS := {
	"sunflower": ["Sunflowers", "cloth_green", "flower_yellow"],
	"bird": ["Bluebirds", "cloth_blue", "flower_blue"],
	"butterfly": ["Butterflies", "cloth_purple", "flower_pink"],
	"strawberry": ["Strawberries", "cloth_red", "flower_white"],
}

var title := Label3D.new()
var crest := Sprite3D.new()
var paint := Node3D.new()
var sign: Interactable
const Cloth := preload("res://scripts/world/market_cloth.gd")
const BANNERS := {
	"grew_": [-1., SeedGarden.BACK, Color("25805e"), Cloth.LEAF],
	"gift_": [1., SeedGarden.BACK, Color("be4442"), Cloth.HEART],
	"pet_": [-1., SeedGarden.FRONT, Color("377092"), Cloth.STAR],
	"parade_": [1., SeedGarden.FRONT, Color("865098"), Cloth.STAR]
}
const Pinwheel := preload("res://scripts/world/garden_pinwheel.gd")
var pinwheel := Pinwheel.new()
var _hung := {}
var _flags := Node3D.new()


## Build the approaches before the navigation bake. Leave an open cross
## between the four pairs and enough space behind the last pair to turn.
static func prepare(home: Region) -> void:
	home.add_clearing(Vector3(SeedGarden.PATCH.x, 0, 9.97), Vector2(9.36, 5.36))
	home.add_anchor("my_garden", Vector3(SeedGarden.PATCH.x, 0, 12.13), 0.0)
	home.add_place_zone("my_garden", Vector3(SeedGarden.PATCH.x, 1, SeedGarden.PATCH.y), Vector3(9.1, 3, 5.85))
	home.add_camera_zone(Vector3(SeedGarden.PATCH.x, 1, SeedGarden.PATCH.y), Vector3(9.3, 3, 6.1),
		{"pitch": 33.0, "height": 1.28, "distance": 9.15, "fov": 55.0, "yaw": 0.0})
	for side: float in [-1.0, 1.0]:
		for row: float in [SeedGarden.BACK, SeedGarden.FRONT]:
			MeshKit.solid(home, Vector3(2.84, 0.66, 0.96), Vector3(SeedGarden.PATCH.x + 2.205 * side, 0.33, row))
	MeshKit.solid(home, Vector3(.2, .9, .2), Pinwheel.PLACE + Vector3.UP * .45)
	home.path([Vector3(0, 0, 5.0), Vector3(SeedGarden.PATCH.x, 0, 7.6), Vector3(SeedGarden.PATCH.x, 0, SeedGarden.PATCH.y), Vector3(SeedGarden.PATCH.x, 0, 12.4)], 1.1)


static func garden_name() -> String:
	var child := Profile.nickname()
	return TranslationServer.translate("My garden") if child.is_empty() else TranslationServer.translate("%s’s Garden") % child


func build() -> void:
	var frame := Node3D.new()
	add_child(frame)
	for site: Vector2 in SeedGarden.PLOTS:
		_planter(frame, Vector3(site.x, 0, site.y))
	_edges(frame)
	_signboard(frame)
	Pinwheel.plant(frame)
	StaticBatch.bake_accessories(frame, true)
	title.font = UiStyle.font()
	title.font_size = 96
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.outline_size = 0
	title.modulate = UiStyle.INK
	title.position = SIGN + BOARD + Vector3(.166, 0, .145)
	title.rotation.x = -.12
	title.visibility_range_end = 19.0
	add_child(title)
	crest.position = SIGN + BOARD + Vector3(-.94, .025, .178)
	crest.region_enabled = true
	crest.visibility_range_end = 19.0
	add_child(crest)
	add_child(paint)
	add_child(pinwheel)
	add_child(_flags)
	for entry: Dictionary in Journal.entries():
		_remember(entry)
		if _hung.size() == BANNERS.size():
			break
	_hang_flags()
	Journal.entry_added.connect(_new_page)
	sign = Interactable.create(self, SIGN, "Decorate my garden", _decorate, 0.34, 1.9)
	sign.icon = "paint"
	sign.reach = 1.85
	sign.round_thing(SIGN + BOARD, Vector2(2.23, .6), false)
	sign.tap_box(SIGN + BOARD, Vector3(2.24, .74, .34))
	sign.tap_box(crest.position, Vector3(0.64, 0.64, 0.22))
	WorldState.fact_changed.connect(_changed)
	_rename()
	_repaint()


# Label3D and Sprite3D bypass the wood's see-through shader. Clear their
# ink too when the camera opens a hole through the board to see the child.
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var rig := camera.get_parent() as CameraRig if camera else null
	var clear := false
	if rig and CameraRig.see_through_on and camera.global_position.distance_squared_to(title.global_position) < 400.0:
		clear = _through_board(to_local(camera.global_position), to_local(rig.see_through_target))
	if title.visible == clear:
		title.visible = not clear
		crest.visible = not clear


static func _through_board(eye: Vector3, target: Vector3) -> bool:
	var ray := target - eye
	if absf(ray.z) < .001:
		return false
	var t := (SIGN.z - eye.z) / ray.z
	if t < .05 or t > .90:
		return false
	var hit := eye + t * ray - SIGN
	var gap := Vector2(maxf(0.,absf(hit.x)-1.1), hit.y-BOARD.y)
	return gap.length() < .27 + .94*t


## The original four flower posts double as flagpoles. No navigation
## surface, interaction, extra save state or processing between events.
func _remember(entry: Dictionary) -> bool:
	var ref := str(entry.get("ref", ""))
	for prefix: String in BANNERS:
		if not _hung.has(prefix) and ref.begins_with(prefix):
			_hung[prefix] = true
			return true
	return false


func _new_page(entry: Dictionary) -> void:
	if _remember(entry):
		_hang_flags()


func _hang_flags() -> void:
	for old in _flags.get_children():
		old.free()
	for prefix: String in _hung:
		var item: Array = BANNERS[prefix]
		var p := Vector3(SeedGarden.PATCH.x + 3.94 * item[0], 1.22, item[1])
		MeshKit.cylinder(_flags, .035, .042, .72, p, "wood_dark", 7)
		MeshKit.sphere(_flags, .077, p + Vector3.UP * .38, "gold", Vector3.ONE, 7, 4)
		MeshKit.box(_flags, Vector3(.39,.045,.055), p + Vector3(0,.273,.035), "wood_light")
		preload("res://scripts/world/window_paint.gd").new().pennant(_flags, p + Vector3(0,.1,.065), item[2], item[3])
	StaticBatch.bake_accessories(_flags)


func _changed(key: String, _value: Variant) -> void:
	if key == "player.name":
		_rename()
	elif key == THEME:
		_repaint()


func _rename() -> void:
	title.text = garden_name()
	var width := title.font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_CENTER, -1, title.font_size).x
	title.pixel_size = minf(0.00305, 1.50 / maxf(width, 1.0))


func _design() -> String:
	var choice: Variant = WorldState.get_fact(THEME, "")
	return choice if choice is String and DESIGNS.has(choice) else "sunflower"


func _decorate() -> void:
	var card := ModalPanel.new()
	get_tree().call_group("main", "add_overlay", card)
	card.painted_page(816, "desk")
	card.heading(garden_name(), "paint")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	card.content.add_child(grid)
	for key: String in DESIGNS:
		var words := tr(DESIGNS[key][0])
		var tile := Icon.Tile.new(key, words)
		tile.name = key
		tile.set_meta(&"spoken", words)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(240, 160)
		tile.pressed.connect(func() -> void:
			WorldState.set_fact(THEME, key)
			card.close()
			AudioService.play("pet"))
		grid.add_child(tile)
		if key == _design():
			tile.grab_focus.call_deferred()
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(card.close)
	card.add_buttons([back], 0)
	AudioService.narrate(tr("Choose a picture for your sign and colours for your garden."))


func _repaint() -> void:
	for child in paint.get_children():
		child.free()
	var choice := _design()
	var picture := Icon.stamp(choice) as AtlasTexture
	crest.texture = picture.atlas
	crest.region_rect = picture.region
	crest.pixel_size = 0.425 / picture.region.size.x
	var trim: String = DESIGNS[choice][1]
	var flower: String = DESIGNS[choice][2]
	var badge := SIGN + BOARD + Vector3(-.94,.025,.09)
	MeshKit.cylinder(paint, .30, .30, .09, badge, trim, 18).rotation.x = PI/2
	MeshKit.box(paint, Vector3(2.04,.039,.13), SIGN + BOARD + Vector3(.015,-.204,.017), trim)
	for side: float in [-1.0, 1.0]:
		for z: float in [SeedGarden.BACK, SeedGarden.FRONT]:
			var p := Vector3(SeedGarden.PATCH.x + 3.94 * side, 0, z)
			MeshKit.box(paint, Vector3(0.23, 0.13, 0.23), p + Vector3.UP * 0.76, trim)
			MeshKit.sphere(paint, 0.098, p + Vector3.UP * 0.86, "gold")
			for i in 4:
				_flower(paint, p + Vector3(-side * 0.035, 0.34 + (i % 2) * 0.16, (i - 1.5) * 0.34), flower, i)
	for i in 3:
		_flower(paint, SIGN + Vector3(.81+.16*sin(i*2.),.19+.115*i,.13), flower,i)
	for site: Vector2 in SeedGarden.PLOTS:
		var center := Vector3(site.x, 0, site.y)
		for side: float in [-1.0, 1.0]:
			MeshKit.box(paint, Vector3(1.48, 0.075, 0.04), center + Vector3(0, 0.166, side * 0.642), trim)
	StaticBatch.bake_accessories(paint)
	pinwheel.paint(trim)


func _signboard(at: Node3D) -> void:
	var centre := SIGN + BOARD
	# Short stake, honey-coloured plank, brass pegs and a painted rim.
	MeshKit.box(at, Vector3(.14,.84,.14), SIGN + Vector3(.81,.42,-.065), "wood_dark")
	MeshKit.box(at, Vector3(2.11,.49,.106), centre, "wood_dark")
	MeshKit.box(at, Vector3(2.04,.41,.034), centre + Vector3(0,.008,.058), "wood_light")
	MeshKit.box(at, Vector3(1.7,.35,.036), centre + Vector3(.14,0,.067), "cloth_tan")
	MeshKit.cylinder(at,.251,.251,.036,centre + Vector3(-.94,.025,.154),"cloth_cream",18).rotation.x = PI/2
	for y: float in [-.145,.145]:
		MeshKit.sphere(at,.029,centre+Vector3(.979,y,.087),"gold",Vector3.ONE,6,3)
	for i in 3:
		_leaf(at,SIGN+Vector3(.85+.08*sin(i*3.),.11+i*.16,0),i)


func _planter(at: Node3D, p: Vector3) -> void:
	MeshKit.box(at, Vector3(1.52, 0.15, 1.27), p + Vector3.UP * 0.075, "wood_dark")
	for sign_x: float in [-1.0, 1.0]:
		MeshKit.box(at, Vector3(0.10, 0.24, 1.32), p + Vector3.RIGHT * 0.734 * sign_x + Vector3.UP * 0.12, "wood")
		MeshKit.box(at, Vector3(1.49, 0.14, 0.09), p + Vector3(0, 0.135, 0.59 * sign_x), "wood")
		MeshKit.box(at, Vector3(1.49, 0.05, 0.12), p + Vector3(0, 0.23, 0.59 * sign_x), "wood_light")
		for dz: float in [-0.59, 0.59]:
			var peg := p + Vector3(0.728 * sign_x, 0, dz)
			MeshKit.box(at, Vector3(0.16, 0.32, 0.16), peg + Vector3.UP * 0.16, "wood_dark")
			MeshKit.cylinder(at, 0.065, 0.09, 0.05, peg + Vector3.UP * 0.342, "wood_light", 6)


func _edges(at: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		for row: float in [SeedGarden.BACK, SeedGarden.FRONT]:
			var p := Vector3(SeedGarden.PATCH.x + 3.94 * side, 0, row)
			MeshKit.box(at, Vector3(0.17, 0.71, 0.17), p + Vector3.UP * 0.355, "wood")
			for dx: float in [-0.54, -0.27, 0.27, 0.54]:
				var base := p + Vector3.BACK * dx
				MeshKit.box(at, Vector3(0.11, 0.52, 0.17), base + Vector3.UP * 0.26, "cloth_cream")
				MeshKit.cone(at, 0.119, 0.14, base + Vector3.UP * 0.58, "cloth_cream", 4).rotation.y = PI / 4
			for i in 7:
				_leaf(at, p + Vector3(0.06 * side, 0.12, i * 0.19 - 0.57), i)
	for i in 6:
		var stone := Vector3(SeedGarden.PATCH.x + 0.084 * cos(i * PI), 0.014, 7.73 + i * 0.83)
		MeshKit.cylinder(at, 0.41, 0.44, 0.058, stone, "stone_dark", 7).scale.z = 0.76
		MeshKit.cylinder(at, 0.36, 0.38, 0.026, stone + Vector3.UP * 0.031, "stone", 7).scale.z = 0.76


func _leaf(at: Node3D, p: Vector3, i: int) -> void:
	MeshKit.sphere(at, 0.17, p, "leaf" if i % 2 else "leaf_light", Vector3(1.28, 0.82, 1.0), 6, 3).rotation.z = i * 2.1


func _flower(at: Node3D, p: Vector3, tint: String, i: int) -> void:
	for j in 5:
		var a := j * TAU / 5 + i
		MeshKit.sphere(at, 0.071, p + Vector3(cos(a), sin(a), -sin(a) * 0.5) * 0.072, tint, Vector3(1, 0.85, 0.61), 6, 3)
	MeshKit.sphere(at, 0.054, p + Vector3(0, 0.03, 0.045), "gold", Vector3.ONE, 6, 3)
