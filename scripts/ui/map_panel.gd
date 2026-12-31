class_name MapPanel
extends ModalPanel
## One overhead photograph. Cards take the child to familiar places.
## The round, stitched badges are for looking first and walking by choice.

const VIEW := Vector2(880, 480)
static var VALLEY := Transform3D(Basis.IDENTITY, Vector3(0, 74, 40)).looking_at(Vector3(0, 0, -19)) # where the picture is taken from
## Where each place's card stands in the world (the region's own spot).
const PLACE_ICONS := {"home": "home", "garden": "seedling", "village": "village", "chapel": "chapel", "bellhaven": "chapel"}
const LANDMARKS := {"mill": "The Mill", "sheep": "The Sheepfold", "fish": "The Fishing Spot", "bridge": "The Bridge"}
const Ribbon := preload("res://scripts/world/guide_ribbon.gd")

var _badges := {}
var _selected := ""
var _bird: GuideBird
var _walk: Icon.IconButton
var _path: Trail
var _emblem: Icon.Glyph
var _camera: Camera3D
var _view: SubViewport
var _picture: TextureRect
var _pins: Control
var _taken: Array[Rect2] = [] # cards already placed, so neighbours don't cover each other
var _wide := false # showing the wider world rather than the valley
var _title: Label
var _toggle: Button
var _world: World
var _here := Vector3.ZERO # the child, or the door of the house the child is in


func show_map() -> void:
	painted_page(VIEW.x + 24, "desk")
	content.add_theme_constant_override("separation", 5)
	# Seen from above, the whole valley shows: no see-through hole round the child.
	CameraRig.set_see_through(false)
	closed.connect(func() -> void: CameraRig.set_see_through(true))
	_bird = get_tree().get_first_node_in_group("guide_bird") as GuideBird
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	content.add_child(top)
	_emblem = Icon.Glyph.new("map", 49)
	_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_emblem)
	_title = UiStyle.label(tr("The Valley"), "HeadingLabel")
	_title.add_theme_color_override("font_color", Color("174e40"))
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_title)
	_walk = UiStyle.story_button(tr("Show the way"), true, "bird") as Icon.IconButton
	_walk.name = "Guide"
	_walk.visible = false
	_walk.pressed.connect(_guide)
	top.add_child(_walk)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(space)
	# Once a place beyond the valley has opened, the map can show the whole land.
	if wider_world_open():
		_toggle = UiStyle.story_button(tr("The wider world"), false, "map")
		_toggle.pressed.connect(func() -> void: show_wide(not _wide))
		top.add_child(_toggle)
	var close_x := UiStyle.story_button("", false, "back")
	close_x.set_meta(&"spoken", tr("Close the map"))
	close_x.pressed.connect(close)
	top.add_child(close_x)
	AudioService.narrate(tr("Tap a sign to go there. Tap a circle to take a look."))

	var frame := Control.new()
	frame.custom_minimum_size = VIEW
	content.add_child(frame)
	_view = SubViewport.new()
	_view.size = Vector2i(VIEW)
	_view.world_3d = get_viewport().world_3d
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_view.msaa_3d = Viewport.MSAA_2X
	frame.add_child(_view)
	_camera = Camera3D.new()
	_camera.fov = 42.0
	_view.add_child(_camera)
	_camera.transform = VALLEY
	_camera.far = 600.0
	_camera.current = true
	if not Roads.place_open("city"):
		_camera.cull_mask &= ~Waysides.VISTA_LAYER
	var main := get_tree().get_first_node_in_group("main")
	var world: World = main.world if main else null
	_world = world
	if world and world.player:
		_here = world.outdoors(world.player.global_position)
	if world and world.environment:
		# Clearer air than at ground level, so the map isn't lost in haze.
		var env: Environment = world.environment.duplicate()
		env.fog_density = 0.0006
		_camera.environment = env

	_picture = TextureRect.new()
	_picture.texture = _view.get_texture()
	_picture.size = VIEW
	_picture.material = parchment()
	frame.add_child(_picture)
	_pins = Control.new()
	_pins.size = VIEW
	_pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_pins)
	_place_pins(world)
	if world and world.player and _toggle and Terrain.outside(_here.x, _here.z) > 8.0:
		show_wide(true)

	var garden := UiStyle.story_button(tr("My garden"), false, "sunflower")
	garden.name = "MyGarden"
	garden.pressed.connect(_travel.bind("my_garden"))
	var done := UiStyle.story_button(tr("Close the map"), false, "yes")
	done.pressed.connect(close)
	# A familiar round trip without needing to discover the wider-world tab.
	var actions := [garden]
	if Roads.place_open("farmlands"):
		var away := Terrain.outside(_here.x, _here.z) > 8.0
		var ride := UiStyle.story_button(tr("Home") if away else tr("Farm"), false, "home" if away else "cow")
		ride.name = "FarmTrip"
		ride.pressed.connect(_travel.bind("home" if away else "farmlands"))
		actions.append(ride)
		done.text = tr("Close")
	actions.append(done)
	var bottom := add_buttons(actions)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	# A scroll bar would cover the far side of this fixed-width map.
	for control: Control in [_walk, _toggle, close_x] + actions:
		if control:
			control.add_theme_font_size_override("font_size", mini(26, control.get_theme_font_size("font_size")))
	_title.add_theme_font_size_override("font_size", 32)


