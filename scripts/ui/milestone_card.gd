extends ModalPanel
## The small celebration of a finished unit: somebody the child knows, a few
## warm words, what was done, and a keepsake with a ribbon on it. It is only
## ever opened by the child. It can be left at any moment, and looked at again
## from the scrapbook as often as they like.
##
## What it shows comes from Milestones and content/curriculum/milestones.json.
## A design there can name a painting of its own ("art") for the keepsake and
## one for behind everything ("scene"): then nothing here has to change.

const Milestones := preload("res://scripts/learning/milestones.gd")
const Paint := preload("res://scripts/ui/orchard/orchard_paint.gd")
const Card := preload("res://scripts/ui/orchard/orchard_card.gd")
const Storybook := preload("res://scripts/ui/storybook.gd")
const Portrait := preload("res://scripts/ui/gardener_portrait.gd")
const Family := preload("res://scripts/family.gd")

## Lessons shown by their pictures.
const MOST := 5

var entry := {}
var _gift: Gift
var _shelf_button: Button
var _said: Label


## `to_orchard`: with a button that leads there. Not when it was opened there.
func show_for(which: Dictionary, to_orchard := true) -> void:
	entry = which
	name = "Celebration"
	var design := Milestones.design(str(entry["details"].get("award", "")))
	open(940)
	content.add_theme_constant_override("separation", 14)
	if design.has("scene"):
		var scene := Storybook.Board.new()
		scene.texture = load("res://assets/" + str(design["scene"]))
		Storybook.place(self, scene, 0, 0, 1, 1)
		move_child(scene, 1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	content.add_child(row)
	_gift = Gift.new(Milestones.picture_of(entry), Milestones.ribbon(entry))
	_gift.tied = not Milestones.is_quiet(entry)
	row.add_child(_gift)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.size_flags_vertical = SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	var title := UiStyle.label(Milestones.greeting(entry), "HeadingLabel")
	title.add_theme_color_override("font_color", Color("134e46"))
	col.add_child(title)
	var what := UiStyle.label(Milestones.title_of(entry), "PromptLabel")
	what.add_theme_color_override("font_color", Color("883c20"))
	col.add_child(what)
	col.add_child(_from(design))
	_what_i_did(content)
	_said = UiStyle.label("", "SmallLabel")
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_said)
	var buttons := HFlowContainer.new()
	buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("h_separation", 12)
	buttons.add_theme_constant_override("v_separation", 8)
	content.add_child(buttons)
	_button_rows.append(buttons)
	var done := _button(buttons, "Done", tr("Done"), "yes", close)
	_shelf_button = _button(buttons, "Shelf", "", "home", _to_shelf, true)
	if to_orchard:
		_button(buttons, "Orchard", tr("See my orchard"), "tree", func() -> void:
			var lessons: Array = entry["details"].get("lessons", [])
			close()
			get_tree().call_group("main", "open_orchard", str(lessons.back()) if not lessons.is_empty() else ""))
	_say_shelf()
	_focus_button.call_deferred(done)
	var first: bool = not entry["details"].get("opened", false)
	Milestones.open(entry)
	AudioService.narrate("%s. %s. %s" % [tr("We read together") if Milestones.is_quiet(entry) else tr("You did it!").trim_suffix("!"), Milestones.title_of(entry), tr(design["words"])])
	if first and not Milestones.is_quiet(entry):
		_cheer.call_deferred()


func _button(row: Control, called: String, words: String, icon: String, then: Callable, main := false) -> Button:
	var b := UiStyle.story_button(words, main, icon)
	b.name = called
	b.pressed.connect(then)
	row.add_child(b)
	return b


