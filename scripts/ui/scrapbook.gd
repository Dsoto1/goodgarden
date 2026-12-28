extends RefCounted
## An album is a view of this garden's journal. It keeps nothing of its own
## in the save. Never copy notes, names, portraits or image data.
const Story := preload("res://scripts/ui/storybook.gd")
const Family := preload("res://scripts/family.gd")
const Portrait := preload("res://scripts/ui/gardener_portrait.gd")
const Profile := preload("res://scripts/child_profile.gd")
const Needlework := preload("res://scripts/ui/needlework.gd")
const Pages := preload("res://scripts/ui/visit_pages.gd")
const THANKS := {
	"Miss Miriam": "I put your flowers by my window. A bee found them before I could sit down!",
	"Mr. Tobias": "Your flowers made my bakery smell like a garden, even with the bread in the oven.",
	"Mrs. Ruth": "I tucked a blossom by my sewing. It gave me an idea for a quilt.",
	"Mr. Amos": "I drew your flowers on a little piece of wood. Thank you for thinking of me.",
	"Mrs. Greta": "I found a sunny spot for your flowers by my spice jars.",
	"Brother Elias": "I smiled each time I passed your flowers today. Thank you."
}


static func sender(e: Dictionary) -> String:
	if not str(e.get("ref", "")).begins_with("gift_"):
		return ""
	for who: String in Gifts.THANKS:
		if str(e.get("ref", "")) == Gifts.journal_key(who) + "_" + str(int(e.day)):
			return who
	return ""


static func cameo(e: Dictionary) -> Texture2D:
	var who := sender(e)
	if who.is_empty():
		return null
	return Story.portrait(who.get_slice(" ", 1).to_lower())


static func note(e: Dictionary) -> String:
	var who := sender(e)
	if who.is_empty():
		return ""
	return TranslationServer.translate(THANKS.get(who, Gifts.THANKS[who])) + "\n— " + Gifts.speaker(who)


static func excerpt(e: Dictionary) -> Dictionary:
	var def := Content.get_activity(str(e.get("ref", "")))
	if def and def.location == "chapel":
		for step: Dictionary in def.steps:
			for segment: Dictionary in step.get("segments", []):
				if segment.has("scripture"):
					return segment.scripture
	return {}


## Old parade entries have a day in their reference, including entries
## recorded before the book had sections. Use the same festival calendar.
static func _festival(ref: String) -> bool:
	const Company := preload("res://scripts/world/parade_company.gd")
	const Route := preload("res://scripts/world/parade_route.gd")
	var day := ref.trim_prefix("parade_").to_int()
	return day in Company.FEASTS or not Route.prize(day).is_empty()


static func label(e: Dictionary) -> String:
	var room := Pages.number(e)
	if room in Pages.ROOMS:
		return TranslationServer.translate(Pages.ROOMS[room][2])
	if e.get("ref") == "first_picture":
		return "My first picture"
	if e.get("kind") == Milestones.KIND:
		return Milestones.title_of(e)
	var ref := str(e.get("ref", ""))
	var def := Content.get_activity(ref)
	if def:
		return TranslationServer.translate(def.title)
	if ref.begins_with("gift_"):
		return "Flowers for a friend"
	if ref.begins_with("parade_"):
		return "Festival parade" if _festival(ref) else "Our parade"
	if ref.begins_with("grew_"):
		return "In my garden"
	if ref.begins_with("pet_"):
		return "My " + ref.trim_prefix("pet_").replace("_", " ")
	if ref.begins_with("hide_seek_"):
		return "Hide-and-seek"
	if ref.begins_with("bluebird_"):
		return "The bluebirds"
	if ref.begins_with("fireflies."):
		return "Little lights"
	return {"invitation":"My letter", "family":"A note from home", "found":"Look what I found", "work":"My helping hands", "real_world":"At home"}.get(e.get("kind", ""), "My garden")


