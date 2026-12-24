extends RefCounted
## Numbered like Visits. Each work surface has a reason to play and a
## sentence the child can come back to. The last six use existing job rooms.
const Story := preload("res://scripts/ui/storybook.gd")
const REF := "room_picture_"
const ROOMS := {
	1: ["basket", 0, "Pack a honey picnic", "I packed a picnic to share with the beekeeper.", "honey loaf_round apple", "pear pretzel cheese"],
	2: ["bells", 1, "Ring the garden bells", "I rang the bells for the garden birds.", "bird flower butterfly"],
	3: ["sew", 2, "Sew a quilt for the cradle", "I stitched a patchwork quilt for a baby.", "star"],
	4: ["pairs", 3, "Find the clock’s twins", "I matched the little treasures in the cuckoo clock.", "bird acorn leaf"],
	5: ["sew", 4, "Make the lamb a scarf", "I made a soft scarf to keep the little lamb warm.", "heart"],
	6: ["trail", 5, "Sail home past the reeds", "I sailed a little boat safely home.", "boat home"],
	7: ["basket", 6, "Grow a sunflower", "I tucked in a seed and helped it grow.", "bean_seed water sun", "leaf_mint apple pebble"],
	8: ["mill", 7, "Turn the windmill", "I turned the sails to grind flour for the bakery.", "sails"],
	9: ["mill", 8, "Turn the water wheel", "I used the river to grind flour for the bakery.", "wheel"],
	10: ["peek", 9, "Find the three chicks", "I found three chicks and tucked them into the nest.", "chick hay"],
	11: ["trail", 10, "Light the way out of the woods", "I lit a path for the woodcutter.", "lantern home"],
	12: ["mill", 7, "Grind the harvest wheat", "I ground the harvest wheat for tomorrow’s bread.", "stone"],
	13: ["basket", 4, "Pack lunch for the flock", "I gathered a basket of hay and apples for the sheep.", "hay apple water", "pie_slice cheese pretzel"],
	14: ["pairs", 7, "Match the seed packets", "I sorted the seed packets for planting day.", "bean_seed grain corn"],
	15: ["basket", 9, "Feed the little hens", "I brought the hens grain and fresh water.", "grain corn water", "hook ribbon rope"],
	16: ["peek", 9, "Find the hidden eggs", "I found the hens’ eggs in the straw.", "egg hay"],
	17: ["pairs", 5, "Find Mr. Finn’s pairs", "I helped Mr. Finn sort his fishing things.", "hook minnow rope"],
	18: ["peek", 12, "Find the sparkling stones", "I found three crystals under the mountain.", "star pebble"],
	19: ["trail", 13, "Join the mountain stars", "I traced a shining path over the peaks.", "star moon"],
	20: ["quiet", 14, "Light a candle for someone", "I stopped to pray for someone at the abbey.", "home heart pets"],
	21: ["pairs", 6, "Match the fragrant leaves", "I matched the leaves for the abbey herb garden.", "leaf_sage leaf_bay leaf_mint"],
	22: ["bells", 1, "Call the abbey to supper", "I rang the supper bells for the brothers.", "bread water apple"],
	23: ["basket", 5, "Pack a sailor’s supper", "I packed supper for a sailor coming in from the cold.", "fish loaf_long cheese", "rope anchor hook"],
	24: ["sew", 5, "Make a flag for the ship", "I stitched a flag for Captain Mara.", "boat"],
	25: ["peek", 15, "Find the hidden pearls", "I found three pearls in the shells by the sea.", "pearl shell"],
	26: ["basket", 5, "Help mend the boat", "I helped the boat builder mend a little boat.", "plank nail hammer", "anchor loaf_round fish"],
	27: ["trail", 13, "Chart a course to the harbour", "I drew a safe route past the islands.", "boat lantern"],
	28: ["trail", 10, "Guide the boat to the light", "I helped a boat find the lighthouse.", "lantern boat"],
	29: ["sew", 2, "Make a pocket for Tom", "I stitched a pocket for Tom’s little treasures.", "leaf"],
	30: ["bells", 1, "Ring for the supper guests", "I welcomed three guests to supper.", "sheep dog cat"],
	31: ["basket", 6, "Gather a bright bouquet", "I made a bouquet for the city florist.", "flower_yellow flower_red flower_blue", "leaf_oak plum pumpkin"],
	32: ["pairs", 0, "Match the market baskets", "I put the market fruit into pairs.", "apple pear plum"],
	33: ["sew", 11, "Design a toy blanket", "I made a blanket for two sleepy toy rabbits.", "bunny"],
	34: ["pairs", 12, "Pair the jeweller’s charms", "I matched the charms for a bracelet.", "star heart moon"],
	35: ["peek", 11, "Find the inn’s sleepy rabbits", "I found three sleepy rabbits at the inn.", "bunny handled_basket"],
	36: ["quiet", 14, "Pray for the village", "I prayed for the village in the cathedral.", "village bread chapel"],
	37: ["trail", 13, "Draw the crown in the stars", "I traced a crown in the castle sky.", "star castle"],
	38: ["pairs", 3, "Match the signs of the day", "I found the morning and evening pictures in the tower clock.", "sun moon star"],
	39: ["bells", 1, "Ring the tower bells", "I rang the bells over the city roofs.", "sun village moon"],
	40: ["basket", 3, "Build a cuckoo clock", "I helped the woodcutter build a clock.", "plank hammer bird", "leaf_bay hay strawberry"],
	41: ["trail", 0, "Lead the bee to the blossom", "I helped a bee reach the apple blossom.", "bee flower"],
	42: ["mill", 7, "Turn the meadow sails", "I ground wheat in the meadow mill.", "sails"],
	43: ["pairs", 15, "Pair the lakeside finds", "I matched little things from the shore.", "shell pebble crab"],
	44: ["mill", 8, "Turn the river wheel", "I set the river wheel spinning.", "wheel"],
	45: ["basket", 7, "Fill the miller’s cart", "I packed a cart for the coast mill.", "sheaf grain sack", "crab rope plank"],
	46: ["trail", 5, "Bring the duckling home", "I helped a duckling swim home.", "duckling home"],
	47: ["peek", 6, "Find the bees in the leaves", "I found the bees by the lemon tree.", "bee leaf_round"],
	48: ["basket", 0, "Set out a traveller’s breakfast", "I set out a warm breakfast for a traveller.", "egg loaf_round honey", "hook pebble hammer"],
	49: ["peek", 10, "Find the evening fireflies", "I found three little lights on the hill.", "star leaf_oak"],
	50: ["trail", 13, "Light the road to the tower", "I lit a path up to the watchtower.", "lantern castle"],
	51: ["bells", 1, "Call the butterflies", "I played the flower bells for the butterflies.", "flower_red flower_blue flower_yellow"],
	52: ["sew", 2, "Sew a bluebell pillow", "I sewed a flowery pillow for the cottage.", "flower"],
	53: ["basket", -1, "Pack a baker’s basket", "I packed warm bread for a neighbour.", "loaf_round pretzel loaf_long", "apple onion corn"],
	54: ["basket", -2, "Make a bluebird a home", "I made a little house for the bluebirds.", "plank hammer bird", "rope hook apple"],
	55: ["basket", -1, "Make soup for two", "I helped make a pot of soup to share.", "carrot potato onion", "pear pretzel cake"],
	56: ["peek", 4, "Find the shepherd’s lambs", "I brought the little lambs back to the flock.", "sheep hay"],
	57: ["sew", 6, "Decorate a bookmark", "I made a bookmark for the brothers.", "leaf"],
	58: ["trail", 5, "Follow the silver fish", "I followed the little fish out to sea.", "fish boat"],
}
const SPECIAL := ["village_bakery","village_workshop","farmhouse","shepherd_hut","scriptorium","ship_cabin"]
const ICON := {"basket":"bread", "peek":"lens", "trail":"walk", "mill":"mill", "bells":"bells", "quiet":"cross", "sew":"paint", "pairs":"wonder"}


