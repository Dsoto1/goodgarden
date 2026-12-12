# The Good Garden: teaching content audit (first pass, 2026-12-12)

> **Status.** This is the audit as written, before the fixes. What was changed since, and what is still open, is in [../REVIEW.md](../REVIEW.md) (part 2).

All paths are relative to the repository root. The audit itself changed nothing.
Scripture and chapel story files (every file with `"mode": "reflection"`) were left to the other reviewer.

## Summary

**Blockers (fix before release)**

1. **`spring_bean_row` (D162) can't be finished at the older level.** Six pegs one stick apart don't fit in the row. At the younger level, the fifth peg's correct spot is off the row, so the child can finish only by placing it short. See 1.1.
2. **The winter letters on D85, D95, D107 and D117 ask the child to "Give someone flowers", but no flowers grow in winter.** The game hides every flower clump in Winter, so the job can't be done. As a result, those days never reach "Done today". See 4.1.
3. **`wild_trail` (younger) ends on an empty square, so its last line reads "You found the ! Listen to it roar."** See 1.2.
4. **The older level shows the younger level's numbers in about 30 places (a systemic problem).** For example:
   - `harvest_pies` says "Two slices each" when each friend gets three.
   - `share_pies` calls three quarters "half a pie".
   - 18 `count_into_slots` activities end with the younger count, e.g. "Four crates of four: sixteen jars" when the child packed 3 × 8.

   The cause is that older overrides cover only some texts. See 1.3.

**Other real errors**
- **Letter templates** that build broken sentences: "We are thinking of you for you.", "Walk the signposts to find us!" and "the bread we grew".
- **Two wrong "tomorrow"s**: `feast_milk` and `pack_cart`.
- **Younger texts that name things only the older level shows**: hooks, round leaves, and shells and a barrel.
- **Grown-ups named without their title** in 5 files.
- **Factual errors**:
  - an oak dropping acorns in spring
  - bean pods on day 4
  - a mushroom shelved as a plant
  - a hint that tells the child to put a ladybird with the flyers, then rejects it
  - herb jars drawn with oak and maple leaves
  - bees "asleep" all winter, while another activity says they eat their honey through the winter
  - pumpkins and sweetcorn at a spring market
- **Phonics words** that can't be sounded letter by letter (fish, lamb, mill, road, tree, cow), against the content guide's "short words spelled sound by sound".

**Spelling:** British spelling is the clear majority (coloured, harbour, travellers, favourite, practise, labelled, cosy, autumn, post). The one big exception is **neighbor**: about 42 child-facing lines use the US spelling and about 21 use "neighbour". One letter (inv_day_003) uses both.

**Reading level** is mostly fine. The median FK grade is 2.3 for letters and 1.5 for prompts. A few long, two-part sentences are the real obstacle for 5–7-year-olds (section 3).

**Tone:** nothing frightening, shaming, graded or pressuring was found. One "in the wrong place" line breaks the house rule against saying "wrong".

## Scope and method

**What I read:**
- The design and handoff docs.
- Every primitive (`scripts/activity/primitives/*.gd`), `activity_definition.gd` and `activity_workspace.gd`.
- The day, season and job code (`autoload/days.gd`, `scripts/ui/hud.gd`, `scripts/world/wildflowers.gd`, `scripts/world/gifts.gd`, `scripts/world/regions/garden_region.gd`).
- All 201 non-reflection activity files (216 in all; the 15 reflection files were excluded).
- All 216 letters with their jobs, all 10 dialogue files, the 43 real-world invitations and the job-spot prompts.

**How I checked:**
- Both levels were checked by simulating `ActivityDefinition.at_level("older")`. Each step's `older` dict is merged over the step, and the activity-level `older` replaces only intro, outro and journal_line. Letters, dialogue and letter "done" lines have no older variant.
- I wrote small Python checks in the scratchpad for:
  - number words that both levels share while the numbers differ
  - the geometry of the peg rows
  - the routes, the sharing remainders, the coin purses and the cash boxes
  - a dictionary spell check and a typo lint
  - US and UK spelling
  - Flesch–Kincaid grades

**Checked and correct (not repeated below):**
- Every other peg row fits.
- Every younger sharing total divides evenly, and every older remainder has a left-over bowl.
- Purses and cash boxes can always pay and make change.
- Balance targets can be reached.
- `measure_with_units` heights fit the board.
- `look_closely` answers are among the choices.
- Every other route ends on its landmark.
- Plurals in `fill_order` and piece counts in `fit_shapes` are right.
- The dictionary spell check found no misspelled words. There are no doubled words, a/an errors or its/it's errors.
- The calendar references are right, apart from the two in 2.2: Lantern Night, the Harvest Supper, Harvest Home and the festival "two weeks from now".
- Many facts check out, including jam at 1:1 sugar to fruit, chaff, swallows migrating, robins staying, tadpoles becoming frogs, honey timing, haymaking and lambing.
- The Bible references in non-reflection files are correct (Proverbs 11:1, Matthew 6:26 and 25:35, Psalm 121, Luke 15:6, Genesis 8:22, John 6:9).

---

## 1. Maths correctness

### Errors

**1.1 `content/activities/spring_bean_row.json`, step `space_holes` (D162): the older level can't be finished, and the younger level only by placing the last peg short**

