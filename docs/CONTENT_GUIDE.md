# Content Guide

Writers, educators and designers can add days, letters, conversations and activities by editing JSON in `content/`. No engine code changes are needed for ordinary content. After editing, run the validator:

```sh
godot --headless --path . res://tools/validate_content.tscn
```

Every file has an `"id"`. All text is plain English for now and passes through `tr()`, so it can be translated later.

## Days — `content/days/day_NNN.json`

```json
{
	"id": "day_002", "day": 2, "week": 1, "arc": "Creation & Home",
	"invitation": "inv_day_002",
	"npcs": {"miriam": "garden_miriam"},
	"primary_activity": "garden_bean_row",
	"free_work": ["home_set_table"],
	"chapel": ["good_samaritan"]
}
```

A big day (a festival, Lantern Night, a trip on the boat) can carry `"event": {"name": "The Harvest Supper", "icon": "wheat"}`. The child's calendar then calls the day by that name and hangs bunting over it. Keep the name to 26 characters. `icon` is one a letter's job may use (`TodaysWork.ICONS`), or `lantern`, `picnic`, `kite`, `snowman` or `chapel` (`Almanac.EVENT_ICONS`). The calendar works out everything else for itself: the letter's first job, Saturday's fun, Sunday, rain and snow, and the roads that open.

A day may also set `"snow"` (0 to 1: how deep the snow lies over the world; a hard frost is about 0.45) and `"snowfall": true` (flakes falling around the child, out of doors).

`npcs` maps a character to an **anchor** placed by a region (e.g. `garden_miriam`, `home_spawn`, `village_plaza`, `chapel_door`, `village_overlook`). Leave a character out and they stay away that day. Day `0` is the template for days past the written content.

The days run in weeks, and day 1 is a Monday. **Monday to Friday** each have a letter with three jobs. **Saturday** is a free day: a day file with no `invitation`, for open play and free work. **Sunday** is the day of rest: a short letter and no jobs, with the neighbours at the Chapel (`chapel_miriam`, `chapel_tobias`, `chapel_ruth`, `chapel_amos`); Sundays past the written days do the same on their own. Twelve weeks make the season's 60 guided days.

## Invitations — `content/invitations/*.json`

`{"id", "from", "body", "signature", "suggests"?, "summary", "done"?, "tasks"?}`. `body` may contain blank lines. A day's letter waits by the cottage door until it is read.

`tasks` is the day's jobs, three at most (a working day has three: the letter's main work and two small everyday ones). Each has a short `text` (two to four words: it is what the corner note shows), a `where` (shown after it in the letter, e.g. "in the sty by the mill"), an `icon` (see `TodaysWork.ICONS`), and either an `activity` (done when that activity was finished today) or `done_when` (conditions, same format as dialogue `when`). Useful facts: `home.table_set_day`, `home.hens_fed_day`, `npc.<id>.greeted_day`, `animals.<kind>.petted_day` (lamb, sheep, cat, dog, cow, horse, pig), each with `"is_today": true`; or `[{"fact": "npc.ruth.card", "equals": "given"}]` for work that ends with a conversation. Stories in the Chapel are never jobs: quiet time is the child's own.

The jobs are listed in full under the letter. The corner note is compact: one picture per job, which gets a green tick when done, and only the next job in words. When all are done the note turns green with `done` (a short thank-you) and the child is told the day's work is finished. A letter without `tasks` has one job: its `summary`, done when the `suggests` activity was finished today. Saturday and Sunday have none. The bed reminds the child of jobs still waiting, but lets them rest anyway.

## Real-world invitations — `content/real_world/*.json`

`{"id", "text", "checkable"}`. These appear in the Journal after an activity that names them. Set `"checkable": false` for faith-related prompts, so there is nothing to tick.

## Dialogue — `content/dialogue/*.json`

```json
{
	"id": "miriam", "speaker": "miriam",
	"entries": [
		{"when": [{"fact": "garden.bed_1", "exists": true}, {"day_at_least": 2}], "start": "growing"},
		{"when": [], "start": "greet"}
	],
	"nodes": {
		"greet": {"text": "...", "next": "offer"},
		"offer": {"text": "...", "choices": [
			{"text": "Yes, please! Let's plant.", "next": "go", "actions": [{"op": "start_activity", "id": "garden_bean_row"}]},
			{"text": "Not yet, thank you.", "next": "later"}
		]}
	}
}
```

