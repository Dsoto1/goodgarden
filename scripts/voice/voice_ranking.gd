extends RefCounted
## Which reading voices this device offers, best first.
##
## Pure functions, so tests can use made-up voice lists for an iPad, an
## Android tablet or a desktop. AudioService gathers the real list and keeps
## the family's choice; the Parent Academy shows `rank` to a grown-up.
##
## Each voice is a Dictionary:
##   id        what DisplayServer.tts_speak needs (a browser voice's name)
##   name      the name the device gives it
##   language  "en-US", "en_GB" ...
##   uri       a fuller identifier when the device has one (a browser's
##             voiceURI; Apple's say "compact", "enhanced" or "premium")
##   local     true when the voice runs on this device
##
## Online voices (Chrome's "Google ...", Edge's "... Online (Natural)",
## Android's "-network") would send every sentence to their maker, so they
## are never offered.

## How natural a voice sounds. Higher is better; NOVELTY is never offered.
enum { NOVELTY = -1, OLD = 0, BASIC = 1, STANDARD = 2, ENHANCED = 3, PREMIUM = 4 }

## Apple's joke and sound-effect voices ("Bad News" sings, "Bubbles" gurgles).
const APPLE_NOVELTY := ["Albert", "Bad News", "Bahh", "Bells", "Boing", "Bubbles", "Cellos", "Deranged", "Good News", "Hysterical", "Jester", "Organ", "Pipe Organ", "Princess", "Superstar", "Trinoids", "Whisper", "Wobble", "Zarvox"]
## Apple's older robotic voices (Eloquence and MacinTalk): kept, but only
## chosen when there is nothing better.
const APPLE_OLD := ["Agnes", "Bruce", "Eddy", "Flo", "Fred", "Grandma", "Grandpa", "Junior", "Kathy", "Ralph", "Reed", "Rocko", "Sandy", "Shelley", "Vicki", "Victoria"]
## The game's words are English, so they are read with an English voice
## whatever language the device is set to.
const LANGUAGE := "en"


## The voices to offer, best first: English, on this device, no novelty
## voices. `device` is a `device_kind` value; `region` is the device's
## locale ("en-gb"), preferred among voices of the same quality.
static func rank(voices: Array, device: String, region: String) -> Array[Dictionary]:
	region = region.replace("_", "-").to_lower()
	var kept: Array[Dictionary] = []
	var seen := {}
	for i in voices.size():
		var v: Dictionary = voices[i]
		var id := str(v.get("id", ""))
		var language := str(v.get("language", "")).replace("_", "-").to_lower()
		if id.is_empty() or seen.has(id) or not language.begins_with(LANGUAGE):
			continue
		if not is_local(v):
			continue
		var q := quality(v, device)
		if q == NOVELTY:
			continue
		seen[id] = true
		kept.append({"id": id, "name": str(v.get("name", id)), "language": language, "quality": q, "order": i,
			"label": label(v, q)})
	kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.quality != b.quality:
			return a.quality > b.quality
		var a_here: bool = a.language == region
		var b_here: bool = b.language == region
		if a_here != b_here:
			return a_here
		return a.order < b.order)
	return kept


static func is_local(v: Dictionary) -> bool:
	if not v.get("local", true):
		return false
	var words := (str(v.get("id", "")) + " " + str(v.get("name", "")) + " " + str(v.get("uri", ""))).to_lower()
	return not ("network" in words or "online" in words)


static func quality(v: Dictionary, device: String) -> int:
	var name := str(v.get("name", ""))
	var uri := str(v.get("uri", "")).to_lower()
	var words := (name + " " + uri + " " + str(v.get("id", ""))).to_lower()
	var apple := device in ["ios", "mac"] or uri.begins_with("com.apple")
	if apple:
		# Chrome on a Mac gives only the name; Safari also gives a uri
		# ending in the voice's name ("com.apple.speech.synthesis.voice.Albert").
		var names := [base_name(name).to_lower(), uri.get_slice(".voice.", 1).replace("_", " ")]
		for n: String in names:
			if not n.is_empty() and APPLE_NOVELTY.any(func(x: String) -> bool: return x.to_lower() == n):
				return NOVELTY
		if "eloquence" in uri or APPLE_OLD.any(func(x: String) -> bool: return x.to_lower() == names[0]):
			return OLD
	if ".premium." in uri or "(premium)" in words:
		return PREMIUM
	# Older iPads called their better voices "...-premium" (now "enhanced").
	if "enhanced" in words or "-premium" in uri:
		return ENHANCED
	if "compact" in words or "espeak" in words:
		return BASIC
	if name.begins_with("Microsoft ") and not "natural" in words:
		return BASIC
	if "natural" in words or "neural" in words:
		return ENHANCED
	return STANDARD