static func number(entry: Dictionary) -> int:
	var ref := str(entry.get("ref",""))
	return int(ref.trim_prefix(REF)) if ref.begins_with(REF) else 0


static func motif(entry: Dictionary) -> String:
	var n := number(entry)
	return ROOMS[n][4] if n in ROOMS and ROOMS[n][0]=="sew" else "heart"


static func painting(n: int) -> AtlasTexture:
	var tile: int = ROOMS[n][1]
	var pic := Story.cell("visit_art", tile, 4, 4) if tile >= 0 else Story.cell("moments", 2 if tile == -1 else 0, 3, 3)
	pic.region = pic.region.grow(-3)
	return pic


static func remember(n: int, design: Array) -> Dictionary:
	var ref := REF + str(n)
	var page := Journal.find_entry("found", ref)
	if page.is_empty():
		Journal.add("found", TranslationServer.translate(ROOMS[n][3]), ref, {"design":design.duplicate()})
		page = Journal.find_entry("found", ref)
	elif not design.is_empty() and page.get("details",{}).get("design",[]) != design:
		page.details = {"design":design.duplicate()}
		Journal.changed.emit()
	return page


## Six choices are enough to keep the child's actual patchwork.
const THREAD := [Color("c54343"), Color("347893"), Color("e7aa3c"), Color("46815a")]


static func stitches(canvas: Control, design: Array, r: Rect2, motif: String) -> void:
	if design.size() != 6:
		return
	var unit := r.size.x / 6
	for i in 6:
		var swatch := Rect2(r.position+Vector2(i*unit,0),Vector2(unit,r.size.y))
		canvas.draw_rect(swatch,THREAD[clampi(int(design[i]),0,3)])
		canvas.draw_rect(swatch.grow(-3),Color("ffe5aa"),false,2)
		Icon.draw(canvas,motif,swatch.grow(-unit*.21))