How the row works (`space_along_line.gd`):
- The start stone is at `row_from + 30`, which is 110 by default.
- Each peg belongs one stick further on: 110 + 170·k.
- A peg is accepted only when 80 < x < 940 (the defaults for `row_from` and `row_to`).

At each level:
- **Younger** (`markers: 5`, `stick_length: 170`, `tolerance: 34`):
  - The exact peg spots are 280, 450, 620, 790 and **960**.
  - 960 is off the row, so a correctly measured fifth peg springs back to the table. The hint's ghost peg also points at 960.
  - The child can finish only by dropping the fifth peg between 926 and 939 (or by placing earlier pegs short). When the row is checked, the pegs are then moved to 960 anyway.
- **Older** (`markers: 6`, `tolerance: 16`): even with every gap at the shortest accepted length (154), the sixth peg would be at 1034. **The step can't be completed.**

The older sowing step's `feedback.full` is also wrong: "That hole already has three seeds. Try a hole with an empty dip." At the older level each hole takes **four** seeds, and the dips are hidden.

**Fix**, either of:
- Add `"row_from": 40` to the step: the younger exact last peg moves to 920. Then set `"markers": 5` in `older`; with tolerance 16 the last peg lands between 840 and 920.
- Use a shorter stick, as `farm_fence_posts` and `road_milestones` do (140 with 5 pegs). Younger `"stick_length": 140` puts the last peg at 810; older `"stick_length": 120` with 6 pegs puts it at 830.

Then give the sowing step an older `feedback.full`, such as "That hole has its four seeds. Try the next one."

**1.2 `content/activities/wild_trail.json`, step `walk` (younger): the route ends one square from the waterfall**

- The route: start [0,4] → east 2 → [2,4] → north 3 → [2,1] → **west 2** → [0,1] → north 1 → **[0,0]**.
- The waterfall is at **[1,0]**, and [0,0] has no landmark. `follow_directions.gd` therefore fills `{place}` with "".
- The child sees: **"You found the ! Listen to it roar."**
- Fix: make the third step `{"dir": "west", "n": 1}`. The route then ends at [1,0]. The older route is correct.

**1.3 The older level keeps the younger numbers (systemic)**

Step feedback, and intros and outros without an activity-level `older`, are shared by both levels. So are letter "done" lines and dialogue. When a step's `older` changes the numbers, these texts go wrong.

*(a) Sharing (`share_equally`):*

| File | Older numbers | Text the older child sees | Fix |
|---|---|---|---|
| `harvest_pies.json` (D247) | 20 slices, 6 plates → 3 each, 2 left | all_good "Two slices each. Fair and square, and plenty for all!" | "{n} slices each. Fair and square, and plenty for all!" |
| `lake_crew_breakfast.json` (D221) | 22 among 5 boats → 4 each, 2 left | all_good "Five each. Fair winds and full tummies!" | "{n} each. Fair winds and full tummies!" |
| `share_pies.json` (D81) | Older prompt says three pies of quarters: 12 slices for 4 tables → 3 each | all_good "Fair shares: {n} slices each! That's half a pie for every table." (3 quarters is not a half); intro "Two apple pies… I've cut each one into four slices: quarters."; outro "Two quarters make a half." | Older feedback "…That's three quarters of a pie for every table."; older intro "Three apple pies…"; older outro "Three quarters each: nearly a whole pie!" |
| `winter_flock.json` (D93) | 4 pens | intro "There are three pens. Would you please share the sheep out…" | Older intro "There are four pens…" |
| `pick_apples.json` (D72), **younger** | 16 among 4, no left-overs and no left-over bowl | outro "And the left-overs go in Tobias's pies. Nothing wasted, everyone fed." | Put this line in an older outro. Younger: "Four each, and every house remembered." Also "Mr. Tobias's" (see 2.4). |

*(b) Equal groups (`count_into_slots`). The all_good line, and often the intro, keep the younger count:*

