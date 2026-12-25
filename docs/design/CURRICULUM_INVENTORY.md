# Curriculum inventory

> Generated from the game's files by `tools/check_curriculum.tscn -- --write`. Don't edit it by hand. What it means, and what is missing, is in [CURRICULUM_GAPS.md](CURRICULUM_GAPS.md).

**In the garden:** 225 activities (209 jobs and 16 Bible stories), 58 rooms, 3 library books, 216 letters, 15 other things in the world and 44 invitations for home.

## How to read this

| Mark | Evidence | What it means |
|---|---|---|
| **C** | checked | The child gives an answer, and the work only finishes when the answer is right. |
| **G** | guided | Pieces that don't belong come back at once. Finishing shows the skill only when the garden also notes that no piece came back. |
| **P** | practised | The child does it with support on the board, or in their own way with no single right answer. |
| **m** | met | The child sees or hears it. Nothing asks them to show it. |

- **Size** is how many things the child places, chooses or answers. It isn't a time. The game has never recorded how long work takes, so no durations are given.
- **When** uses garden days (day 1 is a Monday in spring). "Days 57–61" means the work is only there that week. "From day 8" means it stays.
- Values with an arrow go from level to level: First steps → Growing. One value means the board is the same at each. A dash means the level doesn't have it.
- **↻** can be repeated on other days. **1×** is offered once.

## Subjects at a glance

"Can show" counts skills that today's records could ever show a child doing alone.

| Subject | Skills in the garden | Can show | Proposed | Jobs that practise it | Longest chain |
|---|---|---|---|---|---|
| Mathematics | 33 | 22 | 19 | 148 | 8 |
| Reading | 10 | 2 | 6 | 61 | 6 |
| Spelling | 4 | 0 | 2 | 18 | 5 |
| Writing | 4 | 0 | 4 | 17 | 6 |
| Scripture | 17 passages | – | 8 passages | 16 stories, 2 readings | – |
| Nature | 15 | 8 | 3 | 15 | 4 |
| Science | 9 | 5 | 6 | 15 | 5 |
| Practical life | 12 | 5 | 2 | 52 | 5 |
| Geography | 7 | 2 | 4 | 17 | 8 |
| Music | 5 | 0 | 3 | 0 | 2 |
| Art | 4 | 0 | 3 | 10 | 2 |

## Jobs, place by place

### Miss Miriam's Garden (15)

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **Planting the Bean Row**<br>`garden_bean_row` 1× | one-to-one correspondence; counting to 3; equal groups; measuring with a non-standard unit; plants need space to grow | space along line: 4 markers<br>count into slots: 4 × 3, dots → 4 × 3 | 16 | `math.measure.units` C<br>`practical.planning.spacing` C<br>`math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`nature.plants.life_cycle` m<br>`practical.caring.garden` P<br>`math.number.count_out` – → G | from day 1, all year<br>Miss Miriam's Garden: "Talk to Miss Miriam"<br>The day's letter: day 1 | – | `rw_seed_look` |
| **A Flower Border**<br>`garden_flower_border` 1× | repeating patterns; predicting what comes next; order in creation | continue pattern: 2 in the repeat, 10 long → 3 in the repeat, 12 long | 6 → 9 | `math.pattern.repeat` G<br>`art.design.border` P<br>`practical.caring.garden` P | from day 18, all year<br>Miss Miriam's Garden: "Plant the flower border"<br>The day's letter: day 18 | – | `rw_patterns` |
| **Looking Closely at a Bean Leaf**<br>`garden_look_closely` ↻ | observing closely; using a magnifying glass; counting; recording what you see; insects | look closely: 1 questions → 2 questions | 1 → 2 | `nature.looking.closely` C<br>`math.number.count_what_you_see` C<br>`writing.records.observe` P | from day 5, all year<br>Miss Miriam's Garden: "Look closely at the bean leaves" | `garden.bed_1` | `rw_look_closely` |
| **Measuring the Bean Plants**<br>`garden_measure` ↻ | measuring with a unit; counting; comparing heights; difference | measure with units: 4 things to 6, which is tallest? → 4 things to 9, how much taller? | 19 → 29 | `math.measure.units` G<br>`math.number.one_by_one` P<br>`math.measure.compare` C → –<br>`science.finding.growth` m<br>`math.measure.how_much_taller` – → C<br>`math.number.difference` – → C | from day 9, all year<br>Miss Miriam's Garden: "Measure the bean plants" | `garden.bed_1` | `rw_measure_home` |
| **How Much Have They Grown?**<br>`garden_measure_again` ↻ | measuring with a unit; counting; comparing heights; growth over time | measure with units: 4 things to 8, which is tallest? → 4 things to 12, how much taller? | 27 → 41 | `math.measure.units` G<br>`math.number.one_by_one` P<br>`math.measure.compare` C → –<br>`science.finding.growth` P<br>`math.measure.how_much_taller` – → C<br>`math.number.difference` – → C | from day 19, all year<br>Miss Miriam's Garden: "Measure the bean plants"<br>The day's letter: day 19 | `garden.measured` | `rw_measure_home` |
| **Measuring the Rain**<br>`garden_rain_gauge` 1× | measuring liquids; fractions: half, quarter (older); comparing amounts | pour to line: 3 fills → 4 fills, halves and quarters | 3 → 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`nature.plants.needs` m<br>`nature.seasons.weather` m<br>`math.fractions.half_quarter` – → P | days 134–139, spring<br>Miss Miriam's Garden: "Measure the rain"<br>The day's letter: day 134 | – | `rw_pour_home` |
| **Watering the Beans**<br>`garden_water` ↻ | one-to-one correspondence; equal groups; plants need water | count into slots: 4 × 2, dots → 4 × 3 | 8 → 12 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`nature.plants.needs` m<br>`practical.caring.garden` P<br>`math.number.count_out` – → G | from day 4, all year<br>Miss Miriam's Garden: "Water the beans"<br>The day's letter: day 4 | `garden.bed_1` | `rw_water_plant` |
| **Weeding the Bean Row**<br>`garden_weed` 1× | classification; plants need room and food; living things in the soil | sort into bins: 9 into 2 → 11 into 3 | 9 → 11 | `math.pattern.sort_rule` G<br>`nature.plants.needs` m<br>`practical.caring.garden` P | from day 16, all year<br>Miss Miriam's Garden: "Pull the weeds"<br>The day's letter: day 16 | `garden.bed_1` | `rw_weed_patch` |
| **The Bean Harvest**<br>`harvest_bean_row` 1× | counting in fives; equal groups | count into slots: 4 × 5, dots → 5 × 5 | 20 → 25 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`nature.plants.life_cycle` m<br>`math.number.count_out` – → G | days 239–244, autumn<br>Miss Miriam's Garden: "Pick the beans"<br>The day's letter: day 239 | – | `rw_count_out` |
| **Picking the Beans**<br>`harvest_beans` 1× | counting; one-to-one correspondence; reading numerals | count into slots: 12 in 3 places, dots → 21 in 3 places | 12 → 21 | `math.number.one_by_one` G<br>`math.number.read_numerals` P → G<br>`math.number.count_out` P → G<br>`nature.plants.life_cycle` m | days 71–76, autumn<br>Miss Miriam's Garden: "Pick the beans"<br>The day's letter: day 71 | `garden.bed_1` | `rw_seed_look` |
| **Planting Together**<br>`replant_border` 1× | repeating patterns; cooperation | continue pattern: 2 in the repeat, 10 long → 3 in the repeat, 12 long | 6 → 9 | `math.pattern.repeat` G<br>`art.design.border` P<br>`practical.caring.garden` P | days 60–62, summer<br>Miss Miriam's Garden: "Replant the flower border"<br>The day's letter: day 60 | `community.sorry_note` | `rw_patterns` |
| **Seeds for Everyone**<br>`share_seeds` ↻ | sharing equally; division; remainders (older) | share equally: 15 ÷ 5 → 17 ÷ 5 r2 | 15 → 17 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 51–55, summer<br>Miss Miriam's Garden: "Share the seeds"<br>The day's letter: day 51 | – | `rw_share_snack` |
| **Gifts for Every Friend**<br>`share_spring_flowers` 1× | sharing equally; division; remainders (older) | share equally: 12 ÷ 6 → 20 ÷ 6 r2 | 12 → 20 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 163–167, spring<br>Miss Miriam's Garden: "Share the flowers"<br>The day's letter: day 163 | – | `rw_share_fairly` |
| **A New Bean Row**<br>`spring_bean_row` 1× | measuring with a unit; equal spacing; counting into groups | space along line: 5 markers → 6 markers<br>count into slots: 5 × 3, dots → 6 × 4 | 20 → 30 | `math.measure.units` C<br>`practical.planning.spacing` C<br>`math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`nature.plants.life_cycle` m<br>`practical.caring.garden` P<br>`math.number.count_out` – → G | days 162–167, spring<br>Miss Miriam's Garden: "Plant a new bean row"<br>The day's letter: day 162 | – | `rw_plant_seed` |
| **A Thank-You Card**<br>`thank_you_card` 1× | matching shapes; care and neatness | match to outline: 4 pieces → 6 pieces | 4 → 6 | `math.shape.match` G<br>`art.design.card` m | from day 12, all year<br>Miss Miriam's Garden: "Talk to Miss Miriam"<br>The day's letter: day 12 | – | `rw_thank_you_card` |

### Home (21)

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **A Card for Sam**<br>`card_for_sam` 1× | writing a card; reading words; sentences | compose letter: 3 choices → 5 choices | 3 → 5 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 108–111, winter<br>Home: "Write a card to Sam"<br>The day's letter: day 108 | – | `rw_write_letter` |
| **Invitations to the Festival**<br>`festival_invitations` 1× | writing an invitation; reading words; sentences | compose letter: 2 choices → 5 choices | 2 → 5 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 164–167, spring<br>Home: "Write the invitations"<br>The day's letter: day 164 | – | `rw_write_letter` |
| **A Card for Mr. Amos**<br>`get_well_card` 1× | writing a card; reading words | compose letter: 3 choices → 5 choices | 3 → 5 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 52–55, summer<br>Home: "Make a card for Mr. Amos"<br>The day's letter: day 52 | – | `rw_write_letter` |
| **Invitations to Harvest Home**<br>`harvest_home_invitations` 1× | writing a letter; reading words; sentences | compose letter: 3 choices → 5 choices | 3 → 5 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 242–243, autumn<br>Home: "Write the invitations"<br>The day's letter: day 242 | – | `rw_write_letter` |
| **Invitations to the Supper**<br>`harvest_invitations` 1× | writing an invitation; reading words; days of the week | compose letter: 3 choices → 6 choices | 3 → 6 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m<br>`math.time.days_and_weeks` m | days 73–76, autumn<br>Home: "Write the invitations"<br>The day's letter: day 73 | – | `rw_write_letter` |
| **The Longest Road**<br>`harvest_silas_way` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 6 legs, arrows → 6 legs, words only | 6 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | days 246–247, autumn<br>Home: "Follow Mr. Silas's map"<br>The day's letter: day 246 | – | `rw_draw_map` |
| **Name Signs for the Animals**<br>`home_animal_signs` 1× | letter sounds; hearing each sound in a word; building words from sounds; vowels and consonants | build word: 3 words, letters shown → 4 words, no letters shown, letter pairs | 9 → 11 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m → –<br>`nature.animals.farm` m<br>`spelling.words.two_letters` – → G<br>`reading.sounds.two_letters` – → P | from day 2, all year<br>Home: "Make name signs for the animals"<br>The day's letter: day 2 | – | `rw_sound_hunt` |
| **Collecting the Eggs**<br>`home_eggs` ↻ | one-to-one correspondence; counting out a set; reading numerals; sharing | count into slots: 3 × 2, dots → 9 in 3 places<br>4 other boards on set days | 6 → 9 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → –<br>`nature.animals.farm` m<br>`science.food.sources` m<br>`practical.caring.animals` m<br>`math.number.read_numerals` – → G<br>`math.number.count_out` – → G | from day 15, all year<br>Home: "Collect the eggs"<br>The day's letter: day 15 | – | `rw_count_out` |
| **Pouring Water for Supper**<br>`home_pour_water` ↻ | control of movement; judging an amount; fill lines; half and quarter (older) | pour to line: 3 fills → 3 fills, halves and quarters<br>6 other boards on set days | 3 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`math.fractions.half_quarter` – → P | from day 1, all year<br>Home: "Pour water for supper" | – | `rw_pour_home` |
| **Setting the Table**<br>`home_set_table` ↻ | matching shapes; one-to-one correspondence; left and right; care of the environment | match to outline: 10 pieces<br>5 other boards on set days | 10 | `math.shape.match` G<br>`practical.home.set_table` G | from day 1, all year<br>Home: "Set the table" | – | `rw_set_table` |
| **Spring News**<br>`letter_spring_news` 1× | writing a letter; reading words; sentences | compose letter: 2 choices → 4 choices | 2 → 4 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 138–139, spring<br>Home: "Write spring news"<br>The day's letter: day 138 | – | `rw_write_letter` |
| **A Letter to Captain Mara**<br>`letter_to_mara` 1× | writing a letter; asking questions; reading words | compose letter: 2 choices → 4 choices | 2 → 4 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 122–125, winter<br>Home: "Write to Captain Mara"<br>The day's letter: day 122 | – | `rw_write_letter` |
| **A Letter to the Captain**<br>`letter_to_mara_summer` 1× | writing a letter; reading words; sentences | compose letter: 3 choices | 3 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 222–223, summer<br>Home: "Write to Captain Mara"<br>The day's letter: day 222 | – | `rw_thank_you_card` |
| **A Letter to Sam**<br>`letter_to_sam` 1× | writing a letter; reading words; sentences | compose letter: 3 choices → 5 choices | 3 → 5 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 44–48, summer<br>Home: "Write a letter to Sam"<br>The day's letter: day 44 | – | `rw_write_letter` |
| **A Letter to Sam**<br>`letter_to_sam_summer` 1× | writing a letter; reading words; sentences | compose letter: 3 choices | 3 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 208–209, summer<br>Home: "Write to Sam"<br>The day's letter: day 208 | – | `rw_thank_you_card` |
| **A Letter to the Mountain**<br>`letter_to_silas` 1× | writing a letter; reading words; sentences | compose letter: 3 choices | 3 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 236–237, autumn<br>Home: "Write to Mr. Silas"<br>The day's letter: day 236 | – | `rw_write_letter` |
| **Patching the Coop Roof**<br>`patch_roof` 1× | shape matching; rotation; parts make a whole | fit shapes: 7 pieces → 8 pieces | 7 → 8 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G<br>`practical.caring.animals` m | days 61–62, summer<br>Home: "Patch the coop roof"<br>The day's letter: day 61 | – | `rw_shape_hunt` |
| **Mend the Hens' Sign**<br>`pen_sign_hen` 1× | letter sounds; hearing each sound in a word; building words from sounds | build word: 1 words, letters shown → 1 words, no letters shown | 3 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G | from day 1, all year<br>Home: "Mend the sign" | – | – |
| **Mend the Pen Sign**<br>`pen_sign_pets` 1× | letter sounds; hearing each sound in a word; building words from sounds | build word: 1 words, letters shown → 1 words, no letters shown | 4 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G<br>`spelling.words.longer_sounds` – → G | from day 1, all year<br>Home: "Mend the sign" | – | – |
| **A Letter Along the Road**<br>`road_letter` 1× | writing a letter; reading words; sentences | compose letter: 3 choices → 4 choices | 3 → 4 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 180–181, summer<br>Home: "Write to Mrs. Hannah"<br>The day's letter: day 180 | – | `rw_write_letter` |
| **The Map of the Roads**<br>`road_map` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 2 legs, arrows → 4 legs, words only | 2 → 4 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | days 172–174, summer<br>Home: "Read the road map"<br>The day's letter: day 172 | – | `rw_draw_map` |

