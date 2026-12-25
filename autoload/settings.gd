extends Node
## AccessibilitySettings plus the few grown-up preferences.
##
## Stored per device in user://settings.json, separate from the save file, so a
## child's comfort settings (text size, read-aloud, reduced motion) survive
## starting a new garden.
##
## A browser copies user:// to its own storage a moment later, and Safari may
## stop doing even that after a long time in the background. There a second
## copy is written at once, beside the gardens' (web_checkpoint.gd), so a
## choice made just before the page closes is still there next time.

signal changed(key: String)

const PATH := "user://settings.json"
const FORMAT := 2
const DEFAULTS := {
	"family_links": {},
	"family_tree": [],
	"households": {},
	"tree_readers": {},
	"learning_family": {}, # units, kept weeks and learning days, for all children here (LearningPlan)
	"learning_waiting": {}, # plans made while a child's garden was closed; they move in when it opens
	"text_scale": 1.0, # 1.0 .. 1.6
	"read_aloud": false, # the family can opt in to the device's reading voice
	"reading_voice": "", # a voice id the family chose; "" = the best voice on this device
	"reduced_motion": false,
	"volume_master": 0.8,
	"volume_ambience": 0.7,
	"volume_effects": 0.7,
	"volume_instruments": 0.7,
	"volume_voice": 1.0,
	"volume_music": 0.6,
	"parents_intro_seen": false, # the grown-ups' page opens on "About" the first time
	"guide_bird": true, # a little bird shows the way to the next job
	"bedtime_prayer": true, # a short prayer when the child rests for the night
	"snap_tolerance": 56.0, # pixels; generous by default for small fingers
	"scenery_quality": "auto", # auto | high | medium | low (see Quality)
	"picture_level": 0, # how far "auto" had to step down on this device, -1 for finer (see FrameBudget)
	"picture_finest": -1, # 0 once the finer picture proved too much for this device
	"real_world_invitations": true,
	"work_level": "younger", # younger (about 5-7) | older (about 8-10): how much each activity asks
	"session_minutes": 0, # 0 = no gentle rest reminder
	"pets_follow": true, # a pet the child chooses may walk along
	"christmas_mode": false, # the whole valley dressed for Christmas, whatever the day (see Christmas)
}

## Tests turn this off so they never touch the developer's real settings file.
var persist := true
var garden_active := false
const PERSONAL := ["work_level", "guide_bird", "bedtime_prayer", "real_world_invitations", "session_minutes", "pets_follow"]

var _values: Dictionary = DEFAULTS.duplicate(true)

## Like web_checkpoint.gd: only this constant goes to eval, the settings cross
## as a string. A copy that can't be renewed is dropped, so that it never
## hides newer choices in the file.
const WEB := """
window.goodGardenSettings = window.goodGardenSettings || (() => {
  const key = 'the-good-garden:settings';
  return {
    read() { try { return localStorage.getItem(key) || ''; } catch { return ''; } },
    write(text) {
      try { localStorage.setItem(key, text); }
      catch { try { localStorage.removeItem(key); } catch {} }
    }
  };
})();
"""
var _quick: JavaScriptObject # the browser's own copy


func _ready() -> void:
	load_settings()


func get_value(key: String) -> Variant:
	if garden_active and key in PERSONAL:
		var fallback: Variant = DEFAULTS[key] if SaveService.active_slot() > 1 else _values[key]
		var v: Variant = WorldState.get_fact("family.settings." + key, fallback)
		return int(v) if key == "session_minutes" else v
	return _values[key] if _values.has(key) else DEFAULTS.get(key)


func device_value(key: String) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant) -> void:
	assert(DEFAULTS.has(key), "Unknown setting: %s" % key)
	if garden_active and key in PERSONAL:
		if get_value(key) != value:
			WorldState.set_fact("family.settings." + key, value)
			changed.emit(key)
		return
	if _values.get(key) == value:
		return
	_values[key] = value
	changed.emit(key)
	save_settings()


func reset_to_defaults() -> void:
	_values = DEFAULTS.duplicate(true)
	for key: String in DEFAULTS:
		changed.emit(key)
	save_settings()


func load_settings() -> void:
	if not persist:
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB, true)
		_quick = JavaScriptBridge.get_interface("goodGardenSettings")
	var file := FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else ""
	var stored := newest(str(_quick.read()) if _quick else "", file)
	if not stored.is_empty():
		apply_stored(stored)


## The quick copy is written with every change, so it is never older than the
## file. The file still counts for a family who last played before there was one.
static func newest(quick: String, file: String) -> Dictionary:
	for text: String in [quick, file]:
		var json := JSON.new()
		if not text.is_empty() and json.parse(text) == OK and json.data is Dictionary:
			return json.data
	return {}


## Takes values from a stored settings dictionary, ignoring unknown or
## mistyped entries and upgrading older keys.
func apply_stored(parsed: Dictionary) -> void:
	for key: String in DEFAULTS:
		# Earlier files wrote every default when *any* setting changed.
		# Their read_aloud=true cannot establish a choice to hear the voice.
		if key == "read_aloud" and parsed.has(key) and parsed.get("format") not in [FORMAT, float(FORMAT)]:
			_values[key] = false
		elif parsed.has(key) and typeof(parsed[key]) == typeof(DEFAULTS[key]):
			_values[key] = parsed[key]
		elif parsed.has(key) and DEFAULTS[key] is float and parsed[key] is int:
			_values[key] = float(parsed[key])
		elif DEFAULTS[key] is int and parsed.get(key) is float and is_finite(parsed[key]) and parsed[key] == int(parsed[key]):
			# JSON reads the grown-up's rest reminder back as a float.
			_values[key] = int(parsed[key])
	# Older settings files had a single "less detail" switch.
	if not parsed.has("scenery_quality") and parsed.get("lush_detail", true) == false:
		_values["scenery_quality"] = "low"


func save_settings() -> void:
	if not persist:
		return
	var text := JSON.stringify(_values.merged({"format": FORMAT}), "\t")
	if _quick:
		_quick.write(text)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(text)
