extends RefCounted
## Yesterday's small kindnesses, in the voices of the people who were there.
## Match saved references, never translated text or a child's nickname.

# Journal entries are made when the activity is complete. Preparing a card
# for Ruth is different from giving it to her, so that memory lives below.
const WORK := {
	"garden_bean_row": ["Miss Miriam", "I saw a little green hook this morning. One of your beans!"],
	"garden_water": ["Miss Miriam", "I found a drop of water on our beans. It held the whole sky!"],
	"garden_flower_border": ["Miss Miriam", "I hopped along your flower border. One hop for each colour!"],
	"orchard_plant": ["Miss Miriam", "I said good morning to all three of our little apple trees."],
	"market_list": ["Miss Miriam", "I had a lovely breakfast from the basket you filled."],
	"bakery_baskets": ["Mr. Tobias", "Every basket had just enough rolls yesterday. Even the biggest one!"],
	"mill_flour": ["Mr. Tobias", "I still have a dusting of our flour on my boots!"],
	"oven_bake": ["Mr. Tobias", "I woke up thinking about the crust on our bread. Crunch!"],
	"market_stall_day": ["Mr. Tobias", "That extra coin went home in the right pocket, thanks to you."],
	"share_rolls": ["Mr. Tobias", "I saw a little hand wave goodbye, still holding one of your rolls."],
	"market_sell_eggs": ["Mrs. Ruth", "I had time to chat with my neighbours while you counted the change."],
	"find_lamb": ["Mrs. Ruth", "The little lamb you found fell asleep against my knee."],
	"grove_bird_feeders": ["Mrs. Ruth", "I heard quite a choir at the feeders you filled!"],
	"sorry_note": ["Mrs. Ruth", "I sat with Miriam this morning. Thank you for helping me say sorry."],
	"tidy_workshop": ["Mr. Amos", "I reached for a nail and there it was. Just where you put it!"],
	"workshop_birdhouse": ["Mr. Amos", "I heard a tiny tap at our birdhouse. A beak, not a hammer!"],
	"workshop_window": ["Mr. Amos", "I saw sunshine through the window we mended for Mrs. Ruth."],
	"road_footbridge": ["Mr. Amos", "I walked across our little bridge. Not a single wobbly plank!"],
	"farm_feed": ["Mrs. Hannah", "I found a wisp of your hay behind Daisy's ear!"],
	"farm_haymaking": ["Mrs. Hannah", "I can still smell the sweet hay you helped bring in."],
	"winter_flock": ["Mrs. Hannah", "All the sheep you tucked away slept out of the snow."],
	"lake_fish": ["Mr. Finn", "Those fish you put in baskets made a fine supper!"],
	"road_picnic": ["Mr. Finn", "I went back to our picnic spot. A duck was looking for crumbs!"],
	"coast_unload": ["Captain Mara", "I had time to sit by the sea after you helped me unload."],
	"city_summer_stall": ["Mrs. Greta", "I put my feet up while you minded the stall. What a treat!"],
	"mountain_lambs": ["Mr. Silas", "I found every lamb asleep beside its mother. You got them all home!"],
	"errand_171": ["the pedlar", "I ate the loaf you brought me with my toes in the sea."],
	"errand_177": ["the drover", "I saved a slice of your apple for my ewe. Crunch, crunch!"],
	"errand_186": ["the woodcutter", "I had that plum jam on my toast. Right up to the edges!"],
	"errand_205": ["the pilgrim", "I gave thanks for you as I broke that bread on the road."],
	"errand_226": ["the shepherd boy", "My dog slept on the end of the scarf you brought me!"],
	"errand_241": ["the watchtower keeper", "I carried your basket up every step of the tower with a smile."],
}

# The date belongs to the event itself, not to today's invitation. Later
# entries take precedence if several memories belong to the same friend.
const VISITS := {
	"play.hide_seek_day": ["Rosie", "I nearly gave myself away yesterday. I got the giggles!"],
	"play.pip_skipped_day": ["Pip", "I found another flat stone like the ones we skipped!"],
	"friendship.shared_day": ["Mr. Tobias", "I smiled when I heard you shared my loaf at supper."],
	"village.loaf_helper_day": ["Miss Miriam", "I had the last crust for breakfast. You and Mr. Tobias make a fine team!"],
	"kindness.figs_day": ["Miss Miriam", "A bluebird with a sticky fig beak came to our garden this morning!"],
	"kindness.cutting_day": ["Miss Miriam", "The stem you gave me has a new leaf by my cottage door!"],
	"npc.ruth.card_day": ["Mrs. Ruth", "I put your card by my window. The little heart catches the light."],
}

const SUPPER := {
	"Miss Miriam": "I loved sitting beside you at supper. Thank you for making room!",
	"Mr. Tobias": "I loved breaking bread together at your table!",
	"Mrs. Ruth": "I went home humming after supper at your house.",
	"Mr. Amos": "I liked the place you set for me. Just right for my long legs!",
	"Rosie": "I told Pip all about supper at your house. He got hungry!",
}

# A second bouquet deserves more than the first thank-you all over again.
const AGAIN := {
	"Miss Miriam": "I tucked your new flowers in with the others by the gate.",
	"Mr. Tobias": "Your flowers stood beside my mixing bowl while I made your loaf!",
	"Mrs. Ruth": "I made a little bookmark with a petal from your new bunch.",
	"Mr. Amos": "I drew your flower in the sawdust with my finger.",
	"Mrs. Greta": "I put your flowers on my stall. Every shopper stopped to smell them!",
	"Brother Elias": "I mixed my colours until the ink looked just like your flower.",
	"Captain Mara": "I tucked your flower behind my ear. Even the wind couldn't steal it!",
	"Mr. Finn": "Your flower floated on the lake like a little boat.",
	"Mrs. Hannah": "I took your flower to the barn. Daisy gave it a very wet sniff!",
	"Mr. Silas": "I held your flower up to the clouds. It looked so tall!",
	"Pip": "I tried balancing your flower on my nose. Achoo!",
	"Rosie": "I danced with your flower. It twirled faster than I did!",
	"Tom": "I drew a whole garden around your flower!",
	"the woodcutter": "I tucked your flower in the band of my hat.",
	"the drover": "I counted the petals on your flower as I walked.",
	"the fisher girl": "I held your flower over the water and saw two!",
	"the pedlar": "I tied a little bow around the stem of your flower.",
	"the pilgrim": "I carried your flower all the way to chapel.",
	"the shepherd boy": "I tucked your flower into a curl of wool.",
	"the watchtower keeper": "Your flower waved from the highest window in the tower!",
}


static func add_visits(memories: Dictionary, yesterday: int) -> void:
	if yesterday < 1:
		return
	if WorldState.get_fact("home.guest_day") == yesterday:
		memories[HomeSurprises.guest_name(yesterday)] = "supper"
	for key: String in VISITS:
		if WorldState.get_fact(key) == yesterday:
			memories[VISITS[key][0]] = key
