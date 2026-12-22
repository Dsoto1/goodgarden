extends RefCounted
## Christmas Mode's music: old carols in the places that have a tune, quiet in
## the places that are quiet, and everything as it was once it is off.

const DAY_PLACES := ["home", "garden", "village", "valley", "farmlands", "river", "grove", "village_bakery", "monastery"]


static func run(suite: Node) -> void:
	for carol: String in MusicBox.CAROLS:
		var beats := MusicBox.beats(carol)
		suite.eq(float(beats[0]), float(beats[1]), "the carol %s fits its bars" % carol)
	var recorded := true
	for carol: String in MusicBox.CAROLS:
		for note: Array in MusicBox.notes_of(carol):
			recorded = recorded and ToyPiano._load_note("%s%d" % [note[1], note[0]])
	suite.check(recorded, "every note of the carols is a recording, so none is made on the tablet")

	var before: bool = Settings.get_value(Christmas.KEY)
	var box := MusicBox.new()
	Settings.set_value(Christmas.KEY, false)
	box.set_place("village", 0.0)
	suite.eq(box.next_tune(), "village", "the village has its own tune on an ordinary day")
	suite.eq(MusicBox.score("lullaby"), MusicBox.TUNES.lullaby, "and bedtime its own lullaby")

	Settings.set_value(Christmas.KEY, true)
	var sung := {}
	var everywhere := true
	for evening: float in [0.0, 1.0]:
		for place: String in DAY_PLACES:
			box._here = MusicBox.theme_for(place, evening, false)
			for k in 4:
				box._turn = k
				var tune := box.next_tune()
				everywhere = everywhere and MusicBox.CAROLS.has(tune)
				sung[tune] = true
	suite.check(everywhere, "at Christmas every place with music has a carol, by day and at dusk")
	suite.eq(sung.size(), MusicBox.CAROLS.size(), "and all of the carols are sung somewhere")
	box._here = MusicBox.theme_for("village", 0.0, false)
	box._turn = 0
	var first := box.next_tune()
	box._turn = 1
	suite.check(first != box.next_tune(), "one carol follows another")
	for place: String in ["chapel", "prayer_garden", "library"]:
		box._here = MusicBox.theme_for(place, 0.0, false)
		suite.check(box.next_tune().is_empty(), place + " still leaves room for listening at Christmas")
	suite.eq(MusicBox.score("lullaby"), MusicBox.CAROLS.silent, "Silent Night is the lullaby")
	box.play_now("lullaby")
	box._on_setting(Christmas.KEY)
	suite.eq(box.playing, "lullaby", "which the switch does not cut short")
	box.start("silent", true)
	suite.check(box._events.all(func(e: Array) -> bool: return e[3] <= -14.0), "carols at dusk are as soft as the evening tunes")
	box._on_setting(Christmas.KEY)
	suite.check(box.playing.is_empty() and box._gap < 3.0, "the switch brings the next tune soon")
	Settings.set_value(Christmas.KEY, before)
	box.free()