| File | Younger | Older | Older text that is now wrong |
|---|---|---|---|
| `abbey_honey_crates.json` | 4 × 4 | 3 crates × 8 | "Four crates of four: sixteen jars of honey for the market!"; intro "Four jars in each crate…" |
| `abbey_orchard.json` | 4 × 5 | 4 × 10 | "Four trays of five: twenty apples, not one bruised!"; intro "…trays of five…" |
| `abbey_sow_pots.json` (D124) | 5 × 3 | 6 × 4 | "Five pots of three: fifteen seeds, sleeping until spring."; intro "Three seeds in each pot, please." |
| `city_coins.json` | 4 × 5 | 3 × 10 | "Five, ten, fifteen, twenty! Ready for the market."; intro "Piles of five, then we count the piles." |
| `city_mitten_coins.json` | 4 × 5 | 5 × 10 | "Four stacks of five: twenty coins!…"; intro "Stack them in fives…" |
| `coast_nets.json` | 4 × 5 | 4 × 10 | "Five, ten, fifteen, twenty! Twenty fish for the market."; intro "Five in each for now." |
| `farm_egg_boxes.json` | 3 × 6 | 4 × 6 | "Three boxes of six: eighteen eggs, and not one cracked!" |
| `farm_haymaking.json` | 4 × 4 | 5 × 4 | "Sixteen armfuls in four bundles!…" |
| `farm_sheaves.json` | 4 × 3 | 5 × 4 | "Four stooks of three: twelve sheaves…"; intro "Three sheaves to a stook!"; outro "Twelve sheaves, in four groups of three." |
| `harvest_bean_row.json` | 4 × 5 | 5 × 5 | "Four baskets of five: twenty pods, from one little row!" |
| `lake_spring_fish.json` | 4 × 4 | 4 × 6 | "Four baskets of four: sixteen fish! Spring is here."; intro "Four fish in each basket, please." |
| `lake_swallows.json` | 5 × 2 | 8 × 2 | "Two, four, six, eight, ten! Five pairs of swallows, home again." |
| `market_count_coins.json` (D39) | 3 × 5 | 3 × 10 | "Three piles! Five, ten, fifteen."; intro "…piles of five… five, ten, fifteen!" |
| `mountain_lambs.json` | 4 × 2 | 6 × 3 | "Four snug pens, eight sheep…"; intro "Two in each pen: a ewe and her lamb." |
| `mtn_flock_down.json` | 4 × 3 | 5 × 4 | "Four pens of three: twelve sheep, safe and sound!"; intro "Three in each: a ewe and her two half-grown lambs." |
| `road_drovers.json` | 4 × 5 | 5 × 5 | "Four pens of five: twenty sheep, all safe for the night!" |
| `sea_catch.json` | 4 × 5 | 3 × 10 | "Four baskets of five: twenty fish for the village!"; intro "…baskets of five." |
| `winter_apples.json` (D85) | 4 × 5 | 3 × 10 | "Four crates of five: twenty apples, safe for the winter!"; intro "Five in each crate, please." |
| `grove_acorns.json` (D24) | 2 per hole | 3 per hole | intro "Then two acorns in each hole, in case one doesn't sprout." |

*(c) Other places:*
- **`bakery_baskets.json` (D3):** the outro "Two rolls are left over. One for you, and one for Miss Miriam." is wrong at the older level, which has 3 spare rolls.
- **`content/dialogue/ruth.json`, line 83:** "Was it you who filled our bread basket? Two rolls, one for me and one for my husband." At the older level, the baskets hold 4, 6 and 5.
- **`garden_rain_gauge.json` (D134):** the outro "The middle jar has the most. That was the stormy day!" fits only the younger lines (0.3, **0.6**, 0.45). The older lines are 0.25, 0.5, 0.75 and 1.0, so the **fourth** jar has the most, and four jars have no single middle jar.
- **`content/invitations/inv_day_039.json`:** the `done` line says "The coins are counted. Five, ten, fifteen!" At the older level the count is 3 piles × 10 = 30.

*(d) Older hints and feedback mention "dips" although `show_dimples: false` hides them.* For example: "Find a crate with an empty dip, and put a jar there."
- **In hints (20 activities):** abbey_honey_crates, abbey_orchard, abbey_sow_pots, city_coins, city_mitten_coins, coast_nets, farm_egg_boxes, farm_haymaking, farm_sheaves, grove_acorns, harvest_bean_row, lake_spring_fish, lake_swallows, market_count_coins, mend_fence, mountain_lambs, mtn_flock_down, road_drovers, sea_catch, winter_apples.
- **In `feedback.full`:** garden_bean_row, spring_bean_row and grove_acorns.
- Use the wording `bakery_baskets` already has for its older hint: "Count … as you put them in. Stop when you reach the number…"

**Fixes for the whole problem:**
- Add the missing `older` overrides: step `feedback`/`hint`, and activity-level `older.intro` and `older.outro`.
- Better, let `count_into_slots.say_count` also fill `{slots}` and `{total}`. Then one line works at both levels: "{slots} crates of {n}: {total} jars of honey…".
- Add a content test that flags number words in any text both levels share when the step's numbers differ (the audit used small Python checks for this).

### Advisory

- **Smaller older-level mismatches:**
  - `workshop_birdhouse.json`, intro "A square for the house, two triangles for the roof…": the older walls are two rectangles, with a spare triangle.
  - `cart_route.json`, intro "We'll fetch a spare wheel from Mr. Amos on the way": the older route skips the workshop at [6,0].
  - `harvest_baskets.json`: the intro names three households, but the older level adds "the chapel".
  - `garden_measure.json`, journal "…and found the tallest one.", and `abbey_sunflowers.json`, intro "…see which grew tallest": the older level asks for the difference.
  - `grove_stone_path.json`, outro "Hop, step, hop, step.": the older pattern is big, big, small.
  - `harvest_garland.json`, outro "Gold and red…": the older pattern adds blue.
  - `lantern_flags.json`, outro "Blue and yellow…": the older pattern adds red.
- **`give_change.gd` `show_hint`:** "Count on from the price: 6, 7, 8, 9, 10. That's 4 coins back." At the older level change is given in 1s, 2s and 5s, so 4 back can be 2 coins. Use "That's 4 back."
- **Prices look swapped:** `market_buy.json` older has jam 4 and bun 7 (and a younger bun at 3). Every other stall prices jam above a bun, e.g. `city_fair_shopping.json` older has bun 4 and jar of jam 7.

---

## 2. Text quality

### Errors

