extends ModalPanel
## A room's own optional game. Only the open desk exists. No mark, timer
## or lesson credit. Mount everything in one co-ordinate system on the paper.
const Pages := preload("res://scripts/ui/visit_pages.gd")
const Story := preload("res://scripts/ui/storybook.gd")
const Art := preload("res://scripts/activity/literacy_art.gd")
const Guide := preload("res://scripts/ui/gesture_guide.gd")
const INK := Color("164d47")
const HONEY := Color("d09443")
const PAPER := Color("fff6df")
const THREAD := Pages.THREAD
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
var _first := -1
var _second := -1
var _reset: Timer
var _page: Dictionary
var _showing := false
var _prayer := ""


static func start(room: Node, n: int, complete: Callable) -> void:
	if not GameState.is_exploring():
		return
	var panel := new()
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
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(close)
	_place(back, Rect2(184,563,204,74))
	_done = UiStyle.story_button(tr("All done"), true, "yes")
	_done.pressed.connect(_finish)
	_place(_done, Rect2(831,563,267,74))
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
	_done.hide()
	targets = Array(str(spec[4]).split(" "))
	var hint := ""
	match mode:
		"basket":
			hint = tr("Find the three pictures on the little list.")
			pieces = targets + Array(str(spec[5]).split(" "))
			pieces.shuffle()
			_grid(579,232,169,151)
		"pairs":
			hint = tr("Turn over two. Can you find a pair?")
			pieces = targets + targets
			pieces.shuffle()
			_grid(266,222,251,157)
		"peek":
			hint = tr("Who’s peeking out? Tap to see!") if targets[0] in ["chick","bee","bunny","sheep"] else tr("Look for three little glimmers.")
			pieces = [targets[0],targets[0],targets[0],"","",""]
			pieces.shuffle()
			_grid(247,224,264,157)
		"sew":
			hint = tr("Tap each patch. Tap again to change its colour.")
			design = [-1,-1,-1,-1,-1,-1]
			_grid(561,236,170,142)
		"trail":
			hint = tr("Follow the golden lights. Tap or slide.")
			for p: Vector2 in PATH:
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
			hint = tr("Ring the bell that matches the picture.")
			pieces = targets.duplicate()
			pieces.shuffle()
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


func _grid(x: float, y: float, w: float, h: float) -> void:
	for i in 6:
		_piece(Rect2(x + (i%3)*w, y + (i/3)*h, w-12, h-10))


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
				if k not in picked and pieces[k] in targets:
					i = k
					break
		"trail": i = picked.size()
		"sew": i = design.find(-1)
	if i < 0 or i >= buttons.size():
		return []
	return PackedVector2Array([buttons[i].get_rect().get_center()])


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
	if finished or i in picked:
		return
	match mode:
		"basket":
			if pieces[i] not in targets:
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
			design[i] = (i + number) % 4 if design[i] == -1 else (int(design[i])+1)%4
			_done.visible = -1 not in design
			if _done.visible:
				_caption(_words,tr("Keep decorating or tap All done."))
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
				_nudge(i)
				return
		"quiet":
			_prayer = tr(["God, please watch over our families.", "God, please comfort a lonely friend.", "God, help us look after our animals."][i] if number==20 else ["God, please keep our neighbours safe.", "God, give us bread to share.", "God, bless the people at our church."][i])
			_finish()
			return
	if mode not in ["pairs","sew"]:
		picked.append(i)
	if mode != "bells":
		AudioService.play("place" if mode != "pairs" else "page")
	_redraw()
	if picked.size() == (6 if mode in ["pairs","trail"] else 3):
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
	_page = Pages.remember(number,design)
	if _origin.is_valid():
		_origin.call()
	SaveService.autosave()
	# Let the last picture settle before replacing the play area.
	_redraw()
	get_tree().create_timer(.50).timeout.connect(_result)