## True once any place in the wider world has opened (or been visited).
static func wider_world_open() -> bool:
	for entry: Dictionary in Content.get_world("regions").get("regions", []):
		if entry.get("world_map", false) and (World.is_open(entry) or Discovery.is_discovered(str(entry["id"]))):
			return true
	return false


## Switches between the valley and the whole land, seen from much higher.
func show_wide(wide: bool) -> void:
	_wide = wide
	_selected = ""
	_badges.clear()
	_walk.hide()
	_emblem.kind = "map"
	_emblem.queue_redraw()
	_title.text = tr("The Wider World") if wide else tr("The Valley")
	if _toggle:
		_toggle.text = tr("The valley") if wide else tr("The wider world")
	if wide:
		# Seen low from the south, like the concept's painted map: the land
		# runs back to a row of snowy peaks along the top.
		_camera.cull_mask |= Waysides.MAP_LAYER
		_camera.fov = 55.0
		_camera.position = Vector3(64, 180, 217)
		_camera.look_at(Vector3(64, 0, -135))
		_camera.far = 1200.0
		if _camera.environment:
			_camera.environment.fog_density = 0.00025
	else:
		_camera.cull_mask &= ~Waysides.MAP_LAYER
		_camera.fov = 42.0
		_camera.transform = VALLEY
		_camera.far = 600.0
		if _camera.environment:
			_camera.environment.fog_density = 0.0006
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	for c in _pins.get_children():
		_pins.remove_child(c)
		c.queue_free()
	_taken.clear()
	_place_pins(_world)


## Screen spot in the map picture for a world position (clamped inside it).
func map_point(world_pos: Vector3) -> Vector2:
	var p := _camera.unproject_position(world_pos)
	return p.clamp(Vector2(40, 30), VIEW - Vector2(40, 30))


func _place_pins(world: World) -> void:
	if _wide:
		_place_world_pins(world)
		return
	# Reserve room for the child, particularly between the two gardens.
	if world and world.player:
		_taken.append(Rect2(map_point(_here) - Vector2(24, 24), Vector2(48, 48)))
	_path = Trail.new()
	_path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins.add_child(_path)
	for id: String in LANDMARKS:
		var badge := Badge.new(id, tr(LANDMARKS[id]))
		badge.pressed.connect(_look.bind(id))
		_pins.add_child(badge)
		var point := map_point(GuideBird.landmark_point(id))
		badge.position = _beside_child(point, badge.size.x * .5) - badge.size * .5
		_taken.append(badge.get_rect())
		_badges[id] = badge
	for entry: Dictionary in Content.get_world("regions").get("regions", []):
		if not entry.get("on_map", false):
			continue
		var id := str(entry["id"])
		var o: Array = entry.get("origin", [0, 0, 0])
		var at := map_point(Vector3(float(o[0]), float(o[1]), float(o[2])))
		var pin: Control
		if not entry.get("reachable", true):
			pin = _card(PLACE_ICONS.get(id, "hand"), tr("%s (far away)") % tr(str(entry["name"])), false)
		elif Discovery.is_discovered(id):
			var b := UiStyle.story_button(tr(str(entry["name"])), false, PLACE_ICONS.get(id, "hand"))
			b.add_theme_font_size_override("font_size", mini(27, roundi(25 * UiStyle.text_scale())))
			b.pressed.connect(_travel.bind(id))
			pin = b
		else:
			pin = _card("", "?", false)
		_pins.add_child(pin)
		pin.reset_size()
		var want := at - Vector2(pin.size.x / 2.0, pin.size.y + 6)
		# Between the river and the cottage there is no room for a sign
		# above the roof. Keep it on the grass east of the bridge path.
		if id == "home":
			want = at + Vector2(84, -pin.size.y * .9)
		pin.position = _free_spot(want, pin.size)
		_taken.append(Rect2(pin.position, pin.size))
		if entry.get("reachable", true):
			_pins.add_child(_stake(at))
	if world and world.player:
		var you := YouAreHere.new()
		you.position = map_point(_here)
		_pins.add_child(you)

	if _bird and not _bird.active_landmark().is_empty():
		_look(_bird.active_landmark(), false)


