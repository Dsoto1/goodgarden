extends Node
## Typing on a tablet, in the browser. A tablet opens its keyboard only for a
## text box of the page itself, under the finger that touched it. The game's
## fields are painted, so a real, see-through box is laid over each one: it
## takes the touch, brings up the keyboard and passes on what is typed.
##
## Main adds this node where there is a browser and a touch screen.
const INSTALL := """
window.goodGardenTyping = (() => {
  const boxes = new Map();
  // The engine moves the keyboard to its own canvas whenever a field starts or
  // stops, and to a hidden box of its own ten times a second. Neither may take
  // it out of a box that somebody has just touched.
  const canvas = document.querySelector('canvas'), take = canvas.focus, hidden = document.querySelector('.ime');
  let telling = false;
  canvas.focus = (...how) => { if (!telling) take.apply(canvas, how); };
  if (hidden) hidden.focus = () => {};
  const make = (id, digits, longest, game) => {
    const tell = (what, text, caret) => { telling = true; try { game(id, what, text, caret); } finally { telling = false; } };
    const el = document.createElement('input');
    el.type = 'text';
    el.inputMode = digits ? 'numeric' : 'text';
    el.autocomplete = 'off';
    el.autocapitalize = digits ? 'off' : 'sentences';
    el.spellcheck = false;
    if (longest > 0) el.maxLength = longest;
    // Smaller letters than 16px would make Safari zoom in on the box.
    el.style.cssText = 'position:fixed;margin:0;padding:0;border:0;outline:none;background:transparent;color:transparent;caret-color:transparent;font-size:18px;z-index:5;-webkit-appearance:none';
    el.onfocus = () => tell('focus', '', 0);
    el.oninput = () => tell('text', el.value, el.selectionEnd);
    el.onkeydown = e => { e.stopPropagation(); if (e.key === 'Enter') { el.blur(); tell('enter', '', 0); } };
    el.onkeyup = e => { e.stopPropagation(); tell('caret', '', el.selectionEnd); };
    // Safari pushes the page up for its keyboard and may leave it there.
    el.onblur = () => scrollTo(0, 0);
    document.body.append(el);
    boxes.set(id, el);
    return el;
  };
  return {
    lay(id, x, y, w, h, digits, longest, text, game) {
      const el = boxes.get(id) || make(id, digits, longest, game);
      el.style.left = x + 'px'; el.style.top = y + 'px';
      el.style.width = w + 'px'; el.style.height = h + 'px';
      if (el.value !== text) el.value = text;
    },
    leave(id) { const el = boxes.get(id); if (el) el.blur(); },
    lift(id) { const el = boxes.get(id); if (el) { boxes.delete(id); el.blur(); el.remove(); } }
  };
})();
"""

var _page: JavaScriptObject
var _tell: JavaScriptObject
var _fields := {} # a LineEdit's id -> where its box was last laid, and its words


static func wanted() -> bool:
	return OS.has_feature("web") and DisplayServer.is_touchscreen_available()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		JavaScriptBridge.eval(INSTALL, true)
		_page = JavaScriptBridge.get_interface("goodGardenTyping")
		_tell = JavaScriptBridge.create_callback(_told)
	get_tree().node_added.connect(_notice)


func _notice(node: Node) -> void:
	var field := node as LineEdit
	if not field:
		return
	var id := field.get_instance_id()
	_fields[id] = []
	if field.has_meta(&"boxed"):
		return # only moved, as when its card starts to scroll
	field.set_meta(&"boxed", true)
	field.tree_exited.connect(_lift.bind(id))
	field.focus_exited.connect(func() -> void:
		if _page:
			_page.leave(str(id)))


func _process(_delta: float) -> void:
	for id: int in _fields.keys():
		var field := instance_from_id(id) as LineEdit
		var at := place_of(field) if field else Rect2()
		if at.has_area():
			var now := [at, field.text]
			if now != _fields[id]:
				_fields[id] = now
				if _page:
					_page.lay(str(id), at.position.x, at.position.y, at.size.x, at.size.y, field.virtual_keyboard_type == LineEdit.KEYBOARD_TYPE_NUMBER, field.max_length, field.text, _tell)
		elif not _fields[id].is_empty():
			_fields[id] = []
			if _page:
				_page.lift(str(id))


## Where the field is on the page, in the page's own pixels. Nothing when it
## can't be touched: hidden, closed, scrolled out of its card, or under
## another page.
static func place_of(field: LineEdit) -> Rect2:
	if not field.is_visible_in_tree() or not field.editable:
		return Rect2()
	var seen := field.get_global_rect()
	var node: Node = field
	while node.get_parent() is Control:
		for i in range(node.get_index() + 1, node.get_parent().get_child_count()):
			var over := node.get_parent().get_child(i) as Control
			if over and over.visible and over.mouse_filter == Control.MOUSE_FILTER_STOP and over.get_global_rect().has_point(seen.get_center()):
				return Rect2()
		node = node.get_parent()
		if node is ScrollContainer or (node as Control).clip_contents:
			seen = seen.intersection((node as Control).get_global_rect())
	if seen.size.y < field.size.y * 0.6:
		return Rect2()
	var on_canvas := field.get_viewport().get_screen_transform() * field.get_canvas_transform() * seen
	return Rect2(on_canvas.position / _pixel_ratio(), on_canvas.size / _pixel_ratio())


static func _pixel_ratio() -> float:
	return maxf(0.5, DisplayServer.screen_get_scale()) if OS.has_feature("web") else 1.0


func _told(args: Array) -> void:
	hear(int(str(args[0])), str(args[1]), str(args[2]), int(args[3]))


## The box over field `id` was touched, or typed in.
func hear(id: int, what: String, text: String, caret: int) -> void:
	var field := instance_from_id(id) as LineEdit
	if not field or not field.is_visible_in_tree():
		return
	match what:
		"focus":
			field.grab_focus()
		"text":
			field.text = text
			field.caret_column = caret
			if _fields.has(id) and not _fields[id].is_empty():
				_fields[id][1] = text # the box has it already
			field.text_changed.emit(field.text)
		"caret":
			field.caret_column = caret
		"enter":
			field.text_submitted.emit(field.text)


func _lift(id: int) -> void:
	_fields.erase(id)
	if _page:
		_page.lift(str(id))
