extends ModalPanel
## A room's own optional game. Only the open desk exists. No mark, timer
## or lesson credit. Mount everything in one co-ordinate system on the paper.
##
## It ends where it began: the finished thing goes into the room (and, for
## sewing and flour, out into the valley). The scrapbook keeps a page quietly
## and is one small button. `turn` makes the same game new: 0 is the first
## and gentlest, 1 and 2 ask for a little counting, order or memory. Bigger
## children start at 1, a room played before starts one further on, and
## "Another one" goes one further still.
const Pages := preload("res://scripts/ui/visit_pages.gd")
const Story := preload("res://scripts/ui/storybook.gd")
const Art := preload("res://scripts/activity/literacy_art.gd")
const Guide := preload("res://scripts/ui/gesture_guide.gd")
const INK := Color("164d47")
const HONEY := Color("d09443")
const PAPER := Color("fff6df")
const Needlework := preload("res://scripts/ui/needlework.gd")
const THREAD := Needlework.THREAD
const PATH := [Vector2(284,453), Vector2(430,332), Vector2(578,455), Vector2(720,346), Vector2(864,447), Vector2(1004,308)]
var number: int
var mode: String
var spec: Array
var pieces: Array
var targets: Array
var buttons: Array[Button] = []
var picked := []
var design := []
var finished := false
var field := Control.new()
var _heading: Label
var _words: Label
var _done: Button
var _origin: Callable
var _turns := 0.
var _angle := 0.
var _held := false
var _seen := -1
var _first := -1
var _second := -1
var _reset: Timer
var _page: Dictionary
var _showing := false
var _prayer := ""
var turn := 0
var brush := 0 # the thread in the needle
var counts := [] # how many of each thing the list asks for
var _goal := 3
var _stops: Array[Vector2] = []
var _step := 1 # the trail counts on by this
var _undo: Button
var _back: Button
var _spools: Array[Button] = []
var _undos := []
var _at := Vector3.INF
var _room: Node


## One coloured part of the thing on the table, touched in its own shape.
class Part extends Button:
	var shapes: Array[PackedVector2Array] = []

	func _has_point(at: Vector2) -> bool:
		return shapes.any(func(s: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, s))


## `at` is where the thing stands in the world, for a last sparkle.
static func start(room: Node, n: int, complete: Callable, at := Vector3.INF) -> void:
	if not GameState.is_exploring():
		return
	var panel := new()
	panel._room = room
	panel._at = at
	room.get_tree().call_group("main", "add_overlay", panel)
	if panel.is_inside_tree():
		panel.begin(n, complete)
	else:
		panel.free()


func begin(n: int, complete: Callable) -> void:
	number = n
	if n <= 52:
		Guide.learned("work_table")
	spec = Pages.ROOMS[n]
	mode = spec[0]
	_origin = complete
	open_surface()
	var desk := Story.Board.new()
	desk.texture = Story.art("desk")
	desk.mount(self)
	desk.add_child(field)
	field.size = Vector2(1280,720)
	var fit := func() -> void: field.scale = desk.size / field.size
	desk.resized.connect(fit)
	fit.call()
	field.draw.connect(_paint)
	_heading = _label(tr(spec[2]), Rect2(190,69,900,66), 43, INK)
	_words = _label("", Rect2(180,144,920,61), 34, Color("84401e"))
	_back = UiStyle.story_button(tr("Back"), false, "back")
	_back.pressed.connect(close)
	_place(_back, Rect2(184,563,204,74))
	_done = UiStyle.story_button(tr("All done"), true, "yes")
	_done.pressed.connect(_finish)
	_place(_done, Rect2(831,563,267,74))
	_undo = UiStyle.story_button(tr("Undo"), false, "restart")
	_undo.pressed.connect(_step_back)
	_place(_undo, Rect2(520,563,204,74))
	turn = 1 if Settings.get_value("work_level") == "older" else 0
	if not Journal.find_entry("found", Pages.REF + str(n)).is_empty():
		turn = mini(2, turn + 1)
	_reset = Timer.new()
	_reset.one_shot = true
	_reset.wait_time = 1.25
	_reset.timeout.connect(_hide_pair)
	add_child(_reset)
	_setup()


