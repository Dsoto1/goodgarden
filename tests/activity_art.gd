extends RefCounted
## Check the imported pictures, including cropped edges and real game slots.
const Paint := preload("res://scripts/activity/activity_art.gd")
const Book := preload("res://scripts/ui/storybook.gd")
const Literacy := preload("res://scripts/activity/literacy_art.gd")


static func run(suite: Node) -> void:
	var seen := {}
	var wrong := []
	var pixels := _atlas(Paint.SHEETS, seen, wrong)
	suite.check(seen.size() == 80 and wrong.is_empty(), "individual activity pictures are cached and separated %s" % [wrong])
	for sheet in ["habitats", "worktops", "hearth"]:
		var texture := Book.art(sheet)
		pixels += texture.get_width() * texture.get_height()
	suite.check(pixels <= 3_500_000, "all eight paintings together fit the tablet texture budget (%d pixels)" % pixels)
	var bench := Book.art("meadow_bench")
	var extra := _atlas(Paint.TABLES, seen, wrong) + bench.get_width() * bench.get_height()
	suite.check(seen.size() == 112 and wrong.is_empty(), "garden and kitchen pictures have independent regions %s" % [wrong])
	suite.check(extra <= 1_200_000 and not Book.EVERYDAY.has("bean_patch") and not Book.EVERYDAY.has("pantry_tools") and not Book.EVERYDAY.has("meadow_bench"), "new worktables stay below 1.2M pixels off the startup path (%d)" % extra)
	var stream := Book.art("brook_crossing")
	var friends := _atlas(Paint.FRIENDS, seen, wrong) + stream.get_width() * stream.get_height()
	suite.check(seen.size() == 144 and wrong.is_empty(), "construction and animal pieces have separate pictures %s" % [wrong])
	suite.check(friends <= 1_200_000 and not Book.EVERYDAY.has("farm_friends") and not Book.EVERYDAY.has("little_builders") and not Book.EVERYDAY.has("brook_crossing"), "new animal and bridge art stays below 1.2M pixels off the startup path (%d)" % friends)
	var festival := _atlas(Paint.FESTIVAL, seen, wrong)
	var views := Book.art("festival_views")
	festival += views.get_width() * views.get_height()
	suite.check(seen.size() == 153 and wrong.is_empty(), "embroidered flags and visitors keep independent regions %s" % [wrong])
	suite.check(festival <= 1_120_000 and not Book.EVERYDAY.has("festival_views") and not Book.EVERYDAY.has("ribbon_friends"), "pattern pictures fit 1.12M pixels, off the startup path (%d)" % festival)
	var dials := Book.art("dials")
	suite.check(dials.get_size() == Vector2(960, 700) and not Book.EVERYDAY.has("dials"), "the two dials, shutter pair and instruction card stay on one on-demand plate")
	suite.check(festival + dials.get_width() * dials.get_height() <= 1_800_000, "the three sheets together stay below 1.8 million pixels")
	suite.check(Paint.picture("wood_table").atlas == Paint.picture("soil_bed").atlas and Paint.picture("pond").atlas == Paint.picture("bean_leaf").atlas, "backgrounds share their sheets")
	suite.check(PieceArt.sprite("rabbit") == Literacy.illustration("bunny") and PieceArt.sprite("ladybird") == Literacy.illustration("bug"), "the same animals on the board and spelling cards")
	suite.check(PieceArt.sprite("loaf_long").get_size().aspect() > 1.5 and PieceArt.sprite("loaf_round").get_size().aspect() < 1.1, "the long and round loaves read differently")
	suite.check(PieceArt.sprite("card_seed") == null and Paint.picture("card_seed") != null and PieceArt.sprite("figure:bird") == null, "the card still gets its caption and story figures retain their own art")
	var bounds := Rect2(2, 3, 130, 50)
	var placed := Paint.fit(Vector2(40, 60), bounds)
	suite.check(placed.get_center().is_equal_approx(bounds.get_center()) and is_equal_approx(placed.size.aspect(), 2.0 / 3.0) and bounds.grow(.01).encloses(placed), "paintings fit without stretching")
	var sort_step: ActivityStep = suite._make_step("sort_into_bins", Content.get_activity("grove_leaves").steps[0])
	var piece: DragPiece = sort_step.pieces[0]
	var bin: DropSlot = sort_step.bins[0] if sort_step.bins[0].accepts == piece.kind else sort_step.bins[1]
	var point := bin.label_area.position + Vector2(26, 25)
	suite.check(bin.label_area.has_area() and not Rect2(bin.position, bin.size).has_point(point), "the picture tag is separate from the filled basket")
	piece.tapped.emit(piece)
	sort_step._place_at(point)
	suite.check(piece.placed_in == bin, "tapping a picture tag places the corresponding leaf")
	sort_step.queue_free()
	_ovens(suite)


static func _ovens(suite: Node) -> void:
	var errors := []
	var baked := 0
	for id in ["harvest_loaves", "lantern_buns", "road_bread_trays", "oven_bake"]:
		for level in LearningRecord.LEVELS:
			var cfg: Dictionary = Content.get_activity(id).at_level(level).steps[0]
			if cfg.primitive != "match_to_outline":
				continue # the oldest cut these loaves instead
			baked += 1
			var step: ActivityStep = suite._make_step("match_to_outline", cfg)
			var o: Array = cfg["oven"]
			var oven := Paint.fit(Book.art("hearth").get_size(), Rect2(o[0], o[1], o[2], o[3]))
			# The amber back wall ends 43% down the painting.
			var stone := oven.grow_side(SIDE_TOP, -oven.size.y * .43)
			for slot: DropSlot in step.slots:
				if not stone.encloses(Rect2(slot.position, slot.size)):
					errors.append([id, level, slot.accepts, slot.position])
				for loaf: DragPiece in step.pieces:
					if loaf.placed_in == null and slot.fits(loaf):
						loaf.tapped.emit(loaf)
						step._place_at(slot.center())
						break
			if not step.is_done:
				errors.append([id, level, "unfinished"])
			step.queue_free()
	suite.check(errors.is_empty() and baked >= 8, "all bakery puzzles fit the stone and can be tapped to completion %s" % [errors])


static func _atlas(sheets: Dictionary, seen: Dictionary, wrong: Array) -> int:
	var pixels := 0
	for sheet: String in sheets:
		var atlas := Book.art(sheet)
		pixels += atlas.get_width() * atlas.get_height()
		var regions: Array[Rect2] = []
		for kind: String in sheets[sheet]:
			var art := Paint.picture(kind)
			if not art or art.atlas != atlas or seen.has(kind) or not art.filter_clip or art != Paint.picture(kind):
				wrong.append(kind)
				continue
			if not Rect2(Vector2.ZERO, atlas.get_size()).grow(.01).encloses(art.region) or not art.region.has_area():
				wrong.append(kind)
			for previous in regions:
				if previous.intersects(art.region.grow(-.1)):
					wrong.append(kind)
			regions.append(art.region)
			seen[kind] = true
	return pixels