func _travel(id: String) -> void:
	if _bird and not _bird.active_landmark().is_empty():
		_bird.hide_now()
	close()
	get_tree().call_group("main", "travel_to", id)


func _look(id: String, play := true) -> void:
	if _wide or not _badges.has(id):
		return
	_selected = id
	_title.text = tr(LANDMARKS[id])
	_emblem.kind = id
	_emblem.queue_redraw()
	for key: String in _badges:
		_badges[key].choose(key == id, play)
	var active := _bird != null and _bird.active_landmark() == id
	_walk.visible = active or (_bird != null and _bird.can_guide_to_landmark(id))
	_walk.kind = "back" if active else "bird"
	_walk.text = tr("Stop guiding") if active else tr("Show the way")
	_walk.queue_redraw()
	if play:
		AudioService.narrate(_title.text, true)
	_path.clear()
	if not _world or not _world.player:
		return
	var from := _here
	# A place beyond the valley is outside this picture.
	if Terrain.outside(from.x, from.z) > 8.0:
		return
	var to := GuideBird.landmark_point(id)
	var line := Ribbon.walking_route(_world, _world.walking_map(from), from, to, GuideBird.LANDMARK_REACH)
	var points := PackedVector2Array()
	for step in line:
		points.append(map_point(step))
	_path.trace(points, id == "sheep")


func _guide() -> void:
	if not _bird or not _walk.visible or is_queued_for_deletion():
		return
	var cancel := _bird.active_landmark() == _selected
	close()
	if cancel:
		_bird.hide_now()
	elif not _bird.guide_to_landmark(_selected):
		get_tree().call_group("main", "show_caption", tr("Let’s try from outside."))


## The wider world: a card for the valley and for each place beyond it that
## has opened (or been visited): a button that travels there. A place whose
## road is about to open (it is on the calendar) waits there faintly; the
## rest of the land simply looks like hills until its own time comes.
func _place_world_pins(world: World) -> void:
	var home := _tag("home", tr("The Valley"))
	home.pressed.connect(_travel.bind("home"))
	_add_pin(home, map_point(Vector3(0, 0, -14)))
	for entry: Dictionary in Content.get_world("regions").get("regions", []):
		if not entry.get("world_map", false):
			continue
		var id := str(entry["id"])
		var at := map_point(Terrain.site_center(str(entry["site"])))
		var icon := str(entry.get("icon", "hand"))
		var pin: Control
		if World.is_open(entry) or Discovery.is_discovered(id):
			var b := _tag(icon, tr(str(entry["name"])))
			b.pressed.connect(_travel.bind(id))
			pin = b
		elif not Almanac.opens_soon(entry):
			continue
		else:
			var later := _tag(icon, tr(str(entry["name"])))
			later.disabled = true
			later.tooltip_text = tr("%s (not yet)") % tr(str(entry["name"]))
			later.modulate = Color(1, 1, 1, 0.7)
			pin = later
		_add_pin(pin, at)
	if world and world.player:
		var you := YouAreHere.new()
		you.position = map_point(_here)
		_pins.add_child(you)


## A small painted label on the wider-world map, like the mockup's: a
## picture and the place's name, tappable to travel there.
func _tag(icon_kind: String, text: String) -> Button:
	var b := Icon.IconButton.new(icon_kind, text)
	b.add_theme_font_size_override("font_size", get_theme_font_size("font_size", "SmallLabel"))
	b.add_theme_constant_override("h_separation", 6)
	b.custom_minimum_size = Vector2(0, 44)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := UiStyle.card(Color("fbf3dc") if state != "hover" else Color("fff8e6"), 8)
		box.content_margin_left = 8
		box.content_margin_right = 10
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		box.shadow_size = 4
		box.set_border_width_all(2)
		if state == "focus":
			box.draw_center = false
		b.add_theme_stylebox_override(state, box)
	return b


func _add_pin(pin: Control, at: Vector2) -> void:
	_pins.add_child(pin)
	pin.reset_size()
	pin.position = _free_spot(at - Vector2(pin.size.x / 2.0, pin.size.y + 6), pin.size)
	_taken.append(Rect2(pin.position, pin.size))
	_pins.add_child(_stake(at))