### The Valley (20)

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **The Lost Lamb**<br>`find_lamb` 1× | maps; directions; compass points | follow directions: 3 legs, arrows → 3 legs, words only | 3 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`reading.use.directions` – → C | days 58–62, summer<br>The Valley: "Look for the lost lamb"<br>The day's letter: day 58 | `community.fence` | `rw_draw_map` |
| **Planting Acorns**<br>`grove_acorns` 1× | measuring with a non-standard unit; equal groups; trees grow from seeds; patience | space along line: 4 markers<br>count into slots: 4 × 2, dots → 4 × 3 | 12 → 16 | `math.measure.units` C<br>`practical.planning.spacing` C<br>`math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`nature.plants.life_cycle` m<br>`nature.plants.needs` m<br>`practical.caring.garden` P<br>`math.number.count_out` – → G | from day 24, all year<br>The Valley: "Plant the acorns"<br>The day's letter: day 24 | – | `rw_plant_seed` |
| **Filling the Bird Feeders**<br>`grove_bird_feeders` ↻ | capacity; filling to a mark; fractions of a whole (older); caring for birds | pour to line: 3 fills → 3 fills, halves and quarters | 3 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`nature.animals.birds` m<br>`practical.caring.animals` m<br>`math.fractions.half_quarter` – → P | from day 26, all year<br>The Valley: "Fill the bird feeders"<br>The day's letter: day 26 | – | `rw_feed_birds` |
| **Leaves in the Grove**<br>`grove_leaves` ↻ | classification by shape; trees and their leaves; looking closely | sort into bins: 6 into 2 → 9 into 3 | 6 → 9 | `math.pattern.sort_rule` G<br>`nature.plants.leaves` G | from day 22, all year<br>The Valley: "Sort the fallen leaves"<br>The day's letter: day 22 | – | `rw_leaf_hunt` |
| **A Stepping-Stone Path**<br>`grove_stone_path` 1× | repeating patterns; predicting what comes next; size: big and small | continue pattern: 2 in the repeat, 10 long → 3 in the repeat, 12 long | 6 → 9 | `math.pattern.repeat` G | from day 25, all year<br>The Valley: "Lay the stepping stones"<br>The day's letter: day 25 | – | `rw_patterns` |
| **Nature Trail Signs**<br>`grove_trail_signs` 1× | phonemes in order; letter-sound match; spelling CVC words; signs give information | build word: 3 words, letters shown → 4 words, no letters shown | 9 → 12 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G | from day 23, all year<br>The Valley: "Make signs for the nature trail"<br>The day's letter: day 23 | – | `rw_sound_hunt` |
| **After the Storm**<br>`mend_fence` 1× | measuring with a unit; equal groups; counting | space along line: 4 markers<br>count into slots: 4 × 2, dots → 4 × 3 | 12 → 16 | `math.measure.units` C<br>`practical.planning.spacing` C<br>`math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`practical.caring.animals` m<br>`math.number.count_out` – → G | days 57–62, summer<br>The Valley: "Mend the sheepfold fence"<br>The day's letter: day 57 | – | `rw_measure_home` |
| **Words for the Signpost**<br>`mend_signpost` 1× | phonemes; spelling; signs | build word: 3 words, letters shown → 4 words, no letters shown | 12 → 16 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G<br>`spelling.words.longer_sounds` – → G | days 46–48, summer<br>The Valley: "Make words for the signpost"<br>The day's letter: day 46 | – | `rw_sound_hunt` |
| **Flour from the Mill**<br>`mill_flour` ↻ | sorting; comparing weight; balance; where bread comes from | sort into bins: 14 into 2 → 25 into 3<br>balance scale: weighs 5, two scoops → weighs 7, two scoops | 17 → 29 | `math.pattern.sort_rule` G<br>`math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`math.measure.balance_mixed` P<br>`science.food.bread` m<br>`geography.people.work` m | from day 8, all year<br>The Valley: "Help at the mill"<br>The day's letter: day 8 | – | `rw_heavy_light` |
| **Planting the Orchard**<br>`orchard_plant` 1× | measuring with a non-standard unit; sequencing; life cycle of a plant | space along line: 3 markers<br>sequence cards: 5 cards | 8 | `math.measure.units` C<br>`practical.planning.spacing` C<br>`reading.stories.order` C<br>`nature.plants.life_cycle` C<br>`practical.caring.garden` P | from day 10, all year<br>The Valley: "Plant the apple trees"<br>The day's letter: day 10 | – | `rw_apple_seeds` |
| **Mend the Cows' Sign**<br>`pen_sign_cow` 1× | letter sounds; hearing each sound in a word; building words from sounds; two letters that make one sound | build word: 1 words, letters shown, letter pairs → 1 words, no letters shown, letter pairs | 2 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m → –<br>`reading.sounds.two_letters` P<br>`spelling.words.two_letters` – → G | from day 1, all year<br>The Valley: "Mend the sign" | – | – |
| **Mend the Horse's Sign**<br>`pen_sign_horse` 1× | letter sounds; hearing each sound in a word; building words from sounds; two letters that make one sound | build word: 1 words, letters shown, letter pairs → 1 words, no letters shown, letter pairs | 3 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m → –<br>`reading.sounds.two_letters` P<br>`spelling.words.two_letters` – → G | from day 1, all year<br>The Valley: "Mend the sign" | – | – |
| **Mend the Pigs' Sign**<br>`pen_sign_pig` 1× | letter sounds; hearing each sound in a word; building words from sounds | build word: 1 words, letters shown → 1 words, no letters shown | 3 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G | from day 1, all year<br>The Valley: "Mend the sign" | – | – |
| **Mend the Sheep's Sign**<br>`pen_sign_sheep` 1× | letter sounds; hearing each sound in a word; building words from sounds; two letters that make one sound | build word: 1 words, letters shown, letter pairs → 1 words, no letters shown, letter pairs | 3 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m → –<br>`reading.sounds.two_letters` P<br>`spelling.words.two_letters` – → G | from day 1, all year<br>The Valley: "Mend the sign" | – | – |
| **Apples for the Neighbours**<br>`pick_apples` 1× | sharing equally; division | share equally: 16 ÷ 4 → 22 ÷ 5 r2 | 16 → 22 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 72–76, autumn<br>The Valley: "Pick the apples"<br>The day's letter: day 72 | – | `rw_share_snack` |
| **Who Lives in the Pond?**<br>`pond_creatures` ↻ | classification; habitats; living things | sort into bins: 7 into 2 → 10 into 3 | 7 → 10 | `math.pattern.sort_rule` G<br>`nature.animals.homes` G | from day 11, all year<br>The Valley: "Look in the pond"<br>The day's letter: day 11 | – | `rw_creature_hunt` |
| **Mending the Footbridge**<br>`road_footbridge` 1× | shapes; fitting shapes together; turning shapes | fit shapes: 6 pieces | 6 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G | days 176–181, summer<br>The Valley: "Mend the footbridge"<br>The day's letter: day 176 | – | `rw_shape_hunt` |
| **Milestones**<br>`road_milestones` 1× | measuring; equal spaces; distance | space along line: 4 markers → 5 markers | 4 → 5 | `math.measure.units` C<br>`practical.planning.spacing` C | days 170–174, summer<br>The Valley: "Set the milestones"<br>The day's letter: day 170 | – | `rw_measure_home` |
| **Feeding the Lambs**<br>`sheepfold_hay` ↻ | equal groups; one-to-one matching; counting to 3; sharing equally (older) | count into slots: 3 × 3, dots → 4 × 3 | 9 → 12 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`nature.animals.young` m<br>`nature.animals.farm` m<br>`practical.caring.animals` m<br>`math.number.count_out` – → G | from day 5, all year<br>The Valley: "Feed the lambs"<br>The day's letter: day 5 | – | `rw_share_fairly` |
| **Who Stays for Winter?**<br>`winter_birds` 1× | animals in winter; migration; hibernation (older); sorting | sort into bins: 6 into 2 → 7 into 3 | 6 → 7 | `math.pattern.sort_rule` G<br>`nature.animals.winter` G<br>`nature.animals.birds` m<br>`nature.seasons.weather` m | days 92–97, winter<br>The Valley: "Who stays for winter?"<br>The day's letter: day 92 | – | `rw_feed_birds` |

### The Village (51)

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **Tables in the Square**<br>`arrange_tables` 1× | shape matching; rotation; planning a space | fit shapes: 4 pieces → 6 pieces | 4 → 6 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G | days 68–83, summer and autumn<br>The Village: "Arrange the tables"<br>The day's letter: day 68 | `project.painted` | `rw_shape_hunt` |
| **Bread for the Neighbours**<br>`bakery_baskets` ↻ | reading numerals; counting out a set; one-to-one correspondence; comparing more and fewer | count into slots: 9 in 3 places, dots → 15 in 3 places | 9 → 15 | `math.number.one_by_one` G<br>`math.number.read_numerals` P → G<br>`math.number.count_out` P → G | from day 3, all year<br>The Village: "Talk to Mr. Tobias"<br>The day's letter: day 3 | – | `rw_share_bread` |
| **The Cart's Way**<br>`cart_route` 1× | maps; directions; compass points; planning a route | follow directions: 3 legs, arrows → 4 legs, words only | 3 → 4 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`reading.use.directions` – → C | days 50–55, summer<br>The Village: "Plan the cart's way"<br>The day's letter: day 50 | `community.cart_packed` | `rw_draw_map` |
| **Mrs. Ruth's Map**<br>`community_map` ↻ | maps; directions; counting squares; compass points | follow directions: 4 legs, arrows → 5 legs, words only | 4 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`reading.use.directions` – → C | days 43–48, summer<br>The Village: "Look at Mrs. Ruth's map"<br>The day's letter: day 43 | – | `rw_draw_map` |
| **Flour for the Feast**<br>`feast_flour` ↻ | weight; balance; the same as | balance scale: weighs 6 → weighs 9, two scoops | 6 → 5 | `math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`science.food.bread` m<br>`math.measure.balance_mixed` – → P | days 78–83, autumn<br>The Village: "Weigh flour for the feast"<br>The day's letter: day 78 | – | `rw_bake_together` |
| **Milk for Every Cup**<br>`feast_milk` ↻ | capacity; filling to a mark; fractions (older) | pour to line: 4 fills → 4 fills, halves and quarters | 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`math.fractions.half_quarter` – → P | days 80–83, autumn<br>The Village: "Pour milk for the feast"<br>The day's letter: day 80 | – | `rw_pour_home` |
| **The Festival Table**<br>`festival_table` 1× | matching shapes; one-to-one correspondence | match to outline: 10 pieces | 10 | `math.shape.match` G<br>`practical.home.set_table` G | days 165–167, spring<br>The Village: "Set the festival table"<br>The day's letter: day 165 | – | `rw_set_table` |
| **Fetching for the Tables**<br>`fetch_for_tables` ↻ | reading numerals; counting out a set | fill order: 3 lines to 4, pictures → 3 lines to 8, words | 9 → 17 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 65–69, summer<br>The Village: "Read Mr. Amos's list"<br>The day's letter: day 65 | – | `rw_read_list` |
| **Harvest Baskets**<br>`harvest_baskets` 1× | sharing equally; division; remainders (older) | share equally: 12 ÷ 3 → 19 ÷ 4 r3 | 12 → 19 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 241–244, autumn<br>The Village: "Fill the harvest baskets"<br>The day's letter: day 241 | – | `rw_neighbors` |
| **The New Flour**<br>`harvest_flour` 1× | weighing; balance; equal amounts | balance scale: weighs 9 → weighs 15, two scoops | 9 → 8 | `math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`science.food.bread` m<br>`math.measure.balance_mixed` – → P | days 240–244, autumn<br>The Bakery: "Weigh the flour"<br>The day's letter: day 240 | – | `rw_heavy_light` |
| **The Harvest Garland**<br>`harvest_garland` 1× | patterns; repeating units | continue pattern: 2 in the repeat, 10 long → 4 in the repeat, 12 long | 8 | `math.pattern.repeat` G<br>`art.design.border` P<br>`math.pattern.repeat_long` – → G | days 243–244, autumn<br>The Village: "Make the garland"<br>The day's letter: day 243 | – | `rw_patterns` |
| **Harvest Home**<br>`harvest_home` 1× | writing a prayer of thanks; reading words | compose letter: 3 choices → 5 choices | 3 → 5 | A prayer: never linked | days 250–251, autumn<br>The Village: "Join Harvest Home"<br>The day's letter: day 250 | – | `rw_give_thanks_share` |
| **Jugs for the Feast**<br>`harvest_jugs` 1× | measuring liquids; equal amounts; fractions (older) | pour to line: 3 fills → 4 fills, halves and quarters | 3 → 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`math.fractions.half_quarter` – → P | days 249–251, autumn<br>The Village: "Fill the jugs"<br>The day's letter: day 249 | – | `rw_pour_home` |
| **The Harvest Loaves**<br>`harvest_loaves` 1× | shapes; matching shapes | match to outline: 8 pieces | 8 | `math.shape.match` G<br>`practical.home.bake` m | days 248–251, autumn<br>The Bakery: "Load the oven"<br>The day's letter: day 248 | – | `rw_bake_together` |
| **Pies for Every Friend**<br>`harvest_pies` 1× | sharing equally; division; remainders (older) | share equally: 12 ÷ 6 → 20 ÷ 6 r2 | 12 → 20 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 247–251, autumn<br>The Village: "Share the pies"<br>The day's letter: day 247 | – | `rw_share_fairly` |
| **Giving Thanks**<br>`harvest_thanks` 1× | writing; reading words; reflection | compose letter: 3 choices → 5 choices | 3 → 5 | A prayer: never linked | days 82–83, autumn<br>The Village: "Give thanks"<br>The day's letter: day 82 | – | `rw_give_thanks_share` |
| **Lantern Night Buns**<br>`lantern_buns` 1× | matching shapes; fitting things in a space | match to outline: 8 pieces → 10 pieces | 8 → 10 | `math.shape.match` G<br>`practical.home.bake` m | days 109–111, winter<br>The Bakery: "Bake the buns"<br>The day's letter: day 109 | – | `rw_bake_together` |
| **Flags for Lantern Night**<br>`lantern_flags` 1× | patterns; repeating units | continue pattern: 2 in the repeat, 12 long → 4 in the repeat, 12 long | 10 → 8 | `math.pattern.repeat` G<br>`art.design.border` P<br>`math.pattern.repeat_long` – → G | days 106–111, winter<br>The Village: "Make flags for Lantern Night"<br>The day's letter: day 106 | – | `rw_patterns` |
| **Bunting for the Square**<br>`make_bunting` 1× | repeating patterns; predicting | continue pattern: 3 in the repeat, 12 long → 4 in the repeat, 12 long | 9 → 8 | `math.pattern.repeat` G<br>`art.design.border` P<br>`math.pattern.repeat_long` – → G | days 75–76, autumn<br>The Village: "Make the bunting"<br>The day's letter: day 75 | – | `rw_patterns` |
| **Buying at the Market Stall**<br>`market_buy` ↻ | money; counting out; making an amount; change; honest exchange | pay with coins: 2 things to 3 → 2 things to 7, mixed coins | 5 → 11 | `math.money.count_ones` P → –<br>`math.number.count_out` P → –<br>`math.money.make_amounts` – → C | from day 8, all year<br>The Village: "Buy food for supper" | – | `rw_shop_home` |
| **Counting the Takings**<br>`market_count_coins` ↻ | equal groups; counting in fives; skip counting | count into slots: 3 × 5, dots → 3 × 10 | 15 → 30 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.skip_count` m<br>`math.number.count_out` – → G | from day 39, all year<br>The Village: "Help at the bread stall"<br>The day's letter: day 39 | – | `rw_count_out` |
| **Labels for the Market Stall**<br>`market_labels` 1× | first sounds; letter sounds; reading short words; labels tell us what things are | label pictures: 3 first sounds → 4 words | 3 → 4 | `reading.sounds.first` G → –<br>`reading.words.short` – → G<br>`reading.sounds.blend` – → P | from day 4, all year<br>The Village: "Label the market stall" | – | `rw_kitchen_labels` |
| **Miss Miriam's Shopping List**<br>`market_list` ↻ | reading numerals; reading words; counting out a set; lists | fill order: 3 lines to 3, pictures → 4 lines to 6, words | 6 → 15 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | from day 38, all year<br>The Village: "Do Miss Miriam's shopping"<br>The day's letter: day 38 | – | `rw_read_list` |
| **Honest Scales**<br>`market_scales` ↻ | weight; balance; the same as | balance scale: weighs 5 → weighs 8, two scoops | 5 → 4 | `math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`math.measure.balance_mixed` – → P | from day 37, all year<br>The Village: "Help at the bread stall"<br>The day's letter: day 37 | – | `rw_heavy_light` |
| **Selling Eggs at the Market**<br>`market_sell_eggs` ↻ | counting on; giving change; money | give change: 3 sales, paid to 5 → 3 sales, paid to 10 | 7 → 10 | `math.money.give_change` C<br>`math.number.count_on` C<br>`math.money.give_change_mixed` – → C<br>`math.number.difference` – → C | from day 36, all year<br>The Village: "Help Mrs. Ruth sell eggs"<br>The day's letter: day 36 | – | `rw_shop_home` |
| **Minding the Bread Stall**<br>`market_stall_day` ↻ | counting on; giving change; checking | give change: 3 sales, paid to 5 → 3 sales, paid to 10 | 6 | `math.money.give_change` C<br>`math.number.count_on` C<br>`math.money.give_change_mixed` – → C<br>`math.number.difference` – → C | from day 40, all year<br>The Village: "Help at the bread stall"<br>The day's letter: day 40 | – | `rw_shop_home` |
| **Baking Day**<br>`oven_bake` ↻ | matching shape and size; spatial fit; where bread comes from | match to outline: 6 pieces → 8 pieces | 6 → 8 | `math.shape.match` G<br>`science.food.bread` m<br>`science.food.changes` m<br>`practical.home.bake` m<br>`geography.people.work` m | from day 9, all year<br>The Village: "Bake bread with Mr. Tobias"<br>The day's letter: day 9 | `village.flour_day` | `rw_bake_together` |
| **Packing the Cart**<br>`pack_cart` 1× | reading numerals; reading words; counting out a set | fill order: 3 lines to 4, pictures → 4 lines to 6, words | 9 → 17 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 47–55, summer<br>The Village: "Pack the cart for Bellhaven"<br>The day's letter: day 47 | – | `rw_read_list` |
| **Painting the Tables**<br>`paint_tables` 1× | repeating patterns; shapes | continue pattern: 2 in the repeat, 10 long → 3 in the repeat, 12 long | 6 → 9 | `math.pattern.repeat` G | days 67–83, summer and autumn<br>The Village: "Paint the tables"<br>The day's letter: day 67 | – | `rw_patterns` |
| **Planning the Tables**<br>`plan_tables` 1× | sequencing; planning | sequence cards: 5 cards | 5 | `reading.stories.order` C<br>`practical.making.tools` m<br>`practical.planning.steps` C | days 64–69, summer<br>The Village: "Plan the supper tables"<br>The day's letter: day 64 | – | `rw_line_up` |
| **Bread for the Harbour**<br>`road_bread_trays` 1× | shapes; matching shapes | match to outline: 8 pieces | 8 | `math.shape.match` G<br>`practical.home.bake` m<br>`geography.people.trade` m | days 179–181, summer<br>The Bakery: "Load the oven"<br>The day's letter: day 179 | – | `rw_bake_together` |
| **Packing for the Road**<br>`road_cart` 1× | reading a list; reading numerals; counting out a set | fill order: 3 lines to 3, pictures → 4 lines to 5, words | 6 → 12 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`geography.people.trade` m<br>`reading.use.word_list` – → C | days 171–174, summer<br>The Village: "Pack the cart"<br>The day's letter: day 171 | – | `rw_read_list` |
| **Signposts for the Roads**<br>`road_signposts` 1× | sounds in words; spelling short words | build word: 3 words, letters shown → 4 words, no letters shown | 12 → 16 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G<br>`spelling.words.longer_sounds` – → G | days 169–174, summer<br>The Workshop: "Paint the signposts"<br>The day's letter: day 169 | – | `rw_kitchen_labels` |
| **Setting the Long Table**<br>`set_long_table` 1× | one-to-one correspondence; matching; order | match to outline: 10 pieces | 10 | `math.shape.match` G<br>`practical.home.set_table` G | days 79–83, autumn<br>The Village: "Set the long table"<br>The day's letter: day 79 | `project.tables` | `rw_set_table` |
| **Sharing the Pies**<br>`share_pies` 1× | fractions; sharing equally; division | share equally: 8 ÷ 4 → 12 ÷ 4 | 8 → 12 | `math.groups.fair_shares` C<br>`math.fractions.parts_of_whole` m | days 81–83, autumn<br>The Village: "Share the pies"<br>The day's letter: day 81 | – | `rw_share_snack` |
| **Bread to Share**<br>`share_rolls` ↻ | sharing equally; division; fair shares | share equally: 12 ÷ 3 → 14 ÷ 4 r2 | 12 → 14 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 45–48, summer<br>The Village: "Share the rolls"<br>The day's letter: day 45 | – | `rw_share_snack` |
| **Sharing the Work**<br>`share_work` ↻ | sharing equally; division; fair shares | share equally: 12 ÷ 3 → 20 ÷ 3 r2 | 12 → 20 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 66–69, summer<br>The Village: "Share out the nails"<br>The day's letter: day 66 | – | `rw_share_snack` |
| **A Note to Say Sorry**<br>`sorry_note` 1× | writing a note; reading words | compose letter: 3 choices → 5 choices | 3 → 5 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 59–62, summer<br>The Village: "Help Mrs. Ruth write a note"<br>The day's letter: day 59 | – | `rw_write_letter` |
| **The Spring Festival**<br>`spring_festival` 1× | writing a prayer of thanks; reading words | compose letter: 3 choices → 6 choices | 3 → 6 | A prayer: never linked | days 166–167, spring<br>The Village: "Join the Spring Festival"<br>The day's letter: day 166 | – | `rw_give_thanks_share` |
| **The Festival Market**<br>`spring_market` ↻ | sorting by where food comes from; money; giving change | sort into bins: 8 into 2 → 15 into 3<br>give change: 3 sales, paid to 5 → 3 sales, paid to 10 | 17 → 22 | `math.pattern.sort_rule` G<br>`math.money.give_change` C<br>`math.number.count_on` C<br>`science.food.sources` G<br>`geography.people.trade` m<br>`math.money.give_change_mixed` – → C<br>`math.number.difference` – → C | from day 167, spring and summer and autumn<br>The Village: "Help at the festival market" | – | `rw_shop_home` |
| **How Much for the Supper?**<br>`supper_list` ↻ | reading numerals; counting out a set; planning quantities | fill order: 3 lines to 6, pictures → 4 lines to 10, words | 11 → 25 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 74–76, autumn<br>The Village: "Count out the supper food"<br>The day's letter: day 74 | – | `rw_read_list` |
| **Tidying for Mr. Amos**<br>`tidy_workshop` ↻ | classification; order | sort into bins: 9 into 2 → 15 into 3 | 9 → 15 | `math.pattern.sort_rule` G<br>`practical.making.tools` G<br>`practical.planning.tidy` G | days 53–55, summer<br>The Village: "Sort Mr. Amos's nails"<br>The day's letter: day 53 | – | `rw_count_out` |
| **Mrs. Ruth's Pantry**<br>`village_pantry` 1× | first sounds; letter-sound match; reading CVC words; labels tell us what is inside | label pictures: 3 first sounds → 4 words | 3 → 4 | `reading.sounds.first` G → –<br>`reading.words.short` – → G<br>`reading.sounds.blend` – → P | from day 17, all year<br>The Village: "Help Mrs. Ruth label her pantry"<br>The day's letter: day 17 | – | `rw_kitchen_labels` |
| **Welcome, Travellers**<br>`welcome_travellers` ↻ | capacity; filling to a mark; fractions (older) | pour to line: 4 fills → 4 fills, halves and quarters | 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`math.fractions.half_quarter` – → P | days 54–55, summer<br>The Village: "Pour milk for the travellers"<br>The day's letter: day 54 | – | `rw_pour_home` |
| **Warm Porridge**<br>`winter_porridge` ↻ | weighing; balance; equal amounts | balance scale: weighs 7 → weighs 11, two scoops | 7 → 6 | `math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`practical.home.bake` m<br>`math.measure.balance_mixed` – → P | days 95–97, winter<br>The Bakery: "Weigh the oats"<br>The day's letter: day 95 | – | `rw_heavy_light` |
| **A Sled for the Snow**<br>`winter_sled` 1× | reading a list; reading numerals; counting out a set | fill order: 3 lines to 4, pictures → 3 lines to 8, words | 7 → 16 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 94–97, winter<br>The Workshop: "Fetch things for the sled"<br>The day's letter: day 94 | – | `rw_read_list` |
| **Building a Birdhouse**<br>`workshop_birdhouse` 1× | shape matching; rotation; parts make a whole; symmetry | fit shapes: 4 pieces → 5 pieces | 4 → 5 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G<br>`nature.animals.birds` m | from day 33, all year<br>The Village: "Work with Mr. Amos"<br>The day's letter: day 33 | – | `rw_shape_hunt` |
| **Mr. Amos's Note**<br>`workshop_order` ↻ | reading numerals; reading words; counting out a set; lists | fill order: 3 lines to 3, pictures → 3 lines to 5, words | 6 → 11 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`practical.making.tools` m<br>`reading.use.word_list` – → C | from day 31, all year<br>The Village: "Work with Mr. Amos"<br>The day's letter: day 31 | – | `rw_read_list` |
| **Planks in Order**<br>`workshop_planks` ↻ | seriation; comparing lengths; shortest and longest | sequence cards: 5 cards → 6 cards | 5 → 6 | `math.pattern.size_order` C | from day 32, all year<br>The Village: "Work with Mr. Amos"<br>The day's letter: day 32 | – | `rw_line_up` |
| **Shapes in the Workshop**<br>`workshop_shapes` ↻ | classification; naming shapes; sides and corners | sort into bins: 9 into 3 → 12 into 4 | 9 → 12 | `math.pattern.sort_rule` G<br>`math.shape.names` P<br>`geography.people.work` m | from day 29, all year<br>The Village: "Work with Mr. Amos"<br>The day's letter: day 29 | – | `rw_shape_hunt` |
| **Mending the Window**<br>`workshop_window` 1× | shape matching; rotation; parts make a whole | fit shapes: 6 pieces → 10 pieces | 6 → 10 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G | from day 30, all year<br>The Village: "Work with Mr. Amos"<br>The day's letter: day 30 | – | `rw_shape_hunt` |

