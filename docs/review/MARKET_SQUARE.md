# A morning at the market

Cross the bridge and look up. Mr. Tobias has a loaf in a pie-crust frame, and Mr. Amos has a golden gear and a pair of tools. By the fountain, look for the blue stripe if you want bread. The child who shared apples yesterday can look for a cream heart at the fruit stand.

## Before and after

The left column is `aa0fe7e`. These are matching game captures, with the walking camera for the street and the focus camera for the counters. Open an image for the larger version.

| Place | Before | After |
| --- | --- | --- |
| Looking over the bridge | ![Earlier market square](market-square/square-before.jpg) | ![Bakery and workshop across the square](market-square/square.jpg) |
| Tobias's stall | ![Small jars and bowls, words slipping off the cards](market-square/bread-before.jpg) | ![Basket of buns, jam in a checked cap, eggs and nuts over four cards](market-square/bread.jpg) |
| Vegetables | ![Four separate vegetables](market-square/vegetables-before.jpg) | ![Green cabbage leaves, copper onions, a ribbed pumpkin and a slatted carrot crate](market-square/vegetables.jpg) |
| Fruit | ![Fruit in a row](market-square/fruit-before.jpg) | ![Baskets of apples, yellow pears, plums and grapes](market-square/fruit.jpg) |
| The pantry | ![The earlier cheese and jars](market-square/pantry-before.jpg) | ![Cheese rounds, jars with paper seals and a golden dipper in a blue honey pot](market-square/pantry.jpg) |
| Bakery | ![Bread on a plain round sign](market-square/bakery-before.jpg) | ![A loaf, two ears of wheat and hearts beside the shop name](market-square/bakery.jpg) |
| Workshop | ![Tools on a plain disk](market-square/workshop-before.jpg) | ![The gear, tools and star trim](market-square/workshop.jpg) |

## What the child can find