**2.1 Letter templates that build broken sentences** (`compose_letter`):
- **`get_well_card.json` (D52), older.** The line "We are {pray} for you." with the choice "thinking of you" gives **"We are thinking of you for you."** Fix: make the line "We are {pray}." with the choices "praying for you" / "thinking of you".
- **`harvest_home_invitations.json` (D242), younger.** The line "Walk the {way} to find us!" with the choice "signposts" gives **"Walk the signposts to find us!"** Fix: "Follow the {way} to find us!", as the older level already says.
- **`harvest_thanks.json` (D82), older.** The line "for the {food} we grew," with the choice "bread" gives **"for the bread we grew"**. Fix: make the choice "wheat", or the line "for the {food} we shared,".

**2.2 Wrong day**
- **`feast_milk.json` (D80, a Wednesday).** The intro says "Let's practise pouring, so **tomorrow's** cups are just right." The supper is on Friday, D82, and the same day's letter (inv_day_080) says "so everything is perfect on Friday". Fix: "so Friday's cups are just right."
- **`pack_cart.json` (D47, a Friday).** The intro says "The cart goes **tomorrow**." and the outro says "**Tomorrow** we'll work out the best way to take it to the Bellhaven road." The route is planned, and the cart leaves, on Monday D50 (`cart_route`). Fix: "The cart goes on Monday." / "On Monday we'll work out the best way…"

**2.3 Text that doesn't match what is on screen**
- **`tidy_workshop.json` (D53), younger level.** It has only nails and screws, but:
  - the prompt says "Put the nails, the screws and the hooks each in their own pot."
  - the hint says "Nails are smooth. Screws have a twist. Hooks are bent."
  - the mismatch line says "…is it a nail, a screw, or a hook?"

  Fix: use a younger prompt "Put the nails and the screws each in their own pot." and a two-item hint, and move the hook texts into `older`.
- **`grove_leaves.json` (D22), younger level.** It has only oak and maple leaves, but the intro says "…wavy oak leaves, pointy maple leaves, and round leaves." and the hint says "Are they wavy, pointy, or smooth and round?" Fix: drop "round" from the younger text (only the older level adds round leaves).
- **`coast_unload.json` (D141).** The intro says "Fruit in the sacks, fish in the barrel, shells in the basket." The bins are fruit (a sack), vegetables (a basket) and fish (a basket), with no shells and no barrel. Fix: "Fruit in the sack, vegetables in one basket, fish in the other."
- **`feast_milk.json` and `welcome_travellers.json` pour milk** but have no `too_full` line, so the default shows: "Oops, that glass is too full: the **water** is over the line. Tap the glass to pour it back." Fix: add `"too_full": "Over the line! Tap that cup to pour it back."`
- **`book_labels.json` (D199) and `city_library.json` (D101), older word mode** keep the younger hint: "Listen to the first sound of the word. Which label starts with that sound?" In `book_labels`, *cat* and *cow* share their first sound, so the hint can't separate them. Fix: use an older hint "Tap a label to hear its sounds. Which picture is that word?"
- **Wrong speaker name in `give_change`.** The name shown is the step's speaker (`activity_workspace.gd`), so the customer's lines appear under the stall keeper's name. For example:
  - The default "…That's not quite enough. I need {n} more." reads as Mrs. Greta's line.
  - `market_stall_day.json` (D40) `feedback.honest`, "Oh! I gave you one coin too many. Thank you for telling me. Mr. Tobias has a very honest helper!", appears under "Mr. Tobias".

  Fix: start the customer's lines with "The customer says:", or clear the name while they show.

**2.4 Grown-ups named without their title.** CONTENT_GUIDE.md line 173 says: "Grown-ups are named with a title everywhere the child hears or says it… The grown-ups use the titles for each other too."
- `pick_apples.json`, outro: "…the left-overs go in **Tobias's** pies." → "Mr. Tobias's"
- `plan_tables.json`, intro (Mr. Amos speaking): "**Tobias** and I will build them…" → "Mr. Tobias and I" (inv_day_064 already says this)
- `replant_border.json`, intro (Miss Miriam speaking): "**Ruth** and I are planting the border again…" → "Mrs. Ruth and I"
- `sorry_note.json` (D59), with Mrs. Ruth speaking:
  - The intro says "I want to tell **Miriam** I'm sorry." The line just before it says "Miss Miriam's garden".
  - The outro says "**Miriam** read it, and hugged me!"
  - The letter starts "Dear **Miriam**," and is signed "**Ruth**".

  Fix: "Miss Miriam", "Dear Miss Miriam," and "Mrs. Ruth".
- `content/invitations/inv_day_060.json`: "**Ruth's** note made me cry…" → "Mrs. Ruth's note"

### Advisory