### The Wilderness (5)

Opens on day 22.

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **Leaves of the Wild Wood**<br>`wild_leaves` ↻ | classification; comparing shapes; trees | sort into bins: 6 into 3 → 12 into 3 | 6 → 12 | `math.pattern.sort_rule` G<br>`nature.plants.leaves` G | from day 22, all year<br>The Wilderness: "Sort the fallen leaves" | – | `rw_leaf_hunt` |
| **Young Trees**<br>`wild_saplings` 1× | measuring with units; comparing heights; difference (older) | measure with units: 4 things to 6, which is tallest? → 4 things to 9, how much taller? | 19 → 27 | `math.measure.units` G<br>`math.number.one_by_one` P<br>`math.measure.compare` C → –<br>`math.measure.how_much_taller` – → C<br>`math.number.difference` – → C | days 137–139, spring<br>The Wilderness: "Measure the young trees"<br>The day's letter: day 137 | – | `rw_measure_home` |
| **Flowers on the Trail**<br>`wild_spring_flowers` 1× | patterns; repeating units | continue pattern: 3 in the repeat, 12 long → 4 in the repeat, 12 long | 9 → 8 | `math.pattern.repeat` G<br>`art.design.border` P<br>`math.pattern.repeat_long` – → G | days 129–132, spring<br>The Wilderness: "Plant the trail flowers"<br>The day's letter: day 129 | – | `rw_patterns` |
| **The Forest Trail**<br>`wild_trail` ↻ | maps; directions; compass points | follow directions: 4 legs, arrows → 6 legs, words only | 4 → 6 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | from day 22, all year<br>The Wilderness: "Read the trail map" | – | `rw_draw_map` |
| **The Great Waterfall in Spring**<br>`wild_waterfall` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 4 legs, arrows → 5 legs, words only | 4 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | days 131–132, spring<br>The Wilderness: "Find the waterfall"<br>The day's letter: day 131 | – | `rw_draw_map` |

### The Farmlands (22)