func _place(c: Control, area: Rect2) -> void:
	field.add_child(c)
	c.position = area.position
	c.size = area.size


func _label(words: String, area: Rect2, points: int, ink: Color) -> Label:
	var label := UiStyle.label(words)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", ink)
	_place(label, area)
	label.size = area.size
	_caption(label, words, points)
	return label


func _caption(label: Label, words: String, points := 34) -> void:
	var size_pt := mini(48, roundi(points * UiStyle.text_scale()))
	while size_pt > 21 and UiStyle.font().get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size_pt).x > 884:
		size_pt -= 1
	label.add_theme_font_size_override("font_size",size_pt)
	label.text = words
	label.size.x = 920
	label.position.x = 180


func _setup() -> void:
	_showing = false
	finished = false
	_back.show()
	_done.hide()
	_undo.hide()
	targets = Array(str(spec[4]).split(" "))
	counts = [1, 1, 1]
	_goal = 3
	_step = 1
	_stops.clear()
	var hint := ""
	match mode:
		"basket":
			hint = tr("Find the three pictures on the little list.") if turn == 0 else tr("The number tells you how many.")
			var others := Array(str(spec[5]).split(" "))
			pieces = targets + others
			if turn > 0:
				counts = [[1,2,2],[2,3,4]][turn-1]
				counts.shuffle()
				_goal = [5,9][turn-1]
				pieces = []
				for i in 3:
					for k in counts[i]:
						pieces.append(targets[i])
				# One too many of something, so the list has to be read.
				pieces.append(targets[randi() % 3])
				pieces.append(others[0])
				pieces.append(others[1])
			pieces.shuffle()
			_grid(579,232,[169,127,127][turn],[151,151,101][turn],[3,4,4][turn])
		"pairs":
			hint = tr("Turn over two. Can you find a pair?")
			var more := []
			for n: int in Pages.ROOMS:
				if Pages.ROOMS[n][0] == "pairs":
					for thing: String in str(Pages.ROOMS[n][4]).split(" "):
						if thing not in targets and thing not in more:
							more.append(thing)
			more.shuffle()
			targets += more.slice(0, [0,1,3][turn])
			pieces = targets + targets
			pieces.shuffle()
			_goal = pieces.size()
			_grid(266,222,[251,188,188][turn],[157,157,105][turn],[3,4,4][turn])
		"peek":
			_goal = 3 + turn
			hint = tr("Who’s peeking out? Tap to see!") if targets[0] in ["chick","bee","bunny","sheep"] else tr("Look for three little glimmers.")
			if turn > 0:
				hint = tr("%d are hiding. How many more?") % _goal
				if number == 10:
					_caption(_heading, tr("Find all the chicks"), 43)
			pieces = []
			for i in [6,8,12][turn]:
				pieces.append(targets[0] if i < _goal else "")
			pieces.shuffle()
			_grid(247,224,[264,198,198][turn],[157,157,105][turn],[3,4,4][turn])
		"sew":
			hint = tr("Choose a color, then tap a part.")
			var kept: Array = Journal.find_entry("found", Pages.REF + str(number)).get("details", {}).get("design", [])
			design = kept.map(func(c: Variant) -> int: return int(c)) if kept.size() == 6 else [-1,-1,-1,-1,-1,-1]
			_undos.clear()
			_sewing_table()
			_done.visible = -1 not in design
		"trail":
			hint = tr("Follow the golden lights. Tap or slide.")
			_goal = 6 if turn == 0 else 8
			if turn > 0:
				_step = 1 if turn == 1 else [2,5,10][number % 3]
				hint = {1: tr("Find 1, then 2, then 3!"), 2: tr("Count by twos: 2, 4, 6!"), 5: tr("Count by fives: 5, 10, 15!"), 10: tr("Count by tens: 10, 20, 30!")}[_step]
				for i in 8:
					_stops.append(Vector2(308+(i%4)*221+randf_range(-26,26), 305+(i/4)*152+randf_range(-15,15)))
				_stops.shuffle()
				for p in _stops:
					_piece(Rect2(p-Vector2(62,62), Vector2(124,124)))
			for p: Vector2 in PATH if turn == 0 else []:
				var center := p
				if number == 37:
					center.y = 460 if buttons.size() in [1,4] else 298
				elif number % 2 == 0:
					center.y = 775 - p.y
				_piece(Rect2(center-Vector2(60,60), Vector2(120,120)))
		"mill":
			hint = tr("Turn the wheel with your finger, or tap it.")
			_piece(Rect2(304,207,346,346))
		"bells":
			hint = tr("Ring the bell that matches the picture.") if turn < 2 else tr("Look well! The song hides after your first bell.")
			pieces = targets.duplicate()
			pieces.shuffle()
			if turn == 1:
				hint = tr("Ring the whole song, one bell at a time.")
			if turn > 0:
				# Never the same bell twice running, so each ring moves on.
				while targets.size() < 6 - turn:
					targets.append(pieces.filter(func(t: String) -> bool: return t != targets.back()).pick_random())
			_goal = targets.size()
			for i in 3:
				_piece(Rect2(256+i*263,324,236,212))
		"quiet":
			hint = tr("Choose someone to pray for.")
			for i in 3:
				_piece(Rect2(559+i*173,293,152,166))
	_caption(_words, hint)
	AudioService.narrate(_heading.text + ". " + hint)
	field.queue_redraw()
	_focus_button.call_deferred(buttons[0])
	Guide.offer(field,"room_" + mode, _example)