| The neighbours' basket | The baker's path | Beneath the workbench |
| --- | --- | --- |
| ![Red apples with a cream heart on a red bow](market-square/shared.jpg) | ![A few flour footprints across the path](market-square/flour.jpg) | ![Curled wood shavings at Amos's feet](market-square/plane.jpg) |

Completing *Apples for the Neighbours* already records the day in `harvest.apples`. For the next three game days the basket wears a heart and receives a little pile of red apples. The regular apples remain when that time passes. The gift is scenery, with no prompt, payment, new job or save field. Rain and snow clear the flour and the shavings. There is no per-frame weather check.

## Legible in every season

| Before moving the bow | Now | Ready for the night |
| --- | --- | --- |
| ![Earlier test with the garland hiding jam and egg](market-square/garland.jpg) | ![Garland below all four word cards](market-square/christmas.jpg) | ![When covered the cards are still visible](market-square/folded.jpg) |

The left picture above is an intermediate build. The Christmas bow sat over the words. The bread stall now hangs its greenery lower. The child's existing word cards have more room for the tails of letters such as the two g's in *egg*. The three-card activity still works. The four-card version is shown here.

| Portrait, Less motion | The evening cloth |
| --- | --- |
| ![Four labels framed by the blue blind](market-square/portrait.jpg) | ![The cloth fits over the different heights of the fruit](market-square/covered.jpg) |

| Autumn at dusk | Christmas at dusk |
| --- | --- |
| ![The square with lights coming on by the bridge](market-square/dusk.jpg) | ![The square and lit Christmas tree in snow](market-square/dusksnow.jpg) |

## A finger on the counter

The bridge approach puts the buns and the nut bowl almost one behind the other. In the first touch runs, pressing Buy opened Help in both orientations. The targets now sit diagonally across the bread table. The front rim of the nut bowl leads to [shopping](market-square/shopping.jpg). The basket of buns leads to [helping](market-square/helping.jpg). The walking destinations, activity rules and global touch picker are unchanged. The two links show Tobias's opening words before the pieces come out. A separate check of the picker from five standing positions selected the correct activity at both centres in all five views.

Use Godot 4.3 from an imported project on Linux with a fresh data directory for each run. Give one window at a time focus for touch events.

```sh
market_walk() {
  size="$1"
  folder="$2"
  shift 2
  XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution "$size" \
    --audio-driver Dummy res://tools/market_walk.tscn -- --out="/tmp/$folder" "$@"
}
market_walk 1024x768 market
market_walk 768x1024 market-portrait --still
market_walk 1024x768 market-snow --winter
market_walk 1024x768 market-first --taps --label
market_walk 1024x768 market-buy --taps
market_walk 1024x768 market-help --taps --help-stall
market_walk 768x1024 market-first-tall --still --taps --label
market_walk 768x1024 market-buy-tall --still --taps
market_walk 768x1024 market-help-tall --still --taps --help-stall
```

The six touch runs passed. The tool moves the child to each approach and sends screen presses through the game with the interface showing. It checks entry to the bakery and workshop, returns to the outdoor anchors and checks that the intended counter action fires. It stops at the opening of that action. For views without taps the tool sets up the four labels, hides the interface and visits the same camera positions. The harvest picture uses a fixture on day 72 with the sharing day set to 71. The night pictures lay the cloths explicitly, as the neighbours do at closing time. Add `--balanced` to repeat a walk with medium scenery.

## What it costs

Godot 4.3 Compatibility on Linux with Mesa llvmpipe. These are single frames on day 60 at 1024 × 768 with Light scenery and the interface hidden. Actors can move between captures.

| View | Draw calls before | After | Primitives before | After |
| --- | ---: | ---: | ---: | ---: |
| Bridge | 486 | 476 | 701,303 | 704,085 |
| West | 405 | 399 | 627,608 | 630,846 |
| East | 446 | 439 | 656,496 | 658,271 |
| Bakery | 235 | 236 | 363,438 | 363,374 |
| Workshop | 232 | 234 | 374,205 | 374,085 |

The bridge saves ten draws and adds 0.4% more geometry. The close views cost one and two more draws. The evening cloth measures arrangements individually before the fixed pieces join the street batches. It allows room for the tallest apple pile. Only the extra apples and bow need to change independently at the fruit stall. The ground details share one shadowless mesh. There are no new textures, shaders, lights, particles or recurring scans. The material rehearsal was baked again.

## For the lead

Godot 4.3 ran **9,830 checks, zero failures**, including the guard. Content validation found zero issues in 225 activities, 253 days and 10 dialogues. No script errors. The headless run still reports the known dummy mesh, scene tree, zero axis, save refusal and shutdown diagnostics. The rendered tests passed without engine errors. Some screenshot runs reported an ObjectDB warning on exit.

`codex/market-square` starts directly at `aa0fe7e`. This branch is separate from the path, landscaping and Learning Orchard work. Keep both sets of changes in `scripts/world/regions/village_region.gd`. A three-way text check against the lead’s integration snapshot `49592f3` combined the village scripts and notes cleanly. For the two conflicts, regenerate `assets/rehearsal.tres` with `tools/bake_rehearsal.tscn` on the combined code and add nine to the floor in `tests/test_runner.gd`. With the orchard and landscaping round at 9,919 that would give 9,928 before the guard, plus any further checks.

A temporary copy also included the game scripts, artwork and walk tools from `7d0baab` and `791e32d`. It passed a landscape shopping tap, a portrait Christmas helping tap with Less motion and a Balanced scenery walk. The path survey checked 295 on-screen centres from 538 stops, with no mismatches. The lead's final merge needs its own suite and Web check. Tablet-size windows are simulated. On a physical tablet, approach from the bridge with the buttons showing and try the two ends of Tobias's counter.

## The lead's review

27 December, merged with the orchard and landscaping round as `918d35c`. **Simulated, no tablet.**

![The neighbours' apples, the word cards at Christmas, and the way from the bridge in portrait](market-square/lead-together.jpg)

- **The suite:** 9,928 checks and the count guard, no failures, here and on GitHub. Content validation found nothing.
- **Touch:** labelling, shopping and helping opened the right activity in 1024 × 768 and in 768 × 1024 with less motion, and helping also at Christmas. The path survey gave the same result as before the merge: 538 stops, 274 targets, no mismatch. The lanes and all twelve doors passed again.
- **Christmas:** all four words stand clear of the garland, by day and with the cloth on.
- **The apples:** the heart and the extra pile show the day after sharing. The suite holds the three mornings and the day they end.
- **The rehearsal sheet:** baked again on the combined code. It holds the same 74 materials as before; only its internal names differ.
- **Drawing work against the game that was live before (`49592f3`),** day 60, 1024 × 768, Light scenery:

| View | Draws before | Draws now | Primitives |
| --- | ---: | ---: | ---: |
| Bridge | 480 | 470 | +0.4% |
| West | 401 | 395 | +0.5% |
| East | 442 | 435 | +0.3% |
| Bakery | 238 | 239 | 0.0% |
| Workshop | 235 | 237 | 0.0% |

- **The Web build** opened a new and a saved garden in Chromium without an error, with sound, and kept both after a reload. The download grows by about 20 KB.
- **Nothing was changed.**
