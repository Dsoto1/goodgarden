extends RefCounted
## One sheet, loaded only while a caller holds a keepsake.
const REGIONS := {
	"apple": Rect2(0, 0, 512, 492), "book": Rect2(512, 0, 512, 462),
	"oak": Rect2(1024, 0, 512, 480), "bird": Rect2(0, 492, 512, 532),
	"tools": Rect2(512, 462, 512, 562), "bookmark": Rect2(1024, 480, 512, 544),
}


static func picture(id: String) -> AtlasTexture:
	if not REGIONS.has(id):
		return null
	var piece := AtlasTexture.new()
	piece.atlas = load("res://assets/orchard_painted/keepsakes.webp")
	piece.region = REGIONS[id]
	piece.filter_clip = true
	return piece
