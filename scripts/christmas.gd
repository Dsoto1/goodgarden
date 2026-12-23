class_name Christmas
extends RefCounted
## Christmas Mode: a switch for the grown-ups (Parents, Settings) that dresses
## the whole valley for Christmas. Snow lies and falls, the houses are lit, and
## there are carols, but the days, their letters and the jobs go on exactly as
## they would. Nothing about it is written into a garden's days, so turning it
## off brings the valley's own season straight back.
##
## What reads the switch:
##   Days          how much snow lies and falls (and that it never rains)
##   World         the winter light, and ChristmasTown, which hangs everything up
##   CharacterModel, PetModel  warm hats and scarves
##   MusicBox      carols

## The setting, shared by every garden on the device.
const KEY := "christmas_mode"
## What the child has hung on the big tree, in order (kept in their garden).
const HUNG := "christmas.hung"
## The day the child last opened a present at home, and how many so far.
const PRESENT := "christmas.present_day"
const PRESENTS := "christmas.presents"
## A house says where its trimmings go (`house`), so whatever builds it stays
## the one place that knows its shape.
const HOUSE := &"christmas_house"


static func on() -> bool:
	return bool(Settings.get_value(KEY))


## The season's name, for the day chip and the calendar.
static func season() -> String:
	return "Christmas" if on() else Days.season()


## What someone wears in the snow: a knitted hat, unless theirs is a warm one
## already, and a scarf to match. What the child wears is for the child to say.
static func dressed(look: Dictionary) -> Dictionary:
	if not on() or look.get("own_clothes", false):
		return look
	const WOOL := ["cloth_red", "pine", "cloth_blue", "cloth_gold", "cloth_purple"]
	var out := look.duplicate()
	var k := absi((str(look.get("person", "")) + str(look.get("hair", "")) + str(look.get("shirt", ""))).hash()) % WOOL.size()
	if WOOL[k] == look.get("shirt", ""):
		k = (k + 1) % WOOL.size()
	out.scarf = WOOL[k]
	if str(look.get("hat", "")) in ["", "straw", "crown", "bow", "kerchief"] and look.get("person", "") != "tobias":
		out.hat = "bobble"
		out.hat_color = WOOL[k]
	return out


## Marks `root` as a house to dress. Measured from its middle, front to +Z:
## `half` how far the roof's edge reaches either side, `low` and `ridge` how
## high that edge starts and ends, `edge` how far forward it hangs, `front`
## where the wall is, `door` and `windows` the middles of those on it. A house
## whose roof slopes to the street (`straight`) has a level edge instead.
static func house(root: Node3D, shape: Dictionary) -> void:
	root.set_meta(HOUSE, shape)
