class_name SpeechBubbles
extends Control
## Speech bubbles over the speaker's head. A caption like "Pip: Look, a
## ladybird!" shows as a bubble above Pip (with his name on it) when Pip is
## in view, so a child sees who is talking, with one line of conversation at
## a time. Lines with no speaker in view go to the caption bar as before.
## Speakers are registered with `register` (people and friends do it when
## they are made).

signal changed

const GROUP := "speakers"
const MAX_WIDTH := 300.0

## speaker name -> {"bubble": Control, "node": Node3D, "until": float}
var _open := {}
var _t := 0.0
## HUD cards a bubble must not cover (the jobs card, the place name, the buttons).
var avoid: Array[Control] = []


## Lets `node` (standing at its feet) speak as `speaker_name`; `height` is
## the character's height (1.0 = a grown-up).
static func register(node: Node3D, speaker_name: String, height := 1.0) -> void:
	node.add_to_group(GROUP)
	node.set_meta(&"speaker_name", speaker_name)
	node.set_meta(&"speaker_height", height)


## The speaker and words of a "Name: words" line ([] if it isn't one).
static func split_line(text: String) -> Array:
	var colon := text.find(": ")
	if colon <= 0 or colon > 24:
		return []
	var who := text.left(colon)
	if who.contains("!") or who.contains("?") or who.contains("."):
		if not (who.begins_with("Mr.") or who.begins_with("Mrs.") or who.begins_with("Dr.")):
			return []
	return [who, text.substr(colon + 2)]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Interaction.interacted.connect(_on_interacted)


func _on_interacted(target: Interactable) -> void:
	# A second tap can start a conversation, a road errand or a game
	# before this friend's thanks have faded.
	if not target.gift_name.is_empty():
		_dismiss(Gifts.speaker(target.gift_name))


func _dismiss(who: String) -> void:
	if _open.has(who):
		if is_instance_valid(_open[who]["bubble"]):
			(_open[who]["bubble"] as Control).queue_free()
		_open.erase(who)
		changed.emit()


func clear() -> void:
	for who: String in _open.keys():
		_dismiss(who)


func speaking() -> bool:
	return not _open.is_empty()


## Shows `text` as a bubble if its speaker is in view; returns false when the
## caller should use the caption bar instead.
func say(text: String, seconds: float) -> bool:
	var parts := split_line(text)
	if parts.is_empty():
		return false
	var node := _find_speaker(str(parts[0]))
	if node == null:
		return false
	var who := str(parts[0])
	clear()
	var bubble := _make_bubble(who, str(parts[1]))
	add_child(bubble)
	_open[who] = {"bubble": bubble, "node": node, "until": _t + seconds}
	bubble.modulate.a = 0.0
	bubble.create_tween().tween_property(bubble, "modulate:a", 1.0, 0.15)
	_place(bubble, node)
	changed.emit()
	return true


## The words currently showing in bubbles (newest last), for tests.
func texts() -> PackedStringArray:
	var out := PackedStringArray()
	for who: String in _open:
		if not is_instance_valid(_open[who]["bubble"]) or not is_instance_valid(_open[who]["node"]):
			continue
		out.append(who + ": " + str((_open[who]["bubble"] as Control).get_meta(&"words", "")))
	return out


func _process(delta: float) -> void:
	_t += delta
	for who: String in _open.keys():
		var o: Dictionary = _open[who]
		# Check before casting: the speaker may have gone (a guest leaving).
		var gone: bool = not is_instance_valid(o["node"]) or not is_instance_valid(o["bubble"])
		if gone or _t > float(o["until"]) or not (o["node"] as Node3D).is_visible_in_tree():
			_dismiss(who)
			continue
		_place(o["bubble"] as Control, o["node"] as Node3D)


## Use the face to test whether a speaker is in view, even when sitting
## down at the picnic or on the riverbank. The tail sits above their hair.
static func _speaker_point(node: Node3D, tail := false) -> Vector3:
	var height := float(node.get_meta(&"speaker_height", 1.0))
	var model := node as CharacterModel
	if node is Wanderer or node is NPC:
		model = node.model as CharacterModel
	if model:
		var eyes := model.global_position + Vector3.UP * model.eye_height()
		if not tail:
			return eyes
		# Tom's deliberately higher bubble clears the whole parade.
		if height <= model._height:
			return eyes + Vector3.UP * (0.25 + 0.3 * model._height)
	return node.global_position + Vector3.UP * (1.85 * height + 0.25 if tail else 1.6 * height)