Opens on day 36.

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **Boxes of Eggs**<br>`farm_egg_boxes` 1× | counting in sixes; equal groups | count into slots: 3 × 6, dots → 4 × 6 | 18 → 24 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`nature.animals.farm` m<br>`math.number.count_out` – → G | days 190–195, summer<br>The Farmlands: "Box the eggs"<br>The day's letter: day 190 | – | `rw_count_out` |
| **Hay for the Cows**<br>`farm_feed` ↻ | sharing equally; division | share equally: 12 ÷ 3 → 14 ÷ 4 r2 | 12 → 14 | `math.groups.fair_shares` C<br>`nature.animals.farm` m<br>`practical.caring.animals` m<br>`math.groups.left_over` – → C | from day 36, all year<br>The Farmlands: "Share hay for the cows" | – | `rw_share_snack` |
| **New Fence Posts**<br>`farm_fence_posts` 1× | measuring; equal spaces | space along line: 4 markers → 5 markers | 4 → 5 | `math.measure.units` C<br>`practical.planning.spacing` C | days 192–195, summer<br>The Farmlands: "Set the fence posts"<br>The day's letter: day 192 | – | `rw_measure_home` |
| **Fruit or Vegetable?**<br>`farm_fruit_veg` 1× | sorting; fruit and vegetables; how plants grow | sort into bins: 8 into 2 → 10 into 2 | 8 → 10 | `math.pattern.sort_rule` G<br>`nature.plants.fruit_veg` G | days 185–188, summer<br>The Farmlands: "Sort for market"<br>The day's letter: day 185 | – | `rw_shape_hunt` |
| **Haymaking**<br>`farm_haymaking` 1× | counting in fours; equal groups | count into slots: 4 × 4, dots → 5 × 4 | 16 → 20 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`math.number.count_out` – → G | days 183–188, summer<br>The Farmlands: "Bundle the hay"<br>The day's letter: day 183 | – | `rw_count_out` |
| **Plum Jam**<br>`farm_jam_sugar` 1× | weighing; balance; equal amounts | balance scale: weighs 6 → weighs 13, two scoops | 6 → 7 | `math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`practical.home.bake` m<br>`math.measure.balance_mixed` – → P | days 186–188, summer<br>Mrs. Hannah's Farmhouse: "Weigh the sugar"<br>The day's letter: day 186 | – | `rw_heavy_light` |
| **The Haymakers' Lunch**<br>`farm_lunch` 1× | sharing equally; division; remainders (older) | share equally: 12 ÷ 4 → 17 ÷ 5 r2 | 12 → 17 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 187–188, summer<br>The Farmlands: "Share the lunch"<br>The day's letter: day 187 | – | `rw_share_bread` |
| **The Market Cart**<br>`farm_market_cart` 1× | reading a list; reading numerals; counting out a set | fill order: 3 lines to 3, pictures → 4 lines to 6, words | 7 → 18 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`geography.people.trade` m<br>`reading.use.word_list` – → C | days 191–195, summer<br>The Farmlands: "Load the cart"<br>The day's letter: day 191 | – | `rw_read_list` |
| **Milk for the Dairy**<br>`farm_milk` 1× | measuring liquids; fractions: half, quarter (older); comparing amounts | pour to line: 3 fills → 4 fills, halves and quarters | 3 → 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`nature.animals.farm` m<br>`science.food.sources` m<br>`practical.caring.animals` m<br>`geography.people.work` m<br>`math.fractions.half_quarter` – → P | days 184–188, summer<br>Mrs. Hannah's Farmhouse: "Pour the milk"<br>The day's letter: day 184 | – | `rw_pour_home` |
| **The Summer Pantry**<br>`farm_pantry_labels` 1× | sounds in words; spelling short words | build word: 3 words, letters shown → 4 words, no letters shown | 9 → 12 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G | days 194–195, summer<br>Mrs. Hannah's Farmhouse: "Label the jars"<br>The day's letter: day 194 | – | `rw_kitchen_labels` |
| **From Seed to Bread**<br>`farm_seed_to_bread` 1× | sequencing; how food is made | sequence cards: 4 cards | 4 | `reading.stories.order` C<br>`nature.plants.life_cycle` m<br>`science.food.bread` C | days 193–195, summer<br>Mrs. Hannah's Farmhouse: "From seed to bread"<br>The day's letter: day 193 | – | `rw_bake_together` |
| **Stooking the Sheaves**<br>`farm_sheaves` ↻ | equal groups; counting; multiplication (groups of) | count into slots: 4 × 3, dots → 5 × 4 | 12 → 20 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`science.food.bread` m<br>`math.number.count_out` – → G | from day 36, all year<br>The Farmlands: "Stand up the sheaves" | – | `rw_count_out` |
| **Mend the Milk Sign**<br>`pen_sign_farm_cows` 1× | letter sounds; hearing each sound in a word; building words from sounds | build word: 1 words, letters shown → 1 words, no letters shown | 4 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G<br>`spelling.words.longer_sounds` – → G | from day 36, all year<br>The Farmlands: "Mend the sign" | – | – |
| **Mend the Egg Sign**<br>`pen_sign_farm_hens` 1× | letter sounds; hearing each sound in a word; building words from sounds; two letters that make one sound | build word: 1 words, letters shown, letter pairs → 1 words, no letters shown, letter pairs | 3 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m → –<br>`reading.sounds.two_letters` P<br>`spelling.words.two_letters` – → G | from day 36, all year<br>The Farmlands: "Mend the sign" | – | – |
| **The Drovers' Sheep**<br>`road_drovers` 1× | counting in fives; equal groups | count into slots: 4 × 5, dots → 5 × 5 | 20 → 25 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`nature.animals.farm` m<br>`math.number.count_out` – → G | days 177–181, summer<br>The Farmlands: "Count the sheep"<br>The day's letter: day 177 | – | `rw_count_out` |
| **Apples for the Winter**<br>`winter_apples` 1× | counting to 20; equal groups of five; groups of ten (older) | count into slots: 4 × 5, dots → 3 × 10 | 20 → 30 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`math.number.count_out` – → G | days 85–90, winter<br>The Farmlands: "Pack apples for the winter"<br>The day's letter: day 85 | – | `rw_count_out` |
| **Baskets in the Snow**<br>`winter_baskets` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 4 legs, arrows → 5 legs, words only | 4 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`reading.use.directions` – → C | days 96–97, winter<br>The Farmlands: "Carry the baskets"<br>The day's letter: day 96 | – | `rw_draw_map` |
| **The Winter Cellar**<br>`winter_cellar` 1× | reading a list; reading numerals; counting out a set | fill order: 3 lines to 4, pictures → 4 lines to 7, words | 9 → 17 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 87–90, winter<br>The Farmlands: "Fill the cellar"<br>The day's letter: day 87 | – | `rw_read_list` |
| **Into the Barn**<br>`winter_flock` 1× | sharing equally; division; remainders (older) | share equally: 9 ÷ 3 → 14 ÷ 4 r2 | 9 → 14 | `math.groups.fair_shares` C<br>`nature.animals.winter` m<br>`nature.animals.farm` m<br>`practical.caring.animals` m<br>`math.groups.left_over` – → C | days 93–97, winter<br>The Farmlands: "Bring the sheep in"<br>The day's letter: day 93 | – | `rw_share_fairly` |
| **Hay for the Long Winter**<br>`winter_hay` ↻ | sharing equally; division by dealing out; remainders (older) | share equally: 12 ÷ 4 → 22 ÷ 5 r2 | 12 → 22 | `math.groups.fair_shares` C<br>`nature.animals.farm` m<br>`practical.caring.animals` m<br>`math.groups.left_over` – → C | days 86–90, winter<br>The Farmlands: "Share the hay"<br>The day's letter: day 86 | – | `rw_share_fairly` |
| **Labels for the Store**<br>`winter_labels` 1× | sounds in words; spelling short words; labels | build word: 3 words, letters shown → 4 words, no letters shown | 9 → 12 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G | days 89–90, winter<br>Mrs. Hannah's Farmhouse: "Label the store boxes"<br>The day's letter: day 89 | – | `rw_kitchen_labels` |
| **A Snug Window**<br>`winter_window` 1× | shapes; turning shapes; fitting shapes together | fit shapes: 7 pieces → 10 pieces | 7 → 10 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G | days 88–90, winter<br>Mrs. Hannah's Farmhouse: "Mend the window"<br>The day's letter: day 88 | – | `rw_shape_hunt` |

### The Lake (12)

Opens on day 43.

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **Life in the Lake**<br>`lake_creatures` ↻ | classification; habitats; living things | sort into bins: 6 into 2 → 9 into 3 | 6 → 9 | `math.pattern.sort_rule` G<br>`nature.animals.homes` G | from day 43, all year<br>The Lake: "See who lives in the lake" | – | `rw_creature_hunt` |
| **Breakfast for the Crews**<br>`lake_crew_breakfast` 1× | sharing equally; division; remainders (older) | share equally: 15 ÷ 3 → 22 ÷ 5 r2 | 15 → 22 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 221–223, summer<br>The Lake: "Share breakfast"<br>The day's letter: day 221 | – | `rw_share_bread` |
| **Mr. Finn's Catch**<br>`lake_fish` ↻ | counting; reading numerals; one-to-one correspondence | count into slots: 9 in 3 places, dots → 18 in 3 places | 9 → 18 | `math.number.one_by_one` G<br>`math.number.read_numerals` P → G<br>`math.number.count_out` P → G<br>`nature.animals.sea_life` m<br>`science.food.sources` m<br>`geography.people.work` m | from day 43, all year<br>The Lake: "Help with the catch" | – | `rw_count_out` |
| **Fish Cakes**<br>`lake_fish_cakes` 1× | weighing; balance; equal amounts | balance scale: weighs 5 → weighs 12, two scoops | 5 → 6 | `math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`practical.home.bake` m<br>`math.measure.balance_mixed` – → P | days 220–223, summer<br>The Lake: "Weigh the flour"<br>The day's letter: day 220 | – | `rw_heavy_light` |
| **The First Ladybird**<br>`lake_ladybird` 1× | observing; counting; recording | look closely: 1 questions → 2 questions | 1 → 2 | `nature.looking.closely` C<br>`math.number.count_what_you_see` C<br>`writing.records.observe` P | days 136–139, spring<br>The Lake: "Look at the ladybird"<br>The day's letter: day 136 | – | `rw_look_closely` |
| **The Regatta**<br>`lake_regatta` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 4 legs, arrows → 5 legs, words only | 4 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | days 218–223, summer<br>The Lake: "Race in the regatta"<br>The day's letter: day 218 | – | `rw_draw_map` |
| **The Regatta Stall**<br>`lake_regatta_stall` ↻ | money; subtraction as finding change; honesty | give change: 3 sales, paid to 5 → 3 sales, paid to 10 | 9 | `math.money.give_change` C<br>`math.number.count_on` C<br>`math.money.give_change_mixed` – → C<br>`math.number.difference` – → C | days 219–223, summer<br>The Lake: "Mind the regatta stall"<br>The day's letter: day 219 | – | `rw_shop_home` |
| **Fish for Sale**<br>`lake_sell_fish` ↻ | money; subtraction as finding change; honesty | give change: 3 sales, paid to 5 → 3 sales, paid to 10 | 7 → 8 | `math.money.give_change` C<br>`math.number.count_on` C<br>`math.money.give_change_mixed` – → C<br>`math.number.difference` – → C | days 130–132, spring<br>The Lake: "Mind the fish table"<br>The day's letter: day 130 | – | `rw_shop_home` |
| **The Fish Come Back**<br>`lake_spring_fish` 1× | equal groups of four; counting to 16; multiplication (older) | count into slots: 4 × 4, dots → 4 × 6 | 16 → 24 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`math.number.count_out` – → G | days 127–132, spring<br>The Lake: "Count the fish"<br>The day's letter: day 127 | – | `rw_count_out` |
| **Spring at the Water's Edge**<br>`lake_spring_life` 1× | habitats; sorting; animals in spring | sort into bins: 6 into 2 → 10 into 3 | 6 → 10 | `math.pattern.sort_rule` G<br>`nature.animals.homes` G<br>`nature.animals.young` m | days 128–132, spring<br>The Lake: "Who lives at the lake?"<br>The day's letter: day 128 | – | `rw_creature_hunt` |
| **The Swallows Come Home**<br>`lake_swallows` 1× | counting in twos; pairs; equal groups | count into slots: 5 × 2, dots → 8 × 2 | 10 → 16 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.skip_count` m<br>`nature.animals.winter` m<br>`nature.animals.birds` m<br>`math.number.count_out` – → G | days 135–139, spring<br>The Lake: "Count the swallows"<br>The day's letter: day 135 | – | `rw_creature_hunt` |
| **A Picnic by the Lake**<br>`road_picnic` 1× | sharing equally; division; remainders (older) | share equally: 8 ÷ 4 → 13 ÷ 4 r1 | 8 → 13 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 173–174, summer<br>The Lake: "Share the picnic"<br>The day's letter: day 173 | – | `rw_share_snack` |

### Bellhaven (16)

Opens on day 50.

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **Sam's Picture Cards**<br>`book_labels` 1× | first sounds; reading short words | label pictures: 4 first sounds → 5 words | 4 → 5 | `reading.sounds.first` G → –<br>`reading.words.short` – → G<br>`reading.sounds.blend` – → P | days 199–202, summer<br>The Library: "Label Sam's cards"<br>The day's letter: day 199 | – | `rw_kitchen_labels` |
| **Animals and Plants**<br>`book_sort_nature` 1× | living things; animals and plants; sorting | sort into bins: 6 into 2 → 10 into 2 | 6 → 10 | `math.pattern.sort_rule` G<br>`science.living.plant_animal` G | days 204–209, summer<br>The Library: "Sort the nature books"<br>The day's letter: day 204 | – | `rw_creature_hunt` |
| **Singing Glasses**<br>`city_bell_glasses` 1× | measuring liquids; fractions (older); sound and pitch | pour to line: 3 fills → 4 fills, halves and quarters | 3 → 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`science.matter.sound` m<br>`music.listening.high_low` m<br>`math.fractions.half_quarter` – → P | days 201–202, summer<br>Bellhaven: "Fill the singing glasses"<br>The day's letter: day 201 | – | `rw_pour_home` |
| **Mrs. Greta's Stall**<br>`city_change` ↻ | counting on; giving change; money | give change: 3 sales, paid to 5 → 3 sales, paid to 10 | 6 → 9 | `math.money.give_change` C<br>`math.number.count_on` C<br>`math.money.give_change_mixed` – → C<br>`math.number.difference` – → C | from day 50, all year<br>Bellhaven: "Help at Mrs. Greta's stall" | – | `rw_shop_home` |
| **Counting for the Merchant**<br>`city_coins` ↻ | equal groups; skip counting; money | count into slots: 4 × 5, dots → 3 × 10 | 20 → 30 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.skip_count` m<br>`math.number.count_out` – → G | from day 50, all year<br>Bellhaven: "Count Mrs. Greta's coins" | – | `rw_count_out` |
| **Bunting for the Fair**<br>`city_fair_bunting` 1× | patterns; repeating units | continue pattern: 3 in the repeat, 12 long → 5 in the repeat, 15 long | 9 → 10 | `math.pattern.repeat` G<br>`art.design.border` P<br>`math.pattern.repeat_long` – → G | days 207–209, summer<br>Bellhaven: "Hang the bunting"<br>The day's letter: day 207 | – | `rw_patterns` |
| **Shopping for the Fair**<br>`city_fair_shopping` ↻ | money; counting coins; making amounts (older) | pay with coins: 3 things to 3 → 2 things to 7, mixed coins | 6 → 11 | `math.money.count_ones` P → –<br>`math.number.count_out` P → –<br>`math.money.make_amounts` – → C | days 206–209, summer<br>Bellhaven: "Shop for the fair"<br>The day's letter: day 206 | – | `rw_shop_home` |
| **The Lantern Maker**<br>`city_lantern_panes` 1× | shapes; half circles; turning shapes | fit shapes: 4 pieces → 6 pieces | 4 → 6 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G<br>`geography.people.work` m | days 102–104, winter<br>Bellhaven: "Mend the lantern"<br>The day's letter: day 102 | – | `rw_shape_hunt` |
| **Sam's Reading Corner**<br>`city_library` 1× | first sounds; reading short words | label pictures: 4 first sounds → 5 words | 4 → 5 | `reading.sounds.first` G → –<br>`reading.words.short` – → G<br>`reading.sounds.blend` – → P | days 101–104, winter<br>The Library: "Sort the reading cards"<br>The day's letter: day 101 | – | `rw_kitchen_labels` |
| **The Mitten Box**<br>`city_mitten_coins` 1× | counting in fives; counting in tens (older); money | count into slots: 4 × 5, dots → 5 × 10 | 20 → 50 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`math.number.count_out` – → G | days 107–111, winter<br>Bellhaven: "Count the mitten coins"<br>The day's letter: day 107 | – | `rw_count_out` |
| **Bread for Every Family**<br>`city_share_bread` 1× | sharing equally; division; remainders (older) | share equally: 15 ÷ 5 → 23 ÷ 5 r3 | 15 → 23 | `math.groups.fair_shares` C<br>`math.groups.left_over` – → C | days 103–104, winter<br>Bellhaven: "Share the bread"<br>The day's letter: day 103 | – | `rw_share_bread` |
| **The Summer Stall**<br>`city_summer_stall` ↻ | money; subtraction as finding change; honesty | give change: 3 sales, paid to 5 → 3 sales, paid to 10 | 9 → 8 | `math.money.give_change` C<br>`math.number.count_on` C<br>`math.money.give_change_mixed` – → C<br>`math.number.difference` – → C | days 200–202, summer<br>Bellhaven: "Mind the stall"<br>The day's letter: day 200 | – | `rw_shop_home` |
| **Minding the Stall**<br>`city_winter_sell` ↻ | money; subtraction as finding change; honesty | give change: 3 sales, paid to 5 → 3 sales, paid to 10 | 6 → 9 | `math.money.give_change` C<br>`math.number.count_on` C<br>`math.money.give_change_mixed` – → C<br>`math.number.difference` – → C | days 100–104, winter<br>Bellhaven: "Mind the stall"<br>The day's letter: day 100 | – | `rw_shop_home` |
| **The Winter Market**<br>`city_winter_stall` 1× | reading a list; reading numerals; counting out a set | fill order: 3 lines to 4, pictures → 4 lines to 7, words | 9 → 17 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 99–104, winter<br>Bellhaven: "Stock Mrs. Greta's stall"<br>The day's letter: day 99 | – | `rw_read_list` |
| **Lantern Night**<br>`lantern_night` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 4 legs, arrows → 5 legs, words only | 4 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`reading.use.directions` – → C | days 110–111, winter<br>Bellhaven: "Lead the lantern parade"<br>The day's letter: day 110 | – | `rw_draw_map` |
| **Flags for the Gate**<br>`road_city_flags` 1× | patterns; repeating units | continue pattern: 2 in the repeat, 10 long → 4 in the repeat, 12 long | 8 | `math.pattern.repeat` G<br>`art.design.border` P<br>`math.pattern.repeat_long` – → G | days 178–181, summer<br>Bellhaven: "Hang the flags"<br>The day's letter: day 178 | – | `rw_patterns` |

### The Monastery (20)

Opens on day 57.

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **A House for Wild Bees**<br>`abbey_bee_house` 1× | shapes; fitting shapes together; turning shapes | fit shapes: 4 pieces → 5 pieces | 4 → 5 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G<br>`nature.plants.pollination` m | days 235–237, autumn<br>The Monastery: "Build the bee house"<br>The day's letter: day 235 | – | `rw_shape_hunt` |
| **Candles for the Dark**<br>`abbey_candles` 1× | weighing; balance; equal amounts | balance scale: weighs 8 → weighs 13, two scoops | 8 → 7 | `math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`math.measure.balance_mixed` – → P | days 121–125, winter<br>The Monastery: "Weigh the wax"<br>The day's letter: day 121 | – | `rw_heavy_light` |
| **A Page to Copy**<br>`abbey_copy_page` 1× | sounds in words; spelling short words | build word: 3 words, letters shown → 4 words, no letters shown | 9 → 12 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G | days 113–118, winter<br>The Scriptorium: "Copy the old page"<br>The day's letter: day 113 | – | `rw_kitchen_labels` |
| **Copying Words**<br>`abbey_copy_words` 1× | sounds in words; spelling short words | build word: 3 words, letters shown → 4 words, no letters shown | 9 → 13 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G<br>`spelling.words.longer_sounds` – → G | days 233–237, autumn<br>The Scriptorium: "Make copy cards"<br>The day's letter: day 233 | – | `rw_kitchen_labels` |
| **A Day at the Monastery**<br>`abbey_day` 1× | sequencing; time of day; first, next, last | sequence cards: 6 cards | 6 | `reading.stories.order` C<br>`math.time.order_of_day` C | days 114–118, winter<br>The Monastery: "Order the day"<br>The day's letter: day 114 | – | `rw_line_up` |
| **The Cloister Floor**<br>`abbey_floor` 1× | shapes; turning shapes; tiling | fit shapes: 5 pieces → 7 pieces | 5 → 7 | `math.shape.match` G<br>`practical.making.fit` P<br>`math.shape.turn` G | days 123–125, winter<br>The Monastery: "Mend the floor"<br>The day's letter: day 123 | – | `rw_shape_hunt` |
| **Who Visits the Flowers?**<br>`abbey_flower_visitors` 1× | living things; habitats; sorting | sort into bins: 7 into 2 → 10 into 2 | 7 → 10 | `math.pattern.sort_rule` G<br>`nature.animals.homes` G<br>`nature.animals.young` m<br>`nature.plants.pollination` m | days 229–230, autumn<br>The Monastery: "Sort the garden creatures"<br>The day's letter: day 229 | – | `rw_creature_hunt` |
| **Herbs for Winter**<br>`abbey_herbs` 1× | sorting by shape; observing leaves | sort into bins: 9 into 3 → 15 into 3 | 9 → 15 | `math.pattern.sort_rule` G<br>`nature.plants.leaves` G | days 115–118, winter<br>The Monastery: "Sort the herbs"<br>The day's letter: day 115 | – | `rw_leaf_hunt` |
| **Honey from the Hives**<br>`abbey_honey` 1× | measuring liquids; fractions (older); comparing amounts | pour to line: 3 fills → 4 fills, halves and quarters | 3 → 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`nature.plants.pollination` m<br>`science.food.sources` m<br>`math.fractions.half_quarter` – → P | days 228–230, autumn<br>The Monastery: "Pour the honey"<br>The day's letter: day 228 | – | `rw_pour_home` |
| **Honey for the Market**<br>`abbey_honey_crates` 1× | counting in fours (older: eights); equal groups | count into slots: 4 × 4, dots → 3 × 8 | 16 → 24 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`geography.people.trade` m<br>`math.number.count_out` – → G | days 232–237, autumn<br>The Monastery: "Pack the honey"<br>The day's letter: day 232 | – | `rw_count_out` |
| **The Map of the Whole Land**<br>`abbey_land_map` 1× | maps; directions: north, south, east, west; places in the land | follow directions: 2 legs, arrows → 4 legs, words only | 2 → 4 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | days 117–118, winter<br>The Monastery: "Read the old map"<br>The day's letter: day 117 | – | `rw_draw_map` |
| **The Monastery Orchard**<br>`abbey_orchard` 1× | counting in fives; equal groups; tens (older) | count into slots: 4 × 5, dots → 4 × 10 | 20 → 40 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`math.number.count_out` – → G | days 234–237, autumn<br>The Monastery: "Pick the apples"<br>The day's letter: day 234 | – | `rw_count_out` |
| **The Wheel of the Year**<br>`abbey_seasons` 1× | seasons; sequencing; cycles | sequence cards: 4 cards | 4 | `reading.stories.order` C<br>`nature.seasons.order` C | days 120–125, winter<br>The Scriptorium: "Order the seasons"<br>The day's letter: day 120 | – | `rw_seed_look` |
| **The Glasshouse**<br>`abbey_seedlings` 1× | measuring with units; comparing heights; difference (older) | measure with units: 4 things to 5, which is tallest? → 4 things to 9, how much taller? | 15 → 26 | `math.measure.units` G<br>`math.number.one_by_one` P<br>`math.measure.compare` C → –<br>`nature.plants.needs` m<br>`math.measure.how_much_taller` – → C<br>`math.number.difference` – → C | days 116–118, winter<br>The Monastery: "Measure the seedlings"<br>The day's letter: day 116 | – | `rw_measure_home` |
| **Seeds for Spring**<br>`abbey_sow_pots` 1× | counting in threes; equal groups; multiplication (older) | count into slots: 5 × 3, dots → 6 × 4 | 15 → 24 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`nature.plants.life_cycle` m<br>`practical.caring.garden` P<br>`math.number.count_out` – → G | days 124–125, winter<br>The Monastery: "Sow seeds for spring"<br>The day's letter: day 124 | – | `rw_plant_seed` |
| **The Sunflowers**<br>`abbey_sunflowers` 1× | measuring with units; comparing heights; difference (older) | measure with units: 4 things to 6, which is tallest? → 4 things to 9, how much taller? | 19 → 29 | `math.measure.units` G<br>`math.number.one_by_one` P<br>`math.measure.compare` C → –<br>`math.measure.how_much_taller` – → C<br>`math.number.difference` – → C | days 205–209, summer<br>The Monastery: "Measure the sunflowers"<br>The day's letter: day 205 | – | `rw_measure_home` |
| **A Border of Flowers**<br>`book_border` 1× | patterns; repeating units | continue pattern: 3 in the repeat, 12 long → 5 in the repeat, 15 long | 9 → 10 | `math.pattern.repeat` G<br>`art.design.border` P<br>`math.pattern.repeat_long` – → G | days 197–202, summer<br>The Scriptorium: "Paint the border"<br>The day's letter: day 197 | – | `rw_patterns` |
| **Carrying the Book**<br>`book_journey` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 3 legs, arrows → 5 legs, words only | 3 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`reading.use.directions` – → C | days 198–202, summer<br>The Scriptorium: "Take the book"<br>The day's letter: day 198 | – | `rw_draw_map` |
| **Copying a Page**<br>`monastery_copy` ↻ | phonemes; spelling; handwriting care | build word: 3 words, letters shown → 4 words, no letters shown | 11 → 15 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G<br>`spelling.words.longer_sounds` – → G | from day 57, all year<br>The Monastery: "Copy a page" | – | `rw_write_letter` |
| **The Old Maps**<br>`monastery_maps` ↻ | maps; directions; compass points; geography | follow directions: 2 legs, arrows → 5 legs, words only | 2 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`reading.use.directions` – → C | from day 57, all year<br>The Monastery: "Look at the old map" | – | `rw_draw_map` |

### The Coast (17)

Opens on day 64.

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **Sorting the Catch**<br>`coast_catch` ↻ | classification; sea creatures | sort into bins: 10 into 3 → 16 into 3 | 10 → 16 | `math.pattern.sort_rule` G<br>`nature.animals.sea_life` G<br>`geography.people.work` m | from day 64, all year<br>The Coast: "Sort the catch" | – | `rw_creature_hunt` |
| **Reading the Sea Chart**<br>`coast_chart` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 3 legs, arrows → 5 legs, words only | 3 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | days 142–146, spring<br>Captain Mara's Cabin: "Read the sea chart"<br>The day's letter: day 142 | – | `rw_draw_map` |
| **Gifts from the Sea**<br>`coast_festival_chest` 1× | reading a list; reading numerals; counting out a set | fill order: 3 lines to 4, pictures → 4 lines to 7, words | 7 → 16 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 152–153, spring<br>The Coast: "Pack the sea chest"<br>The day's letter: day 152 | – | `rw_read_list` |
| **The Harbour Shop**<br>`coast_harbour_shop` ↻ | money; counting coins; making amounts (older) | pay with coins: 2 things to 3 → 2 things to 7, mixed coins | 5 → 13 | `math.money.count_ones` P → –<br>`math.number.count_out` P → –<br>`math.money.make_amounts` – → C | days 150–153, spring<br>The Coast: "Shop at the harbour"<br>The day's letter: day 150 | – | `rw_shop_home` |
| **The Lighthouse Keeper**<br>`coast_lighthouse` 1× | measuring liquids; fractions: half, quarter (older); pouring carefully | pour to line: 3 fills → 4 fills, halves and quarters | 3 → 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`geography.people.work` m<br>`math.fractions.half_quarter` – → P | days 149–153, spring<br>The Coast: "Fill the keeper's jugs"<br>The day's letter: day 149 | – | `rw_pour_home` |
| **Nets of Ten**<br>`coast_nets` 1× | counting in fives; counting in tens (older); place value (older) | count into slots: 4 × 5, dots → 4 × 10 | 20 → 40 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.skip_count` m<br>`math.groups.times` m<br>`math.number.count_out` – → G | days 151–153, spring<br>The Coast: "Count the catch"<br>The day's letter: day 151 | – | `rw_count_out` |
| **Rock Pools**<br>`coast_rock_pools` 1× | living and not living; sorting; habitats | sort into bins: 7 into 2 → 11 into 2 | 7 → 11 | `math.pattern.sort_rule` G<br>`nature.animals.sea_life` m<br>`science.living.alive` G | days 148–153, spring<br>The Coast: "Explore the rock pools"<br>The day's letter: day 148 | – | `rw_creature_hunt` |
| **Setting Sail**<br>`coast_set_sail` 1× | sequencing; first, next, last | sequence cards: 5 cards | 5 | `reading.stories.order` C<br>`practical.planning.steps` C | days 143–146, spring<br>The Coast: "Order the sailing steps"<br>The day's letter: day 143 | – | `rw_line_up` |
| **The Ship's Log**<br>`coast_ships_log` 1× | writing a record; reading words; sentences | compose letter: 3 choices → 6 choices | 3 → 6 | `reading.use.choose_words` P<br>`writing.records.log` P | days 145–146, spring<br>Captain Mara's Cabin: "Write the ship's log"<br>The day's letter: day 145 | – | `rw_write_letter` |
| **Supplies for the Voyage**<br>`coast_supplies` ↻ | reading numerals; reading words; counting out a set | fill order: 3 lines to 4, pictures → 3 lines to 8, words | 8 → 17 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | from day 64, all year<br>The Coast: "Load the ship's stores" | – | `rw_read_list` |
| **The Ship Comes Home**<br>`coast_unload` 1× | sorting; classifying: fruit, vegetables and fish | sort into bins: 9 into 3 → 16 into 3 | 9 → 16 | `math.pattern.sort_rule` G<br>`nature.plants.fruit_veg` G<br>`geography.people.trade` m | days 141–146, spring<br>The Coast: "Sort the cargo"<br>The day's letter: day 141 | – | `rw_count_out` |
| **Weighing the Cargo**<br>`coast_weigh` ↻ | weighing; balance; equal amounts | balance scale: weighs 9 → weighs 14, two scoops | 9 → 7 | `math.measure.balance` C<br>`science.forces.balance` C<br>`math.measure.compare` P<br>`geography.people.trade` m<br>`math.measure.balance_mixed` – → P | days 144–146, spring<br>The Coast: "Weigh the cargo"<br>The day's letter: day 144 | – | `rw_heavy_light` |
| **The Morning Catch**<br>`sea_catch` 1× | counting in fives; equal groups; tens (older) | count into slots: 4 × 5, dots → 3 × 10 | 20 → 30 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`math.number.count_out` – → G | days 212–216, summer<br>The Coast: "Count the catch"<br>The day's letter: day 212 | – | `rw_count_out` |
| **Provisions for the Voyage**<br>`sea_provisions` 1× | reading a list; reading numerals; counting out a set | fill order: 3 lines to 4, pictures → 4 lines to 8, words | 8 → 18 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 211–216, summer<br>The Coast: "Load the provisions"<br>The day's letter: day 211 | – | `rw_read_list` |
| **Living or Not?**<br>`sea_rock_pool` 1× | living and non-living things; sorting | sort into bins: 8 into 2 | 8 | `math.pattern.sort_rule` G<br>`nature.animals.sea_life` m<br>`science.living.alive` G | days 213–216, summer<br>The Coast: "Explore the rock pool"<br>The day's letter: day 213 | – | `rw_creature_hunt` |
| **Signal Flags**<br>`sea_signal_flags` 1× | patterns; repeating units; signals | continue pattern: 2 in the repeat, 10 long → 4 in the repeat, 12 long | 8 | `math.pattern.repeat` G<br>`art.design.border` P<br>`math.pattern.repeat_long` – → G | days 215–216, summer<br>The Coast: "Fly the signal flags"<br>The day's letter: day 215 | – | `rw_patterns` |
| **Fresh Water**<br>`sea_water_casks` 1× | measuring liquids; fractions (older); comparing amounts | pour to line: 3 fills → 4 fills, halves and quarters | 3 → 4 | `math.measure.pour_to_mark` C<br>`practical.home.pour` P<br>`math.fractions.half_quarter` – → P | days 214–216, summer<br>Captain Mara's Cabin: "Fill the water casks"<br>The day's letter: day 214 | – | `rw_pour_home` |

