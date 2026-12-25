extends RefCounted
## Where the Parent Academy keeps its papers: small files of its own, beside
## the gardens and never inside them. A garden's save, its schema and its
## backups stay exactly as they are, and removing this folder takes nothing
## from any child.
##
##   user://academy/family.json           units, templates, favourites, rest days
##   user://academy/child_<identity>.json one child's plan and records
##
## The identity is Family.identity: the garden's place and its branch. Starting
## a garden over gives it a new branch, so a new child never inherits a plan.
##
## A write goes to a second file first, is read back, and only then takes the
## old one's place; the one before is kept as ".previous" and is used when the
## newest can't be read. A file from a later version is never written over.

const FORMAT := 1
const MAX_BYTES := 4194304

## Tests and the preview keep their papers somewhere else.
static var folder := "user://academy"


static func child_file(identity: String) -> String:
	return "child_%s.json" % identity.validate_filename()


## {"data": {...}, "status": "ok" | "new" | "restored" | "damaged" | "newer"}
static func read(file: String) -> Dictionary:
	var path := folder.path_join(file)
	var found := false
	for place: String in [path, path + ".previous"]:
		if not FileAccess.file_exists(place):
			continue
		found = true
		var data := _parse(place)
		if data.is_empty():
			continue
		if int(data.format) > FORMAT:
			return {"data": {}, "status": "newer"}
		return {"data": data, "status": "ok" if place == path else "restored"}
	return {"data": {}, "status": "damaged" if found else "new"}


static func _parse(place: String) -> Dictionary:
	var file := FileAccess.open(place, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var format: Variant = json.data.get("format")
	return json.data if format is float and format >= 1 else {}


static func write(file: String, data: Dictionary) -> bool:
	var path := folder.path_join(file)
	var pending := path + ".tmp"
	# A newer Academy wrote this one: leave it alone.
	if FileAccess.file_exists(path) and int(_parse(path).get("format", 0)) > FORMAT:
		return false
	var text := JSON.stringify(data.merged({"format": FORMAT}, true))
	if text.to_utf8_buffer().size() > MAX_BYTES or DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var out := FileAccess.open(pending, FileAccess.WRITE)
	if out == null:
		return false
	out.store_string(text)
	out.close()
	if FileAccess.get_file_as_string(pending) != text:
		DirAccess.remove_absolute(pending)
		return false
	# A damaged file must not push out the good one kept behind it.
	if FileAccess.file_exists(path) and not _parse(path).is_empty():
		DirAccess.rename_absolute(path, path + ".previous")
	return DirAccess.rename_absolute(pending, path) == OK


static func remove(file: String) -> void:
	var path := folder.path_join(file)
	for place: String in [path, path + ".tmp", path + ".previous"]:
		if FileAccess.file_exists(place):
			DirAccess.remove_absolute(place)


# --- For a garden's backup (docs/design/PARENT_ACADEMY.md) ------------------------------

## One child's papers as plain data, to travel inside a backup. {} when there
## are none that can be read.
static func pack(identity: String) -> Dictionary:
	return read(child_file(identity)).data


## Puts papers from a backup in place for the garden they were restored into,
## which may have another identity than before. The ones there now stay behind
## as the copy before. False when they are not papers, or are too new.
static func unpack(identity: String, data: Variant) -> bool:
	if not data is Dictionary or number(data.get("format"), 0, 1 << 30, 0) < 1 or int(data.format) > FORMAT:
		return false
	return write(child_file(identity), data)


# --- Reading a value that may be damaged ----------------------------------------------

static func text(value: Variant, limit: int) -> String:
	return value.strip_edges().left(limit) if value is String else ""


static func number(value: Variant, low: int, high: int, fallback: int) -> int:
	return clampi(int(value), low, high) if (value is int or (value is float and is_finite(value))) else fallback


static func one_of(value: Variant, choices: Array) -> String:
	return value if value is String and value in choices else choices[0]


static func strings(value: Variant, limit := 500) -> Array:
	var out := []
	for v: Variant in value if value is Array else []:
		if v is String and not v in out and out.size() < limit:
			out.append(v)
	return out


static func dictionaries(value: Variant) -> Array:
	return value.filter(func(v: Variant) -> bool: return v is Dictionary) if value is Array else []