func _grid(x: float, y: float, w: float, h: float, columns: int) -> void:
	for i in pieces.size():
		_piece(Rect2(x + (i%columns)*w, y + (i/columns)*h, w-12, h-10))


const CLOTH := Rect2(438,214,640,328)


## The thing itself lies on the table, large, and six threads beside it.
func _sewing_table() -> void:
	var to := Needlework.fit(number, CLOTH.grow(-22))
	var parts: Dictionary = Needlework.pattern(number)
	var order := range(6)
	order.sort_custom(func(a: int, b: int) -> bool: return parts.layer[a] < parts.layer[b])
	buttons.resize(6)
	for i: int in order:
		var b := Part.new()
		b.name = "Piece%d" % i
		b.flat = true
		b.tooltip_text = tr("Tap to sew this part")
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var box := Rect2()
		for shape: PackedVector2Array in parts.parts[i]:
			b.shapes.append(to * shape)
			for p: Vector2 in b.shapes.back():
				box = Rect2(p, Vector2.ZERO) if not box.has_area() and box.position == Vector2.ZERO else box.expand(p)
		for k in b.shapes.size():
			b.shapes[k] = Transform2D(0, -box.position) * b.shapes[k]
		b.pressed.connect(choose.bind(i))
		b.focus_entered.connect(field.queue_redraw)
		b.focus_exited.connect(field.queue_redraw)
		buttons[i] = b
		_place(b, box)
	for i in THREAD.size():
		var spool := Story.hit(tr(Needlework.NAMES[i]))
		spool.name = "Thread%d" % i
		spool.draw.connect(_draw_spool.bind(spool, i))
		spool.pressed.connect(_thread.bind(i))
		_spools.append(spool)
		_place(spool, Rect2(204+(i%2)*112, 214+(i/2)*111, 106, 105))


func _thread(i: int) -> void:
	brush = i
	AudioService.play("place")
	for s in _spools:
		s.queue_redraw()