func _result() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_showing = true
	for b in buttons:
		b.hide()
	_caption(_heading, tr("A picture for my scrapbook"), 43)
	var line := _prayer if mode == "quiet" else tr(spec[3])
	if number in [8,9,12]:
		line = tr("Look for your flour in the bakery tomorrow!")
	_caption(_words,line)
	var picture := Story.hit(tr("See my picture"))
	picture.name = "Picture"
	picture.pressed.connect(_open_page, CONNECT_DEFERRED)
	_place(picture,Rect2(225,208,333,340))
	var book := UiStyle.story_button(tr("See my picture"),true,"journal")
	book.add_theme_font_size_override("font_size", 32)
	book.name = "SeePicture"
	book.pressed.connect(_open_page, CONNECT_DEFERRED)
	_place(book, Rect2(599,383,434,85))
	var again := UiStyle.story_button(tr("Play again"),false,"next")
	again.name = "Again"
	again.pressed.connect(_again, CONNECT_DEFERRED)
	_place(again, Rect2(637,480,359,75))
	_focus_button.call_deferred(book)
	field.queue_redraw()
	AudioService.narrate(_words.text + " " + tr("Tap the picture to see your scrapbook."))
	Guide.offer(field,"see_scrapbook",func() -> PackedVector2Array: return PackedVector2Array([Vector2(389,366)]))


func _open_page() -> void:
	if not finished or not is_inside_tree() or is_queued_for_deletion():
		return
	var book := JournalPanel.new()
	get_parent().add_child(book)
	hide()
	close()
	book.show_journal(false, _page)


func _again() -> void:
	for b in buttons:
		b.queue_free()
	buttons.clear()
	field.get_node("Picture").queue_free()
	field.get_node("Again").queue_free()
	field.get_node("SeePicture").queue_free()
	picked.clear()
	_turns = 0.
	_first = -1
	_second = -1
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
		_art(Vector2(395,378),302)
		if not design.is_empty():
			Pages.stitches(field,design,Rect2(603,243,412,92),targets[0])
		elif mode == "quiet":
			_symbol(field,"cross",Vector2(818,284),122)
		else:
			_symbol(field,"journal",Vector2(812,281),130)
			_symbol(field,"yes",Vector2(871,317),58)
		return
	match mode:
		"basket":
			_art(Vector2(381,327),190)
			_paper(field,Rect2(208,451,347,91),PAPER)
			for i in 3:
				var pos := Vector2(268+i*112,496)
				_symbol(field,targets[i],pos,68)
				if pieces.find(targets[i]) in picked:
					_symbol(field, "yes", pos+Vector2(22,10), 50)
		"pairs","peek","bells","trail":
			if mode == "trail":
				_route()
			if mode == "bells":
				var n := mini(picked.size(),2)
				_paper(field,Rect2(566,209,148,102),PAPER)
				_symbol(field,targets[n],Vector2(640,259),85)
			var count := 6 if mode=="trail" else 3
			for i in count:
				var dot := Vector2(640 + (i-(count-1)*.5)*50,598)
				field.draw_circle(dot,17,HONEY)
				field.draw_circle(dot,14,INK if i < (picked.size()/2 if mode=="pairs" else picked.size()) else PAPER)
		"sew":
			_art(Vector2(369,371),276)
			_paper(field,Rect2(541,217,538,312),Color("935036"),Color("703f2b"))
		"quiet":
			_art(Vector2(371,376),288)
		"mill":
			_art(Vector2(850,346),229)
			for i in 4:
				_symbol(field, "yes" if _turns >= (i+1)*TAU/4.0-.001 else "sheaf",Vector2(728+i*81,512),66)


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
		else:
			field.draw_dashed_line(a,b,Color("fff8de"),5,11,true)


func _draw_piece(b: Button, i: int) -> void:
	var mid := b.size*.5
	var rect := Rect2(Vector2.ZERO,b.size).grow(-4)
	var got := i in picked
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
		"sew":
			var swatch: int = design[i]
			_paper(b,rect,PAPER if swatch < 0 else THREAD[swatch],Color("f9d99f"),10)
			var edge := rect.grow(-10)
			for v in [Vector2.ZERO,edge.size]:
				var p: Vector2 = edge.position + v
				b.draw_dashed_line(p,Vector2(edge.position.x,p.y),Color("fff1be"),2,7)
				b.draw_dashed_line(p,Vector2(edge.end.x,p.y),Color("fff1be"),2,7)
				b.draw_dashed_line(p,Vector2(p.x,edge.position.y),Color("fff1be"),2,7)
				b.draw_dashed_line(p,Vector2(p.x,edge.end.y),Color("fff1be"),2,7)
			_symbol(b,"paint" if swatch < 0 else targets[0],mid,side*.62)
		"trail":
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