- `get_well_card.json`, older: "I will {help} until it is better." with the choice "tidy your nails" reads as tidying Mr. Amos's fingernails. Use "sort your nails".
- `letter_to_sam.json`, older: "My name is on this letter, and I live in the {where}." is an odd sentence. Try "I am your new friend, and I live in the {where}."
- `letter_to_sam_summer.json` (D208) is written on the day of the fair. D206 says "On Friday it's the Bellhaven summer fair" and D207 says "The fair is tomorrow". Yet the D208 letter says "What a time you've had in Bellhaven! Books, bells, the market and the fair." The child writes "I liked the {thing} at the fair." with no fair scene. Either let the child go to the fair, or make the letter about what the child did help with (shopping, the bunting).
- `abbey_sunflowers.json`, outro: "From a seed you could hide in your fingernail…" → "From a seed no bigger than your fingernail…"
- `inv_day_115.json`: "store room" → "storeroom".
- Consistency:
  - "greenflies" (`lake_ladybird.json`) against "greenfly" (`abbey_flower_visitors.json`).
  - "river bank" (inv_day_058, 068, 127, 227) against "riverbank" (inv_day_026, 145, 213, 225).
  - "The old apple trees by the river" (`pick_apples.json`) against "…by the orchard" (inv_day_072).

### US/UK spelling (British is the majority)

| British form | Count | US form | Count |
|---|---|---|---|
| coloured / colours | 23 | colors | 1 (`garden_flower_border.json` older prompt) |
| harbour | 28 | harbor | 0 |
| traveller(s) | 16 | traveler | 0 |
| favourite | 4 | favorite | 0 |
| practise (verb) | 4 | practice (verb) | 0 |
| labelled | 10 | labeled | 0 |
| cosy, grey, autumn, pedlar | 5, 1, 9, 2 | cozy, gray, fall, peddler | 0 |
| post (letters) | 5 ("post bag", "post riders", "to the post") | mail | 2 ("mail cart": inv_day_044, `letter_to_sam.json` all_good) |
| **neighbour(s)** | **about 21 lines** | **neighbor(s)** | **about 42 lines** |

Where the US "neighbor(s)" appears, to change to "neighbour(s)":
- **Activities:**
  - `bakery_baskets.json` (title, intro, older intro)
  - `harvest_invitations.json` (choices)
  - `harvest_thanks.json` (intro, outro, choices)
  - `home_eggs.json` (intro)
  - `letter_to_sam.json` (choice)
  - `market_sell_eggs.json` (outro)
  - `pack_cart.json` (intro, note)
  - `pick_apples.json` (title)
  - `plan_tables.json` (intro)
  - `share_seeds.json` (intro, prompt, journal)
  - `tidy_workshop.json` (outro)
- **Dialogue:** `content/dialogue/tobias.json` (bread offer).
- **Real-world invitations:** `content/real_world/rw_neighbors.json` (text).
- **Letters:**
  - inv_day_003: the body and summary say "neighbors", but its done line says "neighbour".
  - inv_day_015, 047 and 082. The D82 letter has "the neighbors, the travellers" in one sentence.
  - inv_day_051 (body, summary and done).
  - The Sunday letters inv_day_007, 014, 021, 028, 035, 042, 049, 056, 063, 070, 077 and 084. The Sunday letters from D91 on use "neighbours".

The reflection files `good_samaritan.json` and `lost_sheep.json` also say "neighbor", so make that change together with the Scripture reviewer.

Other US forms:
- "toward" in the `book_journey.json` journal line and the inv_day_198 summary → "towards".
- "cookies" in `rw_bake_together.json` → "biscuits".
- "mail cart" → "post cart" (`festival_invitations.json` already says "post riders").

---

## 3. Reading level (advisory)

These are Flesch–Kincaid grades from an approximate syllable count, with the opening greeting removed. FK is noisy on very short lines. "Follow each direction to the Bellhaven road." scores 7.4 only because of "direction" and "Bellhaven". So the lists below name the sentence that actually makes each text hard. Most of the real difficulty comes from length and two-part instructions. UI_UX.md line 38 asks for "about 20 words at most" per sentence.

**Letters (216):**
- The median is grade 2.3 and the highest is 6.7.
- 41 letters are at grade 3 or above, 13 at grade 4 or above, and 6 at grade 5 or above.

The hardest, with the sentence that drives each:

| Day | FK | Sentence |
|---|---|---|
| D120 | 6.7 | "The snow is deep this week, and some of the little ones in the village asked me: will winter ever end?" (21 words) and "Come to the monastery, and I'll show you something that answers that question." |
| D128 | 6.1 | "The whole lake is busy this morning: tadpoles wriggling in the reeds, ducklings following their mother, bees buzzing in the blossom." (21 words) |
| D82 | 5.9 | "Everyone is coming: the neighbors, the travellers, and someone special from Bellhaven." |
| D137 | 5.5 | "I found something wonderful in the wilderness: dozens of little trees, sprung up from the acorns the squirrels buried last autumn!" (21 words) |
| D248 | 5.3 | "Two days until Harvest Home, and I'm baking every kind of loaf there is!" |
| D103 | 5.2 | "In winter, some families in Bellhaven don't have enough." |
| D101 | 4.0 | "Sam asked me to write: he's been making reading cards for the little ones at the library, but somebody muddled up all the labels!" (24 words) |
| D220 | 4.2 | "Tonight everyone from the regatta is coming to supper, and I'm making my famous fish cakes." |

22 letter sentences run over 20 words. The longest:
- inv_day_089 (25 words): "One last thing: the boxes in my store have no labels, and in the dark winter mornings I can't tell the logs from the jam!"
- inv_day_043 (25 words): "I was tidying my old chest, and look what I found: a map of our valley, drawn by my grandson Sam when he was little."
- inv_day_235 (24 words)
- inv_day_101 (24 words)
- inv_day_087 (23 words)
- 22 words each: inv_day_001, 023, 091, 131, 138, 140, 157 and 164