func _draw_spool(b: Button, i: int) -> void:
	var mid := b.size * .5
	var on := i == brush
	_paper(b, Rect2(Vector2.ZERO, b.size).grow(-4), Color("fffbea") if on else Color("f6e3bb"), INK if on else HONEY, 18)
	if on:
		b.draw_arc(mid, 41, 0, TAU, 40, INK, 4, true)
	for y in [-30, 24]:
		b.draw_rect(Rect2(mid.x-25, mid.y+y, 50, 7), Color("a8672f"))
	b.draw_rect(Rect2(mid.x-21, mid.y-23, 42, 47), THREAD[i])
	for k in 5:
		b.draw_line(mid+Vector2(-21,-15+k*9), mid+Vector2(21,-19+k*9), THREAD[i].darkened(.22), 2, true)


func _step_back() -> void:
	if finished or _undos.is_empty():
		return
	design = _undos.pop_back()
	_undo.visible = not _undos.is_empty()
	_done.visible = -1 not in design
	AudioService.play("place")
	_redraw()


func _piece(area: Rect2) -> void:
	var i := buttons.size()
	var b := Story.hit(tr("Try this picture"))
	b.name = "Piece%d" % i
	b.draw.connect(_draw_piece.bind(b,i))
	b.pressed.connect(choose.bind(i))
	if mode in ["mill", "trail"]:
		b.gui_input.connect(_gesture.bind(b))
	buttons.append(b)
	_place(b,area)


func _example() -> PackedVector2Array:
	if finished or buttons.is_empty():
		return []
	var i := 0
	match mode:
		"bells": i = pieces.find(targets[picked.size()])
		"basket","peek":
			for k in pieces.size():
				if k not in picked and pieces[k] in targets and (mode == "peek" or _missing(pieces[k]) > 0):
					i = k
					break
		"trail": i = picked.size()
		"sew": i = maxi(0, design.find(-1))
	if i < 0 or i >= buttons.size():
		return []
	var middle := buttons[i].get_rect().get_center()
	if mode == "sew":
		var shape: PackedVector2Array = (buttons[i] as Part).shapes[0]
		middle = Vector2.ZERO
		for p in shape:
			middle += p / shape.size()
		middle += buttons[i].position
	return PackedVector2Array([middle])


## How many of this the list still asks for.
func _missing(thing: String) -> int:
	var i := targets.find(thing)
	return counts[i] - picked.filter(func(k: int) -> bool: return pieces[k] == thing).size() if i >= 0 else 0


func _gesture(event: InputEvent, b: Button) -> void:
	if finished:
		return
	var center := buttons[0].get_rect().get_center()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		_angle = (b.position + event.position - center).angle()
		if _held and mode == "trail":
			_follow(b.position + event.position)
	elif _held and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var pos: Vector2 = b.position + event.position
		if mode == "trail":
			_follow(pos)
		elif pos.distance_to(center) > 45:
			var angle := (pos - center).angle()
			_spin(minf(absf(wrapf(angle - _angle, -PI, PI)),.8))
			_angle = angle


func _follow(pos: Vector2) -> void:
	if not finished and buttons[picked.size()].get_rect().grow(16).has_point(pos):
		choose(picked.size())


func _spin(amount: float) -> void:
	var old := floori(_turns * 4 / TAU)
	_turns = minf(TAU, _turns + amount)
	if floori(_turns * 4 / TAU) != old:
		AudioService.play("place")
	field.queue_redraw()
	buttons[0].queue_redraw()
	if _turns >= TAU - .001:
		_finish()


