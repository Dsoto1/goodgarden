extends RefCounted
## Change places without waiting for a whole song. This box lives outside
## the tree, so the musical choices never play over the real game's score.


static func run(suite: Node) -> void:
	var day := {
		"home": "morning", "garden": "garden", "village": "village", "valley": "meadow",
		"farmlands": "meadow", "river": "water", "coast": "water", "fishing_spot": "water",
		"grove": "grove", "wilderness": "grove", "village_bakery": "village",
	}
	var matches := true
	for place: String in day:
		matches = matches and MusicBox.theme_for(place, 0.0, false) == day[place]
	suite.check(matches, "places with shared surroundings have related music")
	suite.check(MusicBox.theme_for("garden", 0.45, false) == "garden" and MusicBox.theme_for("garden", 0.46, false) == "fireflies", "the garden music turns with the first fireflies")
	suite.check(MusicBox.theme_for("village", 1.0, false) == "lanterns" and MusicBox.theme_for("home", 1.0, false) == "evening", "the market and cottage have different evening music")
	suite.eq(MusicBox.theme_for("home", 0.0, true), "sunday", "the Sunday morning tune still visits home")
	for place: String in ["chapel", "atrium", "library", "prayer_garden", "floor_piano"]:
		suite.check(MusicBox.theme_for(place, 0.0, false).is_empty() and MusicBox.theme_for(place, 1.0, true).is_empty(), place + " leaves room for listening")

	# All seven new arrangements share the notes already used by the four
	# original tunes. No extra sample to synthesise on a slow tablet.
	var palette := []
	for tune: String in ["lullaby", "morning", "sunday", "village"]:
		for note: Array in MusicBox.notes_of(tune):
			if not palette.has(note):
				palette.append(note)
	var shared := true
	for tune: String in MusicBox.TUNES:
		for note: Array in MusicBox.notes_of(tune):
			shared = shared and palette.has(note)
	suite.check(shared, "new music reuses the existing keyboard samples")

	for note: Array in palette:
		var key := "%s%d" % [note[1], note[0]]
		suite.check(ToyPiano._load_note(key) and ToyPiano._note(note[0], note[1]) is AudioStreamOggVorbis, "the instrument is ready without generating " + key)
	suite.check(MusicBox.TUNES.keys().all(func(tune: String) -> bool: return MusicBox.ready_to_play(tune)), "every theme is ready before the first frame")

	var score := MusicBox.new()
	score.set_place("garden", 0.0)
	score.start("garden")
	score.set_place("river", 0.0)
	score._process(0.1)
	score.set_place("garden", 0.0)
	score._process(0.1)
	suite.check(score.playing == "garden" and score._t > 0.15, "a brief step across the riverbank does not restart the melody")
	score.set_place("garden", 1.0)
	score._process(MusicBox.SETTLE)
	suite.check(score.playing.is_empty() and score._events.is_empty() and score._here == "fireflies" and score._gap > 0.0, "daytime notes ring out before the dusk answer")
	score.start("fireflies")
	suite.check(score._events.all(func(e: Array) -> bool: return e[3] <= -14.0), "the evening score stays soft under the insects")
	score.set_place("prayer_garden", 1.0)
	suite.check(score._events.is_empty() and score._here.is_empty(), "the prayer garden leaves the crickets alone immediately")
	score.start("water")
	score._on_mode(GameState.Mode.MENU)
	score._on_mode(GameState.Mode.EXPLORE)
	suite.check(score.playing == "water" and not score._events.is_empty(), "opening Settings preserves the remaining phrase")
	for mode: GameState.Mode in [GameState.Mode.REFLECTION, GameState.Mode.DIALOGUE, GameState.Mode.ACTIVITY]:
		score.start("water")
		score._on_mode(mode)
		suite.check(score.playing.is_empty() and score._events.is_empty(), "listening takes precedence over a tune in mode %s" % mode)
	score.play_now("lullaby")
	score._on_mode(GameState.Mode.MENU)
	score._on_mode(GameState.Mode.REFLECTION)
	score.set_place("chapel", 1.0)
	suite.eq(score.playing, "lullaby", "a deliberate bedtime song survives a menu and place refresh")
	score._on_mode(GameState.Mode.TRANSITION)
	suite.check(score.playing.is_empty() and score._events.is_empty(), "the bedtime lullaby ends before the next morning")
	score.free()
