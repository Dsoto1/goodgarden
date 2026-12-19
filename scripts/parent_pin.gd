extends RefCounted
## A local family gate, not encryption. Never put credentials in garden data.
const PATH := "user://parent-access.json"
const WEB := """
window.goodGardenPin = (() => {
 const key = 'the-good-garden:parent-access';
 return {
   read() { try { return localStorage.getItem(key) || ''; } catch { return '!'; } },
   write(value) {
     try {
       localStorage.setItem(key, value);
       return localStorage.getItem(key) === value;
     } catch { return false; }
   }
 };
})()
"""
static var failures := 0
static var wait_until := 0


static func read() -> String:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB, true)
		return JavaScriptBridge.get_interface("goodGardenPin").read()
	if not FileAccess.file_exists(PATH):
		return ""
	var value := FileAccess.get_file_as_string(PATH)
	return value if not value.is_empty() else "!"


static func valid(pin: String) -> bool:
	if pin.length() != 6:
		return false
	for i in pin.length():
		if pin.unicode_at(i) < 48 or pin.unicode_at(i) > 57:
			return false
	return true


static func record(pin: String, recovery: String) -> String:
	if not valid(pin) or recovery.length() != 16:
		return ""
	var salt := Crypto.new().generate_random_bytes(16).hex_encode()
	return JSON.stringify({"salt": salt, "pin": (salt + pin).sha256_text(), "recovery": (salt + recovery).sha256_text()})


static func check(saved: String, answer: String) -> bool:
	if Time.get_ticks_msec() < wait_until:
		return false
	var data := SaveService._decode(saved)
	var code := answer.strip_edges().to_lower().replace("-", "")
	var field := "pin" if valid(code) else "recovery"
	if data.has("salt") and (field == "pin" or code.length() == 16) and data.get(field) == (str(data.salt) + code).sha256_text():
		failures = 0
		return true
	failures += 1
	if failures >= 5:
		wait_until = Time.get_ticks_msec() + 30000
		failures = 0
	return false


static func store(value: String, expected: String) -> bool:
	if read() != expected:
		return false
	if OS.has_feature("web"):
		return JavaScriptBridge.get_interface("goodGardenPin").write(value)
	if value.is_empty():
		return DirAccess.remove_absolute(PATH) == OK
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if not f:
		return false
	f.store_string(value)
	f.close()
	return FileAccess.get_file_as_string(PATH + ".tmp") == value and DirAccess.rename_absolute(PATH + ".tmp", PATH) == OK