func choose(i: int) -> void:
	if finished or (i in picked and mode != "bells"):
		return
	match mode:
		"basket":
			if _missing(pieces[i]) <= 0:
				if pieces[i] in targets:
					_caption(_words, tr("That is enough of those. Look at the numbers."))
				_nudge(i)
				return
		"peek":
			if pieces[i] == "":
				buttons[i].disabled = true
				buttons[i].queue_redraw()
				return
		"pairs":
			if _second != -1:
				_hide_pair()
			if i == _first:
				return
			if _first == -1:
				_first = i
			elif pieces[_first] == pieces[i]:
				picked.append_array([_first,i])
				_first = -1
			else:
				_second = i
				_reset.start()
		"sew":
			# A second tap with the same thread tries the next colour.
			_undos.append(design.duplicate())
			design[i] = brush if design[i] != brush else (brush + 1) % THREAD.size()
			_undo.show()
			if -1 not in design and not _done.visible:
				_done.show()
				_caption(_words, tr("Keep decorating or tap All done."))
		"trail":
			if i != picked.size():
				_nudge(i)
				return
		"mill":
			_spin(TAU/4.)
			return
		"bells":
			# An individual press uses the same instrument as the backpack.
			ToyPiano.play_note(get_tree(), ToyKeyboardPanel.WHITE[i * 2], "bells")
			if pieces[i] != targets[picked.size()]:
				_seen = picked.size() # a look at the hidden picture
				_nudge(i)
				field.queue_redraw()
				return
			_seen = -1
		"quiet":
			_prayer = tr(["God, please watch over our families.", "God, please comfort a lonely friend.", "God, help us look after our animals."][i] if number==20 else ["God, please keep our neighbours safe.", "God, give us bread to share.", "God, bless the people at our church."][i])
			_finish()
			return
	if mode not in ["pairs","sew"]:
		picked.append(i)
	if mode != "bells":
		AudioService.play("place" if mode != "pairs" else "page")
	if mode == "peek" and turn > 0 and picked.size() < _goal:
		_caption(_words, tr("You found %d. How many more?") % picked.size())
	_redraw()
	if mode != "sew" and picked.size() == _goal:
		_finish()


func _nudge(i: int) -> void:
	var b := buttons[i]
	b.modulate = Color("ffdb9d")
	create_tween().tween_property(b, "modulate", Color.WHITE, .36)
	Guide.offer(field, "room_" + mode, _example, true)


func _hide_pair() -> void:
	_reset.stop()
	_first = -1
	_second = -1
	_redraw()


func _redraw() -> void:
	field.queue_redraw()
	for b in buttons:
		b.queue_redraw()


func _finish() -> void:
	if finished:
		return
	finished = true
	_reset.stop()
	Guide.cancel(field)
	Guide.learned("room_" + mode)
	_held = false
	_done.hide()
	_undo.hide()
	_page = Pages.remember(number,design)
	if _origin.is_valid():
		_origin.call()
	SaveService.autosave()
	# Let the last picture settle before replacing the play area.
	_redraw()
	get_tree().create_timer(.50).timeout.connect(_result)


## What was made, where it goes now, and one more turn for who wants it.
func _result() -> void:
	if not finished or _showing or not is_inside_tree() or is_queued_for_deletion():
		return
	_showing = true
	_back.hide()
	for b in buttons + _spools:
		b.hide()
	_caption(_heading, tr("It’s finished!") if mode != "quiet" else tr("Amen."), 43)
	_caption(_words, _story())
	var home := UiStyle.story_button(tr("Put it in its place") if mode == "sew" else tr("Back to the room"), true, "yes")
	home.add_theme_font_size_override("font_size", 32)
	home.name = "Home"
	home.pressed.connect(close, CONNECT_DEFERRED)
	_place(home, Rect2(629,383,434,85))
	var again := UiStyle.story_button({"sew": tr("Change the colors"), "quiet": tr("Pray for someone else"), "mill": tr("Turn it again")}.get(mode, tr("Another one!")), false, "paint" if mode == "sew" else "next")
	again.name = "Again"
	again.pressed.connect(_again, CONNECT_DEFERRED)
	_place(again, Rect2(667,480,359,75))
	var book := Story.hit(tr("See it in my scrapbook"))
	book.name = "Scrapbook"
	book.draw.connect(func() -> void:
		_paper(book, Rect2(Vector2.ZERO, book.size).grow(-4), PAPER)
		_symbol(book, "journal", book.size * .5, 56))
	book.pressed.connect(_open_page, CONNECT_DEFERRED)
	_place(book, Rect2(993,557,88,82))
	_focus_button.call_deferred(home)
	field.queue_redraw()
	Celebrate.burst(field, Vector2(400,372))
	AudioService.narrate(_words.text)


