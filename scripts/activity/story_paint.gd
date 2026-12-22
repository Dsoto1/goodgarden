extends RefCounted
## The same standee and silhouette follow a figure from the telling to
## the child's hands. Matching still uses the original interchangeable kinds.

const Story := preload("res://scripts/ui/storybook.gd")
enum Pose { WELCOME, BLESS, SLEEP, EMBRACE, RISEN, MAGDALENE }
const COVERS := [
	"creation", "noah", "nativity", "fishers",
	"calming_storm", "five_thousand", "jesus_and_children", "zacchaeus",
	"empty_tomb", "good_shepherd", "lost_sheep", "good_samaritan",
	"sower", "mustard_seed", "leaven", "forgiving_father",
]
const PLAYERS := {
	"jesus": 0, "mary": 1, "joseph": 2, "angel": 3,
	"simon": 6, "james": 7, "john": 8, "andrew": 9, "philip": 10, "zacchaeus": 11,
	"boy": 14, "mother": 15, "mary_o": 16, "mary_m": 19,
	"noah": 18, "wife": 19, "man": 20, "sower": 22,
	"father": 24, "older": 25, "younger": 26, "samaritan": 27, "traveler": 28,
	"innkeeper": 29, "priest": 30, "levite": 31, "sheep": 32, "lost": 32,
	"donkey": 33, "manger": 34, "dove": 35, "friend_a": 8, "friend_b": 7,
}
# Several pieces share a role, but wear different coats.
const COSTUMES := {
	"shepherd": {"cloth_cream": 4, "cloth_tan": 4, "cloth_brown": 5, "cloth_green": 17},
	"child": {"cloth_red": 12, "cloth_gold": 13, "cloth_green": 14},
	"friend": {"cloth_brown": 6, "cloth_blue": 7, "cloth_green": 8},
	"disciple": {"cloth_brown": 6, "cloth_blue": 7},
	"woman": {"cloth_green": 21, "cloth_purple": 23},
}


static func illustration(id: String) -> AtlasTexture:
	var index := COVERS.find(id)
	if index < 0:
		return null
	var image := Story.cell("parables", index, 4, 4)
	image.region = image.region.grow(-2)
	return image


static func actor(role: String, cloth: String) -> int:
	if COSTUMES.has(role):
		return COSTUMES[role].get(cloth, -1)
	return PLAYERS.get(role, -1)


## Hold only the sheets used by this scene. No new crops per animation frame.
static func tile(ci: CanvasItem, sheet_name: StringName, index: int, columns: int, rows: int, rect: Rect2, silhouette := false) -> void:
	var sheet: Texture2D = ci.get_meta(sheet_name) if ci.has_meta(sheet_name) else null
	if not sheet:
		sheet = Story.art(sheet_name)
		ci.set_meta(sheet_name, sheet)
	var cell := sheet.get_size() / Vector2(columns, rows)
	var src := Rect2(Vector2(index % columns, index / columns) * cell, cell)
	if not silhouette:
		ci.draw_texture_rect_region(sheet, Rect2(rect.position + Vector2(1, 2), rect.size), src, Color(0.11, 0.05, 0.02, 0.38))
	ci.draw_texture_rect_region(sheet, rect, src, Color(0.22, 0.16, 0.11, 0.58) if silhouette else Color.WHITE)


## Only stories need this sheet. The last piece releases
## it after play. Drawing moving figures just submits a source rectangle.
static func figure(ci: CanvasItem, role: String, cloth: String, shape: String, size: Vector2, outline: bool) -> bool:
	var index := actor(role, cloth)
	if index < 0:
		return false
	var h := size.y
	if shape == "child" or shape == "short":
		h *= 0.78
	var w := minf(size.x, h * 112.0 / 156.0)
	var dest := Rect2((size.x - w) * 0.5, size.y - h, w, h)
	if role == "mary_m" or (role == "jesus" and cloth == "white"):
		var pose := Pose.MAGDALENE if role == "mary_m" else Pose.RISEN
		tile(ci, &"poses", pose, 3, 2, Rect2((size.x - h) * 0.5, 0, h, h), outline)
	else:
		tile(ci, &"figures", index, 6, 6, dest, outline)
	return true