### The Mountains (10)

Opens on day 71.

| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |
|---|---|---|---|---|---|---|---|
| **A Letter from the Mountain**<br>`letter_from_mountain` 1× | writing a letter; reading words; sentences | compose letter: 3 choices → 5 choices | 3 → 5 | `reading.use.choose_words` P<br>`writing.letters.compose` P<br>`writing.letters.parts` m | days 159–160, spring<br>The Mountains: "Write a letter home"<br>The day's letter: day 159 | – | `rw_write_letter` |
| **Building the Cairn**<br>`mountain_cairn` ↻ | repeating patterns; size | continue pattern: 2 in the repeat, 10 long → 3 in the repeat, 12 long | 6 → 9 | `math.pattern.repeat` G | from day 71, all year<br>The Mountains: "Mark the trail" | – | `rw_patterns` |
| **Stores for the Hut**<br>`mountain_hut_stores` 1× | reading a list; reading numerals; counting out a set | fill order: 3 lines to 3, pictures → 4 lines to 6, words | 6 → 15 | `math.number.count_out` C<br>`math.number.read_numerals` P<br>`practical.planning.pack` P<br>`math.number.count_out_mixed` C<br>`reading.use.picture_list` C → –<br>`reading.use.word_list` – → C | days 157–160, spring<br>Mr. Silas's Hut: "Stock the hut"<br>The day's letter: day 157 | – | `rw_read_list` |
| **Lambs on the Mountain**<br>`mountain_lambs` 1× | counting in twos; equal groups; multiplication (older) | count into slots: 4 × 2, dots → 6 × 3 | 8 → 18 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`nature.animals.young` m<br>`math.number.count_out` – → G<br>`math.groups.times` – → m | days 155–160, spring<br>The Mountains: "Settle the lambs"<br>The day's letter: day 155 | – | `rw_count_out` |
| **To the Top**<br>`mountain_summit` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 4 legs, arrows → 6 legs, words only | 4 → 6 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | days 158–160, spring<br>The Mountains: "Climb to the top"<br>The day's letter: day 158 | – | `rw_draw_map` |
| **To the Top**<br>`mountain_trail` ↻ | maps; directions; compass points | follow directions: 4 legs, arrows → 5 legs, words only | 4 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.places.landscapes` m<br>`reading.use.directions` – → C | from day 71, all year<br>The Mountains: "Read Mr. Silas's map" | – | `rw_draw_map` |
| **Marking the Trail**<br>`mountain_trail_stones` 1× | patterns; repeating units | continue pattern: 3 in the repeat, 12 long → 5 in the repeat, 15 long | 9 → 10 | `math.pattern.repeat` G<br>`math.pattern.repeat_long` – → G | days 156–160, spring<br>The Mountains: "Mark the trail"<br>The day's letter: day 156 | – | `rw_patterns` |
| **Down from the High Pasture**<br>`mtn_flock_down` 1× | counting in threes; equal groups; multiplication (older) | count into slots: 4 × 3, dots → 5 × 4 | 12 → 20 | `math.number.one_by_one` G<br>`math.groups.equal_groups` P → G<br>`math.groups.times` m<br>`nature.animals.young` m<br>`nature.animals.farm` m<br>`math.number.count_out` – → G | days 225–230, autumn<br>The Mountains: "Pen the flock"<br>The day's letter: day 225 | – | `rw_count_out` |
| **Labels for the Hut**<br>`mtn_hut_labels` 1× | sounds in words; spelling short words | build word: 3 words, letters shown → 4 words, no letters shown | 10 → 14 | `spelling.sounds.match` P → –<br>`reading.sounds.blend` m<br>`spelling.words.short` – → G<br>`spelling.words.longer_sounds` – → G | days 227–230, autumn<br>Mr. Silas's Hut: "Write the labels"<br>The day's letter: day 227 | – | `rw_kitchen_labels` |
| **Wool for the Monastery**<br>`mtn_wool_trail` 1× | maps; directions: north, south, east, west; counting steps | follow directions: 4 legs, arrows → 5 legs, words only | 4 → 5 | `geography.maps.landmarks` m<br>`geography.maps.arrows` C → –<br>`geography.maps.compass` P → C<br>`geography.people.trade` m<br>`reading.use.directions` – → C | days 226–230, autumn<br>The Mountains: "Take the wool down"<br>The day's letter: day 226 | – | `rw_draw_map` |

## Skills and the work that touches them

Letters count the work by its strongest mark. "Shows alone" says whether the garden's records could show it today.

### Mathematics

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **Counting one by one**<br>`math.number.one_by_one` | Touches or moves each thing once while counting. | First steps | – | 28 G, 15 P: `abbey_honey_crates`, `abbey_orchard`, `abbey_sow_pots`… | yes |
| **Counting what you see**<br>`math.number.count_what_you_see` | Counts things that can't be moved, such as spots on a ladybird. | First steps | `math.number.one_by_one` | 2 C: `garden_look_closely`, `lake_ladybird` | yes |
| **Reading numbers to 10**<br>`math.number.read_numerals` | Reads a written number up to ten and knows how many it means. | First steps | `math.number.one_by_one` | 4 G, 25 P: `bakery_baskets`, `harvest_beans`, `home_eggs`… | yes |
| **Counting out a set**<br>`math.number.count_out` | Takes the right number from a larger pile and stops there. | First steps | `math.number.one_by_one`, `math.number.read_numerals` | 16 C, 27 G, 17 P: `city_winter_stall`, `coast_festival_chest`, `coast_supplies`… | yes |
| **Counting on**<br>`math.number.count_on` | Starts from a number that isn't one and counts up to another, such as from 3 to 5. | First steps | `math.number.count_out` | 8 C: `city_change`, `city_summer_stall`, `city_winter_sell`… | yes |
| **Counting out several sets**<br>`math.number.count_out_mixed` | Gathers three or more different sets from one list without losing the place. | Growing | `math.number.count_out` | 15 C: `city_winter_stall`, `coast_festival_chest`, `coast_supplies`… | yes |
| **Adding within 20**<br>`math.number.add_within_20` | Puts two amounts together and says how many, to twenty. | Growing | `math.number.count_on` | **Proposed.** No board asks for a total. Boards tell the child the total when the work is finished. | – |
| **How many more?**<br>`math.number.difference` | Finds how much bigger one number is than another, within ten. | Growing | `math.number.count_on` | 13 C: `abbey_seedlings`, `abbey_sunflowers`, `city_change`… | yes |
| **Taking away within 20**<br>`math.number.subtract_within_20` | Takes an amount away and says what is left, to twenty. | Growing | `math.number.difference` | **Proposed.** Finding change within ten comes closest. | – |
| **Tens and ones**<br>`math.number.tens_and_ones` | Bundles things in tens and reads the number they make. | Growing | `math.groups.skip_count`, `math.number.read_numerals` | **Proposed.** Older boards fill baskets of ten, but nothing links ten and three to 13. The lead engineer plans bundles of wheat. | – |
| **Adding and taking away with tens**<br>`math.number.add_two_digit` | Adds and takes away two-digit numbers in a real job. | Reaching | `math.number.tens_and_ones`, `math.number.add_within_20`, `math.number.subtract_within_20` | **Proposed.** Nothing in the garden asks for this yet. | – |
| **Reading numbers to 1,000**<br>`math.number.read_to_1000` | Reads, writes and compares numbers with hundreds, tens and ones. | Reaching | `math.number.tens_and_ones` | **Proposed.** No number above 20 has to be read on any board. | – |
| **Sharing equally**<br>`math.groups.fair_shares` | Shares a pile so that everyone has the same. | First steps | `math.number.one_by_one` | 17 C, 3 P: `city_share_bread`, `farm_feed`, `farm_lunch`… | yes |
| **Sharing with some left over**<br>`math.groups.left_over` | Shares as far as it goes and knows that what is left can't go round again. | Growing | `math.groups.fair_shares` | 16 C, 1 P: `city_share_bread`, `farm_feed`, `farm_lunch`… | yes |
| **Making equal groups**<br>`math.groups.equal_groups` | Puts the same number in every basket, box or pot. | First steps | `math.number.count_out` | 24 G, 1 P: `abbey_honey_crates`, `abbey_orchard`, `abbey_sow_pots`… | yes |
| **Counting in twos, fives and tens**<br>`math.groups.skip_count` | Counts along in steps instead of one by one. | Growing | `math.groups.equal_groups` | 10 P, 4 m: `room.11`, `room.19`, `room.27`… | no |
| **Groups of: the idea of multiplying**<br>`math.groups.times` | Sees four baskets of five as four fives, and says how many altogether. | Growing | `math.groups.equal_groups`, `math.groups.skip_count` | 15 m: `abbey_honey_crates`, `abbey_orchard`, `abbey_sow_pots`… | no |
| **Multiplication facts**<br>`math.groups.times_facts` | Knows the facts for 2, 5 and 10, then 3 and 4, and uses them. | Reaching | `math.groups.times` | **Proposed.** No board asks for a product. | – |
| **Sharing undoes grouping**<br>`math.groups.divide_link` | Uses a multiplication fact to work out a share. | Reaching | `math.groups.times_facts`, `math.groups.left_over` | **Proposed.** Grouping and sharing are never brought together on one board. | – |
| **Halves and quarters of a measure**<br>`math.fractions.half_quarter` | Fills to a half, a quarter or three quarters. | Growing | `math.measure.pour_to_mark` | 11 P: `abbey_honey`, `city_bell_glasses`, `coast_lighthouse`… | no |
| **Slices of a whole**<br>`math.fractions.parts_of_whole` | Knows that four quarters make a whole and two quarters make a half. | Growing | `math.groups.fair_shares` | 1 m: `share_pies` | no |
| **Comparing fractions**<br>`math.fractions.compare` | Says which is more, such as three quarters or a half, and finds equal fractions. | Reaching | `math.fractions.half_quarter`, `math.fractions.parts_of_whole` | **Proposed.** The lead engineer plans round loaves and cheese wheels. | – |
| **A fraction of a set**<br>`math.fractions.of_a_set` | Finds a half, third or quarter of a number of things. | Reaching | `math.fractions.parts_of_whole`, `math.groups.fair_shares` | **Proposed.** Only named in stories, never asked. | – |
| **Taller, shorter, heavier, lighter**<br>`math.measure.compare` | Compares two or more things and says which is most. | First steps | – | 5 C, 11 P: `abbey_seedlings`, `abbey_sunflowers`, `garden_measure`… | yes |
| **Filling to a mark**<br>`math.measure.pour_to_mark` | Pours and stops at the line. | First steps | – | 11 C, 1 P: `abbey_honey`, `city_bell_glasses`, `coast_lighthouse`… | yes |
| **Making a scale balance**<br>`math.measure.balance` | Adds or takes away until both sides weigh the same. | First steps | `math.measure.compare` | 9 C, 1 m: `abbey_candles`, `coast_weigh`, `farm_jam_sugar`… | yes |
| **Measuring with equal units**<br>`math.measure.units` | Measures by laying equal blocks or sticks end to end. | First steps | `math.number.one_by_one`, `math.measure.compare` | 7 C, 5 G, 1 P: `farm_fence_posts`, `garden_bean_row`, `grove_acorns`… | yes |
| **Balancing with big and small weights**<br>`math.measure.balance_mixed` | Uses scoops of 1 and 2 together to reach a weight. | Growing | `math.measure.balance`, `math.number.count_on` | 9 P: `abbey_candles`, `coast_weigh`, `farm_jam_sugar`… | no |
| **How much taller?**<br>`math.measure.how_much_taller` | Measures two things and finds the difference. | Growing | `math.measure.units`, `math.number.difference` | 5 C: `abbey_seedlings`, `abbey_sunflowers`, `garden_measure`… | yes |
| **Centimetres, kilograms and litres**<br>`math.measure.standard_units` | Measures with a ruler, a kitchen scale and a measuring jug. | Reaching | `math.measure.units`, `math.number.tens_and_ones` | **Proposed.** Every board uses sticks, blocks and scoops. | – |
| **Around and inside**<br>`math.measure.area_perimeter` | Finds how far it is around a bed, and how many squares cover it. | Reaching | `math.measure.standard_units`, `math.groups.times` | **Proposed.** Nothing in the garden asks for this yet. | – |
| **Matching shape and size**<br>`math.shape.match` | Finds the place a shape fits. | First steps | – | 17 G: `abbey_bee_house`, `abbey_floor`, `arrange_tables`… | yes |
| **Knowing squares, triangles and circles**<br>`math.shape.names` | Sorts and names simple shapes. | First steps | `math.shape.match` | 2 P: `offline.rw_shape_hunt`, `workshop_shapes` | no |
| **Turning a shape to fit**<br>`math.shape.turn` | Turns a shape until it matches the outline. | First steps | `math.shape.match` | 9 G: `abbey_bee_house`, `abbey_floor`, `arrange_tables`… | no |
| **Sides and corners**<br>`math.shape.sides_corners` | Describes a shape by its sides and corners. | Growing | `math.shape.names` | **Proposed.** One job names sides and corners in its notes, but the board only sorts by look. | – |
| **Mirror halves**<br>`math.shape.symmetry` | Finds or completes a shape whose halves match. | Growing | `math.shape.turn` | **Proposed.** The birdhouse job names symmetry, but nothing on its board asks for it. | – |
| **Carrying on a pattern**<br>`math.pattern.repeat` | Sees what repeats and carries it on. | First steps | – | 14 G, 1 P: `book_border`, `city_fair_bunting`, `garden_flower_border`… | no |
| **Sorting by a rule**<br>`math.pattern.sort_rule` | Keeps to one reason while sorting a mixed pile. | First steps | – | 20 G, 1 P: `abbey_flower_visitors`, `abbey_herbs`, `book_sort_nature`… | yes |
| **Longer patterns**<br>`math.pattern.repeat_long` | Carries on a pattern of four or more parts, or one with a repeat inside it. | Growing | `math.pattern.repeat` | 9 G: `book_border`, `city_fair_bunting`, `harvest_garland`… | no |
| **Shortest to longest**<br>`math.pattern.size_order` | Puts things in order of size. | First steps | `math.measure.compare` | 1 C, 1 P: `workshop_planks`, `offline.rw_line_up` | yes |
| **Growing patterns**<br>`math.pattern.growing` | Sees how a pattern grows and says what comes next. | Reaching | `math.pattern.repeat_long`, `math.groups.skip_count` | **Proposed.** Nothing in the garden asks for this yet. | – |
| **Paying in single coins**<br>`math.money.count_ones` | Counts out single coins to match a price. | First steps | `math.number.count_out` | 4 P: `city_fair_shopping`, `coast_harbour_shop`, `market_buy`… | no |
| **Giving change**<br>`math.money.give_change` | Counts on from the price to what was paid. | First steps | `math.money.count_ones`, `math.number.count_on` | 8 C, 1 P: `city_change`, `city_summer_stall`, `city_winter_sell`… | yes |
| **Making an amount with mixed coins**<br>`math.money.make_amounts` | Uses coins of 1, 2 and 5 to make or cover a price. | Growing | `math.money.count_ones`, `math.number.count_on` | 3 C: `city_fair_shopping`, `coast_harbour_shop`, `market_buy` | yes |
| **Adding prices and keeping to a budget**<br>`math.money.add_prices` | Adds two or more prices and knows whether there is enough. | Reaching | `math.money.make_amounts`, `math.number.add_within_20` | **Proposed.** Things are always paid for one at a time. The lead engineer plans a budget job. | – |
| **Change from ten**<br>`math.money.give_change_mixed` | Gives change from up to ten in mixed coins. | Growing | `math.money.give_change`, `math.money.make_amounts` | 8 C: `city_change`, `city_summer_stall`, `city_winter_sell`… | yes |
| **Days of the week**<br>`math.time.days_and_weeks` | Knows which day it is and what comes next. | First steps | – | 2 m: `find.calendar`, `harvest_invitations` | no |
| **The order of a day**<br>`math.time.order_of_day` | Puts the parts of a day in order. | First steps | – | 1 C, 1 m: `abbey_day`, `room.38` | yes |
| **Telling the hour and half hour**<br>`math.time.clock_hours` | Reads o'clock and half past. | Growing | `math.time.order_of_day`, `math.fractions.half_quarter` | **Proposed.** There is no clock to read. The lead engineer plans a brass and wood clock. | – |
| **How long will it take?**<br>`math.time.elapsed` | Works out how much time passes between two clock times. | Reaching | `math.time.clock_hours`, `math.number.add_two_digit` | **Proposed.** The lead engineer plans harbour timetables. | – |
| **Keeping a tally**<br>`math.data.tally` | Counts what comes by and shows it in marks or pictures. | Growing | `math.number.count_what_you_see` | **Proposed.** Nature jobs record one answer at a time. Nothing builds a chart. | – |
| **Reading a chart**<br>`math.data.read_chart` | Answers a question from a simple chart or table. | Reaching | `math.data.tally`, `math.number.difference` | **Proposed.** Nothing in the garden asks for this yet. | – |

### Reading

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **First sounds**<br>`reading.sounds.first` | Hears the first sound in a word and finds its letter. | First steps | – | 4 G, 2 P: `book_labels`, `city_library`, `market_labels`… | no |
| **Blending sounds into a word**<br>`reading.sounds.blend` | Runs three sounds together to say a word. | First steps | `reading.sounds.first` | 4 P, 18 m: `book_labels`, `city_library`, `market_labels`… | no |
| **Two letters, one sound**<br>`reading.sounds.two_letters` | Reads sh, ee, ow and other letter pairs as one sound. | Growing | `reading.sounds.blend` | 5 P: `home_animal_signs`, `pen_sign_cow`, `pen_sign_farm_hens`… | no |
| **Reading short words**<br>`reading.words.short` | Reads a three-letter word and matches it to its picture. | Growing | `reading.sounds.blend` | 4 G: `book_labels`, `city_library`, `market_labels`… | no |
| **Reading common words**<br>`reading.words.common` | Reads everyday words such as the, said and was at sight. | Growing | `reading.words.short` | **Proposed.** These words are everywhere in letters, but no work practises them. | – |
| **Reading longer words**<br>`reading.words.longer` | Breaks a longer word into parts to read it. | Reaching | `reading.words.common`, `reading.sounds.two_letters` | **Proposed.** No work practises this. | – |
| **Following a list with pictures**<br>`reading.use.picture_list` | Uses a list to gather what is asked for, with pictures to help. | First steps | – | 16 C, 13 P: `city_winter_stall`, `coast_festival_chest`, `coast_supplies`… | yes |
| **Choosing words that make sense**<br>`reading.use.choose_words` | Picks a word or phrase that fits a sentence. | First steps | `reading.sounds.first` | 15 P: `card_for_sam`, `coast_ships_log`, `festival_invitations`… | no |
| **Following written directions**<br>`reading.use.directions` | Reads a direction such as 'Go 3 squares east' and follows it. | Growing | `reading.words.short`, `geography.maps.compass` | 17 C: `abbey_land_map`, `book_journey`, `cart_route`… | no |
| **Following a list of words**<br>`reading.use.word_list` | Reads each line of a list and does what it says. | Growing | `reading.use.picture_list`, `reading.words.short` | 16 C, 1 P: `city_winter_stall`, `coast_festival_chest`, `coast_supplies`… | no |
| **Reading a timetable or table**<br>`reading.use.schedule` | Finds the right line and column. | Reaching | `reading.use.word_list`, `math.time.clock_hours` | **Proposed.** The lead engineer plans harbour timetables. | – |
| **Listening to a story**<br>`reading.stories.listen` | Listens to a short story or letter. | First steps | – | 21 m: `book.creation`, `book.psalm_23`, `book.seed_journey`… | no |
| **What happened first?**<br>`reading.stories.order` | Puts the parts of something that happened in order. | First steps | `reading.stories.listen` | 6 C: `abbey_day`, `abbey_seasons`, `coast_set_sail`… | yes |
| **Telling it again**<br>`reading.stories.retell` | Tells a story again in their own words. | First steps | `reading.stories.listen` | **Proposed.** Story figures invite retelling, and the garden keeps only how long it lasted. A grown-up can record what they heard. | – |
| **Finding out from a text**<br>`reading.stories.details` | Answers a question by going back to the words. | Growing | `reading.words.common`, `reading.stories.listen` | **Proposed.** No work asks a question about a letter or story. The lead engineer plans letters with comprehension. | – |
| **Why did they do that?**<br>`reading.stories.why` | Explains a character's reasons, using the story. | Reaching | `reading.stories.details`, `reading.stories.retell` | **Proposed.** Nothing in the garden asks for this yet. | – |

### Spelling

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **Matching letters to sounds**<br>`spelling.sounds.match` | Puts wooden letters in place as each sound is said. | First steps | `reading.sounds.first` | 18 P: `abbey_copy_page`, `abbey_copy_words`, `farm_pantry_labels`… | no |
| **Spelling short words**<br>`spelling.words.short` | Spells a three-letter word by its sounds, with no letters shown. | Growing | `spelling.sounds.match`, `reading.sounds.blend` | 13 G: `abbey_copy_page`, `abbey_copy_words`, `farm_pantry_labels`… | no |
| **Spelling four-letter words**<br>`spelling.words.longer_sounds` | Spells words such as milk and pets, hearing every sound. | Growing | `spelling.words.short` | 7 G: `abbey_copy_words`, `mend_signpost`, `monastery_copy`… | no |
| **Spelling with two-letter sounds**<br>`spelling.words.two_letters` | Uses a letter pair such as sh or ee where a word needs it. | Growing | `spelling.words.short`, `reading.sounds.two_letters` | 5 G: `home_animal_signs`, `pen_sign_cow`, `pen_sign_farm_hens`… | no |
| **Spelling common words**<br>`spelling.words.common` | Spells everyday words that don't follow their sounds. | Reaching | `spelling.words.two_letters`, `reading.words.common` | **Proposed.** Boards so far keep to words with a picture. | – |
| **Word families and endings**<br>`spelling.words.patterns` | Uses a known word to spell another: light, night, lights. | Reaching | `spelling.words.two_letters` | **Proposed.** Nothing in the garden asks for this yet. | – |

### Writing

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **The parts of a letter**<br>`writing.letters.parts` | Knows that a letter has a greeting, a message and a name at the end. | First steps | – | 16 m: `card_for_sam`, `festival_invitations`, `find.letters`… | no |
| **Making a letter**<br>`writing.letters.compose` | Chooses words to finish a letter or card to someone. | First steps | `reading.use.choose_words` | 16 P: `card_for_sam`, `festival_invitations`, `get_well_card`… | no |
| **Writing down what happened**<br>`writing.records.log` | Makes a short record of what was done or seen. | First steps | `reading.use.choose_words` | 2 P: `coast_ships_log`, `offline.rw_read_list` | no |
| **Noting what you saw**<br>`writing.records.observe` | Records a number or fact in a nature notebook. | First steps | `math.number.count_what_you_see` | 2 P: `garden_look_closely`, `lake_ladybird` | no |
| **Writing a sentence**<br>`writing.own.sentence` | Writes one clear sentence of their own. | Growing | `spelling.words.short`, `writing.letters.compose` | **Proposed.** Letters are made from word cards. Nothing asks for a child's own sentence. | – |
| **Capitals and full stops**<br>`writing.own.punctuation` | Marks where sentences begin and end. | Reaching | `writing.own.sentence` | **Proposed.** Nothing in the garden asks for this yet. | – |
| **Writing a short piece**<br>`writing.own.paragraph` | Writes several sentences that belong together. | Reaching | `writing.own.sentence`, `spelling.words.common` | **Proposed.** Best begun on paper and recorded by a grown-up. | – |
| **Forming letters by hand**<br>`writing.hand.letters` | Writes letters with a pencil, starting in the right place. | First steps | – | **Proposed.** A screen is a poor place for this. It belongs on paper, recorded by a grown-up. | – |

### Nature

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **Fruit and vegetables**<br>`nature.plants.fruit_veg` | Sorts common fruit from vegetables. | First steps | – | 2 G: `coast_unload`, `farm_fruit_veg` | yes |
| **Telling leaves apart**<br>`nature.plants.leaves` | Looks at a leaf's shape and says which tree or herb it is from. | First steps | – | 3 G, 2 P: `abbey_herbs`, `grove_leaves`, `wild_leaves`… | yes |
| **From seed to fruit**<br>`nature.plants.life_cycle` | Tells how a plant grows from a seed and makes seeds again. | First steps | – | 1 C, 3 P, 12 m: `orchard_plant`, `offline.rw_apple_seeds`, `offline.rw_mustard_seed`… | yes |
| **What plants need**<br>`nature.plants.needs` | Knows that plants need water, light, food and room. | First steps | – | 10 m: `abbey_seedlings`, `find.seed_garden`, `garden_rain_gauge`… | no |
| **Roots, stems, leaves and flowers**<br>`nature.plants.parts` | Names the parts of a plant and what each does. | Growing | `nature.plants.needs` | **Proposed.** Nothing in the garden asks for this yet. | – |
| **Flowers and their visitors**<br>`nature.plants.pollination` | Knows that bees and butterflies help flowers make seeds. | Growing | `nature.plants.life_cycle`, `nature.animals.homes` | 3 m: `abbey_bee_house`, `abbey_flower_visitors`, `abbey_honey` | no |
| **Knowing some birds**<br>`nature.animals.birds` | Recognises a few birds and how to care for them. | First steps | – | 6 m: `find.nest`, `grove_bird_feeders`, `lake_swallows`… | no |
| **Farm animals and what they eat**<br>`nature.animals.farm` | Knows some farm animals, their food and what they give us. | First steps | – | 13 m: `farm_egg_boxes`, `farm_feed`, `farm_milk`… | no |
| **Where animals live**<br>`nature.animals.homes` | Matches animals to water, land or air. | First steps | – | 4 G, 1 P, 1 m: `abbey_flower_visitors`, `lake_creatures`, `lake_spring_life`… | yes |
| **Fish, crabs and shells**<br>`nature.animals.sea_life` | Tells common sea creatures apart. | First steps | – | 1 G, 4 m: `coast_catch`, `coast_rock_pools`, `find.fishing`… | yes |
| **Baby animals**<br>`nature.animals.young` | Knows that animals have young, and that tadpoles grow into frogs. | First steps | – | 7 m: `abbey_flower_visitors`, `find.nest`, `lake_spring_life`… | no |
| **Who eats what?**<br>`nature.animals.food_chain` | Follows food from a plant to the animals that need it. | Reaching | `nature.animals.homes`, `nature.plants.needs` | **Proposed.** Nothing in the garden asks for this yet. | – |
| **How animals spend the winter**<br>`nature.animals.winter` | Knows that some animals fly away, some stay and some sleep. | Growing | `nature.animals.homes`, `nature.seasons.order` | 1 G, 2 m: `winter_birds`, `lake_swallows`, `winter_flock` | yes |
| **The night sky**<br>`nature.seasons.night_sky` | Knows that the moon seems to change shape, and can find a star pattern. | Growing | – | 2 m: `room.19`, `room.37` | no |
| **The four seasons**<br>`nature.seasons.order` | Puts the seasons in order and says what changes. | First steps | – | 1 C: `abbey_seasons` | yes |
| **Noticing the weather**<br>`nature.seasons.weather` | Notices rain, wind, sun and snow. | First steps | – | 4 m: `find.puddles`, `garden_rain_gauge`, `offline.rw_rainbow`… | no |
| **Keeping a weather record**<br>`nature.seasons.weather_record` | Records the weather for a week and says what changed. | Growing | `nature.seasons.weather`, `math.data.tally` | **Proposed.** One rain gauge job comes close. | – |
| **Looking closely**<br>`nature.looking.closely` | Looks long enough to notice small things. | First steps | – | 2 C, 6 P: `garden_look_closely`, `lake_ladybird`, `offline.rw_apple_seeds`… | yes |

### Science

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **Living or not living**<br>`science.living.alive` | Tells living things from things that never lived or live no longer. | First steps | – | 2 G: `coast_rock_pools`, `sea_rock_pool` | yes |
| **Plants and animals**<br>`science.living.plant_animal` | Sorts living things into plants and animals. | First steps | `science.living.alive` | 1 G: `book_sort_nature` | yes |
| **Families of animals**<br>`science.living.animal_groups` | Groups animals as birds, fish, insects and mammals, and says why. | Reaching | `science.living.plant_animal`, `nature.animals.homes` | **Proposed.** Creature boards sort by home, not by kind of animal. | – |
| **From wheat to bread**<br>`science.food.bread` | Tells the steps from seed to loaf. | First steps | – | 1 C, 10 m: `farm_seed_to_bread`, `farm_sheaves`, `feast_flour`… | yes |
| **Where our food comes from**<br>`science.food.sources` | Says whether food comes from the farm, the bakery, the wood or the sea. | First steps | – | 1 G, 4 m: `spring_market`, `abbey_honey`, `farm_milk`… | yes |
| **How cooking changes things**<br>`science.food.changes` | Notices that dough rises and that heat changes it for good. | Growing | `science.food.bread` | 4 m: `leaven`, `offline.rw_bake_together`, `offline.rw_watch_dough`… | no |
| **Balance**<br>`science.forces.balance` | Sees that the heavier side goes down, and makes both sides level. | First steps | – | 9 C: `abbey_candles`, `coast_weigh`, `farm_jam_sugar`… | yes |
| **Wind and water at work**<br>`science.forces.wind_water` | Knows that wind and rivers can turn a mill. | First steps | – | 4 m: `room.42`, `room.44`, `room.8`… | no |
| **Simple machines**<br>`science.forces.machines` | Shows how a lever, wheel or ramp makes work easier. | Reaching | `science.forces.balance`, `science.forces.wind_water` | **Proposed.** Nothing in the garden asks for this yet. | – |
| **Light and shadow**<br>`science.matter.light` | Shows how a shadow changes as the light moves. | Growing | – | **Proposed.** Lanterns and sun catchers are lovely starting points, but no work explores light. | – |
| **High and low sounds**<br>`science.matter.sound` | Notices that more or less water changes the note of a glass. | Growing | – | 1 m: `city_bell_glasses` | no |
| **What is it made of?**<br>`science.matter.materials` | Chooses a material for a job and says why. | Growing | `science.living.alive` | **Proposed.** Sorting nails, screws and hooks sorts by shape, not material. | – |
| **Measuring change over time**<br>`science.finding.growth` | Measures the same thing again later and says what changed. | First steps | `math.measure.units` | 3 P, 1 m: `garden_measure_again`, `offline.rw_mustard_seed`, `offline.rw_two_soils`… | no |
| **Guess, then find out**<br>`science.finding.predict` | Says what may happen, tries it, and compares. | Growing | `science.finding.growth` | **Proposed.** No board asks for a prediction before the result. | – |
| **Changing one thing at a time**<br>`science.finding.fair_test` | Plans a simple fair test. | Reaching | `science.finding.predict` | **Proposed.** The home invitation to sow seeds in two soils is a good beginning. | – |

### Practical life

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **Helping to bake**<br>`practical.home.bake` | Helps measure, shape and bake. | First steps | – | 8 m: `farm_jam_sugar`, `harvest_loaves`, `lake_fish_cakes`… | no |
| **Pouring with care**<br>`practical.home.pour` | Pours slowly and stops in time. | First steps | – | 12 P: `abbey_honey`, `city_bell_glasses`, `coast_lighthouse`… | no |
| **Setting a table**<br>`practical.home.set_table` | Puts plate, cup, fork, spoon and napkin in their places. | First steps | – | 3 G, 2 P: `festival_table`, `home_set_table`, `set_long_table`… | yes |
| **Following a recipe**<br>`practical.home.recipe` | Reads and follows a short recipe with a grown-up. | Reaching | `practical.home.bake`, `reading.use.word_list`, `math.fractions.half_quarter` | **Proposed.** Best begun at home and recorded by a grown-up. | – |
| **Sewing and stitching**<br>`practical.making.sew` | Knows that cloth is joined with needle and thread. | First steps | – | 7 m: `room.24`, `room.29`, `room.3`… | no |
| **Knowing the tools**<br>`practical.making.tools` | Tells nails, screws and hooks apart. | First steps | – | 1 G, 5 m: `tidy_workshop`, `plan_tables`, `room.26`… | yes |
| **Building from parts**<br>`practical.making.fit` | Fits parts together to make something whole. | First steps | `math.shape.match` | 9 P: `abbey_bee_house`, `abbey_floor`, `arrange_tables`… | no |
| **Looking after animals**<br>`practical.caring.animals` | Knows some of the jobs animals need every day. | First steps | – | 11 m: `farm_feed`, `farm_milk`, `find.hens`… | no |
| **Tending a garden**<br>`practical.caring.garden` | Plants, waters and weeds. | First steps | – | 13 P: `abbey_sow_pots`, `find.seed_garden`, `garden_bean_row`… | no |
| **Gathering what is needed**<br>`practical.planning.pack` | Collects everything for a job or journey. | First steps | – | 29 P: `city_winter_stall`, `coast_festival_chest`, `coast_supplies`… | no |
| **Planning a job in order**<br>`practical.planning.steps` | Puts the steps of a job in order before starting. | First steps | – | 2 C: `coast_set_sail`, `plan_tables` | yes |
| **A place for everything**<br>`practical.planning.tidy` | Puts things back where they belong. | First steps | – | 1 G: `tidy_workshop` | yes |
| **Leaving even spaces**<br>`practical.planning.spacing` | Sets posts or seeds an even distance apart. | First steps | `math.measure.units` | 7 C: `farm_fence_posts`, `garden_bean_row`, `grove_acorns`… | yes |
| **Planning a day's work**<br>`practical.planning.schedule` | Chooses jobs that fit the time there is. | Reaching | `practical.planning.steps`, `math.time.clock_hours` | **Proposed.** Nothing in the garden asks for this yet. | – |

### Geography

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **Finding places by their pictures**<br>`geography.maps.landmarks` | Uses pictures on a map to say where something is. | First steps | – | 18 m: `abbey_land_map`, `book_journey`, `cart_route`… | no |
| **Following arrows on a map**<br>`geography.maps.arrows` | Counts squares and moves the way an arrow points. | First steps | `math.number.one_by_one` | 17 C: `abbey_land_map`, `book_journey`, `cart_route`… | yes |
| **Drawing a map**<br>`geography.maps.draw` | Draws a map of a room or garden from above. | Growing | `geography.maps.landmarks` | **Proposed.** The home invitation asks for this. No board does. | – |
| **North, south, east and west**<br>`geography.maps.compass` | Follows compass words on a map with no arrows. | Growing | `geography.maps.arrows` | 17 C, 1 P: `abbey_land_map`, `book_journey`, `cart_route`… | yes |
| **Giving directions**<br>`geography.maps.give_directions` | Tells someone else how to get there. | Growing | `geography.maps.compass` | **Proposed.** Children always follow directions and never give them. | – |
| **Map scale**<br>`geography.maps.scale` | Uses a scale to work out a real distance. | Reaching | `geography.maps.compass`, `math.measure.standard_units` | **Proposed.** Nothing in the garden asks for this yet. | – |
| **Places in Bible stories**<br>`geography.places.bible_lands` | Knows that stories happened in real places such as Bethlehem and Galilee. | Growing | – | 5 m: `calming_storm`, `fishers`, `good_samaritan`… | no |
| **Coast, mountain, lake, forest and town**<br>`geography.places.landscapes` | Knows different kinds of places and what is found there. | First steps | – | 9 m: `abbey_land_map`, `coast_chart`, `harvest_silas_way`… | no |
| **Countries and continents**<br>`geography.places.real_world` | Finds their own country and some others on a globe. | Reaching | `geography.maps.landmarks` | **Proposed.** The garden's land is a made-up one. | – |
| **People who help each other**<br>`geography.people.work` | Knows what a miller, baker, farmer and fisher do. | First steps | – | 8 m: `city_lantern_panes`, `coast_catch`, `coast_lighthouse`… | no |
| **How goods travel**<br>`geography.people.trade` | Follows food or goods from where they are made to where they are used. | Growing | `geography.people.work` | 8 m: `abbey_honey_crates`, `coast_unload`, `coast_weigh`… | no |

### Music

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **Christmas carols**<br>`music.singing.carols` | Knows a few carols. | First steps | – | 1 m: `find.carols` | no |
| **Knowing some songs**<br>`music.singing.songs` | Sings or hums a few well-known songs. | First steps | – | 1 m: `find.song_book` | no |
| **Copying a short pattern of bells**<br>`music.playing.copy` | Remembers a few sounds or pictures and plays them back. | Growing | – | 5 m: `room.2`, `room.22`, `room.30`… | no |
| **Keeping a steady beat**<br>`music.playing.rhythm` | Claps or taps evenly with a song. | Growing | – | **Proposed.** Playing has no set speed, so nothing practises rhythm. | – |
| **Playing a tune with help**<br>`music.playing.tune` | Follows lit keys to play a tune. | First steps | – | 2 m: `find.carols`, `find.song_book` | no |
| **Reading notes**<br>`music.playing.read_notes` | Plays a short line from written notes. | Reaching | `music.playing.tune` | **Proposed.** The song book shows coloured dots that rise and fall. It does not ask the child to read them. | – |
| **High and low**<br>`music.listening.high_low` | Hears whether a note is higher or lower. | First steps | – | 2 m: `city_bell_glasses`, `find.keyboard` | no |
| **Instruments by ear**<br>`music.listening.instruments` | Tells a piano from a bell, a flute or a string. | Growing | – | **Proposed.** The keyboard offers a piano and bells. Nothing asks which is which. | – |

### Art

| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |
|---|---|---|---|---|---|
| **Choosing colours**<br>`art.colour.choose` | Chooses colours for a picture, sign or quilt. | First steps | – | 9 m: `find.rose_window`, `find.sign_paint`, `room.24`… | no |
| **Mixing colours**<br>`art.colour.mix` | Mixes two colours to make a third. | Growing | `art.colour.choose` | **Proposed.** Colours always come ready. Best begun with real paint. | – |
| **Decorating a card**<br>`art.design.card` | Arranges small things neatly on a card. | First steps | – | 2 m: `offline.rw_thank_you_card`, `thank_you_card` | no |
| **Designing a patchwork**<br>`art.design.quilt` | Plans where colours go in a design with parts. | First steps | – | 7 m: `room.24`, `room.29`, `room.3`… | no |
| **Borders and bunting**<br>`art.design.border` | Uses a repeating pattern to decorate something. | First steps | `math.pattern.repeat` | 10 P: `book_border`, `city_fair_bunting`, `garden_flower_border`… | no |
| **Looking at a painting**<br>`art.picture.look` | Says what they notice in a painting. | Growing | – | **Proposed.** The garden is full of painted pages, but nothing invites a child to talk about one. | – |
| **Drawing what you see**<br>`art.picture.draw` | Draws something from looking at it. | First steps | `nature.looking.closely` | **Proposed.** Best on paper, recorded by a grown-up. | – |

## Scripture

The garden keeps that a story was opened, heard to the end and retold with the figures (in minutes). It keeps nothing about understanding or belief. Every presentation is a draft waiting for theological review. Library readings leave no record at all.

| Passage | Reference | Kind | Themes for gathering lessons | Where |
|---|---|---|---|---|
| The Story of Creation | Genesis 1:1-2:3 | event | creation, wonder, rest | `creation`, `book.creation` |
| Noah and the Rainbow | Genesis 6:5-9:17 | event | promise, hope, God's care | `noah` |
| Abraham and God's promise | Genesis 12:1-9 | event | promise, trust | **Proposed.** On the atrium list. Not written. The passage is a suggestion for the reviewer. |
| Moses and the burning bush | Exodus 3:1-15 | event | God's call | **Proposed.** On the atrium list. Not written. The passage is a suggestion for the reviewer. |
| The Exodus and Passover | Exodus 12:1-14:31 | event | rescue, promise | **Proposed.** On the atrium list. Not written. Needs an age-appropriate presentation and careful review. |
| David the shepherd | 1 Samuel 16:1-13 | event | God's call, the Good Shepherd | **Proposed.** On the atrium list. Not written. The passage is a suggestion for the reviewer. |
| The Lord Is My Shepherd | Psalm 23:1-6 | psalm | the Good Shepherd, peace | `book.psalm_23` |
| The Birth of Jesus | Luke 2:1-20 | event | good news, joy, peace | `nativity` |
| Jesus Calls the Fishermen | Mark 1:16-20 | event | following Jesus, trust | `fishers` |
| Jesus Calms the Storm | Mark 4:35-41 | event | trust, peace | `calming_storm` |
| Bread and Fish for Everyone | John 6:1-14 | event | thanksgiving, giving what we have | `five_thousand` |
| Jesus and the Children | Mark 10:13-16 | event | being welcomed, the Kingdom of God | `jesus_and_children` |
| Zacchaeus | Luke 19:1-10 | event | being found, welcome | `zacchaeus` |
| The Last Supper | Luke 22:7-20 | event | thanksgiving, remembering | **Proposed.** On the atrium list. Not written. Traditions differ here, so the reviewer chooses the passage and the words. |
| The Empty Tomb | Matthew 28:1-10 | event | the Resurrection, new life, joy | `empty_tomb` |
| The road to Emmaus | Luke 24:13-35 | event | the Resurrection, being known | **Proposed.** On the atrium list. Not written. |
| The Good Shepherd | John 10:3-4, 11, 14 | parable | the Good Shepherd, belonging | `good_shepherd` |
| The Lost Sheep | Luke 15:3-7 | parable | the Good Shepherd, being found, joy | `lost_sheep` |
| The Good Samaritan | Luke 10:25-37 | parable | compassion, love of neighbour | `good_samaritan` |
| The Sower | Mark 4:1-9 | parable | listening, growth | `sower` |
| The Mustard Seed | Mark 4:30-32 | parable | the Kingdom of God, growth | `mustard_seed` |
| The Leaven | Matthew 13:33 | parable | the Kingdom of God, growth | `leaven` |
| The Forgiving Father | Luke 15:11-32 | parable | forgiveness, coming home, joy | `forgiving_father` |
| Pentecost | Acts 2:1-21 | event | good news | **Proposed.** On the atrium list. Not written. |
| The first Christians share everything | Acts 2:42-47 | event | giving what we have, community | **Proposed.** On the atrium list. Not written. The passage is a suggestion for the reviewer. |

## Rooms

Each room has a small game with three turns. The later turns ask more, but the scrapbook keeps one page whichever turn was played. A mark in brackets belongs to the turn named.

| Room | Game | Skills | Door |
|---|---|---|---|
| Pack a honey picnic<br>`room.1` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3) | The Village, from day 1 |
| Ring the garden bells<br>`room.2` | bells | `music.playing.copy` m | The Village, from day 1 |
| Sew a quilt for the cradle<br>`room.3` | sew | `art.design.quilt` m<br>`art.colour.choose` m<br>`practical.making.sew` m | The Village, from day 1 |
| Find the clock’s twins<br>`room.4` | pairs | – | The Village, from day 1 |
| Make the lamb a scarf<br>`room.5` | sew | `art.design.quilt` m<br>`art.colour.choose` m<br>`practical.making.sew` m | The Village, from day 1 |
| Sail home past the reeds<br>`room.6` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3) | The Village, from day 1 |
| Grow a sunflower<br>`room.7` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3)<br>`nature.plants.needs` m | Miss Miriam's Garden, from day 1 |
| Turn the windmill<br>`room.8` | mill | `science.food.bread` m<br>`science.forces.wind_water` m | The Valley, from day 1 |
| Turn the water wheel<br>`room.9` | mill | `science.food.bread` m<br>`science.forces.wind_water` m | The Valley, from day 1 |
| Find the three chicks<br>`room.10` | peek | `math.number.one_by_one` P | Home, from day 1 |
| Light the way out of the woods<br>`room.11` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3) | The Wilderness, from day 22 |
| Grind the harvest wheat<br>`room.12` | mill | `science.food.bread` m | The Farmlands, from day 36 |
| Pack lunch for the flock<br>`room.13` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3)<br>`nature.animals.farm` m | The Farmlands, from day 36 |
| Match the seed packets<br>`room.14` | pairs | `nature.plants.life_cycle` m | The Farmlands, from day 36 |
| Feed the little hens<br>`room.15` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3)<br>`nature.animals.farm` m | The Farmlands, from day 36 |
| Find the hidden eggs<br>`room.16` | peek | `math.number.one_by_one` P | The Farmlands, from day 36 |
| Find Mr. Finn’s pairs<br>`room.17` | pairs | – | The Lake, from day 43 |
| Find the sparkling stones<br>`room.18` | peek | `math.number.one_by_one` P | The Mountains, from day 71 |
| Join the mountain stars<br>`room.19` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3)<br>`nature.seasons.night_sky` m | The Mountains, from day 71 |
| Light a candle for someone<br>`room.20` | quiet | A quiet prayer: never linked | The Monastery, from day 57 |
| Match the fragrant leaves<br>`room.21` | pairs | `nature.plants.leaves` P | The Monastery, from day 57 |
| Call the abbey to supper<br>`room.22` | bells | `music.playing.copy` m | The Monastery, from day 57 |
| Pack a sailor’s supper<br>`room.23` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3) | The Coast, from day 64 |
| Make a flag for the ship<br>`room.24` | sew | `art.design.quilt` m<br>`art.colour.choose` m<br>`practical.making.sew` m | The Coast, from day 64 |
| Find the hidden pearls<br>`room.25` | peek | `math.number.one_by_one` P | The Coast, from day 64 |
| Help mend the boat<br>`room.26` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3)<br>`practical.making.tools` m | The Coast, from day 64 |
| Chart a course to the harbour<br>`room.27` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3) | The Coast, from day 64 |
| Guide the boat to the light<br>`room.28` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3) | The Coast, from day 64 |
| Make a pocket for Tom<br>`room.29` | sew | `art.design.quilt` m<br>`art.colour.choose` m<br>`practical.making.sew` m | Bellhaven, from day 50 |
| Ring for the supper guests<br>`room.30` | bells | `music.playing.copy` m | Bellhaven, from day 50 |
| Gather a bright bouquet<br>`room.31` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3) | Bellhaven, from day 50 |
| Match the market baskets<br>`room.32` | pairs | – | Bellhaven, from day 50 |
| Design a toy blanket<br>`room.33` | sew | `art.design.quilt` m<br>`art.colour.choose` m<br>`practical.making.sew` m | Bellhaven, from day 50 |
| Pair the jeweller’s charms<br>`room.34` | pairs | – | Bellhaven, from day 50 |
| Find the inn’s sleepy rabbits<br>`room.35` | peek | `math.number.one_by_one` P | Bellhaven, from day 50 |
| Pray for the village<br>`room.36` | quiet | A quiet prayer: never linked | Bellhaven, from day 50 |
| Draw the crown in the stars<br>`room.37` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3)<br>`nature.seasons.night_sky` m | Bellhaven, from day 50 |
| Match the signs of the day<br>`room.38` | pairs | `math.time.order_of_day` m | Bellhaven, from day 50 |
| Ring the tower bells<br>`room.39` | bells | `music.playing.copy` m | Bellhaven, from day 50 |
| Build a cuckoo clock<br>`room.40` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3)<br>`practical.making.tools` m | The Woodcutter’s Cottage, from day 22 |
| Lead the bee to the blossom<br>`room.41` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3) | The Orchard Cottage, from day 36 |
| Turn the meadow sails<br>`room.42` | mill | `science.food.bread` m<br>`science.forces.wind_water` m | The Meadow Mill, from day 36 |
| Pair the lakeside finds<br>`room.43` | pairs | – | The Lakeside Cottage, from day 43 |
| Turn the river wheel<br>`room.44` | mill | `science.food.bread` m<br>`science.forces.wind_water` m | The River Wheel, from day 57 |
| Fill the miller’s cart<br>`room.45` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3) | The Coast Mill, from day 57 |
| Bring the duckling home<br>`room.46` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3) | The Blue Cottage, from day 64 |
| Find the bees in the leaves<br>`room.47` | peek | `math.number.one_by_one` P | The Lemon Cottage, from day 64 |
| Set out a traveller’s breakfast<br>`room.48` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3) | The Red Roof Inn, from day 64 |
| Find the evening fireflies<br>`room.49` | peek | `math.number.one_by_one` P | The Hillside Hut, from day 71 |
| Light the road to the tower<br>`room.50` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3) | The Watchtower, from day 50 |
| Call the butterflies<br>`room.51` | bells | `music.playing.copy` m | The Bellflower House, from day 50 |
| Sew a bluebell pillow<br>`room.52` | sew | `art.design.quilt` m<br>`art.colour.choose` m<br>`practical.making.sew` m | The Bluebell Cottage, from day 50 |
| Pack a baker’s basket<br>`room.53` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3) | The Bakery, from day 1 |
| Make a bluebird a home<br>`room.54` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3)<br>`practical.making.tools` m | The Workshop, from day 1 |
| Make soup for two<br>`room.55` | basket | `reading.use.picture_list` P<br>`practical.planning.pack` P<br>`math.number.count_out` (P, turn 2 and 3) | Mrs. Hannah's Farmhouse, from day 36 |
| Find the shepherd’s lambs<br>`room.56` | peek | `math.number.one_by_one` P | Mr. Silas's Hut, from day 71 |
| Decorate a bookmark<br>`room.57` | sew | `art.design.quilt` m<br>`art.colour.choose` m<br>`practical.making.sew` m | The Scriptorium, from day 57 |
| Follow the silver fish<br>`room.58` | trail | `math.number.read_numerals` (P, turn 2 and 3)<br>`math.groups.skip_count` (P, turn 3) | Captain Mara's Cabin, from day 64 |

## Books, and other things in the world

| What | Skills met | Where | Does the garden remember it? |
|---|---|---|---|
| In the Beginning<br>`book.creation` | `reading.stories.listen` m | The Chapel | no |
| The Lord Is My Shepherd<br>`book.psalm_23` | `reading.stories.listen` m | The Chapel | no |
| A Seed's Journey<br>`book.seed_journey` | `reading.stories.listen` m<br>`nature.plants.life_cycle` m | The Chapel | no |
| The day's letter<br>`find.letters` | `reading.stories.listen` m<br>`writing.letters.parts` m | Home | yes |
| The song book<br>`find.song_book` | `music.singing.songs` m<br>`music.playing.tune` m | Home | yes |
| Carols on the keyboard<br>`find.carols` | `music.singing.carols` m<br>`music.playing.tune` m | Home, winter | no |
| Free play on the keyboard<br>`find.keyboard` | `music.listening.high_low` m | Home | yes |
| The wall calendar<br>`find.calendar` | `math.time.days_and_weeks` m | Home | no |
| The rose window<br>`find.rose_window` | `art.colour.choose` m | The Chapel | no |
| Painting a pen sign<br>`find.sign_paint` | `art.colour.choose` m | The Valley | no |
| My garden at home<br>`find.seed_garden` | `nature.plants.needs` m<br>`nature.plants.life_cycle` m<br>`practical.caring.garden` P | Home | yes |
| Fishing<br>`find.fishing` | `nature.animals.sea_life` m | The Valley | yes |
| The bluebirds' nest<br>`find.nest` | `nature.animals.birds` m<br>`nature.animals.young` m | The Valley | yes |
| Two ladybirds on a leaf<br>`find.ladybirds` | `nature.animals.homes` m | Miss Miriam's Garden | yes |
| Feeding the hens<br>`find.hens` | `practical.caring.animals` m<br>`nature.animals.farm` m | Home | yes |
| Miss Miriam's mustard plant<br>`find.mustard_plant` | `nature.plants.life_cycle` m | Miss Miriam's Garden | no |
| Splashing in the puddles<br>`find.puddles` | `nature.seasons.weather` m | The Valley | yes |
| The crib by the chapel<br>`find.crib` | – | The Chapel, winter | yes |

## Invitations for home

A child may tick one as tried. That is the child's own word, so it counts as met and nothing more.

| Invitation | Skills | Comes with |
|---|---|---|
| Cut an apple in half<br>`offline.rw_apple_seeds` | `nature.plants.life_cycle` P<br>`nature.looking.closely` P | 1 activity |
| Bake something together<br>`offline.rw_bake_together` | `practical.home.bake` m<br>`science.food.changes` m | 6 activities |
| A quiet bedtime talk<br>`offline.rw_be_still` | Private: never linked | 1 activity |
| A bedtime blessing<br>`offline.rw_blessing` | Private: never linked | 1 activity |
| Do you know this voice?<br>`offline.rw_called_by_name` | Private: never linked | 1 activity |
| Count things out at home<br>`offline.rw_count_out` | `math.number.count_out` P | 20 activities |
| A creation walk<br>`offline.rw_creation_walk` | `nature.looking.closely` P | 1 activity |
| Look for little creatures<br>`offline.rw_creature_hunt` | `nature.animals.homes` P<br>`nature.looking.closely` P | 9 activities |
| The day you were born<br>`offline.rw_day_you_were_born` | `reading.stories.listen` m | 1 activity |
| Draw a map of home<br>`offline.rw_draw_map` | `geography.maps.landmarks` m<br>`geography.maps.compass` P | 17 activities |
| Feed the birds<br>`offline.rw_feed_birds` | `nature.animals.birds` m<br>`practical.caring.animals` m | 2 activities |
| Find the hidden one<br>`offline.rw_find_the_one` | `math.number.one_by_one` P | 1 activity |
| Follow the leader<br>`offline.rw_follow_me` | – | 1 activity |
| A talk about forgiving<br>`offline.rw_forgiven` | Private: never linked | 1 activity |
| Thanks before a meal<br>`offline.rw_give_thanks_share` | Private: never linked | 4 activities |
| Heavier or lighter?<br>`offline.rw_heavy_light` | `math.measure.compare` P<br>`math.measure.balance` m | 8 activities |
| First sounds in the kitchen<br>`offline.rw_kitchen_labels` | `reading.sounds.first` P | 10 activities |
| A leaf hunt<br>`offline.rw_leaf_hunt` | `nature.plants.leaves` P<br>`math.pattern.sort_rule` P | 3 activities |
| Shortest to longest<br>`offline.rw_line_up` | `math.pattern.size_order` P | 4 activities |
| Look very closely<br>`offline.rw_look_closely` | `nature.looking.closely` P | 2 activities |
| Measure with your hands<br>`offline.rw_measure_home` | `math.measure.units` P<br>`math.measure.compare` P | 8 activities |
| Plant a tiny seed<br>`offline.rw_mustard_seed` | `nature.plants.life_cycle` P<br>`nature.plants.needs` m<br>`science.finding.growth` P | 1 activity |
| Who could you be a neighbour to?<br>`offline.rw_neighbors` | Private: never linked | 2 activities |
| Signs of new life<br>`offline.rw_new_life` | `nature.looking.closely` P<br>`nature.animals.young` m | 1 activity |
| Make a pattern<br>`offline.rw_patterns` | `math.pattern.repeat` P | 14 activities |
| Plant a seed in a pot<br>`offline.rw_plant_seed` | `nature.plants.life_cycle` P<br>`practical.caring.garden` P | 3 activities |
| Pour at the sink<br>`offline.rw_pour_home` | `practical.home.pour` P<br>`math.measure.pour_to_mark` P | 10 activities |
| Look for a rainbow<br>`offline.rw_rainbow` | `nature.seasons.weather` m | 1 activity |
| Write and read a shopping list<br>`offline.rw_read_list` | `reading.use.word_list` P<br>`writing.records.log` P | 14 activities |
| Look inside a seed<br>`offline.rw_seed_look` | `nature.looking.closely` P<br>`nature.plants.life_cycle` m | 3 activities |
| Set the table for a meal<br>`offline.rw_set_table` | `practical.home.set_table` P | 3 activities |
| A shape hunt<br>`offline.rw_shape_hunt` | `math.shape.names` P | 11 activities |
| Share out the bread<br>`offline.rw_share_bread` | `math.groups.fair_shares` P<br>`math.number.one_by_one` P | 4 activities |
| One for you, one for me<br>`offline.rw_share_fairly` | `math.groups.fair_shares` P | 5 activities |
| Share a snack<br>`offline.rw_share_snack` | `math.groups.fair_shares` P<br>`math.groups.left_over` P | 7 activities |
| Play shop<br>`offline.rw_shop_home` | `math.money.count_ones` P<br>`math.money.give_change` P | 11 activities |
| A sound hunt<br>`offline.rw_sound_hunt` | `reading.sounds.first` P | 3 activities |
| Make a thank-you card<br>`offline.rw_thank_you_card` | `art.design.card` m<br>`writing.letters.compose` P | 3 activities |
| Seeds in two soils<br>`offline.rw_two_soils` | `nature.plants.needs` m<br>`science.finding.growth` P | 1 activity |
| Watch the dough rise<br>`offline.rw_watch_dough` | `science.food.changes` m | 1 activity |
| Water a real plant<br>`offline.rw_water_plant` | `nature.plants.needs` m<br>`practical.caring.garden` P | 1 activity |
| Weed a little patch<br>`offline.rw_weed_patch` | `practical.caring.garden` P | 1 activity |
| Welcome a guest<br>`offline.rw_welcome_guest` | `practical.home.set_table` P | 1 activity |
| Write to someone far away<br>`offline.rw_write_letter` | `writing.letters.compose` P<br>`writing.letters.parts` m | 14 activities |

## What the lists show

### Repeatable, but gone when its week ends (19)

The file says `replay: free`, yet the only way in closes with the week.

`city_fair_shopping`, `city_summer_stall`, `city_winter_sell`, `coast_harbour_shop`, `coast_weigh`, `community_map`, `feast_flour`, `feast_milk`, `fetch_for_tables`, `lake_regatta_stall`, `lake_sell_fish`, `share_rolls`, `share_seeds`, `share_work`, `supper_list`, `tidy_workshop`, `welcome_travellers`, `winter_hay`, `winter_porridge`

### Offered once, in one week (131)

If the child misses the week, the work doesn't come back in this garden. After it is done it can't be done again in the village.

`abbey_bee_house`, `abbey_candles`, `abbey_copy_page`, `abbey_copy_words`, `abbey_day`, `abbey_floor`, `abbey_flower_visitors`, `abbey_herbs`, `abbey_honey`, `abbey_honey_crates`, `abbey_land_map`, `abbey_orchard`, `abbey_seasons`, `abbey_seedlings`, `abbey_sow_pots`, `abbey_sunflowers`, `arrange_tables`, `book_border`, `book_journey`, `book_labels`, `book_sort_nature`, `card_for_sam`, `cart_route`, `city_bell_glasses`, `city_fair_bunting`, `city_lantern_panes`, `city_library`, `city_mitten_coins`, `city_share_bread`, `city_winter_stall`, `coast_chart`, `coast_festival_chest`, `coast_lighthouse`, `coast_nets`, `coast_rock_pools`, `coast_set_sail`, `coast_ships_log`, `coast_unload`, `farm_egg_boxes`, `farm_fence_posts`, `farm_fruit_veg`, `farm_haymaking`, `farm_jam_sugar`, `farm_lunch`, `farm_market_cart`, `farm_milk`, `farm_pantry_labels`, `farm_seed_to_bread`, `festival_invitations`, `festival_table`, `find_lamb`, `garden_rain_gauge`, `get_well_card`, `harvest_baskets`, `harvest_bean_row`, `harvest_beans`, `harvest_flour`, `harvest_garland`, `harvest_home`, `harvest_home_invitations`, `harvest_invitations`, `harvest_jugs`, `harvest_loaves`, `harvest_pies`, `harvest_silas_way`, `harvest_thanks`, `lake_crew_breakfast`, `lake_fish_cakes`, `lake_ladybird`, `lake_regatta`, `lake_spring_fish`, `lake_spring_life`, `lake_swallows`, `lantern_buns`, `lantern_flags`, `lantern_night`, `letter_from_mountain`, `letter_spring_news`, `letter_to_mara`, `letter_to_mara_summer`, `letter_to_sam`, `letter_to_sam_summer`, `letter_to_silas`, `make_bunting`, `mend_fence`, `mend_signpost`, `mountain_hut_stores`, `mountain_lambs`, `mountain_summit`, `mountain_trail_stones`, `mtn_flock_down`, `mtn_hut_labels`, `mtn_wool_trail`, `pack_cart`, `paint_tables`, `patch_roof`, `pick_apples`, `plan_tables`, `replant_border`, `road_bread_trays`, `road_cart`, `road_city_flags`, `road_drovers`, `road_footbridge`, `road_letter`, `road_map`, `road_milestones`, `road_picnic`, `road_signposts`, `sea_catch`, `sea_provisions`, `sea_rock_pool`, `sea_signal_flags`, `sea_water_casks`, `set_long_table`, `share_pies`, `share_spring_flowers`, `sorry_note`, `spring_bean_row`, `spring_festival`, `wild_saplings`, `wild_spring_flowers`, `wild_waterfall`, `winter_apples`, `winter_baskets`, `winter_birds`, `winter_cellar`, `winter_flock`, `winter_labels`, `winter_sled`, `winter_window`

### The same board at every level (16)

Nothing the map can measure changes for older children. Words, hints or stories may still differ.

`abbey_day`, `abbey_seasons`, `coast_set_sail`, `farm_seed_to_bread`, `festival_table`, `harvest_loaves`, `home_set_table`, `letter_to_mara_summer`, `letter_to_sam_summer`, `letter_to_silas`, `orchard_plant`, `plan_tables`, `road_bread_trays`, `road_footbridge`, `sea_rock_pool`, `set_long_table`

### Never the day's own letter (29)

Found by exploring, or named in a letter's small jobs.

`city_change`, `city_coins`, `coast_catch`, `coast_supplies`, `farm_feed`, `farm_sheaves`, `garden_look_closely`, `garden_measure`, `home_pour_water`, `home_set_table`, `lake_creatures`, `lake_fish`, `market_buy`, `market_labels`, `monastery_copy`, `monastery_maps`, `mountain_cairn`, `mountain_trail`, `pen_sign_cow`, `pen_sign_farm_cows`, `pen_sign_farm_hens`, `pen_sign_hen`, `pen_sign_horse`, `pen_sign_pets`, `pen_sign_pig`, `pen_sign_sheep`, `spring_market`, `wild_leaves`, `wild_trail`

### Skills with one job only (14)

One missed week and the skill isn't practised in the garden at all.

`math.shape.names`, `math.pattern.size_order`, `math.time.order_of_day`, `nature.plants.life_cycle`, `nature.animals.sea_life`, `nature.animals.winter`, `nature.seasons.order`, `practical.making.tools`, `practical.planning.tidy`, `science.living.plant_animal`, `science.food.bread`, `science.food.sources`, `science.finding.growth`, `writing.records.log`

### Skills today's records can never show (31)

They stay at "tried" however well the child does, because of what the garden doesn't note.

`art.design.border`, `math.groups.skip_count`, `math.groups.times`, `math.fractions.half_quarter`, `math.fractions.parts_of_whole`, `math.measure.balance_mixed`, `math.shape.turn`, `math.shape.names`, `math.pattern.repeat`, `math.pattern.repeat_long`, `math.money.count_ones`, `math.time.days_and_weeks`, `practical.home.pour`, `practical.making.fit`, `practical.caring.garden`, `practical.planning.pack`, `reading.sounds.first`, `reading.sounds.blend`, `reading.sounds.two_letters`, `reading.words.short`, `reading.use.word_list`, `reading.use.directions`, `reading.use.choose_words`, `science.finding.growth`, `spelling.sounds.match`, `spelling.words.short`, `spelling.words.two_letters`, `spelling.words.longer_sounds`, `writing.letters.compose`, `writing.records.log`, `writing.records.observe`

### Work that joins three subjects or more

19 jobs, counting only what the child does:

- `city_winter_stall`: mathematics, practical life, reading
- `coast_festival_chest`: mathematics, practical life, reading
- `coast_supplies`: mathematics, practical life, reading
- `farm_market_cart`: mathematics, practical life, reading
- `fetch_for_tables`: mathematics, practical life, reading
- `garden_flower_border`: mathematics, art, practical life
- `garden_look_closely`: nature, mathematics, writing
- `lake_ladybird`: nature, mathematics, writing
- `market_list`: mathematics, practical life, reading
- `mountain_hut_stores`: mathematics, practical life, reading
- `orchard_plant`: mathematics, practical life, reading, nature
- `pack_cart`: mathematics, practical life, reading
- `replant_border`: mathematics, art, practical life
- `road_cart`: mathematics, practical life, reading
- `sea_provisions`: mathematics, practical life, reading
- `supper_list`: mathematics, practical life, reading
- `winter_cellar`: mathematics, practical life, reading
- `winter_sled`: mathematics, practical life, reading
- `workshop_order`: mathematics, practical life, reading