A day's `"npcs"` can send a neighbour somewhere for the day (`"ruth": "sheepfold_ruth"`): they wait at that anchor instead of their usual spot. The first entry whose `when` conditions all hold is used. The child's Next button speaks for them: it greets the grown-up ("Hello, Miriam!") the first time they meet that day and says "Goodbye, Miriam!" on the last line. Give a node a `"reply"` when the child should answer something specific, e.g. `"reply": "You're welcome, Ruth!"` after a thank-you (a greeting is added in front if it's their first meeting that day). Node and choice `actions` can `start_activity` (it starts after the conversation closes) and `set_fact` / `increment` / `clear`. Characters' display names live in `content/world/characters.json`.

### Conditions (used everywhere)

| Condition | Meaning |
|---|---|
| `{"fact": "k", "exists": true}` | fact is (not) present |
| `{"fact": "k", "equals": v}` | fact equals a value |
| `{"fact": "k", "at_least": 2}` | numeric fact ≥ 2 |
| `{"fact": "k", "is_today": true}` | fact holds today's day number |
| `{"day": 3}` / `{"day_at_least": 2}` | current day |
| `{"weekday": "sunday"}` | day of the week (`"monday"` … `"sunday"`) |
| `{"can_start": "garden_weed"}` | the activity could be started now (its prerequisites hold, and it is not done if it runs once) |
| `{"any": [...]}` / `{"not": {...}}` | combine |

## Activities — `content/activities/*.json`

| Field | Purpose |
|---|---|
| `id`, `title` | identity; `title` appears on the grown-ups' page |
| `mode` | `"task"` or `"reflection"` (Chapel/Atrium: no hints, no restart, no scoring, quiet styling) |
| `location` | region id |
| `surface` | `soil_bed`, `wood_table` or `atrium_felt` |
| `readiness`, `concepts`, `formation_themes` | learning metadata for adults and future readiness tuning |
| `prerequisites` | conditions for the activity to be offered |
| `intro`, `outro` | story lines `{"speaker"?, "text", "button"?}`. Hands-on boards open on their first step and close automatically. Put directions in the step prompt and its feedback. An outro with `"board": "tuck_in"` still covers seeds |
| `steps` | ordered steps, each `{"id", "primitive", "prompt", "hint"?, "feedback"?, ...config}` |
| `world_effects` | `{"op": "set"/"increment"/"clear", "fact", "value"}`; values may use `$day` and `$<step_id>.<result key>` |
| `replay` | `"free"` (repeat by choice, as far as the `prerequisites` allow) or `"once"` |
| `again` | optional first and last story lines and `journal_line` when a child repeats an activity. Practical boards use the repeat journal and achievement copy |
| `real_world_invitation` | id from `content/real_world` |
| `journal_line` | child-voice sentence added to the Journal |
| `achievement` | optional: what the finishing card says to the child, naming the work ("Your beans are planted! Miss Miriam's row is ready to grow."). One or two short sentences (110 characters at most), about the work, never praise or a score. Without it, the card tells back the first sentence of `journal_line` ("I planted…" becomes "You planted…!"). A date's `variations` entry or `older` may carry its own; a variation with its own `journal_line` and no `achievement` uses its journal line |
| `unavailable_text` | gentle line if the child tries it when it isn't offered |
| `prayer` | `true` when the heart of the activity is a prayer (a grace, a thank-you to God): it ends like a chapel story, with no "Done!" seal or confetti, and is not counted as work on the grown-ups' page |
| `review_status`, `source` | editorial tracking, e.g. Scripture reference |

### Date-specific activities

Use an optional `variations` array to give a repeated job a different purpose on specific dates. Each entry lists unique `days` and can supply `intro`, `steps`, `outro`, `journal_line` and `older`. Keep the same activity ID, prerequisites and completion effects. Choose the day's board with `on_day(day)` before applying `at_level(level)`. Unlisted dates use the ordinary board. See `home_eggs.json` for the apple cake and sharing activities.

To inspect specific dates, run `tools/board_gallery.tscn -- --only=home_eggs:178,home_pour_water:179`. This captures each board at the start and halfway through. Repeat with `--older` to check both levels.

### Three levels

Hands-on activities serve ages 5 to 10 through a grown-up's **Work level** setting: First steps (`younger`), Growing (`older`), Reaching (`oldest`). [What each asks](design/AGES.md). An activity may carry an `"older"` and an `"oldest"` object (`intro`, `outro`, `journal_line`, `achievement`), and each step its own `"older"` and `"oldest"` settings. Growing lays `older` over the usual settings; Reaching lays `oldest` over that. Keep the same work and story, only asking more. Bible stories are the same for everyone.

```json
{"id": "share_hay", "older": {"slots": 4, "show_dimples": false}, "oldest": {"per_slot": 6, "ask": "times"}, ...}
```

- **Another board for one level:** settings that name another `"primitive"` start afresh. Only the step's `id` stays, so write everything that board needs.
- **A part for some levels only:** `"levels": ["oldest"]` on the step.
- **Neighbours' words:** check that `intro`, `outro` and `journal_line` fit every level's numbers. The validator compares what it can.
- After changing a job, run `tools/validate_content.tscn`, `tools/check_curriculum.tscn -- --write` (the [learning map](design/LEARNING_ORCHARD.md)) and `tools/tablet_layout.tscn -- --level=oldest`.

### Primitive configuration

**`space_along_line`**: `markers`, `stick_length`, `tolerance`, optional `row_y`, `row_from`, `row_to`. Result: `count`, `positions` (0–1 along the row). Feedback keys: `placed_all`, `crowded`, `far`, `all_good`.

**`count_into_slots`**: `per_slot` or `counts`, `slots` or `slots_from` (an earlier step's `positions`), `piece` (`bean_seed`, `bread_roll`, `water_drop`, `hay`, ...), `container` (`hole`, `plant`, `basket`, `trough`), `supply_label`, `supply_color`, `spare`, `show_dimples`, `ask` (the child writes the total afterwards: `"count"` for "Altogether", `"sum"` for 4 + 4 + 4, `"times"` for 3 × 4). Result: `slots`, `per_slot`, `pieces`. Feedback: `full`, `all_good`.

**`sort_into_bins`**: `pieces: [{"kind", "count"}]`, `bins: [{"kind", "label", "look": "sack"|"basket"|"pond"|"meadow"|"sky", "pos", "group"?}]`, `pile`, `piece_size`. With `groups: {kind: group}` a bin takes every kind in its `group` (pond creatures into the pond) instead of one kind. Result: `sorted`. Feedback: `mismatch`, `all_good`.

**`sequence_cards`**: `cards: [kind, ...]` in the right order, optional `labels` (a caption on each card) and `show_dots` (dots under each number, on by default). Cards start shuffled; once every place is filled, cards in the wrong place slide back. Kinds: `card_seed`, `card_sprout`, `card_sapling`, `card_blossom`, `card_apples`. Result: `cards`, `tries`. Feedback: `out_of_order`, `all_good`.

**`balance_scale`**: `weight` (in small scoops), `scoops: [{"kind", "weight", "count"}]`, `weight_label`, `supply_label`. Result: `scoops`. Feedback: `heavy`, `all_good`.

**`match_to_outline`**: `slots: [{"kind", "pos": [x, y]}]`, optional `mats`, `box`, `box_label`, `tray`, or `pieces_from_previous: true` to reuse the prior step's pieces. Kinds: `plate`, `bowl_small`, `cup`, `fork`, `spoon`, `knife`, `napkin`, `coin`, `loaf_round`, `loaf_long`, `bread_roll`, `figure:<id>`. `oven: [x, y, w, h]` draws an oven mouth behind the outlines; `card: [x, y, w, h]` an open folded card (with kinds `pressed_daisy`, `pressed_violet`, `pressed_leaf`, `heart`). Result: `placed`. Feedback: `mismatch`, `all_good`.

**`build_word`** (reading, after the Montessori moveable alphabet): `words` (short words spelled sound by sound, e.g. `["hen", "cat", "pig"]`; put hyphens between the sounds when letters make one together, and they share a tile: `"sh-ee-p"`, `"h-or-se"`), `pictures` (`{word: icon}`, the word without its hyphens; icons `hen`, `cat`, `pig`, `dog`, `cow`, `sheep`, ...), `show_letters` (faint letters in each place to match; set `false` for children ready to listen alone), `extra_letters` (letters in the box that aren't needed). Tapping the picture says the word; tapping a letter says its sound; vowels are blue, consonants red. A letter only settles where its sound belongs. Each finished word is sounded out and laid on a shelf. Result: `words`. Feedback: `wrong`, `word_done`, `all_good` (`{word}` becomes the word).

**`label_pictures`** (reading, after the Montessori picture-and-label cards): `items` (the names, e.g. `["bun", "jam", "egg"]`), `pictures` (`{item: icon}`; icons include `bun`, `jam`, `egg`, `nut`, `fig` and the animals), `mode` (`"first_sound"`: each label is the letter of the name's first sound, for younger children; `"word"`: each label is the written word), `extra` (labels that name no picture here). Tapping a picture says its name; tapping a label says its sound, or a word's sounds one by one for the child to blend. A label only settles under the picture it names. Result: `labels`. Feedback: `wrong`, `all_good`.

**`measure_with_units`** (measuring and comparing): `heights` (each plant's height in blocks), `unit` (block size in board units, default 40), `question` (`"tallest"`: tap the tallest plant; `"difference"`: choose how many blocks taller the tallest is than the shortest), `spare`. The child stacks equal blocks beside each plant until the stack is as tall; a block that would make it taller won't stay, and each finished stack shows its count. Result: `heights`, `tallest` (index), `difference`. Feedback: `too_tall`, `measured`, `wrong_tallest`, `wrong_difference`, `all_good` (`{n}` becomes a count).

**`pour_to_line`** (practical life: pouring): `lines` (a fill line per glass, 0–1 of its height), `labels` (optional words under the glasses, e.g. "half"), `tolerance` (default 0.06), `rate` (how fast the jug pours, glass-heights per second), `liquid` (`water`, `milk`, `grain`). Holding the jug over a glass pours; letting go stops. A glass poured past its line is too full: tapping it pours it back. Result: `glasses`, `pour_backs`. Feedback: `too_full`, `not_yet`, `all_good`.

**`pay_with_coins`** (money): `buy` (`[{"item", "price", "icon"?}]`), `purse` (coin values; default enough 1-coins), `mistaken_change` (on the last purchase the shopkeeper gives one coin too many and asks the child to check it: a moment to practise honesty, thanked but never scored). Coins go on the dish, then Pay; too little is counted back, too much comes back as change. Result: `bought`, `spent`, `honest`. Feedback: `short`, `change`, `paid`, `honest`, `all_good` (`{n}`, `{item}`).

**`look_closely`** (observing and recording): `spots` (the ladybird's spots), `questions` (`[{"ask", "about": "spots"|"legs", "choices": [int]}]`). A magnifying glass shows the picture close up wherever it is moved; each right count is written into the nature notebook on the board. Result: `notes` (`[{"about", "count"}]`). Feedback: `look_again`, `noted`, `all_good`.

**`continue_pattern`** (patterns): `unit` (one repeat, e.g. `["flower_red", "flower_yellow"]`), `length` (places in the row, default 10), `given` (places already set, default one unit), `names` (`{kind: word}`, what each piece is called aloud), `look` (`"border"` soil, or `"path"`). A piece only settles where it continues the pattern; "Show me" says the pattern aloud up to the next empty place. Pieces so far: `flower_red`, `flower_yellow`, `flower_blue`, `stone_big`, `stone_small`. Result: `unit`, `length`. Feedback: `wrong` (`{pattern}` is filled in), `all_good`. Optional `other` (`{"unit", "prompt"?}`): a second pattern of the same size, for a job whose row stays in the world (`made.<activity>`) and can be done again. A repeat lays whichever pattern isn't up. Give `"older"` its own `other` too.

**`fit_shapes`** (geometric insets, rotate and fit): `shapes` (`[{"kind", "pos", "turn": 0..3, "size"?}]`, the outlines; `turn` is quarter turns clockwise, and two triangles may share a square), `size` (default piece size), `spare` (shapes that fit nowhere), `picture` (`"window"`, `"birdhouse"`, `"floor"`). Tapping a piece turns it; it settles only in the outline of the same shape turned the same way (squares and circles fit any way round, rectangles either way up). Shapes: `shape_square`, `shape_rect`, `shape_triangle` (right angle at the bottom left when `turn` is 0), `shape_semicircle`, `shape_circle`. Result: `shapes`, `turns`. Feedback: `turn_it`, `wrong_shape`, `all_good`.

**`give_change`** (minding a stall): `sales` (`[{"item", "price", "paid": [coins], "icon"?}]`), `cash` (coins in the cash box), `mistaken_pay` (on the last sale the customer pays one coin too many; the child is asked to check, never scored). The child counts change onto the counter and presses Give change; the customer says what is missing or hands back the extra. `prompt` may use `{item}`, `{price}`, `{paid}`. Result: `sales`, `honest`. Feedback: `short`, `too_much`, `right`, `honest`, `all_good` (`{n}` filled in).

**`fill_order`** (reading in context): `order` (`[{"item": kind, "count", "word"?, "words"?}]`, written on the note as "3 nails"), `pictures` (little pictures beside the lines; default true), `extra` (things on the shelf the note doesn't ask for), `spare`, `note_title`, `note_from`, `basket_label`. Tapping a line reads it aloud; Done checks the basket line by line. Result: `order`. Feedback: `missing`, `too_many`, `not_on_note`, `all_good`.

**`compose_letter`** (writing): `lines` (the letter, with blanks written `{key}`), `choices` (`{key: [word | {"word", "icon"}]}`), `signature`. Each blank and its cards share a colour; a card fits only a blank of its colour, and a new choice replaces the old one. There is no single right answer. When every blank is filled the letter is read back, and "Send it" finishes. Result: `words` (`{key: word}`), `text` (the whole letter; save it with a world effect such as `"value": "$letter.text"`). Feedback: `wrong_place`, `read_back`, `all_good`.

**`follow_directions`** (maps and direction): `grid` (`[cols, rows]`), `places` (`[{"icon", "at": [c, r], "name"}]`), `start`, `steps` (`[{"dir": "north"|"south"|"east"|"west", "n"}]`), `arrows` (an arrow and dots with each direction; default true). North is up. The walker stays only where the direction ends. Result: `steps`, `end`. Feedback: `wrong_way`, `count_again`, `arrived`, `all_good` (`{place}` filled in).

**`share_equally`** (division): `piece`, `total`, `plates`, `names` (under each plate), `look` (`"basket"` or `"plate"`), `leftover` (a "left over" bowl, for shares that aren't even). Nothing says how many each: the child deals them out. "Done" checks the pile is shared, the plates match, and the bowl couldn't go round once more. Result: `each`, `left`. Feedback: `not_shared`, `not_equal`, `share_more`, `all_good` (`{n}`, `{left}`). `ask: true` lets the child write each share and what is left.

**Seven boards for older children.** The head of each script in `scripts/activity/primitives/` lists every setting, feedback key and result.

| Board | What the child does | Main settings |
|---|---|---|
| `tens_and_ones` | bundles ears of wheat in tens, unties one when needed, writes the number | `mode` (`count`, `make`, `add`, `take`), `number`, `by` |
| `set_clock` | turns the hands of a brass-and-wood clock | `mode` (`set`, `read`, `later`, `long`), `time`, `start`, `minutes`, `step` (60, 30, 15 or 5) |
| `share_loaf` | cuts a round loaf or a cheese and fills orders with halves, quarters, eighths | `item`, `parts` or `cuts`, `orders`, `left` |
| `plant_rows` | stretches a string round equal rows, or finds every way to make them | `rows` and `each`, or `total` and `ways`; `look` (`bed`, `crates`) |
| `cut_timber` | measures a board on a ruler, saws, works out what is left | `length`, `cuts`, `write` |
| `spend_well` | fills a basket from one purse and adds the prices | `purse`, `goods`, `need`, `at_least`, `write` |
| `read_and_find` | finds the line in a letter or a timetable that answers a question | `lines` or `rows`, `questions` |

A new board also needs its words for parents (`scripts/learning/board_skills.gd`), its facts and rules on the learning map (`board_facts.gd`, `content/curriculum/boards.json`) and a line in the Academy's `BOARDS` (`curriculum_registry.gd`).

### Places in the wider world

A place beyond the valley is a `regions.json` entry with `"site"` (a key of `Terrain.SITES`: centre, flat radius, optional fixed level), `"world_map": true`, an `"icon"`, an `"arrive"` anchor, and `"open_when"` (conditions, usually `{"day_at_least": n}`). Its scene's script extends `FarRegion`: set `area`, call `lay_ground(arrive_at, facing)`, then build with props, `neighbour(id, at)` for someone to talk to (with a character in `characters.json` and a dialogue file of the same id), and `passerby(look, at, seed)` for background people. Its work starts at job spots with `"until_day": 9999`.

Until it opens, a place keeps to itself. Its road isn't painted, its signpost isn't up, the way out of the valley is a flowering thicket, and the place isn't drawn or named on the map. Nothing in the valley should name it either (a sign, a caption by the edge): `tests/quiet_edges.gd` looks for signs that do. The calendar is where a child first hears of a new road: a week ahead without its name, then by name in the week it opens. A building beside a road but close enough to be seen from the valley goes in `Waysides.ON_THE_WAY`, so it appears with its road.

### Where work starts: job spots

`content/world/job_spots.json` lists where each day's work is started in the world: `{"region", "at": [x, y, z] (region-local), "prompt", "activity", "from_day", "until_day"? (default: that week's Saturday), "look": "crate"|"basket"|"table"|"none", "conditions"?}`. With `"until_day": 9999, "comes_back": true` the prop goes when its own week ends and stands there again on any later day the work can be done (the seven pattern jobs of `KeptPattern`: once done, again on a Saturday). Otherwise the little prop shows from `from_day` to `until_day`; the prompt only while the activity can be started (the condition `{"can_start": "activity_id"}`, which any condition list may use).

When several jobs share a spot, the one with the most recent start date takes priority. Finishing it makes earlier work available again while its dates still apply.

For jobs that require a fact from an earlier day (`"exists": true`), add a short job row to `first_steps` in the same file, keyed by that fact. For example, `"community.cart_packed"` points to the `pack_cart` activity. A child who rested early sees that step in the letter, corner note and bird's directions. The tick still waits for the requested job. Keep the earlier spot open through the final day of the job that needs it.

The guide bird uses the activity ID or the fact in a single `done_when` condition to find the right destination. Job spots register automatically. For interactions created in a script, add the matching keys to the interaction's `guide_jobs` list. The regression suite checks that the world offers a destination for each letter task.

Answer buttons from a step (numbers to choose) start with none selected, so no answer looks suggested; a single main button (Pay, Continue) starts selected.

**`story_figures`**: `places`, `road`, `figures` (`{"id", "label", "color", "shape"?, "accent"?, "kind"?}`), `box`, `segments` (`{"text", "reveal": [ids], "hide": [ids], "into": {id: id}, "show": {id: {"pos", "lying"}}}`), `wonderings`, `reference`. Result: `retell_seconds`. Follow it with a `match_to_outline` step using `pieces_from_previous` so the child puts the material away; its slots sit where the figures rest in the box (`box.x + (i + 0.5) * box.w / n`, `box.y + box.h / 2`).
- `shape` is one of `PieceArt.FIGURE_SHAPES` (a person when left out); `kind` lets look-alike figures (two shepherds) share places in the box.
- Place `kind` is one of `PLACE_KINDS` in `story_figures.gd` (`city`, `inn`, `house`, `field`, `fold`, `sea`, `hillside`, `pasture`, `hills`, `rocks`, `thorns`, `tomb`, or `label` for words alone).
- `hide` sends a figure back to the box; `into` takes it out of sight inside another figure (Noah's family into the ark) until a later `reveal` brings it out where that figure now stands.
- A part is at most 40 words (the validator checks). Keep figures about 100 board units apart, or their labels touch.

Positions are in **board units** (1000 × 560); the workspace scales the board to the screen.

**Piece kinds:** use the kinds `PieceArt` draws as pieces (apple, egg, minnow, swallow, sheep, bird, coin, hay, shell, crab, pebble, flags, flowers, stones, leaves, loaves, bean_seed and so on). A few story-figure shapes (`seed`, `sprout`, `fish`, `flour`, `flock`...) draw only on story figures and show as grey squares on a board: use `bean_seed` and `minnow` instead. Check new boards with `tools/board_gallery.tscn -- --only=<ids>` (any ids, at both levels with `--older`).

**Painted pieces.** The [activity tables](review/ACTIVITY_ART.md) share illustrations from `scripts/activity/activity_art.gd` and `literacy_art.gd`. Pick a name in `SHEETS` or `PieceArt.SUBJECTS`. For a new picture, add one region to the shared set, check its size on the smallest board and update the sheet checks in `tests/activity_art.gd`. The matching space uses the same silhouette. Reserve `card_` for cards so the frame and caption still appear. The retired snapshots in `assets/pieces/` stay out of exports.

## Atrium shelf — `content/world/atrium_shelf.json`

`{"items": [{"activity", "picture", "label", "tray_color", "shelf"}]}`. Each item adds a tray to the Atrium shelves. `shelf` is `"east"` (stories of God's people and the life of Jesus, in the order they happen) or `"north"` (the parables); `picture` is the tray's picture (`ChapelRegion._tray_picture`). Only `reflection` activities may be listed.

### Scripture in a story or a library book

Use one complete thought per part. Let the narrator lead into a brief quotation.
For example, the storm story gives Jesus' command its own moment.

```json
{
  "text": "Jesus stood up. He spoke to the wind, then to the sea. “Silence! Be still!”",
  "scripture": {"reference": "Mark 4:39", "text": "Silence! Be still!"},
  "moment": "still_water",
  "after_reading": {"landscape": 0, "hide": ["waves"]},
  "show": {"jesus": {"pos": [630, 173]}}
}
```

- Include at least one excerpt in an Atrium story. The phrase must appear
  once in the spoken line, exactly as it appears in the cited verse. Leave
  paraphrases in the ordinary narration. Library books use the same pair of
  fields under `scripture`, keyed by zero-based page number as a string.
- Copy the complete verse from the [Christian Standard Bible (CSB)](https://www.biblegateway.com/versions/Christian-Standard-Bible-CSB/)
  into `content/world/scripture.json` under `verses`. Keep punctuation and
  spelling intact. For a thought that crosses a verse boundary, add an array
  of consecutive references in that chapter to `readings`, keyed by the
  cited verse. The reader joins them with spaces and balances quotation marks.
- Follow [Holman's terms for excerpts](https://csbible.com/permissions/).
  Keep the CSB label and the publisher credit in the game and the review
  script. The permission covers up to 1,000 verses, at most half of the work
  and no complete biblical book. The game uses the device's local voice.
- The optional `landscape` number on a part sets the scene until the next
  cue. It starts at 0. For the storm, 1 brings wind and waves and 0 stills
  them. Creation advances from 0 to 4. The dove's `show` entry uses `leaf`
  to distinguish its two journeys. Keep the cues with the words they follow.
- Use `after_reading` for a change at the end of the spoken line. Supply
  a `landscape` and optionally a list of pieces to `hide`. Give the next
  part the same cues so the scene also works when the child turns early.
- Give at least one Scripture part in each story a `moment`. Use each
  name once in the telling and register it in `story_sounds.gd`. The stage
  reads `progress(name)` to animate after the words, including a still
  final pose for Less motion. Use `claim` or `peg` to keep a painted figure
  movable. Check Back, early page turns and free retelling.
- A completed visit increments `chapel.<id>.visits`. The village uses that
  same fact for the scene and the journal reads a clue from its `SPOTS`
  entry in `scripts/world/discoveries/`. Check the approach, close-up and
  return to walking in the actual world.
- Describe adaptations and omissions in `source.note`. Keep the draft status
  pending review. Run the content validator and regenerate the reading script
  with `godot --headless --path . -s res://tools/story_script.gd`.

Scripture quotations marked CSB have been taken from the Christian Standard Bible®, Copyright © 2017 by Holman Bible Publishers. Used by permission. Christian Standard Bible® and CSB® are federally registered trademarks of Holman Bible Publishers.

## Principles to keep (from DESIGN_CONSTITUTION.md)

- Concrete before abstract: the child handles the pegs and seeds before any numbers are named.
- Feedback is environmental ("the stick lies over a peg"), never "wrong".
- Faith is never currency: no scores, streaks or rewards on prayer or Scripture, and no observation that infers spiritual growth.
- Real-world invitations are optional and never penalized.
- Manners and respect for elders run through everything, shown rather than preached:
  - The child greets grown-ups, says please and thank you, and answers thanks with "You're welcome".
  - Grown-ups are named with a title everywhere the child hears or says it: Miss Miriam, Mr. Tobias, Mrs. Ruth (the display names in `characters.json`). The grown-ups use the titles for each other too.
  - The child's choices are always polite, including saying no ("Not yet, thank you.").
  - Grown-ups model the same manners: they ask with "would you please", thank the child, and speak to them kindly.
  - Elders are spoken of with warmth and respect: their stories, their work and their wisdom are worth listening to.
  - Never a rude or cheeky option, and no lecture about manners.