## A badge stays at its own place, or just far enough aside to show the child
## as well. Only sideways: up or down it could end up across the river.
func _beside_child(at: Vector2, radius: float) -> Vector2:
	if not _world or not _world.player:
		return at
	var off := at - map_point(_here)
	var room := radius + 28.0
	if off.length() >= room:
		return at
	var aside := sqrt(room * room - off.y * off.y) - absf(off.x)
	return at + Vector2(aside if off.x >= 0.0 else -aside, 0)


## Nudges a card off any card already placed (places close together, like
## home and the garden, get their cards side by side). With large text the
## cards are big, so it tries further spots too, and if none is fully clear
## takes the one that overlaps least.
func _free_spot(want: Vector2, card: Vector2) -> Vector2:
	# Nearest first: a little aside, then above or below, then further off.
	var shifts: Array[Vector2] = [Vector2.ZERO, Vector2(-card.x * 0.6, 0), Vector2(card.x * 0.6, 0),
		Vector2(0, -(card.y + 6)), Vector2(0, card.y + 18),
		Vector2(-card.x * 0.6, -card.y - 6), Vector2(card.x * 0.6, -card.y - 6), Vector2(-card.x * 0.6, card.y + 18), Vector2(card.x * 0.6, card.y + 18)]
	for k: float in [1.1, 1.6]:
		shifts.append_array([Vector2(-card.x * k, 0), Vector2(card.x * k, 0)])
	shifts.append_array([Vector2(0, -(card.y + 6) * 2.0), Vector2(0, (card.y + 18) * 2.0)])
	var best := want
	var best_overlap := INF
	for shift: Vector2 in shifts:
		var spot: Vector2 = (want + shift).clamp(Vector2(4, 4), VIEW - card - Vector2(4, 4))
		var r := Rect2(spot, card)
		var overlap := 0.0
		for t in _taken:
			overlap += t.grow(4).intersection(r).get_area()
		if overlap == 0.0:
			return spot
		if overlap < best_overlap:
			best_overlap = overlap
			best = spot
	return best


## A little stake under a card, pointing at the exact spot.
func _stake(at: Vector2) -> Control:
	var s := Stake.new()
	s.position = at
	return s


func _card(icon_kind: String, text: String, _active: bool) -> Control:
	var panel := PanelContainer.new()
	var box := UiStyle.card(Color("fbf3dc"), 10)
	box.set_content_margin_all(6)
	box.content_margin_left = 10
	box.content_margin_right = 12
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	if not icon_kind.is_empty():
		row.add_child(Icon.Glyph.new(icon_kind, 26))
	var l := UiStyle.label(text, "SmallLabel")
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(l)
	return panel


static var _paper: ShaderMaterial