## Short, concrete names on a sheet. Keep the complete title and the day
## on the open page, including the original words of an older garden.
static func caption(e: Dictionary) -> String:
	var who := sender(e)
	if not who.is_empty():
		return Gifts.speaker(who)
	var ref := str(e.get("ref", ""))
	if ref.begins_with("grew_"):
		return ref.trim_prefix("grew_").capitalize()
	if ref.begins_with("parade_") and _festival(ref):
		return "Festival"
	if ref.begins_with("fish_"):
		return "Fishing"
	if ref.begins_with("egg_"):
		return "Eggs"
	if ref.begins_with("hide_seek_"):
		return "Hide & seek"
	if ref.begins_with("bluebird_"):
		return "Bluebirds"
	var short := {"calming_storm":"The storm", "workshop_birdhouse":"Birdhouse", "garden_bean_row":"Beans", "first_picture":"First picture", "garden_look_closely":"Ladybirds", "oven_bake":"Bread"}
	return short.get(ref, label(e))


static func token(e: Dictionary) -> String:
	var room := Pages.number(e)
	if room in Pages.ROOMS:
		return Pages.ICON[Pages.ROOMS[room][0]]
	if e.get("kind") == Milestones.KIND:
		return "" if Milestones.is_quiet(e) else "star" # a bookmark is no prize
	var ref := str(e.get("ref", ""))
	if ref.begins_with("grew_") or ref.begins_with("seeds_"):
		var kind := ref.get_slice("_", 1)
		if Icon.stamp(kind):
			return kind
	if ref.begins_with("pet_"):
		var kind := ref.trim_prefix("pet_")
		return {"lamb":"sheep", "horse":"heart"}.get(kind, kind)
	if ref == "meadow_rabbit":
		return "bunny"
	if ref.begins_with("egg_"):
		return "egg"
	if ref.begins_with("hide_seek_"):
		return "lens"
	if ref.begins_with("fish_"):
		return "fish"
	if ref.begins_with("bluebird_"):
		return "bird"
	if ref.begins_with("gift_"):
		return "bouquet"
	if ref.begins_with("parade_"):
		return "star" if _festival(ref) else "flag"
	if e.get("kind") == "invitation":
		return "letter"
	if e.get("kind") == "family":
		return "heart"
	if e.get("details") is Dictionary and e.details.has("stamp"):
		return str(e.details.stamp)
	var symbol := PromptIcons.for_prompt(str(e.get("text", "")))
	return symbol if Icon.stamp(symbol) else "heart"


## Match stable IDs first. Older journal entries can still use their words.
static func scene(e: Dictionary) -> int:
	var ref := str(e.get("ref", ""))
	var def := Content.get_activity(ref)
	if ref.begins_with("parade_") or "festival" in ref:
		return 4
	if ref.begins_with("fireflies."):
		return 7
	if ref.begins_with("gift_") or ref in ["blue_cutting","friendship_flowers"]:
		return 3
	if ref.begins_with("bluebird_") or ref == "nest":
		return 0
	if ref.begins_with("fish_"):
		return 6
	if ref in ["garden_ladybirds", "ladybird"]:
		return 1
	if ref in ["calming_storm","christmas_crib"] or (def and def.location == "chapel"):
		return 5
	if ref.begins_with("grew_") or ref.begins_with("seeds_"):
		return 9
	if e.get("kind") == "invitation":
		return 11
	if e.get("kind") == "family":
		return 3
	var words := (ref + " " + str(e.get("text",""))).to_lower()
	for pair: Array in [["lamb",10],["sheep",10],["bread",2],["baker",2],["flour",2],["kitten",8],["pet_cat",8],["puppy",8],["pet_dog",8],["bird",0],["prayer",12],["garden",9],["seed",9],["bean",9],["watered",9]]:
		if pair[0] in words:
			return pair[1]
	return -1