## One sentence: what the child did, or where to look for it now.
func _story() -> String:
	if mode == "quiet":
		return _prayer
	if number in [8,9,12]:
		return tr("Look for your flour in the bakery tomorrow!")
	if number in WHERE:
		return tr(WHERE[number])
	return tr(spec[3])


const WHERE := {
	3: "There’s one like it on your own bed now!",
	24: "Look for your flag by the harbour!",
	52: "It’s on your own bed now!",
}


func close() -> void:
	if finished and is_inside_tree() and is_instance_valid(_room):
		var said := _story()
		if _at.is_finite():
			HeartPuffs.burst(_room, _at, "sparkle", 4)
		get_tree().call_group("main", "show_caption", said, 4.0)
	super()


func _open_page() -> void:
	if not finished or not is_inside_tree() or is_queued_for_deletion():
		return
	var book := JournalPanel.new()
	get_parent().add_child(book)
	hide()
	close()
	book.show_journal(false, _page)


func _again() -> void:
	for b in buttons + _spools:
		b.queue_free()
	buttons.clear()
	_spools.clear()
	for old in ["Home", "Again", "Scrapbook"]:
		var b := field.get_node(old)
		b.name = "Old" + old
		b.queue_free()
	picked.clear()
	_turns = 0.
	_first = -1
	_second = -1
	turn = mini(2, turn + 1)
	_caption(_heading, tr(spec[2]), 43)
	_setup()


func _paper(c: Control, area: Rect2, fill: Color, edge := HONEY, radius := 24) -> void:
	var rim := StyleBoxFlat.new()
	rim.bg_color = fill
	rim.border_color = edge
	rim.set_border_width_all(4)
	rim.set_corner_radius_all(radius)
	rim.shadow_color = Color("6f371944")
	rim.shadow_offset = Vector2(2,6)
	rim.shadow_size = 4
	c.draw_style_box(rim,area)


func _picture(c: Control, texture: Texture2D, at: Vector2, side: float) -> void:
	var dims := texture.get_size()
	dims *= side/maxf(dims.x,dims.y)
	c.draw_texture_rect(texture,Rect2(at-dims*.5,dims),false)


func _symbol(c: Control, symbol: String, at: Vector2, side: float) -> void:
	if symbol == "pearl":
		c.draw_circle(at,side*.32,Color("b999ae"))
		c.draw_circle(at-Vector2(2,4),side*.28,Color("ffeed5"))
		c.draw_circle(at-Vector2.ONE*side*.1,side*.08,Color.WHITE)
		return
	var image := Art.illustration(symbol)
	if image:
		_picture(c,image,at,side)
	else:
		Icon.draw(c,symbol,Rect2(at-Vector2.ONE*side*.5,Vector2.ONE*side))


func _art(at: Vector2, edge: float) -> void:
	_paper(field,Rect2(at-Vector2.ONE*(edge+22)*.5,Vector2.ONE*(edge+22)),Color("fffef2"),Color("bd8657"),8)
	_picture(field,Pages.painting(number),at,edge)


