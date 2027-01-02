# A little garden

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Game 4ce7bec](https://github.com/Dsoto1/goodgarden/commit/4ce7bec30a02c246c159ded51df576d89cbfbd61) · 2 January 2027

**Try it on the first morning.** Walk out of the blue cottage door to your eight wooden beds. Tap the earth, choose daisies or pink roses and tap the planted bed. Watch for the little blue can. When the earth darkens, tap the plant or its new picture to play.

| Choose a flower | See the water land |
| --- | --- |
| ![The first two seed cards show a white daisy and a pink rose](little-garden/picker.webp) | ![A blue can tips over the near bed and a magnifier appears](little-garden/watering0.webp) |

## Three touches, any order

- **Find the roots.** Tap the drops. A root reaches down and a pair of leaves springs up. Count each little plant as it opens.
- **Find the sun.** The next time the sprout needs water, brush three clouds aside. Watch the leaves open in the light.
- **Help a bee.** Water the buds and tap the flowers. The bee follows your finger from one bloom to the next. Look for a little fact about that plant.

| Follow one drop | Sun on all three plants |
| --- | --- |
| ![One seed has sprouted while two drops wait above the soil](little-garden/peek0.webp) | ![Three suns, three sprouts and a visiting butterfly](little-garden/result1.webp) |
| **A bee visits the roses** | **What grew today** |
| ![A bee on a rose and a fact about rose hips](little-garden/result2.webp) | ![Close view of a small bowl of pumpkin, beans and strawberries on the table with three water glasses](little-garden/close.webp) |

A tap or sweep works. Each spot answers once until **Again**. **All done** returns to the garden at any time. The games are little glimpses of what the plant is doing. Playing them is optional and never uses extra water, advances the day or earns a score.

Water once on each of three garden days. After each watered night the plant grows one stage. Missing a day is fine. Pick flowers to share, or look on the cottage table for the food you picked that day. The table picture above uses a close camera to show the mixed bowl. The normal cottage view still shows the whole room.

| Eight beds seen from the path | The two home flowers and eight seed finds |
| --- | --- |
| ![A full garden with both rows of tall sunflowers](little-garden/tall.webp) | ![All ten seed varieties with text enlarged](little-garden/ten.webp) |

## The road south

The wheel tracks are the first clue. From the second Monday, follow them between the two gardens. At the bend, tap the red barn on the Farm sign to walk up the hill. The blue cottage in the farm lane brings you home. A ground tap lets you explore along the way. Hannah’s letter still offers **Walk there** or **Go by map**.

| The corner outside the cottage | The sign comes into view beyond the beds |
| --- | --- |
| ![The crossing with room to choose a direction](little-garden/corner.webp) | ![The barn sign stands on the verge past both gardens](little-garden/south.webp) |

To try it early, use **Parent Academy → Try a day → Creation & Home → Mon 8 → Morning → Open day 8** in a sample garden. [The rest of the walk](FARM_ROAD.md).

| The Farm sign in portrait | Home from the farm | Strawberry flowers in portrait |
| --- | --- | --- |
| ![The Farm sign on a tall screen](little-garden/portrait.webp) | ![The blue cottage sign beside the barn](little-garden/lane.webp) | ![The third visit to strawberry flowers with enlarged text](little-garden/strawberry.webp) |

## Touch and rendering checks

- Kept the eight existing plot IDs and growth facts. Empty beds take touches on the soil. Filled beds match the visible seed marker, sprout, bud or flower. A rapid double tap waters once. The magnifier, sun or bee replaces the can right away.
- Watering uses a shared can and one group of drops without shadows. Both disappear after the pour. Less Motion shows a still pour. The illustration suspends 3D rendering. Planting and watering no longer refresh every region for each plot value.
- Godot 4.3 on Linux with a renderer and simulated input. Planted, watered, played, returned to the world and picked both daisies and roses in separate walks. Mornings and the different supper crops were staged. Tried three, four, eight, nine and ten seed cards at 1280 × 720 and 768 × 1024 with 1.6× text. Checked all three activities and the buttons in portrait and landscape.
- The sign route used five taps on the ground, one on Farm and one on Home at both 1024 × 768 and 768 × 1024. A separate trip used 43 ground taps in snow with Less Motion. The day one walk found no hidden sign to intercept a tap. Hannah’s walk also reached the farm.
- The test runner adds 58 checks across the approach to the sign, plot selection, the pour, discoveries, harvest and supper. The full Godot suite passed 10,926 checks including the count guard. Validation covered 226 activities, 253 days and 10 dialogues with zero problems.

## Published build

[Branch tests](https://github.com/Dsoto1/goodgarden/actions/runs/53226927196) · [Main tests and browser build](https://github.com/Dsoto1/goodgarden/actions/runs/53227689395) · [ToshiroPlay publication](https://github.com/Dsoto1/toshiroplay/actions/runs/53228345132)

A disposable browser profile on ToshiroPlay loaded the exact revision linked above. Linux Chromium kept the first letter and the starting level after an immediate close. Audio output and fullscreen worked. The checks included tablet, portrait and wide layouts.

On the first morning, touch input selected a bed with the bunny nearby, planted a pink rose, watered it and opened **Find the roots**. Two quick taps on one drop counted once. We finished in a different order, chose **Again** and returned to the garden partway through. Reopening the game restored the rose and its one watering on day one. The browser reported no script errors.

| A rose ready to water | A hint on the first drop | The last root |
| --- | --- | --- |
| ![The planted rose and Water pink roses button](little-garden/live-3.webp) | ![A hand shows the first drop](little-garden/live-5.webp) | ![All three seeds have roots after three touches](little-garden/live-7.webp) |

Tapping the rose itself after the reload reopened the discovery.

![The same watered rose with a magnifier after reopening the game](little-garden/restored.webp)

A fresh asset import and both test runs finished without script errors. The headless main build still logged 46 missing global shader uniform diagnostics, the same count as the previous release. The rendered garden walk and live browser test were clear of those errors.

**Still to try on a physical iPad.** In Safari, use a finger and then Apple Pencil to water the back row with tall plants in front. Try a fast sweep over the clouds, leave midway and come back. Watch whether a child finds the second tap and the turn south without coaching. Simulated touch and fixed time steps cannot measure device latency or frame rate.
