extends RefCounted
## Godot writes user:// on Web to memory before syncing it to IndexedDB.
## Keep one small synchronous recovery copy on the same origin so closing
## the tab before that sync completes does not undo the last action.
##
## Only this constant program goes to eval. Garden content (including any
## nickname) crosses the bridge as a string argument, never as source code.
## Storage access itself can throw in a sandbox or private browser.
const INSTALL := """
window.goodGardenCheckpoint = (() => {
  const key = 'the-good-garden:garden_1';
  let previous = null;
  return {
    read() {
      try {
        previous = localStorage.getItem(key);
        return previous || '';
      } catch { return ''; }
    },
    changed() {
      try { return localStorage.getItem(key) !== previous; } catch { return false; }
    },
    write(text) {
      try {
        const stored = localStorage.getItem(key);
        if (stored !== previous) return 'changed';
        localStorage.setItem(key, text);
        previous = text;
        return 'ok';
      } catch { return 'unavailable'; }
    },
    clear() {
      try { localStorage.removeItem(key); previous = null; } catch {}
    }
  };
})();
"""

var _store: JavaScriptObject
var _started := false


func read() -> String:
	if not _started:
		_started = true
		JavaScriptBridge.eval(INSTALL, true)
		_store = JavaScriptBridge.get_interface("goodGardenCheckpoint")
	return str(_store.read()) if _store else ""


func changed() -> bool:
	return _store != null and _store.changed()


func write(text: String) -> String:
	return str(_store.write(text)) if _store else "unavailable"


func clear() -> void:
	if not _started:
		read()
	if _store:
		_store.clear()