func _paint() -> void:
	if _showing:
		if mode == "sew":
			_paper(field,Rect2(204,212,400,336),Color("cfe3d2"),Color("bd8657"),12)
			Needlework.paint(field,number,design,Rect2(224,232,360,296))
		else:
			_art(Vector2(395,378),302)
		var made := targets.slice(0,3) if mode in ["basket","pairs","bells"] else [targets[0],targets[0],targets[0]]
		match mode:
			"sew": made = []
			"quiet": made = ["cross"]
			"mill": made = ["sheaf","sheaf","sheaf"]
			"trail": made = [targets[0],targets[-1]]
		for i in made.size():
			var at := Vector2(846+(i-(made.size()-1)*.5)*126,296)
			field.draw_circle(at,58,Color("ffe9ae"))
			_symbol(field,made[i],at,92)
		if mode == "sew":
			for i in 6:
				field.draw_circle(Vector2(846+(i-2.5)*62,300),25,HONEY)
				field.draw_circle(Vector2(846+(i-2.5)*62,300),21,THREAD[design[i]])
		return
	match mode:
		"basket":
			_art(Vector2(381,327),190)
			_paper(field,Rect2(208,451,347,91),PAPER)
			for i in 3:
				var pos := Vector2(268+i*112,496)
				var left := _missing(targets[i])
				if turn > 0:
					_symbol(field,targets[i],pos-Vector2(20,0),60)
					if left > 0:
						_number(field,str(counts[i]),pos+Vector2(31,0),46)
				else:
					_symbol(field,targets[i],pos,68)
				if left <= 0:
					_symbol(field, "yes", pos+Vector2(31 if turn else 22,10), 50)
		"pairs","peek","bells","trail":
			if mode == "trail":
				_route()
			if mode == "bells":
				_song()
			var count := _goal if mode != "pairs" else _goal/2
			for i in count:
				var dot := Vector2(640 + (i-(count-1)*.5)*46,598)
				field.draw_circle(dot,17,HONEY)
				field.draw_circle(dot,14,INK if i < (picked.size()/2 if mode=="pairs" else picked.size()) else PAPER)
		"sew":
			_paper(field,CLOTH,Color("935036"),Color("703f2b"))
			for i in 5:
				field.draw_line(Vector2(CLOTH.position.x+14,CLOTH.position.y+54*(i+1)),Vector2(CLOTH.end.x-14,CLOTH.position.y+54*(i+1)),Color("7d4229"),2,true)
			Needlework.paint(field,number,design,CLOTH.grow(-22))
			for b in buttons:
				if b.has_focus():
					for shape: PackedVector2Array in (b as Part).shapes:
						var ring := Transform2D(0,b.position) * shape
						ring.append(ring[0])
						field.draw_polyline(ring,INK,7,true)
						field.draw_polyline(ring,Color("ffdf7a"),3,true)
		"quiet":
			_art(Vector2(371,376),288)
		"mill":
			_art(Vector2(850,346),229)
			for i in 4:
				_symbol(field, "yes" if _turns >= (i+1)*TAU/4.0-.001 else "sheaf",Vector2(728+i*81,512),66)


## The song to ring: one picture at first, then the whole row.
func _song() -> void:
	if turn == 0:
		_paper(field,Rect2(566,209,148,102),PAPER)
		_symbol(field,targets[mini(picked.size(),2)],Vector2(640,259),85)
		return
	var wide := targets.size()*96+28
	_paper(field,Rect2(640-wide*.5,209,wide,102),PAPER)
	for i in targets.size():
		var at := Vector2(640+(i-(targets.size()-1)*.5)*96,260)
		if i == picked.size():
			field.draw_circle(at,45,Color("ffe08a"))
		if turn == 2 and i >= picked.size() and not picked.is_empty() and i != _seen:
			field.draw_circle(at,34,INK)
			_symbol(field,"leaf",at,46)
		else:
			_symbol(field,targets[i],at,76 if i >= picked.size() else 56)
		if i < picked.size():
			_symbol(field,"yes",at+Vector2(24,24),34)


func _number(c: Control, words: String, at: Vector2, points: int) -> void:
	var font := UiStyle.font()
	var wide := font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	c.draw_string(font,at+Vector2(-wide*.5,points*.33),words,HORIZONTAL_ALIGNMENT_LEFT,-1,points,INK)


func _route() -> void:
	var night: bool = spec[1] in [10,13]
	var water: bool = spec[1] == 5
	_paper(field,Rect2(197,219,886,325), Color("263d66") if night else (Color("9fd7db") if water else Color("cde49f")))
	for i in 24:
		var p := Vector2(234+fmod(i*271.,811.),242+fmod(i*82.,275.))
		if water:
			field.draw_arc(p,13,.25,PI-.25,10,Color("f4fcff99"),3,true)
		elif night:
			field.draw_circle(p,2+i%3,Color("fff1bf"))
		else:
			field.draw_circle(p,6,Color("fff9d1"))
	for i in range(1,buttons.size()):
		var a := buttons[i-1].get_rect().get_center()
		var b := buttons[i].get_rect().get_center()
		if i < picked.size():
			field.draw_line(a,b,Color("fff19d"),11,true)
		elif turn == 0:
			field.draw_dashed_line(a,b,Color("fff8de"),5,11,true)