## Who has come, and what they say.
func _from(design: Dictionary) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	var who := str(design.get("who", ""))
	var face := Control.new()
	face.custom_minimum_size = Vector2(112, 128)
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(face)
	if not who.is_empty() and Storybook.portrait(who):
		var picture := TextureRect.new()
		picture.texture = Storybook.portrait(who)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		Storybook.place(face, picture, 0, 0, 1, 1)
	else:
		var home := Family.household()
		if home.is_empty():
			var heart := TextureRect.new()
			heart.texture = Icon.stamp("heart")
			heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			Storybook.place(face, heart, 0, 0, 1, 1)
		else:
			preload("res://scripts/ui/scrapbook.gd").portrait(face, home[0])
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(col)
	col.add_child(UiStyle.label("“%s”" % tr(design["words"])))
	var name_of := UiStyle.label(Dialogue.character_name(who) if not who.is_empty() else tr("Your family"), "SmallLabel")
	name_of.add_theme_color_override("font_color", Color("134e46"))
	col.add_child(name_of)
	return line


## The lessons themselves, by their pictures: it was the work that did it.
func _what_i_did(to: Control) -> void:
	var lessons: Array = entry["details"].get("lessons", []).filter(func(id: Variant) -> bool: return id is String and Content.get_activity(id) != null)
	if lessons.is_empty():
		return
	var words := UiStyle.label(tr("What we read:") if Milestones.is_quiet(entry) else tr("What you did:"), "SmallLabel")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	to.add_child(words)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	to.add_child(row)
	for id: String in lessons.slice(0, MOST):
		var def := Content.get_activity(id)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 150 if lessons.size() > 3 else 230
		row.add_child(col)
		col.add_child(Card._image(_picture_of(def), 84))
		var under := UiStyle.label(tr(def.title), "SmallLabel")
		under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(under)


## A story by its painting, other work by the stamp it leaves in the journal, or
## by what stands for it in the orchard when that is only a star.
static func _picture_of(def: ActivityDefinition) -> Texture2D:
	var painted := preload("res://scripts/activity/story_paint.gd").illustration(def.id)
	if painted:
		return painted
	var stamp := Paint.picture(DoneSeal.stamp_icon(def))
	if stamp and DoneSeal.stamp_icon(def) != "star":
		return stamp
	const Spot := preload("res://scripts/ui/orchard/orchard_spot.gd")
	var skills := Curriculum.open().touches(def.id).map(func(t: Dictionary) -> String: return t["skill"])
	return Spot.picture(Spot.sign_of(skills[0])) if not skills.is_empty() else Paint.picture("star")


func _to_shelf() -> void:
	Milestones.put_on_shelf(entry, not Milestones.on_shelf(entry))
	AudioService.play("place")
	_say_shelf()
	AudioService.narrate(_said.text)


func _say_shelf() -> void:
	var there := Milestones.on_shelf(entry)
	_shelf_button.text = tr("Take it off my shelf") if there else tr("Put it in my room")
	_said.text = tr("%s stands on the shelf in your room.") % tr(Milestones.keepsake(entry)["name"]) if there else tr("%s, to keep.") % tr(Milestones.keepsake(entry)["name"])


func _cheer() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	Celebrate.burst(self, _gift.get_global_rect().get_center())
	Celebrate.pop(_gift, 1.12)


## The keepsake on its round of paper, with a ribbon tied to it.
class Gift:
	extends Control
	var picture: Texture2D
	var tint: Color
	var tied := true # with a ribbon

	func _init(what: Texture2D, ribbon: Color, edge := 250.0) -> void:
		picture = what
		tint = ribbon
		custom_minimum_size = Vector2(edge, edge * 1.12)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := minf(size.x, size.y / 1.12) / 2.0
		var at := Vector2(size.x / 2.0, r)
		draw_circle(at + Vector2(0, 5), r - 3.0, Color(0.2, 0.12, 0.05, 0.2), true, -1, true)
		draw_circle(at, r - 4.0, tint, true, -1, true)
		draw_circle(at, r - 13.0, Color("fff6df"), true, -1, true)
		draw_arc(at, r - 21.0, 0, TAU, 64, Color("d6b47a"), 2.0, true)
		if picture:
			Paint.Art.paint(self, picture, Rect2(at - Vector2.ONE * r * 0.62, Vector2.ONE * r * 1.24), Color.WHITE)
		if tied:
			Paint.bow(self, at + Vector2(0, r * 0.83), r * 0.86, tint)
