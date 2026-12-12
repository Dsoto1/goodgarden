class_name Gifts
extends RefCounted
## Picking wildflowers and giving them away. The child picks flowers from the
## meadow clumps (up to five at a time) and carries the little bunch in their
## hand; then anyone they can talk to (neighbours, friends in the wider world,
## travellers on the roads) takes it gladly instead of talking, the first
## time they are tapped. Unscored: the only point is a smile.

const MAX := 5
const FACT := "player.flowers"
const THANKS := [
	"Flowers, for me? Thank you! I'll put them in water straight away.",
	"Oh, how lovely! They smell of summer. Thank you, my dear.",
	"What a kind thought. You've made my whole day brighter!",
	"For me? Thank you! I'll keep one in my button hole all day.",
]
const PROMPT := "Give the flowers"


static func count() -> int:
	return int(WorldState.get_fact(FACT, 0))


## Picks one flower (if the child's hands aren't full). Returns how many now.
static func pick(tree: SceneTree) -> int:
	var n := mini(count() + 1, MAX)
	WorldState.set_fact(FACT, n)
	_show_bunch(tree)
	return n


## Gives the bunch to whoever `target` belongs to (named `who`).
static func give(target: Interactable) -> void:
	var tree := target.get_tree()
	var who := target.gift_name
	WorldState.set_fact(FACT, 0)
	WorldState.set_fact("play.gift_day", Days.current_day) # ticks a letter's "give flowers" job
	_show_bunch(tree)
	var owner := target.get_parent()
	if owner is Wanderer:
		(owner as Wanderer).pause_for(5.0)
	AudioService.play("pet")
	AnimalMoments.hearts(owner as Node3D, Vector3(0, 2.0, 0))
	tree.call_group("main", "show_caption", "%s: %s" % [who.left(1).to_upper() + who.substr(1), TranslationServer.translate(THANKS.pick_random())], 4.5)
	var ref := "gift_%s_%d" % [who.to_snake_case(), Days.current_day]
	if not Journal.has_entry("work", ref):
		Journal.add("work", TranslationServer.translate("I gave a bunch of wildflowers to %s.") % who, ref)


## The bunch in the child's hand matches how many flowers they carry.
static func _show_bunch(tree: SceneTree) -> void:
	var player := tree.get_first_node_in_group("player") as Player
	if player and player.model is CharacterModel:
		(player.model as CharacterModel).hold_flowers(count())