## "Ava (Enhanced)" → "Ava".
static func base_name(name: String) -> String:
	return name.get_slice(" (", 0).strip_edges()


## A short name for the grown-ups' list: "Ava – softer (Enhanced)".
static func label(v: Dictionary, q: int) -> String:
	var name := base_name(str(v.get("name", "")))
	var language := str(v.get("language", "")).replace("_", "-")
	# Android's own voice ids ("en-us-x-sfg-local") mean nothing to a person.
	if name.is_empty() or "-x-" in name:
		name = TranslationServer.translate("English voice") + " (" + language + ")"
	elif name.begins_with("Microsoft "):
		name = name.trim_prefix("Microsoft ").get_slice(" - ", 0).trim_suffix(" Desktop")
	match q:
		PREMIUM:
			return TranslationServer.translate("%s – most natural") % name
		ENHANCED:
			return TranslationServer.translate("%s – softer") % name
		BASIC:
			return TranslationServer.translate("%s – basic") % name
		OLD:
			return TranslationServer.translate("%s – old style") % name
	return name


## True when every voice on offer is basic or older, so a grown-up might
## like to download a softer one.
static func could_be_softer(ranked: Array) -> bool:
	return ranked.is_empty() or int(ranked[0].quality) <= BASIC


## "ios", "mac", "android", "windows" or "other". In a browser the page
## asks the browser (iPads say they are Macs, but have a touch screen).
static func device_kind() -> String:
	if OS.has_feature("web"):
		var kind: Variant = JavaScriptBridge.eval("(function () { try { var ua = navigator.userAgent || ''; if (/Android/i.test(ua)) return 'android'; if (/iPad|iPhone|iPod/.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1)) return 'ios'; if (/Macintosh/.test(ua)) return 'mac'; if (/Windows/.test(ua)) return 'windows'; } catch (e) {} return 'other'; })()", true)
		return kind if kind is String else "other"
	match OS.get_name():
		"iOS":
			return "ios"
		"macOS":
			return "mac"
		"Android":
			return "android"
		"Windows":
			return "windows"
	return "other"


## Steps for a grown-up to download a softer voice on this kind of device.
static func how_to_get(device: String, in_browser: bool) -> String:
	var steps := ""
	match device:
		"ios":
			steps = TranslationServer.translate("On the iPad or iPhone, open Settings, then Accessibility, Spoken Content (on some versions Read & Speak), Voices, English. Pick a voice marked Enhanced or Premium (Ava, Zoe and Evan are gentle) and tap to download it. It is free and works without the internet.")
		"mac":
			steps = TranslationServer.translate("On the Mac, open System Settings, then Accessibility, Spoken Content, System voice, Manage Voices. Download an English voice marked Enhanced or Premium. It is free and works without the internet.")
		"android":
			steps = TranslationServer.translate("On the tablet, open Settings, then Accessibility, Text-to-speech output (on some tablets under General management or Languages). Choose Speech Services by Google as the preferred engine, open its settings, then Install voice data, English, and download a voice. It is free and works without the internet.")
		"windows":
			steps = TranslationServer.translate("On the computer, open Settings, then Time & language, Speech, and add an English voice under Manage voices.")
		_:
			steps = TranslationServer.translate("Look in this device’s accessibility settings for text-to-speech voices and download an English one that works without the internet.")
	if in_browser:
		steps += " " + TranslationServer.translate("Then reload this page, come back here and choose Look for new voices.")
	else:
		steps += " " + TranslationServer.translate("Then come back here and choose Look for new voices.")
	return steps
