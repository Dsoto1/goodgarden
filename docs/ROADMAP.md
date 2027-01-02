# Roadmap

This is the master work list. Update the active queue and the handoff after each tested change. The phase history below records earlier design decisions.

## Active queue for Claude

**State on 2 January 2027 (UTC).** [Live](https://toshiroplay.com/play/the-good-garden/current.json) is `bcae9ec` (11,082 checks and the count guard, 0 failures). Later commits on `main` are notes. The owner also approved both iPad display choices in the separate ToshiroPlay website release. The lead tracks integration and publication for the three ongoing Claude sessions covering coordination, environmental discoveries and Easter.

**The owner's direction for all of it:** a children's storybook world for ages five to eight. Charm, warmth, expressive faces and playful proportions before realism. Every plant has a reason to grow where it does; lawns stay open, paths readable, touch targets clear ([the principle](design/ART_DIRECTION.md#landscape-with-purpose)).

| Owner | Branch or role | First result to review | Verified status |
|---|---|---|---|
| Claude lead | `claude/nifty-brown-a73kyb` | Three learning levels (roughly 5–6, 7–8, 9–10), seasonal math, free play and gradual evenings. Own save migration, backups, daily scheduling, activity launch and letter delivery. | **In `main`:** three levels with seven new boards ([what each asks](design/AGES.md)), the gentle evening and free time ([pictures](review/EVENING.md)), the record, plan, practice and letter line for 6 and 7 ([contract](design/LEARNING_CONTRACT.md)). 8,640 checks, 0 failures on `916df8a`; a new and a saved garden in Chromium; [measured against the live version](TABLETS.md#the-levels-the-learning-map-and-the-parent-academy-2026-12-25-against-the-live-417b654). No child has tried the new boards yet. |
| Claude lead, this round | `claude/nifty-brown-a73kyb` | The Learning Orchard a child can walk, the first celebration, one scrapbook, a clear summary for parents, tablet speed. | [The learning book](design/ORCHARD_PROTOTYPE.md) now groups the Orchard under six pictures in the sample garden. **[Milestones](design/MILESTONES.md):** a finished unit brings a present, a ribbon, a keepsake over the bed and a page in the scrapbook; trial garden only as well. **Scrapbook:** one place to look back, in five parts, in the trial garden for now. **Academy:** one illustrated workspace ([where things are](design/PARENT_ACADEMY.md#where-things-are)), now with a [summary](design/PARENT_ACADEMY.md#what-a-parent-can-see-at-a-glance). **Speed:** [orchard, touch, sunset, piano, memory, simulated](TABLETS.md#the-learning-orchard-and-the-parents-summary-2026-12-26-9e16b7c). Open: a real tablet, and [Astra's answers](review/ASTRA_RETURN.md#decisions-that-need-you). |
| Astra | `codex/little-builders` | [The hedgehog crossing, workshop and farm animals](review/LITTLE_BUILDERS.md) | **In `main` and live** as `bcae9ec`. On iPad try rotating a long table, placing paired triangles and feeding a calf by its nose. Next art candidates are the garlands, book borders and maps. |
| Astra | `codex/garden-art` | [Watering, measuring, sowing, pouring and weighing](review/ILLUSTRATED_LESSONS.md) | **In `main` and live** as `6b15963`. On iPad, try a leaf and the stacked blocks using both a finger and Pencil. Check a pitcher handle and a full glass. |
| Astra | `codex/little-garden` | [A watering can, three discoveries, supper and the southern Farm sign](review/LITTLE_GARDEN.md) | **In `main` and live** as `4ce7bec`. On iPad, watch whether a child discovers the second tap and follows the tracks beyond the beds. |
| Astra | `codex/play-with-me` | [Fetch, seven more pet games and the bedroom mirror](review/PLAY_WITH_ME.md) | **In `main` and live** as `fffce33`. Check a second throw and a quick exit from play on iPad Safari. |
| Astra | `codex/kindred-animals` | [Remembered kindness, little gifts, furnished homes, farm families and wildlife](review/KINDRED_ANIMALS.md) | **In `main` and live** as `1dab688`. Check a pat after a snowy walk, first approach to a paddock and the deer clearing on iPad. |
| Astra | `codex/living-pets` | [Painted coats, eyes, tap greetings and seven places at the gate](review/LIVING_PETS.md) | **In `main` and live** as `e9f6ad3`. Try turning, tapping and switching a coat on iPad Safari, then walk with a pet. Keep the resting gallery flat. |
| Astra | `codex/pet-portraits` and `codex/pet-page-taps` | [Pet album, painted coats and companion buttons](review/PET_PORTRAITS.md) | **In `main` and live** as `58787aa`. Check a first opening, quick coat changes and turning a pet on a physical iPad. |
| Astra | `codex/tablet-play` | [Pencil input, finished pieces, the farm lane and stars for hide-and-seek](review/TABLET_PLAY.md) | **In `main` and live** as `2fa1a12`. Retest on an iPad with a Pencil, including a resting palm, fast releases, tapping across a full glass and Safari's native fullscreen gesture. |
| Astra | `codex/storybook-breeze` | [Grass, branches, shifting sunlight and a quiet pause outdoors](review/STORYBOOK_BREEZE.md) | **In `main` and live** as `ee6cc1b`. Ten repeated views and a rendered Less Motion check. Physical tablet timings are still open. |
| Astra | `codex/storybook-light` | [Daylight, dusk, contact shade and the first performance baseline](review/STORYBOOK_LIGHT.md) | **In `main` and live** as `3ac271f`. Ten matched scenes on Linux. Next, time the walk on a physical tablet in Safari before adding more effects. |
| Astra | `codex/farm-road` | [A child can walk from home to the farm and back by touch](review/FARM_ROAD.md) | **In `main` and live** as `144f6c5` on 31 December. Tap the Farm sign, pat the sheep and follow the tracks. Tap Home in the lane for the return. Check child-led navigation on physical tablets. |
| Astra | `codex/monday-farm` | [Miriam’s cottage, a local first week and Hannah’s farm](review/MONDAY_FARM.md) | **In `main` and live** as `adfa776` on 31 December. Try day 8 in a sample garden. Check the trip without a reader on a real tablet. |
| Astra | `codex/celebrate-farm` | [Finish with a ribbon, fish from the jetty, visit the farm and bring home a foal or calf](review/RIVER_FARM.md) | **In `main` and live** as `6aa53ac` on 31 December. 209 hands-on activities close without extra taps. The bread lesson closes cleanly in Chromium. Try the three baskets, river and pet preview on a real tablet. |
| Astra | `codex/play-right-away` | [Start an activity in one choice](review/ACTIVITY_STARTS.md) from a job offer or planned lesson | **In `main` and live** as `caafc7c` on 31 December. 209 activities open on their first action. All 16 illustrated stories keep their cover. Check the first tap on iPad. |
| Astra | `codex/subject-practice` | [Practice together](review/PRACTICE_IDEAS.md) after requests for help with the same skill | **In `main` and live** as `87b4f7a`. Suggestions include an activity preview, scheduling and a game at home. Check comfort on a physical tablet. |
| Astra | `codex/subject-level-suggestions` | [Review the next level by subject](review/SUBJECT_LEVELS.md) | **In `main` and live** as `9eccf66` on 30 December. Only the parent can change a level. Godot and browser checks passed. Physical tablet check open. |
| Astra | `codex/garden-learning-levels` | [Age ranges, new garden setup and the level on Overview](review/GARDEN_LEVELS.md) | **In `main` and live** as `7e099d2` on 30 December. All gardens. Each subject can follow the garden or keep its own level. Tested in Godot and Chromium. Physical tablet check open. |
| Astra | `codex/orchard-storybook` | [My learning book](review/LEARNING_BOOK.md) groups everything under six pictures, with the parent journal's gold and teal progress bars, one suggested game and direct Bible stories. | **In `main` and live** as `0ac98f7` on 30 December. Overview → Preview learning book opens a sample garden. The six pictures replace the branching map. Check the child's route through the book on a real tablet before opening it to ordinary gardens. |
| Astra | `codex/parent-storybook` | [The parent journal](review/PARENT_STORYBOOK.md) with seasonal art, tappable milestones, today's plan and skill progress by child | **In `main` and live** (since `5be14b9`; long names in the menu since `f58deea`). [The lead's review](review/PARENT_STORYBOOK.md#the-leads-review). Open: garden switching, chapter and region details, completed work and Math → Number on a physical tablet; VoiceOver in Safari. |
| Astra | `codex/picture-paths` | [View progress, try a day, see the connected trees, explore the map, plan Saturday and keep a chapel bookmark](review/PICTURE_PATHS.md) | **In `main` and live** (since `348fc1a`; the map from inside a house since `f839019`). Parent summary uses each child's real garden. The Orchard and its keepsakes still use a sample garden. [The lead's review](review/PICTURE_PATHS.md#the-leads-review). Open: the Numbers branches on the family tablet, before children are invited into their own tree. |
| Astra | `codex/one-at-a-time` | [Scrapbook picture groups, one game at a time and Christmas decorations](review/FOCUSED_PLAY.md) | **In `main` and live** (since `854d59f`). Parade, Stop and scrapbook also done by touch in the browser build. [The lead's review](review/FOCUSED_PLAY.md#the-leads-review). Physical tablet testing open. |
| Astra | `codex/orchard-canopies` | [All the subject trees, painted lesson branches and the garden bluebird](review/ORCHARD_TREES.md) | **In `main` and live** (`49592f3`), in the trial garden only. [The lead's review](review/ORCHARD_TREES.md#the-leads-review). Open: when it may stand in a child's own garden; a physical tablet and Safari. |
| Astra | `codex/storybook-cast` | [Children and neighbours](review/STORYBOOK_CAST.md) with softer shapes, expressive faces, a grounded step and a mirror wave. | **In `main` and live** (`0f195a8`), with [the lead's review](review/STORYBOOK_CAST.md#the-leads-review). No physical tablet yet. |
| Astra | `codex/village-sightlines` | [Clearer paths and taps](review/VILLAGE_WALK.md) at the forks, sheepfold, piano, Hen House and Bellhaven. | **In `main` and live** (`49592f3`), as part of the landscaping branch. Survey on the combined build: 538 stops, 274 targets, no mismatch. [The lead's review](review/VILLAGE_WALK.md#the-leads-review). Physical tablet check open. |
| Astra | `codex/storybook-landscaping` | [Orchard and valley planting](review/VILLAGE_PLANTING.md). New apple and fig trees, roses, ferns, banks, wildflowers and meadow grass. | **In `main` and live** (`49592f3`). Walked again with the trial tree standing beside it. 77 fewer draws at the piano than the game before it, simulated. [The lead's review](review/VILLAGE_PLANTING.md#the-leads-review). Physical tablet check open. |
| Environmental discoveries | `claude/living-village-round2` | A village with a soul: animals with habits, neighbours who do things for one another, small things to touch. | **In `main`** (all three rounds; read and tested by the lead with everything else: 9,808 checks, 0 failures). Hens, cats, lambs and a bathing bird; a quilt, a mended cart, a girl in the treehouse, a place in the game of catch, washing and doorstep lanterns; four bells that are answered, the bucket in the well, petals and leaves on the fountain, leaves along the fence, drips after rain. Owl, hedgehog, frogs and flour carts made again. `main` at `9e16b7c` is merged in. No tablet yet. [Where to find each, pictures, cost, open points](review/LIVING_VILLAGE.md) |
| Easter | `claude/resurrection-garden`, `codex/easter-paintings` | The morning around the garden of assignment 5. | `55d3acb`: the story from Good Friday to the morning as a playable storyboard. `5e0868a`: Astra's four painted moments on its clock. Preview tool only, nothing in `main`. `4e4e4a1`: both together, with the 3D people dressed as painted and, by default, the ending the owner chose on 27 December (9,466 checks there). Its 149 checks pass with the storybook cast too. [The lead's review](review/EASTER_REVIEW.md). Off until Astra, the owner and the Scripture review have approved the whole of it ([ten questions](https://github.com/Dsoto1/goodgarden/blob/claude/resurrection-garden/docs/review/EASTER_STORYBOARD.md), and two more in the review). |
| Astra | `codex/market-square` | [The four counters and trades](review/MARKET_SQUARE.md), the child's gift of apples, and readable cards in every season. | **In `main` and live** (`918d35c`). Doors, labels, shopping and helping tapped again on the combined build in both orientations, simulated. [The lead's review](review/MARKET_SQUARE.md#the-leads-review). Physical tablet testing open. |
| 1 | `claude/world-remembers` | Eight creations persist across visits, including flags, stones, flowers and book borders. Check a reload and sibling switch. | **In `main`** from `6b45a3f`, with a fallback for unknown pieces added and, with the owner's yes, seven pattern jobs that can be done again on a free Saturday. A repeat brings the second pattern. [Review](review/WORLD_REMEMBERS.md) |
| 2 | `claude/valley-wonders` | Six optional discoveries across four seasons, from rain-barrel ladybugs to winter window drawings. Walk away mid-play without a prompt. | **All six in `main`** from `7252e13`: the fountain's golden fish, the ladybug's boat, the apple tree's petals, the skipping stones (their aim corrected by the lead after 3's report), and the floured table in the bakery and the misted cottage window (the lead corrected the map opened over them). [Pictures, cost, open points](review/VALLEY_WONDERS.md) |
| 3 | `claude/tablet-guardian` | Record a baseline now, repeat after each combined build. Compare the same route on touch, including sound, frame pacing and saves. | **In `main`** from `381e684`: shared clothes, resting pictures, kept picture sheets, orchards that stay standing, and [a whole day's play, measured](TABLETS.md#a-whole-days-play-measured-2026-12-25-against-417b654). No real tablet yet. |
| 4 | `claude/village-soul` | Miriam's wildflowers, Tobias's harvest loaf and Amos's treehouse develop through the year. Check routines, memory and a single instance of each villager. | **In `main`** from `d99fd53`. [Stages, pictures, open points](review/VILLAGE_SOUL.md). Open: whether a real child may sit in the treehouse; a real tablet. |
| 5 | `claude/resurrection-garden` | Walkable olive grove, sealed tomb, rolling stone and empty interior. Isolated, on-demand preview with story-controlled states. | **Reviewed, stays on its branch.** `1c45d47`: nothing in the game makes it, it changes no shared file but the test count, and it merges into `main` without conflict except for that line. Its 83 checks pass on the combined game as well. Hook, building cost and open points are in its [review](https://github.com/Dsoto1/goodgarden/blob/claude/resurrection-garden/docs/review/RESURRECTION_GARDEN.md). Waits for Astra's Easter pass and the Scripture review. |
| 6 | `claude/learning-orchard` | Inventory real lessons and Scripture, publish versioned IDs, prerequisites, availability and evidence queries for 7. | **In `main`** from `db2a449`, with the seven new boards on its map and, with the owner's yes, a note whether words were read aloud: 155 skills, 114 of them in the garden, 41 proposed. [What is missing](design/CURRICULUM_GAPS.md). |
| 7 | `claude/parent-academy` | PIN-protected lesson library, weekly plan, reusable unit, isolated persistence and morning letter preview. Consume 6's catalog. | **In `main`** from `0ecae17`, now the whole of the grown-ups' pages. Uses the garden's own plan, the three levels and 6's catalog. Simulated tablet sizes only. [Review and contracts](design/PARENT_ACADEMY.md). |
| Astra | After the GPT reset | Review integrated builds, direct Easter storytelling and art, prototype the child's Orchard, parent study and milestone keepsakes. | Planned |

### Bringing the branches together

1. **While the sessions run**, the lead reserves shared files and agrees on the data contract with 6 and 7. Use stable child, lesson and skill IDs. Keep real dates distinct from game days. Mark unknown evidence explicitly. Use an adapter for previews until the registry arrives. No generated images this round.
2. **Establish the baseline.** Compare the lead's changes with 3's measurements. On a temporary integration branch from fresh main, test an old garden, a new garden and two siblings through save, immediate close, restore and a day change. Reconcile shared test counts from the combined run.
3. **Bring in village work one branch at a time** in order 1, 2, 4. Verify saved creations, seasonal triggers and villager schedules together. Protect ordinary invitations, tap targets and paths. Review 5 independently with the Easter event inactive. No garden loading cost on an ordinary day.
4. **Connect the learning tools** in order 6 then 7 with the lead wiring persistence and daily play. Follow the [first family test](design/CURRICULUM_ROADMAP.md#first-family-test). This can proceed independently of Easter. Keep unfinished screens isolated.
5. **After reset**, Astra checks the actual merged, pending and live revisions with the lead before starting art. Review 5's camera studies and [Easter sequence](#easter-morning), then try one math branch and one chapel book from both child and parent views. Test a ribbon ceremony and bedroom keepsake before extending to other subjects.
6. **Before each release**, 3 repeats the baseline and checks touch-only navigation, Less motion, sound and immediate saves. Label simulated results and outstanding iPad or Safari checks. Follow [handoff](../HANDOFF.md) for Godot checks and material rehearsal. Assign one publisher, fetch before pushing, test the final combined revision and follow [playtest instructions](https://github.com/Dsoto1/toshiroplay/blob/main/docs/playtests.md). Verify the exact live revision and smoke-test a disposable garden. Skip already published builds.

### Earlier work and open playtests

**The villagers' own lives, 25 December** — [What a child can come upon, how it is made, numbers](review/VILLAGE_SOUL.md). Assignment 4, on `main` since 25 December. Three neighbours have habits and a story that goes on through the year (a wildflower patch, a harvest loaf, a treehouse with a room up the ladder). Next: the owner's look at the pictures; the treehouse and its ladder on a real tablet; an agreement with hide-and-seek, the playmates and Saturday before a real child sits on the porch; then the remaining neighbours (Miss Ruth first: `VillageStories.CAST`).

**Smooth edges, 25 December** — [What changed and what to try](TABLETS.md#smooth-edges-2026-12-25-against-3f61410). Next: a minute in the market on the family's iPad and MacBook, before and after.

**Free time around the valley, 24 December** — [What changed](review/FREE_TIME.md), on `main` since 25 December. The lead is working on [ages and levels](design/AGES.md) and when free play opens during the day.

**The kitten and the pinwheel, 24 December.** [Leave room for curiosity](design/GAMEPLAY.md#curiosity-in-everyday-places) now guides optional play. The [cottage and garden scenes](design/CURIOSITY_AT_HOME.md) are the first examples. The [assignment prompts](design/CURIOSITY_BRIEFS.md) separate the two scenes and a joint playtest. Both are on `main` since 25 December: [the kitten](review/COTTAGE_SUNSPOT.md), which now stays in its basket until the child goes out, and [the pinwheel](review/PINWHEEL.md). Next: watch whether a child finds them without being told.

**Play inside the village, 24 December** — [Room games and scrapbook](review/PLAYROOMS.md). The 52 extra rooms and six additional play spots share eight kinds of play. Try a first visit on a physical tablet. Can a child find the work, do something, open the resulting picture and find it again without help? Watch for accidental walks after leaving a picture, pauses on the first painting, and a slow second visit. Next art pass should follow what children actually replay. Start with the similar inns and the workshop if the games there still feel interchangeable.

**Living scrapbook, 24 December** — [Gallery, controls and performance notes](review/SCRAPBOOK.md). On an iPad, compare opening a short book and a year's worth of pages. Try swiping from a postcard, switching siblings, and pausing in the middle of a job. Keep the portrait still and the six pictures per sheet.

**Word cards and the calendar, 24 December** — [What changed](../HANDOFF.md#word-cards-and-the-calendar-2026-12-24-on-claudeplay-performance), [numbers](TABLETS.md#word-cards-and-the-calendar-2026-12-24-against-8c44193). The cottage is spread out as well: calendar in the middle of the back wall, mirror by the hat pegs. On `main` since 25 December. Next, let an older child fill in the Ship's Log or the spring thank-you on a tablet, and open the calendar as the first thing after loading.

**Sound, small fingers and saving, 24 December** — [What changed and what is open](../HANDOFF.md#sound-small-fingers-and-saving-2026-12-24), [measurements and five things to try](TABLETS.md#sound-small-fingers-and-first-openings-2026-12-24-against-be4af82). Built on `be4af82`, measured in simulated browsers. Next: the five steps on the family's iPad and MacBook.

**Piano sound, 24 December** — [Independent volume and test steps](TABLETS.md#playing-the-two-pianos). Walk the meadow keys in the rain and try the backpack keys and animal buttons on Mac Safari and iPad. Include a return from a background tab: in simulated browsers the sound now comes back by itself. Preserve the quick response of the prepared samples and the family's master mute.

**Storybook activity tables, 24 December** — [Eight tablet captures and checks](review/ACTIVITY_ART.md). The shared pieces, picture tags, nature scenes, growth cards, work surfaces and bakery oven are in place. The older mill and harbor boards are sorted by a simulated small finger, taps on the label included: 95% go right on average, where the weakest three were at 56-69%. Next, watch a child do it on a small tablet.

**Cottage, spelling and both pianos** — [Cottage layout and picture clues](review/COTTAGE_CARDS.md). The two bread locations, the cat’s corner and 32 illustrations are in place. Check the [two pianos on a tablet](TABLETS.md#playing-the-two-pianos) with built-in speakers before drawing conclusions about audible delay. Record the device and browser along with the result.

**Walking, touching and waiting** — [What changed and what is open](../HANDOFF.md#walking-touching-and-waiting-2026-12-23), [measurements](TABLETS.md#walking-touching-and-waiting-2026-12-23-against-981ed4e). On `main` since 2026-12-23. [Who leads what, and the files both of us change](../HANDOFF.md#claude-and-codex-side-by-side-2026-12-23). Next: try it on the family's iPad and MacBook.

**First-use gesture hints** — [Short gameplay preview and test guide](review/GESTURE_GUIDE.md). Built on `981ed4e`. The little glove waits for the child, demonstrates one motion and stays out of the input path. Keep the skill memory per garden, the still version for Less motion and the chapel free of automatic gestures. Next, watch a new player try the spacing stick, pour and piano on a real tablet.

**Menu proportions and camera review** — [Screen comparisons, six door studies and prop notes](review/SCREEN_FIT.md). Based on `ee710e2`. Keep the artwork and the controls on the same fitted page. The download screen, the six entrances and the moved props are [done and answered](review/SCREEN_FIT.md#answers-from-the-walking-and-loading-branch-2026-12-23). The [six finished approaches and browser captures](review/SCREEN_FIT.md#the-six-doorways-from-the-path) include the silo hatch and East Tower arch. Next try the harbour stairs and the path along the east wall on a physical tablet.

**Tablet activities and menus** — [Game captures and test guide](review/TABLET_REACH.md). Built on `7f9c664`. Keep the destination visible in long letters, the option to decline in long dialogues, and both tap and drag on activity boards. Fit names between backpack studs without narrowing pocket buttons. Run `tools/tablet_layout.tscn` on a display when adding new boards or changing text. Next check the busiest coin trays and long family notes on a physical tablet.

**From seed to supper** — [Six country rooms and field checks](review/SEED_TO_SUPPER.md). The potting shed remembers the child's flowers. Both coops and three mills have working discoveries. Look for the wheat badge at the bakery the next morning. Check the blanket and word on the cat's bed, four grove signs and both pianos on a rainy day. Prioritise a real tablet for checking the mix, touching the home hatch and approaching the new farm loft.

**Village interiors** — [Eight rooms, before and after, and the next routes](review/STORYBOOK_ROOMS.md). The six village cottages, bakery and workshop have illustrated clues, working models and the child’s flowers. Check a physical tablet next, especially portrait with the HUD, the first tap on a new pose and returning from a busy shop. Continue with the remaining farms, shepherd's hut and waterside, then Bellhaven and the farther roads. Preserve one main discovery per room and the existing save keys.

**Kindness blossoms** — [Gift route, screenshots and performance checks](review/KINDNESS_BLOSSOMS.md). Pick roses or daisies at home, give them to Miss Miriam and sleep. Check her gate planter and the Honey House the next morning. The window displays share one mesh. Keep the journal stem order, old gift counts and the separate harvest bunting.

**Window gardens and market cloth** — [Pictures and rendering checks](review/VILLAGE_STITCHES.md). Look for folded leaves at the windows and hearts, stars and leaves along the awnings. Both use static meshes with the existing vine material. Check the supports from both sides when adjusting the cloth.

**Music and touch menus** — [Before and after, songbooks and tablet checks](review/PLAYABLE_MENUS.md). Built on `d8555a1`. Keep the keyboard outside all scroll areas, with All done on the top row and sound buttons playing on press. Use `scripts/ui/page_scroll.gd` for longer lists. Keep a single scroll area per page. Retest a fast slide, repeated animal taps and the More and Up arrows on physical tablets.

**Family at home, sculpted seeds and two pianos** — [Captures and tablet checks](review/AT_HOME.md). Built on `eab3a62`. Keep household invitations per garden on this device and separate from album access. No automatic supper guests. Preserve the ten seed markers, touch targets and per-plot mesh reuse. Verify the cottage tap routes, eight-note guide, letter visibility at snowy dusk and single-note footsteps when integrating performance changes. Physical tablet checks remain open.

**Open doors and Christmas songs** — [Game captures, room guide and tablet checks](review/OPEN_DOORS.md). Built on `03fd2d1`. Preserve the numbered doorways, per-garden discoveries and separate carol progress. Keep the additional interiors on demand. When bringing in Claude's performance work, retest the view from each door, the camera inside, returning to a saved room, and two fingers on the keyboard with audio on a physical tablet.

**Painted countryside** — [Overlook, yard and rendering comparisons](review/PAINTED_COUNTRYSIDE.md). The new hedge follows the existing Bellhaven unlock. The sign sits on the outer garden post and the bench and hens have moved west. Test the return tap at the hedge and sustained walking on a physical tablet. Claude's branch also changes the hen sign, valley trees and particles. Keep a single hen sign beside the new ramp, with room to collect eggs and scatter grain.

**Living watercolour** — [Godot comparisons and test notes](review/LIVING_WATERCOLOUR.md). The [portrait study](review/PORTRAIT_STUDY.md) now extends to the whole cast, the cottage and the village. Shared brush texture, clothing UVs and new hair geometry are part of the art baseline. Leave the off-line texture bake out of the load path. When combining the work on `claude/nifty-brown-a73kyb`, compare with current main, keep the painted character meshes and retest movement, audio, first load and frame pacing on a physical tablet.

**The garden at the cottage door** — [Game captures and tablet checks](review/FRONT_GARDENS.md). This includes the Saturday and Christmas work in `eedd5c1`. The child's eight plots are now at home. Keep the old plot numbers, two starter flowers and eight discoverable pouches separate. The map shortcut and nameboard lead to the child's own plot. Miriam still has the letter jobs. Check a physical tablet with a walking pet, a mature garden and large text.

**Saturday and Bethlehem** — [Game captures and playtest steps](review/SATURDAY_AND_CHRISTMAS.md). Built from `d3963d6`. Keep the leaf count available until the child's final answer, then clear that interaction for the day. Saturday choices live in the individual garden and have no timer. Keep the guide quiet between stops. The painted telling and the wooden figures use the same Nativity pages. The scripture retelling still needs editorial and theological review.

**Next seasonal work** — [Easter morning](#easter-morning) is planned. Preserve the existing chapel story and its after-story discovery as you develop the celebration.

**Before the menu** — [Download, startup and garden covers](review/OPENING_THE_GARDEN.md#before-the-menu). This follows `5b596c1`. Keep the indexed PNG in the Web release and the animated flower in sync with the native illustration. Check a slow first download, a saved Christmas garden and Less motion on a physical tablet.

**Opening the garden** — [Screenshots and tablet checks](review/OPENING_THE_GARDEN.md). This pass builds on `5b4b0de`. It adds illustrated menus, Parent Garden stationery, chapel figures, icon sheets and the 3D kitten. Keep the shared piece IDs, whole-card touch targets and parent gate intact. Confirm the live revision in current.json. Real tablet timing and feel are still open.

**Painted village** — [In-game captures and tablet checks](review/STORYBOOK.md). This integrates the artwork with the six pockets in the Christmas build `53c9992`. Preserve Calendar, Pets, Map discovery and parent opt-in. Use the latest main for new work. Check the live revision separately. Physical tablet testing remains open.

Baseline on 2026-12-19 is [90153ea](https://github.com/Dsoto1/goodgarden/commit/90153eae3031639f1377af501dee865c1e3b2721). Start with [the handoff](../HANDOFF.md) and [tablet checks](TABLETS.md). The owner’s most recent playtest priorities are movement, loading, piano response and choosing activities by touch.

| Order | Work still open | Evidence to record |
|---|---|---|
| 1 | The game on a real iPad and MacBook: walking, choosing, the first minutes after loading. Camera jumps on the garden path were fixed on 2026-12-20 (`cb5a6c4`, `8e820a6`), and the sky reflection test is done: small instead of off. | Model, browser, seconds from the button to the garden, stops while walking, taps that chose the wrong thing. |
| 2 | Opening a garden still builds every region at once. In a simulated browser it takes 17 s from the button instead of 32, or 12 s when the title was up for 8 s. What is left: the roads' walking map (about 0.5 s) and the ground cover (0.7 s) are made anew for each garden, and the scripts take over 4 s before the title. | Seconds to the first step, longest pause when approaching a new area, and a Continue away from home. |
| 3 | Verify piano, bookcases, story covers and tap-to-place on a physical tablet. Reproduce any remaining misses before tuning. | Model, OS, browser, settings, missed notes or taps and the exact scene. Use browser simulation where hardware is unavailable and label it. |
| 4 | Recheck save safety and travel after any loading change. Done for this round in the suite, with ten gardens of the live game and in a browser. | Immediate close and reopen, two separate gardens, map and room travel, road gates and a full festival return. |

Physical testing can run as soon as hardware is available. Keep season four, more rooms and additional stories in the backlog while performance is the focus. The [outside review packet](REVIEW.md) remains open.

## Recently delivered

- **Walking, touching and waiting** (2026-12-23). See [the handoff](../HANDOFF.md#walking-touching-and-waiting-2026-12-23):
  - *Walking:* a child goes round things left on the way, 118 of 120 times instead of 42, and a tap on something nobody can stand on leads beside it.
  - *Choosing:* the thing that was meant is chosen in 93 of 100 taps instead of 85, and it answers at once.
  - *Loading* takes about half as long, and the longest stop on a visit is a tenth of what it was.
  - *Opening a numbered door* no longer rebuilds the valley's walking map.

- **The iPad in the browser, saving, loading, and the pauses after it** (built on 2026-12-22, on `main` since 2026-12-23). See [the handoff](../HANDOFF.md):
  - *A garden opens in two thirds of the time* in a browser: 21 seconds instead of 32 on a slow computer. [How](TABLETS.md#opening-a-garden-2026-12-21-on-27a60d8).
  - *Everything a walk needs is drawn while the loading picture is still up*, so the game no longer stands still after leaving the house. *Sounds are no longer copied* again and again in the browser, which had cost a small stop about every second. [Numbers](TABLETS.md#the-first-minutes-in-a-browser-2026-12-22).
  - *Saving* also happens on a walk and when the page is put away, and shows. *Save or bring in a garden* takes a copy along to another device.
  - *Typing* works on a tablet in the browser: names, letters, the PIN.
  - *Full screen* on an iPad fills the window instead of Safari's own full screen, and the game can live on the Home Screen. This part is in the website's repository and goes live on its own.
- **My pets, a page with pictures** (same round): six cards, a page for each pet, bigger buttons, nothing that scrolls. [How it works](design/PLAYTEST_FUN.md).
- **A broken sign to mend and paint at every animal pen** (same round), eight in all, with letters that make one sound together on one tile. No word lies in the letter box ready made any more; COW, HORSE, bug and hill did.
- **The child walks round people** and glides along posts and walls (same round): somebody standing on the way used to stop a tapped walk in three cases of ten.
- **Five updates by another agent** came while this round was under way, and all are merged into it: three painted ones (`5b4b0de`, `5b596c1`, `d3963d6`), then `eedd5c1` and `224aaa6`, described at the top of this list. [What is still in the old look](ART_LIST.md) is the list for the next art pass, which starts from this version. A painting is read once now, not at every opening of its page.
- **Christmas Mode and a calmer guide bird** (published on 2026-12-22 as `53c9992`). Each has its own section in the [handoff](../HANDOFF.md):
  - *Christmas Mode:* a switch for the grown-ups that puts the whole valley under snow with lights, carols, a tree to decorate, a present each day and the manger, while the days and jobs go on as they are.
  - *The guide bird* glides without jumps, and a soft ribbon of light replaces the arrows.
  - *The Saturday snowman* is built where everyone can see him, gets a hat, and stays while the snow does.
  - Ideas for later, not started: skating on the frozen pond, and snowballs.
- **The second playtest round** (published on 2026-12-22 as `53c9992`). Each part has its own section in the [handoff](../HANDOFF.md):
  - *My pets:* the cat is the child's own, a pen with a sign to mend and paint, animals that ask to come home, one that walks along.
  - *The family tree* as a picture, and lanterns on the great oak.
  - *Clear views:* a tree that comes between the child and the camera steps out of the picture, nothing fills the screen at a job, an animal or along a path, and the camera no longer slips into the roofs of the cottage and the chapel. The parade goes round the fountain, growing by a picture each time.
  - *Soft glow* and one small picture instead of gold gems. Things done today go quiet.
  - *The calendar*, and closed roads, signs and far places that stay out of sight until they open.
- **90153ea** prepared terrain heights and keyboard notes, faster steering response, automatic approach within reach, larger book and tray targets, four illustrated story covers per page, and optional tap-to-place on eight board types.
- **16c5dc3 and fb1c4f1** added regional celebrations and music, walking through open regions with fades between them, and seven optional Friday road openings. The new stop joins the next parade. Monday access remains automatic.
- **8804e02** integrated learning suggestions and optional daily limits, sibling connections, picture post and the family tree with remembrance flowers. **0fed20b** added drag steering, the growing parade and the picture songbook.

## Where we are

**The vertical slice is complete.** Every step in `VERTICAL_SLICE.md` is
built and covered by the tests: home and the letter, Miss Miriam, the bean
row (self-correcting spacing and counting), the planted bed persisting, a
second practical-life activity (setting the table), the Good Samaritan in the
Atrium, and save / quit / reload.

Beyond the slice:

- The Parent Academy supports six local saves, individual play settings and short family assignments in weekday letters. Parents can enable a local PIN, save a copy of one garden or all of them as a file, and bring it into an empty spot here or on another device. Learning ideas and an optional daily play limit are in Settings. See [family controls](family-controls-integration.md).

- Three seasons of days, 36 weeks, each week Monday to Sunday (see below).
- The corner note shows one job at a time. Free days have no required work.
- Blue butterflies visit flowers the child has grown and can follow a picked bouquet. On clear evenings, the clover, seed beds and prayer garden each have a firefly picture.
- A neighbour can remember yesterday’s kindness and share a gesture with the child. The child can keep walking without opening a conversation.
- Music and ambience follow the child through the day. Crickets join the fireflies at dusk. The prayer garden leaves room to hear them.
- Sit down on a bench, in the grass, at the table or on the chapel cushion. A neighbour visiting for supper leaves their usual spot until the child goes out.
- Farm animals the child can pet (Quaternius CC0) with real CC0 sounds.
- The mill, the oven, the orchard, the pond and the sheepfold.
- The illustrated map with travel, the journal, the grown-ups page, and
  at-home invitations.
- Read-aloud, larger text for younger children, and tall panels that scroll.
- Builds for Mac, Windows, Linux, the web, Android and iPad.

| Design target | Now |
|---|---|
| 12 weeks × 5 guided days = 60 guided days | 180 guided days written: three seasons of 12 weeks (253 days in all) |
| 12–15 reusable activity types (`LEARNING_DESIGN.md`) | 20: spacing along a line, counting into slots, matching to outlines, sorting into bins, balance scale, sequence cards, story figures, building words, labelling pictures, measuring with units, pouring to a line, paying with coins, looking closely, continuing a pattern, fitting shapes, giving change, filling an order from a note, writing a letter, following directions on a map, sharing equally |
| 15–20 Scripture presentations at launch (`CHAPEL_ATRIUM.md`) | 16 drafts on two shelves, awaiting theological review (`docs/REVIEW.md`) |
| Regions: homestead, valley/village, farm & mill, forest/grove, Bellhaven later | All built: the valley with the Grove, seven places in the wider world (Bellhaven among them) and seven rooms |

## Decisions (2026-10-22)

1. **The week:** Monday to Friday are guided days (a letter and three jobs).
   Saturday is a free day (no letter; open play and free work). Sunday is a
   day of rest, with the neighbours at the Chapel. Twelve weeks give exactly
   the 60 guided days in `CURRICULUM_ROADMAP.md`.
2. **Bedtime:** the bed reminds the child of jobs still waiting, but lets
   them rest anyway. "Keep working" is the answer that starts selected
   (freedom within boundaries; no punishment).
3. **Reading comes next.** It is the largest learning gap for ages 5–10.

The jobs note is a deliberate exception to "no persistent quest clutter";
see `UI_UX.md`.

## Phase A: close out the slice (short)

- [x] Monday–Friday guided, free Saturday, Sunday rest
- [x] Bed reminds instead of blocking
- [x] Design docs updated (`CURRICULUM_ROADMAP.md`, `UI_UX.md`,
      `CONTENT_GUIDE.md`)
- [ ] Playtest the latest build with a child (`docs/PLAYTEST.md`)
- [x] Carry old saves over to the new week (save schema 2 migration)
- [x] Map labels overlapping at the largest text size

## Phase B: new activity types (reach 12)

Each new type goes into a few real days at once, so it is tried in play.

1. **Words and letters (reading).** Montessori-style:
   - letter sounds (sandpaper-letter style: trace, hear the sound)
   - [x] matching picture to word, and first sounds to letters:
     `label_pictures`, first used for Mr. Tobias's stall labels (Thursday,
     week 1; younger children match first sounds, older ones read words)
   - [x] building short words from loose letters (moveable alphabet):
     `build_word`, first used for the animals' name signs (Tuesday, week 1)
   - reading short notes and signs in the world
2. **Pouring and transferring.** Kitchen and garden: water, grain, flour.
   - [x] `pour_to_line`: pouring water for supper to a line on each glass
     (older: three quarters, half, a quarter); Thursday, week 2. The
     glasses then stand on the table.
3. **Measuring and comparing.** Lengths and heights: bean growth, cloth,
   paths.
   - [x] `measure_with_units`: measuring the bean plants with equal blocks,
     then the tallest (younger) or how much taller (older); Tuesday, week 2.
     A notched stick then stays by the row.
4. **Money and exchange.** Market stalls; honest change.
   - [x] `pay_with_coins`: buying food for supper at Mr. Tobias's stall
     (younger: count out 1-coins; older: 1, 2 and 5-coins with change, and
     a mistaken change to check honestly); Monday, week 2. The food then
     waits on the table at home.
5. **Observing and recording.** A nature journal: look closely, note what
   you see.
   - [x] `look_closely`: a magnifying glass over a bean leaf; count the
     ladybird's spots (older: and the ant's legs) and write them in the
     notebook; Friday, week 2. A ladybird then stays on the beans.

Later candidates: rotate and fit (workshop geometry), construct.

## Phase C: weeks 3–4, Stewardship & Garden ✓

Ten guided days (Saturdays free, Sundays of rest), plus the Grove behind
the chapel. Each day's main work leaves a mark in the world.

- [x] Week 3, home and garden:
  - Mon 15: collect the eggs and count them into baskets to share
    (`count_into_slots`; older: a different number on each basket)
  - Tue 16: weed the bean row (`sort_into_bins`: weeds and stones; older:
    and worms back in the soil). The weeds are gone from the row.
  - Wed 17: label Mrs. Ruth's pantry shelf (`label_pictures`: pot, cup,
    lid; older: read pot, pan, cup, lid)
  - Thu 18: a flower border in a pattern (`continue_pattern`: red, yellow;
    older: red, yellow, blue). It then blooms along the garden fence.
  - Fri 19: measure the beans again, and see how much they've grown
- [x] Week 4, the Grove (a path round the chapel's east side):
  - Mon 22: sort the fallen leaves by shape (oak, maple; older: and round)
  - Tue 23: nature-trail signs (`build_word`: log, bug, web; older: and
    fox, without the letters shown). The signs stand along the trail.
  - Wed 24: plant acorns in a row (spacing, then counting into holes);
    seedlings come up two days later
  - Thu 25: a stepping-stone path in a pattern (big, small; older: big, big,
    small). The stones stay on the path.
  - Fri 26: fill the bird feeders to the line (`pour_to_line` with seed;
    older: half, full, a quarter). Birds come to eat.

Not yet: brushing the horse.

## Phase D: weeks 5–6, Truth & Workshop/Market ✓

A new neighbour, **Mr. Amos the carpenter**, works in the workshop by the
square (he joins the others at the Chapel on Sundays). Three new activity
types: `fit_shapes` (geometric insets: turn a shape to fit its outline),
`give_change` (minding a stall: count change on from the price; an honest
moment when a customer overpays) and `fill_order` (read a neighbour's note
or list and fetch just what it says).

- [x] Week 5, the workshop:
  - Mon 29: meet Mr. Amos; sort wooden shapes (older: tell squares from
    rectangles). The sorted boxes then sit on his bench.
  - Tue 30: mend Mrs. Ruth's window (`fit_shapes`: rectangles turned to fit;
    older: pairs of triangles make squares). The window waits by her door.
  - Wed 31: read Mr. Amos's note and fetch what he needs (`fill_order`;
    older: no pictures on the note)
  - Thu 32: line the planks up, shortest to longest (seriation, with
    `sequence_cards`)
  - Fri 33: build a birdhouse (`fit_shapes`: a roof of two triangles). It
    goes up in Miss Miriam's garden, and a bird moves in the next day.
- [x] Week 6, the market:
  - Mon 36: sell eggs with Mrs. Ruth (`give_change`: paid with a 5, counting
    on; older: paid with 10s, change in 1s, 2s and 5s)
  - Tue 37: honest scales with Mr. Tobias (`balance_scale`)
  - Wed 38: Miss Miriam's shopping list (`fill_order`)
  - Thu 39: count the takings in piles of five (older: tens)
  - Fri 40: mind the bread stall alone; a customer overpays and the child
    checks (`give_change` with `mistaken_pay`)

## Phase E: weeks 7–12 ✓

The whole first season is written: 60 guided days, Saturdays free and
Sundays of rest, ending in the Harvest Supper. Three new activity types:
`compose_letter` (write by choosing a word for each coloured space; the
child's own letter, never one right answer), `follow_directions` (a
squared map of the valley: "Go 3 squares east") and `share_equally`
(division by dealing out, with a "left over" bowl for older children).
Each day's work starts at a **job spot** (`content/world/job_spots.json`),
so new days need no code.

- [x] Weeks 7–8, Compassion & Community: Mrs. Ruth's grandson Sam's map
  of the valley; a letter to Sam in Bellhaven; sharing rolls with families
  from over the hills; words for the new signpost by the bridge (it then
  stands there); packing a cart for Bellhaven and planning its way; seeds
  for every neighbour; a get-well card for Mr. Amos, and tidying for him;
  welcoming travellers.
- [x] Weeks 9–10, Forgiveness & Cooperation: a storm; mending the
  sheepfold fence; finding the lost lamb with the map (she waits in the
  grove); helping Mrs. Ruth write a sorry note, and replanting Miss
  Miriam's border together; patching the coop roof; then a project with
  Mr. Amos and Mr. Tobias: plan, fetch, share the work, paint, and arrange
  long tables in the square.
- [x] Weeks 11–12, Gratitude & Harvest: picking the beans planted on day 1;
  apples shared among the houses; invitations; counting out food; bunting
  across the square; weighing flour, setting the long table, pouring,
  sharing the pies in quarters; and on day 82 the Harvest Supper, with
  everyone (Sam too) at the table, and the child's own thank-you.

## The wider world ✓

The places on the concept map beyond the valley, each built on a level site
cut into the real landscape where the map puts it, and reached from the
map's new **wider world** view once it opens (`regions.json` `open_when`).
Each has someone to meet and work to discover. The first trip is an invitation on the second Monday. The letter and the map offer a shortcut to the same lane a child can reach on foot. The farm opens even after a quiet first week.

| Place | Opens | Who | Work |
|---|---|---|---|
| The Wilderness (by the great waterfall, west) | day 22 | (deer) | sort leaves by shape; follow the trail map to the waterfall |
| The Farmlands (southwest) | day 8 | Mrs. Hannah | Share hay, sequence egg to hen and visit the animals. Group wheat starting on day 9. |
| The Lake (south-east hills) | day 43 | Mr. Finn | count the catch into baskets; who lives in the lake |
| Bellhaven (the city, north) | day 50 | Mrs. Greta | count coins in fives; mind her stall, giving change |
| The Monastery (east hill) | day 57 | Brother Elias | copy a page; follow the oldest map across the land |
| The Coast and harbour (east, where the river meets the sea) | day 64 | Captain Mara | load the ship's stores from a list; sort the catch |
| The Mountains (north-east) | day 71 | Mr. Silas | mark the trail with a pattern of stones; climb the trail map to the peak |

The landscape now has a sea beyond the river's mouth and a lake in the
south-eastern hills. Three of them have a room to step into through a door:
the Bellhaven library (from day 50), the monastery's scriptorium (day 57) and
Captain Mara's cabin aboard her ship (day 64). Sam's card catalogue, copying
a page, the seasons, the sea chart and the ship's log now happen indoors.
More rooms followed: Mr. Tobias's bakery and Mr. Amos's workshop in the
village, Mrs. Hannah's farmhouse kitchen (a new farmhouse by the farm lane)
and Mr. Silas's hut on the mountain. The winter porridge and lantern buns,
the sled, the snug window, the store labels and the hut's stores happen in
them.
The roads are walkable too: from the valley the child can walk out to every
place (a gate stays shut until the place opens), up the mountain road, over
the stone bridge to the monastery and along the coast road past the mill;
the map still travels there in a moment. Along the roads there is life now: a traveller on
every road (the woodcutter, a drover with an old ewe, a fisher girl, a
pedlar, a pilgrim, a shepherd boy with his dog, the watchtower keeper), ten
wayside wonders to notice and keep in the journal, benches with a view of
the valley, the sea and Bellhaven, and a signpost on every road that reads
aloud where it goes. Six letters in season three send the child down a road
on an errand: a loaf for the pedlar (day 171), an apple for the drover (177),
jam for the woodcutter (186), bread for the pilgrim (205), a scarf for the
shepherd boy (226) and a harvest basket for the watchtower keeper (241).

## Season two: the wider world ✓

Days 85 to 168 (weeks 13 to 24), winter into spring, run like the first
season: guided Monday to Friday (a letter and three jobs), Saturday free,
Sunday rest at the Chapel. Each arc's main jobs take the child out to the
places beyond the valley (by the map); the two small jobs stay at home.
Generated content lives in the usual folders (activities, days,
invitations, job spots); the jobs' facts are `season2.<activity>_day`.

| Weeks | Arc | Where, with whom | Work |
|---|---|---|---|
| 13–14 | Preparing for Winter | the farm, Mrs. Hannah; the grove | apples into crates (fives, tens), hay shared fairly, the cellar list, a frosty window, store labels, who stays for winter, sheep into the barn, a sled order, oats weighed, baskets through the snow (map) |
| 15–16 | Light in the Dark | Bellhaven, Mrs. Greta and Sam | stocking the winter stall, minding it (change), Sam's library cards, lantern panes, bread for families in need, flags for Lantern Night, the mitten box (fives, tens), a card to Sam, lantern buns, Lantern Night through the streets (map) |
| 17–18 | Wisdom & Patience | the monastery, Brother Elias | copying a page, the order of a monastery day, herbs sorted, glasshouse seedlings measured, the map of the whole land, the seasons in order, beeswax weighed, a letter to Captain Mara, the cloister floor, seeds sown for spring |
| 19–20 | Waking Waters | the lake, Mr. Finn; the wilderness, Miss Miriam | the first spring fish, who lives at the lake, trail flowers (pattern), selling fish (change), the waterfall in flood (map), rain jars (fractions), swallows home in twos, the first ladybird, young trees measured, spring news to Mrs. Hannah |
| 21–22 | The Wide Sea | the coast, Captain Mara | unloading the ship, the sea chart (map), setting sail in order, weighing cargo, a trip round the bay and the ship's log, rock pools (living things go back), the lighthouse keeper's jugs, the harbour shop, nets of ten, a sea chest for the festival |
| 23–24 | New Life & Homecoming | the mountains, Mr. Silas; then home | lambs into pens, trail stones (pattern), the hut's stores, the summit (map), a letter home; a new bean row a year on, flowers for every friend, festival invitations, the festival table, and the **Spring Festival**: every friend from the wider world in the valley square, and the child's thank-you |

Threads that carry across: the swallows sorted away in week 14 come home in
week 20; the seeds sown at the monastery in week 18 are the festival's
flowers in week 24; Captain Mara answers the child's letter from week 18;
the new bean row echoes day 1. On days 166–167 the friends from every place
stand round the long table in the square (`village_region.gd`).

Snow lies over the world in the winter weeks: a day's `"snow"` (0 to 1) sets
how deep (a hard frost in week 13, deep snow from the first snowfall on day 92, a
thaw in week 18) and `"snowfall"` brings flakes down around the child.

The garden bed shows the spring row as it grows (`garden.bed_spring`): after the harvest it rests through the winter, and is made ready again just before day 162.

## Season three: the open roads ✓

Days 169 to 252 (weeks 25 to 36), summer into autumn, run like the other
seasons. Now that the roads are walkable, the letters say "walk the road,
or take the map", and the work uses the rooms indoors as well as the places
outside. The jobs' facts are `season3.<activity>_day`.

| Weeks | Arc | Where, with whom | Work |
|---|---|---|---|
| 25–26 | The Open Road | Mr. Amos's workshop, the valley edge, the lake, the farm, Bellhaven | signposts for the roads (words), milestones along the farm road (spacing), packing Mr. Tobias's cart (a list), the map of the roads, a picnic by the lake (sharing), the footbridge mended (shapes), the drovers' sheep (fives), welcome flags on Bellhaven's gate, bread for the harbour, a letter to Mrs. Hannah |
| 27–28 | Summer at the Farm | the farm and Mrs. Hannah's farmhouse | haymaking (fours), milk to the line, fruit or vegetable, sugar for plum jam (balance), the haymakers' lunch, eggs in sixes, the market cart (a list), fence posts (spacing), from seed to bread (order), pantry labels |
| 29–30 | Books & Bells | the scriptorium, Bellhaven and its library, the monastery garden | a border of flowers for the new book, carrying it to Bellhaven (map), Sam's picture cards, the summer stall (change), singing glasses, animals and plants on the nature shelf, the sunflowers from winter's seeds (measuring), shopping for the fair (coins), bunting, a letter to Sam |
| 31–32 | Summer Sea | the coast, Captain Mara's cabin, the lake | provisions for a voyage, the morning catch (fives, tens), living or not in the rock pool, fresh water casks, signal flags, the lake regatta (map), the regatta stall (change), fish cakes (balance), breakfast for the crews, a letter to the Captain |
| 33–34 | Wool & Honey | the mountain and Mr. Silas's hut, the monastery and scriptorium | the flock down from the high pasture (threes), the wool carried to the monastery (map), labels for the hut, honey to the line, who visits the flowers, honey in crates (fours), copy cards for the village children, the monastery orchard (fives, tens), a house for wild bees, a letter to Mr. Silas |
| 35–36 | Harvest Home | the garden, the bakery, the village square | the bean harvest from spring's row, the new flour (balance), harvest baskets for the neighbours, the invitation, the chapel garland, Mr. Silas's long road (map), pies for every friend, the harvest loaves, jugs for the feast, and **Harvest Home**: every friend walks the roads to the valley |

Threads that carry across: the sunflowers measured in week 30 grew from the
seeds sown at the monastery in season two; the lambs penned in spring come
down grown in week 33; the bean row planted on day 162 is harvested on day
239. On days 250–251 the friends stand round the long table in the square
again (`village_region.gd`), as at the Spring Festival.

## Play around the valley ✓

Small, unscored things to do between the letters' jobs. Nothing is counted
toward the day's work.

- **Dress-up:** the peg board inside the door at home (`DressUpPanel`): a
  hat (straw, cap, scarf, daisy crown) and a shirt colour, kept as the facts
  `player.hat` and `player.shirt`.
- **The little dog comes along:** after a pat the village dog follows the
  child for a while (`Wanderer.start_following`) and goes home each morning.
- **Flowers to give:** ten wildflower clumps in the meadows (`Wildflowers`,
  none in winter); the child carries up to five and gives them to anyone they
  can talk to (`Gifts`, an interactable's `gift_name`).
- **Rainy days:** `Days.raining()` (a day's `"weather"`, else days ending in
  7 outside winter and the special days); rain, puddles to splash in, and a
  rainbow the day after (`Weather`).
- **Music:** a giant floor piano by the pond to walk on (`FloorPiano`) and the
  Music tile's toy keyboard (`ToyKeyboardPanel`): two voices, fun sounds and
  four songs with a guiding arrow. Notes are synthesised (`ToyPiano`).
- **Seeds and the home garden:** eight seed pouches, one in each place
  (`SeedGarden.KINDS`). Eight beds in front of the cottage to plant, water once a day
  and pick after three days' watering (flowers go into the child's bunch).
- **Things I've Found:** a journal page of places, animals petted, wayside
  wonders and seeds, with a "?" for what is still out there.

- **Fishing:** sitting at the riverbank spot, now and then a fish nibbles
  (the float bobs and plops) and a "Pull it in!" button shows for three
  seconds. The catch leaps up for a look and is let go (`Fishing`); each
  kind (and an old boot) is noted once and shows on the found page.
- **Hide-and-seek:** Pip, Rosie and Tom play in the village square. Ask
  Rosie: the child counts to ten (`Main.count_to_ten`) while they hide in
  three of ten hiding places (`HideAndSeek.SPOTS`); a giggle every so often
  says where one is. Finding everyone notes the game in the journal.
- **Friends join in:** Pip and Tom say hello in the square; Pip runs down to
  skip stones with the child by the river (`StoneSkipping`, best throw kept);
  Tom fishes beside the child on even days (`Fishing.add_buddy`).
- **Chore surprises** (`HomeSurprises`, about one chore day in three): after
  the eggs, a hen (Hetty, Dot or Pearl, all pettable) hides an extra egg in
  the yard to find (four kinds, each with a picture card); after pouring
  water, the cat comes in for a drink; after setting the table, a friend
  comes to supper. In spring a chick hatches by the coop.
- **Collections at home** (`HomeKeepsakes`): a side table by the west wall
  with a vase of the flowers the child has grown, a bowl of found eggs and
  framed pictures of each fish caught. A whole found-page section earns a
  star (`CollectionStars`: caption, journal line, fact `stars.<section>`).
- **Background music** (`MusicBox`, "Music" bus and slider): four short
  original tunes (morning, village, Sunday and a lullaby) played now and
  then on the synthesised toy-piano voices, with long quiet gaps.
- **Bedtime prayer** (`BedtimePanel`): resting for the night shows a night
  sky and a short prayer that thanks God for things from the child's own
  day, with the lullaby; "Amen" goes to sleep. A grown-up can turn it off
  in the grown-ups' panel.
- **Play jobs in the letters:** about a third of the repeated chores in
  letters from day 8 (82 of 248) are now play: go fishing, skip stones
  with Pip, give flowers to someone, play hide-and-seek. They tick by the
  facts `play.fished_day`, `play.skipped_day`, `play.gift_day` and
  `play.hide_seek_day`.
- **Saturday fun** (`SaturdayFun`, the meadow by the pond): a picnic one
  week and kites the next (a snowman whenever snow lies; nothing on a rainy
  Saturday). Pip, Rosie and Tom are there instead of the square; the child
  can join the picnic, fly a kite of their own, or help build the snowman,
  and the journal notes it (`play.saturday_day`). The morning caption says
  what is on.
- **Sunday lunch** (`SundayLunch`): once the child has been to the chapel
  on a (dry) Sunday and comes out, the long table in the village square is
  laid; Miss Miriam, Mrs. Ruth and Mr. Tobias stand at it, Pip, Rosie and
  Tom sit on the benches, and the child can sit down too: grace from the
  week's cook, the dish (it changes each week), a little table talk, and a
  journal line.
- **Grown-ups' page** (`ParentPanel`): behind a press-and-hold gate (3
  seconds, a ring fills), with tabs. "This week": days played, work, letters
  and finds as cards, the work done most, the week's postcards, the lines
  since the start (`at_a_glance`) and the observations, and "Save this week
  as a picture" (`WeekSummary`: a one-page PNG, downloaded in a browser,
  saved to Pictures elsewhere). "Talk about it": two or three questions from
  what the child did in the last few days (`talk_questions`). "Settings" in
  groups (Play, Faith, Time, Sound and comfort), and "About" (what the game
  is), which opens first the very first time. Counts only, never a score.
- **Evening light:** when the day's work is done the light turns slowly
  golden over 25 seconds (warmer, lower sun, peach sky edge;
  `World.begin_evening`); a new morning brings the daylight back.
- **Friendlier screens, batch 1:** the tap prompt is a picture card (a big
  icon chosen from the words by `PromptIcons`, the words beneath, read
  aloud); a "Name: words" line shows in a speech bubble over that person's
  head (`SpeechBubbles`; the caption bar is kept for the narrator); a job
  ticked off pops its badge with a puff of confetti and a chime, and the
  day's work done brings a confetti shower (`Celebrate`; chime only with
  "Less motion").
- **Friendlier screens, batch 2:** a little bluebird (`GuideBird`) shows
  the way to the next job when the letter has just been read or the child
  has stood still a while, saying "Follow me!" and flying ahead with a
  sparkle trail; it perches over the spot and leaves once the child is
  there (grown-ups can turn it off). Something special going on today (the
  Saturday picnic, kites or snowman, Sunday lunch, a guest or a hidden egg
  at home) shows a little floating picture, or one waiting at the screen's
  edge with an arrow when it is out of sight (`HappeningHints`); it goes
  once the child has been there. The journal's days are postcards, each
  with a picture and a stamp.

## Alongside, when it fits

- **Atrium presentations:** 16 drafts awaiting review; up to 20 with
  Abraham, Moses, David, the Last Supper or Pentecost after review.
- **Identity art:** refine the existing custom protagonist and neighbours (`ART_DIRECTION.md`
  "custom first").
- **Sound:** a CC0 horse voice when one with a clear licence turns up.
- **Tablets:** performance testing on real devices.
- **Translation:** prepare the text for other languages.
- **Review before release:** theological and educational review of all
  Scripture and teaching content, and a child-privacy review
  (`CHRISTIAN_FOUNDATIONS.md`, `PARENT_TEACHER.md`). `docs/REVIEW.md` is
  the packet for the outside reviewers: what to read, our own first-pass
  findings and the questions only they can answer.


## Easter morning

**Proposed family sequence.** Offer one sitting, three game days or a parent-selected weekend with resume and replay. Good Friday ends at the sealed tomb. On Saturday, a child may water a closed lily while the village waits. Before sunrise on Sunday the women approach, the angel rolls the stone away and the empty ledge catches the light. The child witnesses the event. The risen Jesus meets the women before the return to bells, shared breakfast and an open lily. Let the family revisit the garden. Keep the celebration available even if they missed a day.

Planned for a future update. Begin with the chapel's [The Empty Tomb](../content/activities/empty_tomb.json) and its Matthew 28:1–10 telling. The center of the celebration is Jesus Christ, crucified and risen. Leave out egg hunts, Easter bunnies, chocolate and prize collecting.

1. Let a grown-up choose the celebration. Keep the current day, family assignments and the child's work intact. The chapel story remains accessible all year.
2. Tell of Jesus' death and burial simply, with a quiet view of the cross from a distance. Walk with Mary Magdalene and the other Mary in the first light. Give the women room to be sad and afraid. Let the child pause at the stone and hear the angel's news.
3. Give the largest painting and the musical resolution to **the risen Jesus meeting the women**. Let them worship him and go to tell the disciples. Keep the existing CSB references, movable figures and time to wonder. Check quotations against the approved text and request editorial and theological review.
4. Let the news travel back to the village. A bell rings as dawn reaches the chapel windows. Friends can answer the Easter greeting, bring flowers to the chapel and make space at a shared table. A child may sit quietly, pray, tell a friend, or carry out a kindness for someone at home. No checklist gates the celebration.
5. Use the Nativity's single set of story pages, light effects and accessible controls as a reference. Test gentle sound, still images with Less motion, large type, touch-only navigation, an interrupted visit and returning to an ordinary day.