static func picture(e: Dictionary) -> Texture2D:
	var room := Pages.number(e)
	if room in Pages.ROOMS:
		return Pages.painting(room)
	if e.get("ref") == "first_picture":
		var n := int(e.get("details", {}).get("cover",1))
		return Pages.painting(n if n in [5,6,7,10] else 7)
	if e.get("kind") == Milestones.KIND:
		return Milestones.picture_of(e)
	var ref := str(e.get("ref", ""))
	const Stories := preload("res://scripts/activity/story_paint.gd")
	var cover := Stories.illustration("nativity" if ref == "christmas_crib" else ref)
	if cover:
		return cover
	if ref.begins_with("hide_seek_"):
		return Story.art("meadow")
	if ref == "workshop_birdhouse":
		# The right-hand tree in the making picture has the child's little
		# house and tools. A crop shares the texture while the page is open.
		var tree := AtlasTexture.new()
		tree.atlas = load("res://assets/orchard_painted/making.webp")
		var width := tree.atlas.get_width()
		tree.region = Rect2(width * .64, width * .15, width * .36, width * .36)
		tree.filter_clip = true
		return tree
	var i := scene(e)
	if i >= 0:
		return Story.cell("moments", i, 3, 3) if i < 9 else Story.art("memory%d" % (i - 9))
	# Small UI stamps belong on the seal. Use the full painted card on
	# the page, including when a recent entry came from an older save.
	const Cards := preload("res://scripts/activity/literacy_art.gd")
	const SUBJECT := {"wheat":"sheaf", "stone":"pebble", "bread":"loaf_long", "pie":"pie_slice",
		"seedling":"card_sprout", "measure":"ruler", "leaf":"leaf_maple", "flower":"flower_yellow",
		"seed":"bean_seed", "flour":"sack", "bean":"bean_pod", "water":"pond"}
	var subject := "horse" if ref == "pet_horse" else token(e)
	var art := Cards.illustration(SUBJECT.get(subject, subject))
	if art:
		return art
	const VISITS := {"bells":2, "music":2, "piano":2, "clock":4, "lantern":11, "star":19, "moon":19, "cross":20, "map":27, "picnic":1, "present":18}
	if subject in VISITS:
		return Pages.painting(VISITS[subject])
	return Story.art("memory2")


## A still snapshot of the same child as the mirror. Render one small frame
## and stop. The miniature stage belongs to this menu, never to a save.
static func portrait(parent: Control, relative := {}) -> Control:
	var face := Portrait.new()
	face.snapshot = true
	parent.add_child(face)
	if relative.is_empty():
		face.show_child(Profile.read())
	else:
		face.show_relative(Family.portrait(relative.style))
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return face


## Wildflowers don't have individual stamps. Keep the colour of each
## original flower, even when the child picked five of the same kind.
class Bloom:
	extends Control
	var kind: String


	func _init(stem: String) -> void:
		kind = stem
		custom_minimum_size = Vector2(48, 48)
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func _draw() -> void:
		if Icon.stamp(kind):
			Icon.draw(self, kind, Rect2(Vector2.ZERO, size))
			return
		var colour := Palette.color(Gifts.COLOURS.get(kind, "flower_pink"))
		var p := size * .5 + Vector2(0, -3)
		draw_line(p, p + Vector2(-5, 26), Color("4a7740"), 2.5, true)
		for i in 6:
			var q := p + 10.5 * Vector2.from_angle(i * TAU / 6)
			draw_circle(q, 8, colour.darkened(.22))
			draw_circle(q, 6.9, colour)
		draw_circle(p, 6.6, Color("a15323"))
		draw_circle(p, 5, Color("ffca48"))


