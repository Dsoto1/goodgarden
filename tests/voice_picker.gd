extends RefCounted
## Choosing a reading voice: made-up voice lists stand in for an iPad, a Mac
## in Chrome, an Android tablet and a Windows PC. No real voice speaks.

const VoiceRanking := preload("res://scripts/voice/voice_ranking.gd")
const VoicePicker := preload("res://scripts/ui/voice_picker.gd")


static func _v(name: String, language: String, uri := "", local := true, id := "") -> Dictionary:
	return {"id": id if not id.is_empty() else name, "name": name, "language": language, "uri": uri if not uri.is_empty() else name, "local": local}


## An iPad in Safari, in the order a browser might list them: joke voices first.
static func ipad() -> Array:
	return [
		_v("Albert", "en-US", "com.apple.speech.synthesis.voice.Albert"),
		_v("Bad News", "en-US", "com.apple.speech.synthesis.voice.BadNews"),
		_v("Bubbles", "en-US", "com.apple.speech.synthesis.voice.Bubbles"),
		_v("Rocko (English (United States))", "en-US", "com.apple.eloquence.en-US.Rocko"),
		_v("Daniel", "en-GB", "com.apple.voice.compact.en-GB.Daniel"),
		_v("Samantha", "en-US", "com.apple.voice.compact.en-US.Samantha"),
		_v("Thomas", "fr-FR", "com.apple.voice.compact.fr-FR.Thomas"),
		_v("Ava", "en-US", "com.apple.voice.enhanced.en-US.Ava"),
		_v("Zoe", "en-US", "com.apple.voice.premium.en-US.Zoe"),
		_v("Zarvox", "en-US", "com.apple.speech.synthesis.voice.Zarvox"),
	]


static func _ids(ranked: Array) -> Array:
	return ranked.map(func(v: Dictionary) -> String: return v.id)