func _draw_piece(b: Button, i: int) -> void:
	var mid := b.size*.5
	var rect := Rect2(Vector2.ZERO,b.size).grow(-4)
	var got := i in picked and mode != "bells"
	var side := minf(rect.size.x,rect.size.y)
	match mode:
		"pairs","basket","bells","quiet":
			var hidden := mode=="pairs" and not got and i != _first and i != _second
			var ink := INK if hidden else Color("dcf0cb") if got else PAPER
			_paper(b,rect,ink,Color("58935c") if got else HONEY)
			if mode=="bells":
				b.draw_rect(Rect2(mid.x-8,7,16,35),THREAD[i])
				_symbol(b,"bells",mid-Vector2(0,32),124)
				_symbol(b,pieces[i],mid+Vector2(0,53),72)
			elif hidden:
				b.draw_arc(mid,side*.4,0,TAU,50,Color("f1cc77"),2,true)
				_symbol(b,"leaf",mid,side*.65)
			else:
				_symbol(b,targets[i] if mode=="quiet" else pieces[i],mid,side*.82)
			if got:
				_symbol(b,"yes",Vector2(b.size.x-28,30),40)
		"peek":
			if got:
				b.draw_circle(mid,side*.51,Color("ffe59d"))
				_symbol(b,targets[0],mid,side*.93)
			else:
				if not pieces[i].is_empty():
					_symbol(b,targets[0],mid-Vector2(0,31),side*.59)
				var shift := Vector2(0,18 if not b.disabled else 45)
				_symbol(b,targets[1],mid+shift,side*.89 if not b.disabled else side*.52)
				if b.disabled:
					b.modulate = Color(1,1,1,.52)
		"trail":
			if turn > 0:
				b.draw_circle(mid,50,HONEY)
				b.draw_circle(mid,46,Color("ffdb6a") if got else PAPER)
				if i == picked.size()-1:
					_symbol(b,targets[0],mid,82)
				else:
					_number(b,str((i+1)*_step),mid,50)
				return
			var next := i == picked.size()
			b.draw_circle(mid,46 if next else 33,Color("ffdb6a") if next or got else Color("fff6d5"))
			if next:
				b.draw_arc(mid,54,0,TAU,48,Color("fff6cd"),6,true)
			if i == maxi(0,picked.size()-1):
				_symbol(b,targets[0],mid,82)
			elif i == 5:
				_symbol(b,targets[1],mid,68)
			else:
				_symbol(b,"yes" if got else "star",mid,56)
		"mill":
			_wheel(b,mid)


func _wheel(c: Control, mid: Vector2) -> void:
	var rim := Color("884a28")
	c.draw_circle(mid,164,rim)
	c.draw_circle(mid,152,Color("e1ae65"))
	c.draw_circle(mid,137,Color("82502f") if spec[4]=="stone" else Color("a7dce4"))
	for i in 8:
		c.draw_set_transform(mid,_turns+i*PI/4)
		c.draw_rect(Rect2(-11,-150,22,150),rim)
		c.draw_rect(Rect2(-6,-146,12,125),Color("e2a958"))
		if spec[4]=="sails" and i%2==0:
			c.draw_rect(Rect2(8,-131,42,80),PAPER)
			c.draw_rect(Rect2(8,-125,42,15),Color("bf4432"))
		else:
			c.draw_circle(Vector2(0,-143),6,PAPER)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(mid,54,rim)
	c.draw_circle(mid,47,PAPER)
	_symbol(c,"sheaf",mid,74)
	c.draw_circle(mid+Vector2.from_angle(_turns)*116,23,INK)
	c.draw_circle(mid+Vector2.from_angle(_turns)*116,17,Color("ffdc67"))
