extends RefCounted
## The same clues on the map and the bough as in the three-tree paintings.
## Only the page holding the portraits keeps this one small sheet alive.
const CELLS := ["math", "reading", "scripture", "spelling", "writing", "geography",
	"music", "art", "practical", "science", "nature", "orchard"]


static func tree(subject: String) -> AtlasTexture:
	var cell := CELLS.find(subject)
	if cell < 0:
		cell = CELLS.find("orchard")
	var picture := AtlasTexture.new()
	picture.atlas = load("res://assets/orchard_painted/portraits.webp")
	picture.region = Rect2(256 * (cell % 4) + 2, 256 * (cell / 4) + 2, 252, 252)
	picture.filter_clip = true
	return picture
