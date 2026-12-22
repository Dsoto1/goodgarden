class_name WebLoading
extends RefCounted
## Talks to the loading picture in the game's Web page (html/shell.html).
## The page shows a growing seedling while the game downloads and keeps it
## up until the title is ready. While a garden opens, the game's own work
## holds the browser's main thread, so the flower above the game's painting sways
## and changes its line by CSS animation alone, which the browser keeps
## running without the main thread.
##
## Does nothing outside the browser, or in a page without that picture.
## Only constant programs go to eval; words cross as arguments.


static func _api() -> JavaScriptObject:
	if not OS.has_feature("web"):
		return null
	if not JavaScriptBridge.eval("typeof window.goodGardenLoading === 'object'", true):
		return null
	return JavaScriptBridge.get_interface("goodGardenLoading")


## The title is on screen: let the download picture go.
static func title_ready() -> void:
	var api := _api()
	if api:
		api.ready()


## Cover the page while a garden opens. `still` keeps the picture still.
static func show_garden_cover(title: String, lines: Array[String], still: bool) -> bool:
	var api := _api()
	return api != null and api.show(title, "\n".join(lines), still) == true


static func hide_garden_cover() -> void:
	var api := _api()
	if api:
		api.hide()