Most of these split cleanly at the comma or colon.

**Activity prompts (410, counting both levels):**
- The median is grade 1.5.
- 84 prompts are at grade 3 or above, 37 at grade 4 or above, and 17 at grade 5 or above.

The ones that are genuinely hard for a 5–7-year-old:
- **`spring_market.json`, older prompt** (31 words, FK 10.6): "Set out three stalls: baking on the baker's stall, things that grow in fields and gardens on the farm stall, and what was gathered in the woods on the forager's stall." Split it into three short sentences, one per stall.
- **`pond_creatures.json` and `lake_spring_life.json`, younger prompt** (21 words): "Put the creatures that live in the pond in the water, and the ones that live on land in the grass." `lake_creatures.json` has the same pattern. Fix: "Pond creatures go in the water. Land creatures go on the grass."
- **`winter_birds.json`:**
  - Younger (20 words): "Put the creatures that fly away south in the sky, and the ones that stay here in the snowy meadow."
  - Older: "Sort the creatures: some fly away south, some stay awake all winter, and some sleep until spring."
- **`mill_flour.json`, older:** "Sort everything: grain in the sack, chaff in the basket, and little stones in the pot."
- **`abbey_flower_visitors.json`:** "Put the creatures that visit flowers in the meadow, and the pond creatures in the pond."

Intros and outros over 20 words:
- `abbey_day.json` (27)
- `abbey_bee_house.json` (26)
- `harvest_home_invitations.json` (25)
- `winter_baskets.json` (23)
- `wild_saplings.json` outro (23)
- 21 words each: `spring_market.json`, `market_count_coins.json` outro, `harvest_home.json` outro, `coast_weigh.json` and `city_mitten_coins.json`

---

## 4. Factual accuracy

### Errors

**4.1 Winter letters ask for flowers that can't exist, and the job can't be done**
- The letters inv_day_085, inv_day_095, inv_day_107 and inv_day_117 each have a job: "Give someone flowers", where: "in the meadow, then anyone you meet".
- All four days are in Winter, three of them with full snow.
- `scripts/world/wildflowers.gd` hides every clump in Winter (`_clumps[k].visible = not winter and not picked`), and hidden clumps can't be used.
- So the job ticks only if the child happens to be carrying flowers picked in autumn. Otherwise `TodaysWork.all_done()` stays false: the corner note never says "Done today" and the day's `done` line never shows.

Fix: drop the job from these four letters, or give a winter gift instead (holly, a pine cone, a warm bun).

**4.2 An oak drops acorns in spring**
- `inv_day_024.json` (D24, Spring): "The big oak in the grove has dropped hundreds of acorns."
- `grove_acorns.json`: "These acorns fell from the big oak."
- Acorns fall in autumn, and the game itself says so later: inv_day_137 has "the acorns the squirrels buried last autumn".
- Fix: "Last autumn I gathered acorns from the big oak and kept them cool all winter. Let's plant some!"
- Advisory, on the same theme: inv_day_022 says "The ground is covered in fallen leaves." Old leaf litter in spring is fine, but say "last autumn's leaves".

**4.3 Beans have pods four days after sowing**
- The beans are planted on D1, and watering opens on D4 (`garden_water.json`: `day_at_least 4`).
- `garden_region.gd` puts the plants at full growth after 3 days (`clampi(current_day - planted_day, 0, 3)`). Once watered, it draws pods and says "The bean plants are climbing their poles, and little green beans are hanging down!"
- Miss Miriam's line after watering (`content/dialogue/miriam.json`, node "watered") says: "Look, there are little green beans hanging down now."
- Real beans take about 7–10 days to come up and 50–60 days to give pods. The game's own harvest is on D71.
- Fix: keep the fast sprouting if you want it, but show pods (and the pod lines) only from about D40. Before that, Miss Miriam could say "Look how they've perked up."

**4.4 A mushroom shelved as a plant (`book_sort_nature.json`, D204, younger)**
The younger level groups `mushroom` with `plant`, with the hint "An animal can move about on its own. A plant grows in one place." That teaches that fungi are plants. The older hint admits it: "A mushroom isn't quite a plant…". Fix: use a carrot or a flower at the younger level. At the older level, drop the mushroom or add a "mushrooms" shelf.

**4.5 The ladybird and "the sky" (`pond_creatures.json` D11, `lake_spring_life.json` D128, `lake_creatures.json`, older)**
- In `pond_creatures` and `lake_spring_life`, the older hint says: "Does it swim, walk or crawl, or fly?"
- The ladybird flies, but all three files put it in "the land" group, so a child who follows the hint is turned away.
- Bees, butterflies and swallows go in "the sky", as if animals lived in the sky.
- Fix: label the bins by how the animal moves ("swims", "walks or crawls", "flies") and accept the ladybird under "flies". Or drop the ladybird from these lists.

**4.6 Bees asleep all winter (`winter_birds.json`, D92, older)**
- The bee is put in "sleeps till spring", with the hint "Bees, ladybirds and butterflies rest until spring."
- Honeybees stay awake in the hive and live on their honey. The game says so itself: `abbey_honey.json` has "We leave plenty in the hives, so the bees have enough for the winter too."
- Fix: drop the bee, or say "bumblebee queens".
- The "stays here" group also uses the duckling picture in the snow, though ducklings hatch in spring.