static func run(suite: Node) -> void:
	# --- Ranking -----------------------------------------------------------
	var ranked := VoiceRanking.rank(ipad(), "ios", "en-us")
	suite.eq(_ids(ranked), ["Zoe", "Ava", "Samantha", "Daniel", "Rocko (English (United States))"], "an iPad's downloaded voices come first and its joke voices never")
	suite.check(not VoiceRanking.could_be_softer(ranked), "an iPad with an Enhanced voice needs no tip")
	suite.eq([ranked[0].label, ranked[1].label, ranked[2].label], ["Zoe – most natural", "Ava – softer", "Samantha – basic"], "grown-ups see plain names and how natural each sounds")
	var compact_only := VoiceRanking.rank(ipad().filter(func(v: Dictionary) -> bool: return not ("enhanced" in v.uri or "premium" in v.uri)), "ios", "en-us")
	suite.eq(compact_only[0].id, "Samantha", "a new iPad reads with Samantha, not Albert, though Albert is listed first")
	suite.check(VoiceRanking.could_be_softer(compact_only), "an iPad with only basic voices suggests a softer one")
	var british := VoiceRanking.rank(ipad(), "ios", "en-gb")
	suite.eq(british[2].id, "Daniel", "among equally good voices, the device's own region comes first")

	var chrome_mac := VoiceRanking.rank([_v("Albert", "en-US"), _v("Google US English", "en-US", "", false), _v("Samantha", "en-US")], "mac", "en-us")
	suite.eq(_ids(chrome_mac), ["Samantha"], "Chrome on a Mac skips joke voices by name and never uses Google's online voice")

	var android_web := VoiceRanking.rank([_v("English United States", "en-US"), _v("English United Kingdom", "en-GB"), _v("Hindi India", "hi-IN")], "android", "en-gb")
	suite.eq(_ids(android_web), ["English United Kingdom", "English United States"], "Android voices in a browser are offered, own region first")
	suite.check(not VoiceRanking.could_be_softer(android_web), "an Android tablet's Google voices are not called basic")
	var android_app := VoiceRanking.rank([_v("en-us-x-sfg-network", "en-US"), _v("en-us-x-sfg-local", "en-US")], "android", "en-us")
	suite.eq(_ids(android_app), ["en-us-x-sfg-local"], "Android's network voices are never used")
	suite.eq(android_app[0].label, "English voice (en-US)", "Android's voice codes get a readable name")

	var windows := VoiceRanking.rank([
		_v("Microsoft Aria Online (Natural) - English (United States)", "en-US"),
		_v("Microsoft Zira - English (United States)", "en-US"),
		_v("Microsoft Guy Online (Natural) - English (United States)", "en-US", "", true),
	], "windows", "en-us")
	suite.eq(_ids(windows), ["Microsoft Zira - English (United States)"], "Edge's online voices are left out even when marked local")
	suite.eq(windows[0].label, "Zira – basic", "Windows voices drop the maker's name")
	suite.check(VoiceRanking.could_be_softer(windows) and VoiceRanking.could_be_softer([]), "basic or missing voices suggest a softer one")

	for kind: String in ["ios", "mac", "android", "windows", "other"]:
		var steps := VoiceRanking.how_to_get(kind, true)
		suite.check(steps.contains("Look for new voices") and steps.contains("reload"), kind + " steps end by looking again")
	suite.check(VoiceRanking.how_to_get("ios", false).contains("Spoken Content") and not VoiceRanking.how_to_get("ios", false).contains("reload"), "iPad steps name the right settings and an app needs no reload")
	suite.check(VoiceRanking.how_to_get("android", true).contains("Speech Services by Google"), "Android steps name Google's engine")

	# --- The family's choice ----------------------------------------------
	var keep := {}
	for key: String in ["read_aloud", "reading_voice", "volume_voice", "volume_master"]:
		keep[key] = Settings.get_value(key)
	var prefs := preload("res://autoload/settings.gd").new()
	prefs.persist = false
	prefs.apply_stored({"format": Settings.FORMAT, "reading_voice": "Ava"})
	suite.eq(prefs.get_value("reading_voice"), "Ava", "the chosen voice survives a restart")
	prefs.free()

	AudioService.test_voices = ipad()
	AudioService.test_device = "ios"
	Settings.set_value("reading_voice", "")
	Settings.set_value("volume_voice", 1.0)
	Settings.set_value("volume_master", 0.8)
	AudioService.refresh_voices()
	suite.eq(AudioService.voice_in_use(), "Zoe", "with no choice, the best voice reads")
	Settings.set_value("reading_voice", "Samantha")
	suite.eq(AudioService.voice_in_use(), "Samantha", "a grown-up's choice is used")
	Settings.set_value("reading_voice", "Ava (removed)")
	suite.eq(AudioService.voice_in_use(), "Zoe", "a removed voice falls back to the best one")
	suite.check(AudioService.preview_voice("Ava", "Hello") and not AudioService.preview_voice("Albert", "Hello"), "only offered voices can be heard")
	Settings.set_value("volume_voice", 0.0)
	suite.check(not AudioService.preview_voice("Ava", "Hello"), "a silenced reading voice stays silent in the Parent Garden")
	Settings.set_value("volume_voice", 1.0)
	Settings.set_value("read_aloud", false)
	suite.check(not AudioService.narrate("A hint", true), "choosing a voice never turns reading on for the child")

	# --- The Parent Garden card -------------------------------------------
	Settings.set_value("reading_voice", "")
	var host := VBoxContainer.new()
	suite.add_child(host)
	var body := VoicePicker.build(host)
	await suite.frames()
	var pick := body.find_child("Voices", true, false) as OptionButton
	suite.check(pick != null and pick.item_count == 6 and pick.selected == 0, "the card lists Best plus five voices, Best chosen")
	suite.check(pick != null and pick.get_item_text(0).contains("Zoe"), "Best names the voice it means")
	if pick:
		pick.select(2)
		pick.item_selected.emit(2)
	suite.eq(Settings.get_value("reading_voice"), "Ava", "picking from the list keeps the choice")
	suite.eq(AudioService.voice_in_use(), "Ava", "and the game reads with it")
	suite.check(body.find_child("SofterTip", true, false) == null and not (body.find_child("Steps", true, false) as Label).visible, "no download tip when a soft voice is there")
	(body.find_child("HowTo", true, false) as Button).pressed.emit()
	suite.check((body.find_child("Steps", true, false) as Label).visible, "the download steps open on request")
	var read := body.find_child("ReadAloud", true, false) as HBoxContainer
	(read.get_child(1) as CheckButton).button_pressed = true
	suite.check(Settings.get_value("read_aloud"), "reading aloud can be turned on from the card")

	AudioService.test_voices = ipad().filter(func(v: Dictionary) -> bool: return "compact" in v.uri or "synthesis" in v.uri)
	(body.find_child("LookAgain", true, false) as Button).pressed.emit()
	await suite.frames(2)
	pick = body.find_child("Voices", true, false) as OptionButton
	suite.check(pick != null and pick.get_item_text(0).contains("Samantha"), "looking again finds the device's voices now")
	suite.eq(AudioService.voice_in_use(), "Samantha", "a voice that has gone falls back to the best one left")
	suite.check(body.find_child("SofterTip", true, false) != null and (body.find_child("Steps", true, false) as Label).visible, "only basic voices: the tip and steps show at once")
	suite.check((body.find_child("Steps", true, false) as Label).text.contains("Spoken Content"), "the steps are the iPad's")

	AudioService.test_voices = []
	(body.find_child("LookAgain", true, false) as Button).pressed.emit()
	await suite.frames(2)
	suite.check(body.find_child("NoVoice", true, false) != null and body.find_child("Voices", true, false) == null and (body.find_child("Steps", true, false) as Label).visible, "no voice at all: words stay on screen and the steps show")
	host.queue_free()

	AudioService.test_voices = null
	AudioService.test_device = "other"
	for key: String in keep:
		Settings.set_value(key, keep[key])
	AudioService.refresh_voices()