## Only the open page holds a print. The paper, shadows and little pieces
## of washi tape are drawn on a page turn, with no processing in between.
class Print:
	extends Control
	var design := []
	var sewn := 0 # the room this was sewn in: then the page shows the real thing
	var photo: Texture2D
	var friend: Texture2D
	var seal := "letter"
	var tilt := -0.046


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		if not photo:
			return
		# Keep a wide story wide. A small earned pin sits on a hand-cut
		# rosette at its own size, even in the full-page view.
		var side := minf(size.x, size.y) * .90
		var frame := Vector2.ONE * side
		if photo.get_width() > photo.get_height() * 1.3 and not sewn:
			frame.x = minf(size.x * .91, side * 1.54)
			frame.y = maxf(frame.x * .61, frame.x * photo.get_height() / photo.get_width())
		var mid := size / 2.0
		draw_set_transform(mid, tilt)
		var r := Rect2(-frame * .5, frame)
		for i in 3:
			var sh := r.grow(1.5 * i)
			sh.position += Vector2(3, 6)
			draw_rect(sh, Color("632b1316"))
		draw_rect(r, Color("fffdf4"))
		draw_rect(r, Color("c99e61"), false, 1.8)
		var area := r.grow(-side * .035)
		draw_rect(area,Color("faebce"))
		var fit := minf(area.size.x / photo.get_width(), area.size.y / photo.get_height())
		var fitted := photo.get_size() * minf(1.0, fit)
		if fit > 1.6 and not sewn:
			for k in 16:
				draw_circle(Vector2.RIGHT.rotated(TAU * k / 16.) * side * .269, side * .087, Color("be8540"))
			draw_circle(Vector2.ZERO, side * .31, Color("f4c76a"))
			draw_circle(Vector2.ZERO, side * .25, Color("fff8e6"))
			draw_arc(Vector2.ZERO, side * .23, 0, TAU, 48, Color("bf7438"), 2., true)
		if sewn:
			draw_rect(area, Color("cfe3d2"))
			Needlework.paint(self, sewn, design, area.grow(-side * .07), side > 170)
		else:
			draw_texture_rect(photo, Rect2(-fitted/2.0, fitted), false)
			if seal == "lens" and photo.resource_path.ends_with("/meadow.webp"):
				_search(fitted)
		for sign_x: float in [-1., 1.]:
			draw_set_transform(mid + (Vector2(sign_x, -1) * frame * .432).rotated(tilt), tilt + sign_x * .68)
			var tape := Rect2(-side*.143,-side*.039,side*.286,side*.078)
			draw_rect(tape, Color("e4af55c4"))
			for k in 6:
				draw_circle(Vector2((k-2.5)*side*.046,0),side*.009,Color("fffbdae0"))
		if friend and side > 170:
			draw_set_transform(mid + Vector2(-.40, .366) * side, -.13)
			draw_circle(Vector2.ZERO, side * .179, Color("ae7841"))
			draw_circle(Vector2.ZERO, side * .17, Color("ffebbc"))
			var scale := side * .324 / maxf(friend.get_width(), friend.get_height())
			var dims := friend.get_size() * scale
			draw_texture_rect(friend, Rect2(-dims / 2, dims), false)
		if seal.is_empty():
			return
		var radius := side * .139
		var dye := Color("21645a")
		for sign_x: float in [-1.,1.]:
			draw_set_transform(mid + Vector2(.43, .365)*frame, sign_x * .28, Vector2.ONE * radius)
			draw_colored_polygon(PackedVector2Array([Vector2(-.38,.4),Vector2(.38,.4),Vector2(.38,1.65),Vector2(0,1.39),Vector2(-.38,1.65)]),dye)
		draw_set_transform(mid + Vector2(.43, .365)*frame, .14)
		draw_circle(Vector2.ZERO,radius,Color("b17d3d"))
		draw_circle(Vector2.ZERO,radius*.93,Color("fff3ce"))
		draw_arc(Vector2.ZERO,radius*.84,0,TAU,42,Color("c99749"),2.,true)
		Icon.draw(self,seal,Rect2(-Vector2.ONE*radius*.68,Vector2.ONE*radius*1.36))


	## Pip's trail, drawn at the size of this print. Follow the little
	## boot prints into the grass with the looking glass.
	func _search(page: Vector2) -> void:
		var ink := Color("794126")
		for i in 5:
			var spot := page * Vector2(-.29 + .104 * i, .22 - .065 * i + .055 * (i % 2))
			var length := page.y * (.054 - .004 * i)
			draw_line(spot, spot + Vector2(1., -.55) * length, ink, length * .75, true)
			draw_circle(spot - Vector2(1., -.55) * length * .64, length * .29, ink, true, -1, true)
		var lens := page * Vector2(.16, -.07)
		var radius := page.y * .205
		var handle := Vector2(.7, .72) * radius
		draw_line(lens + handle, lens + 1.93 * handle, ink, radius * .36, true)
		draw_line(lens + handle, lens + 1.85 * handle, Color("d89746"), radius * .16, true)
		draw_circle(lens, radius, Color("98d1d63b"), true, -1, true)
		draw_arc(lens, radius, 0, TAU, 48, ink, radius * .2, true)
		draw_arc(lens, radius, 0, TAU, 48, Color("f5bd52"), radius * .083, true)
		draw_arc(lens, radius * .76, 3.38, 4.46, 12, Color.WHITE, radius * .072, true)
