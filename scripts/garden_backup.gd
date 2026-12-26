extends RefCounted
## An integrity check catches accidental edits and truncated transfers.
## Plain JSON. Only load family files from trusted devices.
const FORMAT := "good-garden-family-1"
const MAX_BYTES := 16777216


## `family` is what the gardens share: the Parent Academy's units, kept weeks
## and favourites (LearningPlan.family). It stands beside the gardens, where a
## game from before Christmas 2026 passes over it.
static func pack(gardens: Array, family := {}) -> String:
	var payload := JSON.stringify(gardens)
	var copy := {"format": FORMAT, "payload": payload, "checksum": payload.sha256_text()}
	if not family.is_empty():
		copy.family = JSON.stringify(family)
		copy.family_checksum = str(copy.family).sha256_text()
	return JSON.stringify(copy)


## {} for a copy without it, and when it isn't whole. The gardens still are.
static func family_of(text: String) -> Dictionary:
	var copy := SaveService._decode(text) if text.length() <= MAX_BYTES else {}
	var kept: Variant = copy.get("family")
	return SaveService._decode(kept) if kept is String and kept.sha256_text() == copy.get("family_checksum") else {}


static func unpack(text: String) -> Array:
	if text.to_utf8_buffer().size() > MAX_BYTES:
		return []
	var wrapper := SaveService._decode(text)
	if wrapper.get("format") != FORMAT or not wrapper.get("payload") is String:
		return []
	var payload: String = wrapper.payload
	if payload.sha256_text() != wrapper.get("checksum"):
		return []
	var json := JSON.new()
	if json.parse(payload) != OK or not json.data is Array or json.data.size() > SaveService.GARDENS:
		return []
	for data: Variant in json.data:
		if not data is Dictionary or data.get("schema_version") != SaveService.SCHEMA_VERSION or SaveService.migrate(data).is_empty():
			return []
		if not data.world.get("player.name", "") is String or not data.invitations.get("pending_id", "") is String:
			return []
		for entry: Dictionary in data.journal:
			if not entry.kind is String or not entry.ref is String or not entry.text is String or not entry.get("tried", false) is bool:
				return []
		for item: Variant in data.observations:
			if not item is Dictionary:
				return []
	return json.data


static func vacant() -> int:
	for slot in range(1, SaveService.GARDENS + 1):
		if SaveService.garden_info(slot).is_empty():
			return slot
	return 0


## Only callable from the title. Never swap the active save path or load a
## child's state just to restore a file.
static func install(slot: int, data: Dictionary) -> bool:
	if Settings.garden_active or slot < 1 or slot > SaveService.GARDENS or not SaveService.garden_info(slot).is_empty():
		return false
	if unpack(pack([data])).is_empty():
		return false
	var copy := data.duplicate(true)
	copy.revision = 1
	# Restoring a garden never restores sharing permissions.
	copy.world["family.branch"] = Crypto.new().generate_random_bytes(12).hex_encode()
	var text := JSON.stringify(copy)
	var path := SaveService.garden_path(slot)
	var tmp := path + ".restore"
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(tmp) != text or not SaveService.garden_info(slot).is_empty():
		DirAccess.remove_absolute(tmp)
		return false
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""
		window.goodGardenRestore = ({ save(slot, text) {
		  try {
		    const key = 'the-good-garden:garden_' + slot;
		    if (localStorage.getItem(key) !== null) return false;
		    localStorage.setItem(key, text);
		    return localStorage.getItem(key) === text;
		  } catch { return false; }
		} })
		""", true)
		if not JavaScriptBridge.get_interface("goodGardenRestore").save(slot, text):
			DirAccess.remove_absolute(tmp)
			return false
	var moved := DirAccess.rename_absolute(tmp, path) == OK
	return (moved or OS.has_feature("web")) and SaveService.garden_data(slot) == SaveService._decode(text)