## The painted map: warmer, a touch richer, darkened and burnt at the edges
## like old parchment. Made once: a new shader is a new program to wait for.
static func parchment() -> ShaderMaterial:
	if _paper:
		return _paper
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(g), c, 1.25);
	c = pow(c, vec3(1.12));
	c *= vec3(1.05, 1.0, 0.88);
	float paper = noise(UV * vec2(90.0, 52.0)) * 0.03 + noise(UV * vec2(12.0, 7.0)) * 0.04;
	c = mix(c, vec3(0.93, 0.86, 0.68), 0.04 + paper);
	vec2 d = abs(UV - 0.5) * 2.0;
	float edge = max(d.x, d.y) + (noise(UV * 26.0) - 0.5) * 0.06;
	c = mix(c, vec3(0.55, 0.38, 0.22), smoothstep(0.86, 1.0, edge) * 0.65);
	COLOR = vec4(c, 1.0 - smoothstep(0.985, 1.0, edge));
}
"""
	_paper = ShaderMaterial.new()
	_paper.shader = sh
	return _paper


## A speck of it, to have its program ready (Rehearsal, DrawAhead).
static func sample() -> ColorRect:
	var speck := ColorRect.new()
	speck.size = Vector2.ONE
	speck.material = parchment()
	speck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return speck


## A short one-shot response, with the same clear resting picture in
## reduced motion. A selected badge stays gold after the movement finishes.
class Badge:
	extends Button
	var kind: String
	var selected := false
	var phase := 1.0

	func _init(id: String, label: String) -> void:
		kind = id
		name = "Look_" + id
		tooltip_text = label
		set_meta(&"spoken", label)
		custom_minimum_size = Vector2(82, 82)
		size = custom_minimum_size
		for state in ["normal", "pressed", "hover", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		set_process(false)

	func choose(on: bool, play: bool) -> void:
		selected = on
		phase = 0.0 if on and play and not Settings.get_value("reduced_motion") else 1.0
		set_process(phase < 1.0)
		queue_redraw()

	func _process(delta: float) -> void:
		phase = minf(1.0, phase + delta / .8)
		queue_redraw()
		if phase >= 1.0:
			set_process(false)

	func _draw() -> void:
		var c := size * .5
		var bob := sin(phase * PI)
		var rim := 36.0 if selected else 32.0
		if selected or has_focus():
			draw_circle(c, rim + 6, Color("ffdc6b"), true, -1, true)
		draw_circle(c + Vector2(1, 3), rim + 2, Color("4327198c"), true, -1, true)
		draw_circle(c, rim + 1, Color("744120"), true, -1, true)
		draw_circle(c, rim, Color("b65523") if selected else Color("11564e"), true, -1, true)
		Icon.dashes(self, c, rim - 3.5, 24, .64, [Color("ffdd98")], 1.5)
		draw_circle(c, rim - 7, Color("ffe7a6") if selected else Color("fff6d8"), true, -1, true)
		var tilt := 0.0
		if kind == "fish":
			if bob > .05:
				draw_arc(c + Vector2(0, 8), 12 + 12 * bob, .18, PI - .18, 18, Color("43a9b3"), 3, true)
				for side: int in [-1, 1]:
					draw_circle(c + Vector2(21 * side, -bob * 13), 3.5 * bob, Color("419abe"))
			tilt = sin(phase * TAU) * .54
			c.y -= bob * 33
		elif kind == "bridge":
			c.y -= bob * 5
			if bob > .05:
				for i in 2:
					draw_line(c + Vector2(-14, 16 + i * 5), c + Vector2(14, 16 + i * 5), Color("46aabe"), 2.5)
		else:
			tilt = sin(phase * TAU) * .18
			c.y -= bob * 8
		var edge := (55.0 if selected else 48.0) + bob * 4
		draw_set_transform(c, tilt)
		Icon.draw(self, kind, Rect2(-Vector2.ONE * edge * .5, Vector2.ONE * edge))


## Dots or cloven hoofprints, laid once behind the tappable cards.
class Trail:
	extends Control
	var prints: Array[Transform2D] = []
	var sheep := false

	func clear() -> void:
		prints.clear()
		queue_redraw()

	func trace(points: PackedVector2Array, hooves: bool) -> void:
		sheep = hooves
		var gap := 23.0
		for i in range(1, points.size()):
			var a := points[i - 1]
			var step := points[i] - a
			var length := step.length()
			while gap < length:
				var side := 3.0 if prints.size() % 2 == 0 else -3.0
				var pos := a + step.normalized() * gap + step.orthogonal().normalized() * side
				prints.append(Transform2D(step.angle() + PI * .5, pos))
				gap += 18 if sheep else 14
			gap -= length
		queue_redraw()

	func _draw() -> void:
		for stamp in prints:
			draw_set_transform_matrix(stamp)
			if sheep:
				draw_circle(Vector2.ZERO, 7, Color("ffd77b"))
				for side: int in [-1, 1]:
					var x := 2.6 * side
					draw_line(Vector2(x, 2.5), Vector2(x * .63, -2.8), Color("66381f"), 3.7, true)
					draw_circle(Vector2(x, 2.5), 1.9, Color("66381f"))
			else:
				draw_circle(Vector2.ZERO, 4.8, Color("7e3b1d"), true, -1, true)
				draw_circle(Vector2.ZERO, 3.4, Color("ffe176"), true, -1, true)


class Stake:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_line(Vector2(0, -8), Vector2(0, 0), Color("8a5a3a"), 3.0)
		draw_circle(Vector2.ZERO, 4.0, Color("c9483c"))


## The child's marker: their face in a ring that gently pulses.
class YouAreHere:
	extends Control
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(not Settings.get_value("reduced_motion"))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 0.0 if Settings.get_value("reduced_motion") else (sin(_t * 3.0) * 0.5 + 0.5)
		draw_circle(Vector2.ZERO, 24 + pulse * 6, Color(1.0, 0.93, 0.6, 0.35))
		draw_circle(Vector2.ZERO, 20, Color("fbf3dc"))
		draw_arc(Vector2.ZERO, 20, 0, TAU, 24, Color("c9483c"), 3.0)
		Icon.draw(self, "child", Rect2(Vector2(-16, -16), Vector2(32, 32)))