**4.7 Herb jars with oak and maple leaves (`abbey_herbs.json`, D115)**
- The pieces are `leaf_oak`, `leaf_maple` and `leaf_round`, in jars labelled **sage**, **mint** and **bay**.
- The child learns that sage has an oak leaf and mint a maple leaf. Real sage is a soft oval leaf, mint a toothed oval and bay a long smooth oval.
- Fix: draw the three herb leaves, or don't name herbs on these shapes.

**4.8 Late-summer produce at a spring market (`spring_market.json`, D167, the last week of spring)**
- The stall holds a pumpkin, cobs of corn, a melon and a basket of mushrooms. Corn and melons ripen in late summer; pumpkins and most wild mushrooms come in autumn.
- The sale pictures are also wrong: the pumpkin shows as an apple, the mushrooms as a leaf, and the cob of corn as wheat.
- Fix: use spring produce (radishes, lettuce, rhubarb, early strawberries, eggs), or explain that the pumpkins were stored over winter.

**4.9 Wild bees sleeping in a new bee house (`abbey_bee_house.json`, D235, autumn)**
- The intro says "a little house for the wild bees, so they have somewhere to sleep through the winter", and the outro says "The wild bees will be snug till spring."
- Solitary bees nest in hollow stems in spring and summer. It is their young, sealed in the stems, that overwinter. Adults don't move into an empty house in autumn.
- Fix: "…so the wild bees have somewhere to lay their eggs when spring comes."

### Advisory (minor)

- `wild_spring_flowers.json` and inv_day_129 (D129, the first days of spring): "We might see the deer and their new fawns." Fawns are born in late spring and early summer.
- `garden_weed.json`, younger hint: "Is it green and growing? Then it's a weed." The beans are green and growing too. Use "Is it a little plant we didn't sow? Then it's a weed."
- `farm_sheaves.json`: "Three sheaves to a stook!" Real stooks usually stood 6–12 sheaves. Say "We stand three together in each little stook."
- `abbey_sow_pots.json` (D124): the all_good line "…fifteen seeds, sleeping until spring." In the warm glasshouse they come up in weeks, as the outro itself says ("In a few weeks, these will be strong little plants"). Use "…tucked up warm."
- `coast_unload.json`, older hint: "vegetables are leaves, roots and bulbs". The potato in the same list is a tuber. Use "leaves, roots, bulbs and tubers".

### For the Scripture reviewer (these are in non-reflection files)

- `coast_supplies.json`, outro: "The sailors in the Bible trusted God on the wild sea." In Jonah 1 the sailors cried to their own gods. In Mark 4:35–41 the disciples were afraid, and Jesus asked why they had no faith. Suggest: "Jesus calmed the wild sea for his friends. We can trust him too."
- `content/real_world/rw_blessing.json`: "…the way Jesus blessed the children: 'The Lord bless you and keep you.'" The quoted words are the blessing from Numbers 6:24, not words of Jesus (Mark 10:16 records no words). Suggest: "…the way Jesus blessed the children. You could use the old blessing: 'The Lord bless you and keep you.'"

---

## 5. Age-appropriateness and tone

