extends RefCounted
## Hands a file to the family from the browser, and takes one back.
##
## An iPad or a phone gets its own share sheet ("Save to Files", AirDrop,
## Mail). Everything else gets an ordinary download. Both need the tap that
## asked for them, so call these straight from a button.
##
## Only this constant program goes to eval; the garden crosses as an argument.
const INSTALL := """
window.goodGardenFiles = {
  give(text, name, done) {
    const file = new File([text], name, { type: 'application/json' });
    const load = () => {
      const a = document.createElement('a');
      a.href = URL.createObjectURL(file);
      a.download = name;
      document.body.append(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(a.href), 60000);
      done('downloaded');
    };
    let sheet = false;
    try { sheet = navigator.maxTouchPoints > 1 && navigator.canShare({ files: [file] }); } catch {}
    if (!sheet) return load();
    navigator.share({ files: [file] }).then(() => done('shared'), why => why && why.name === 'AbortError' ? done('cancelled') : load());
  },
  pick(done, limit) {
    // Safari forgets a file box that isn't part of the page.
    const el = document.createElement('input');
    el.type = 'file';
    el.accept = '.json,application/json';
    el.style.display = 'none';
    el.oncancel = () => el.remove();
    el.onchange = async () => {
      const file = el.files[0];
      el.remove();
      try { done(file && file.size <= limit ? await file.text() : ''); }
      catch { done(''); }
    };
    document.body.append(el);
    el.click();
  }
};
"""

static var _done: JavaScriptObject # kept, or the answer has nowhere to go


static func _page(answer: Callable) -> JavaScriptObject:
	JavaScriptBridge.eval(INSTALL, true)
	_done = JavaScriptBridge.create_callback(func(args: Array) -> void: answer.call(str(args[0])))
	return JavaScriptBridge.get_interface("goodGardenFiles")


## `answer` hears "shared", "cancelled" or "downloaded".
static func give(text: String, filename: String, answer: Callable) -> void:
	var page := _page(answer) # first: this makes the _done that goes along
	page.give(text, filename, _done)


## `answer` gets the file's text, or "" when it is too big or unreadable.
static func pick(limit: int, answer: Callable) -> void:
	var page := _page(answer)
	page.pick(_done, limit)
