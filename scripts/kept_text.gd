extends RefCounted
## The save text of a list that grows at the end (the journal, the grown-ups'
## notes). A garden is saved after nearly everything a child does, and after a
## few months writing out all its old pages again took longer than drawing the
## frame. So each entry's text is made once and kept. An old page that did
## change gives a different hash, and then everything is written anew.

var _texts := PackedStringArray()
var _hash := 0


func of(entries: Array) -> String:
	if _texts.size() > entries.size() or entries.slice(0, _texts.size()).hash() != _hash:
		_texts.clear()
	for i in range(_texts.size(), entries.size()):
		_texts.append(JSON.stringify(entries[i]))
	_hash = entries.hash()
	return "[%s]" % ",".join(_texts)