Nothing frightening, shaming, graded or pressuring was found. Sad moments (the lost lamb, hungry families in Bellhaven, Mr. Amos's sore hand) are handled gently and resolved.

### Error against the house rule

CONTENT_GUIDE.md line 168 says: "Feedback is environmental ("the stick lies over a peg"), never "wrong"."
- `orchard_plant.json` (D10) has `out_of_order`: "Some pictures are in the **wrong** place. They've gone back to the table. What comes next?" This is also the default in `scripts/activity/primitives/sequence_cards.gd` line 121.
- The other six sequence activities already use the "Some cards came back…" pattern, e.g. `abbey_day.json`: "Some cards came back. What comes first?" Use that wording in both places.

### Advisory (gentle judging words; listed for consistency with the rule)

- **"Almost!":** the default `turn_it` in `fit_shapes.gd` line 120, used by all 9 `fit_shapes` activities.
- **"Not quite.":** the default `wrong_difference` in `measure_with_units.gd` line 199, used by the older level of 5 activities.
- **"Too much! Take a scoop out.":** 7 `balance_scale` activities override the `heavy` line with this. The primitive's default is the better model: "Now the scoop side is lower. It's too heavy. Take one out." `market_scales.json` gets halfway: "Too much! The flour side is heavier. Take a scoop out."
- **"Oops, …" over-fill lines:** 7 `pour_to_line` activities plus the default. `sea_water_casks.json` shows the model: "Over the line! Tap that cask to pour it back."
- **`coast_rock_pools.json`:** "Hmm, is that one alive? Think again."
- **The honesty sale in `give_change`:** a child who answers "Yes, it's right" is told "Let's count it together... one too many!" That corrects the child on something they couldn't know (see 6.2).

---

## 6. Learning design

### Errors

**6.1 Phonics words that can't be sounded letter by letter**

CONTENT_GUIDE.md line 117 asks for "short words spelled sound by sound". But `build_word.sound_out()` and `label_pictures` say every letter separately, so "fish" is voiced "fff, ih, sss, hh… fish!".

The affected words:
- `monastery_copy.json`: fish, lamb; the older level adds tree
- `mtn_hut_labels.json` (D227): lamb; the older level adds well
- `road_signposts.json` (D169): road, mill, hill; the older level adds well
- `mend_signpost.json` (D46): mill, well, hill; the older level adds road
- `home_animal_signs.json` (D2), older: cow
- `abbey_copy_words.json` (D233), older: tree
- `book_labels.json`, older word mode: cow, voiced "kuh, o, wuh"

The problems are the digraphs sh, ee, oa and ow, the double "ll" voiced twice, and the silent "b" in lamb.

Fix: use consonant-vowel-consonant words (ram, fin, bud, hut, pit, rut, hen…). Or add phonogram tiles (sh, ll, ee, oa, ow) that are voiced as one sound, as the Montessori moveable alphabet does at the phonogram stage.

**6.2 The honesty question can't be answered**

This affects every `give_change` step with `mistaken_pay`: the older level of city_change, city_summer_stall, city_winter_sell, lake_regatta_stall, lake_sell_fish and spring_market, and both levels of market_stall_day.

- The prompt asks "The {item} costs {price}. Before you give change, count what the customer gave you. Is it right?"
- Nothing says what the customer meant to pay, and paying more than the price is normal.
- In `market_stall_day.json` (older), the jam costs 6 and the dish shows 5 + 2 + 1 = 8. 5 + 1 would be exact, so either coin could be "the extra one". The game takes back the 1.

Fix: let the customer say the amount. For example, the prompt "The customer says: 'Here's 7.' Count the coins on the dish. Is it 7?"

**6.3 "Count them yourself" needs no counting, and the counting in tens is only in the text**

`count_into_slots` won't accept a piece in a full place (the piece rolls back). So the older prompts ("Four seeds in each pot this time, and six pots. Count them yourself.") can be done by filling each place until it refuses. With the dips hidden, the child never needs to count.

The older counting-in-tens activities are also 30–50 single drags:
- city_mitten_coins: 5 × 10 = 50
- abbey_orchard and coast_nets: 4 × 10 = 40
- city_coins, market_count_coins, sea_catch and winter_apples: 3 × 10 = 30

Their concepts claim "counting in tens" and "place value", but the only skip counting is in the final line, which shows the younger numbers (1.3b).

Fix:
- At the older level, let a place take any number of pieces and check on a Done button, e.g. "This crate has 11. Each crate holds 10."
- End with the child counting the groups by tens: tap each group and hear "ten, twenty, thirty".

**6.4 Word-reading labels can be matched by first letter alone**
- In `city_library.json` (older), the labels are bun, jam, egg, nut and fig, plus cat.
- In `market_labels.json` (older), the labels are bun, jam, egg and nut, plus fig.
- Every label starts with a different letter, so no reading is needed.
- Fix: include pairs that share a first letter (bun/bug, jam/jug, nut/net), as `village_pantry.json` already does with pot and pan.

**6.5 The balance-scale weights**

`balance_scale.gd` draws the weight as a 124-px stone with one dot per scoop, the dots 22 px apart. From weight 7 the dots run off the stone, and the weights go up to 15 (`harvest_flour.json` older), which is about 320 px of dots.

Yet the older hints in `mill_flour.json` (weight 7) and `market_scales.json` (weight 8) say "Count the dots on the stone…" / "Count the dots on the weight…".

The same stone picture is also labelled "the plums", "the fish", "the candle pot" and "the cargo sack".

Fix: draw the dots in rows of five on a wider block, or draw the named item.

### Advisory

- **`garden_rain_gauge.json`:** the child pours water up to lines already drawn, so no rain is measured, although its concept is "measuring liquids". The all_good line asks "which day had the most rain?" but takes no answer. Let the child pick the fullest jar.
- **`workshop_shapes.json`, older:** the younger hint is kept ("Count the corners. A triangle has three, a square has four, and a circle has none."), but corners can't tell squares from rectangles. Add an older hint: "Look at the sides. Are all four the same length?"
- **`coast_set_sail.json`:** "wave goodbye" must come second (load, wave, raise the anchor, hoist the sails, sail away), but it has no causal place in the sequence, and `sequence_cards` accepts only one order. Replace it with "untie the ropes".
- **`give_change` sale pictures don't match the item named:** ribbon, cloth and warm scarf show a flag; spice shows a seedling; pumpkin an apple; basket of mushrooms a leaf; cob of corn wheat; pot of honey a jam jar.
- **Metadata that doesn't match the activity:**
  - `abbey_honey_crates.json` readiness says "equal groups of 4"; the older level uses 8.
  - `bakery_baskets.json` says "numerals 2 to 4"; the older level uses 4–6.
  - `sheepfold_hay.json` says "sharing equally", but the younger child fills three dots per trough (one-to-one, not sharing).
- **Short vowels (check by ear).** `build_word.gd` and `label_pictures.gd` voice a letter as `SOUNDS[ch].get_slice(",", 0)`. So "a, as in apple" and "o, as in on" become a bare "a" and "o" when a word is sounded out and in hints. The text-to-speech voice may say the letter names ("ay", "oh") instead of the short sounds. If it does, voice the full "a, as in apple" there too, or use spellings the voice reads as short vowels.