func _place(bubble: Control, node: Node3D) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		bubble.visible = false
		return
	var head := _speaker_point(node, true)
	if cam.is_position_behind(head):
		bubble.visible = false
		return
	# A card or menu on top (the pause menu, the journal) hides the bubbles behind it.
	bubble.visible = node.is_visible_in_tree() and GameState.mode() not in [GameState.Mode.MENU, GameState.Mode.REFLECTION]
	var p := cam.unproject_position(head)
	var body := bubble.get_node("Body") as Control
	body.reset_size()
	var s := body.size
	var pos := p - Vector2(s.x / 2.0, s.y + 14.0)
	pos.x = clampf(pos.x, 8.0, size.x - s.x - 8.0)
	pos.y = clampf(pos.y, 8.0, size.y - s.y - 120.0)
	pos = _clear_of_cards(pos, s)
	bubble.position = pos
	(bubble.get_node("Tail") as Control).position = Vector2(clampf(p.x - pos.x, 18.0, s.x - 18.0) - 10.0, s.y - 2.0)


## Slides a bubble off any HUD card it would cover: below the card when there
## is room (the tail still points up at the speaker), otherwise beside it.
func _clear_of_cards(pos: Vector2, s: Vector2) -> Vector2:
	for c in avoid:
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var r := Rect2(c.global_position - global_position, c.size).grow(6.0)
		if not r.intersects(Rect2(pos, s)):
			continue
		if r.end.y + s.y + 8.0 <= size.y and r.position.y < size.y * 0.5:
			pos.y = r.end.y
		elif r.position.x > size.x * 0.5:
			pos.x = r.position.x - s.x
		else:
			pos.x = r.end.x
	pos.x = clampf(pos.x, 8.0, maxf(8.0, size.x - s.x - 8.0))
	return pos


func _find_speaker(who: String) -> Node3D:
	var cam := get_viewport().get_camera_3d()
	var best: Node3D = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group(GROUP):
		var node := n as Node3D
		if node == null or str(node.get_meta(&"speaker_name", "")) != who or not node.is_visible_in_tree():
			continue
		if cam == null:
			continue
		var head := _speaker_point(node)
		if cam.is_position_behind(head):
			continue
		var p := cam.unproject_position(head)
		if not Rect2(Vector2.ZERO, size).grow(-20).has_point(p):
			continue
		var d := cam.global_position.distance_to(head)
		if d < best_d and d < 30.0:
			best = node
			best_d = d
	return best


func _make_bubble(who: String, words: String) -> Control:
	var bubble := Control.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.set_meta(&"words", words)
	var body := PanelContainer.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(body)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("fffaf0")
	box.border_color = Color("8a6a4a")
	box.set_border_width_all(2)
	box.set_corner_radius_all(18)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 10
	box.shadow_color = Color(0, 0, 0, 0.18)
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 3)
	body.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(col)
	var name_label := UiStyle.label(who, "SmallLabel")
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.add_theme_color_override("font_color", Color("9a5a2a"))
	col.add_child(name_label)
	var l := UiStyle.label(words, "SmallLabel")
	var wide := l.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	if wide <= MAX_WIDTH * UiStyle.text_scale():
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	else:
		l.custom_minimum_size.x = MAX_WIDTH * UiStyle.text_scale()
	col.add_child(l)
	var tail := Tail.new()
	tail.name = "Tail"
	bubble.add_child(tail)
	return bubble


## The little point under a bubble, toward the speaker.
class Tail:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_level = false
		size = Vector2(20, 14)
		custom_minimum_size = Vector2.ZERO

	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(8, 14)])
		draw_colored_polygon(pts, Color("fffaf0"))
		draw_polyline(PackedVector2Array([Vector2(0, 1), Vector2(8, 14), Vector2(20, 1)]), Color("8a6a4a"), 2.0, true)
