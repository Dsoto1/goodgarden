# A bluebird in the Learning Orchard

On `codex/orchard-canopies`, based on `aa0fe7e` (the game at `0f195a8` plus the lead’s release notes). **Trial garden only.** The lead owns integration and publication. The owner and lead can try this from **Parent Academy → This device → Learning Orchard (preview)**. To see the tree in the world, close the painted page in that trial garden and turn left outside the cottage. Look for the little blue house behind the sign-making bench, on the way to the pond.

![A child beside the bluebird's house under the orchard tree](orchard-trees/front.jpg)

## The path to the village

The old tree stood on the grass in front of the walking camera. At the fork the leaves covered the child, the turn and part of the sign. Moving the tree to the far side of the pond path clears that view without changing the camera, the cutaway or the size of the tree.

| From the same spot before | Now |
| --- | --- |
| ![The crown hides the child at the fork](orchard-trees/lane-before.jpg) | ![The child and the road to the village in full view](orchard-trees/lane.jpg) |

[Check the turn in portrait](orchard-trees/portrait.jpg), [look from the vegetable beds](orchard-trees/beds.jpg) or [see the two trees after the Zacchaeus story](orchard-trees/neighbours.jpg). The apple tree is on the right, with a bluebird in its doorway. The fig tree has a ladder.

## Where the bird lives

The bluebird has a little house with a book for a roof. It hops when the tree comes into focus. Walk round the back and there is a heart in the bark. On day one there are flowers waiting among the roots. As a child explores different activities, small red apples appear on the branches. Bows take their colours from completed learning units.

| First day | The heart behind the trunk |
| --- | --- |
| ![Leafy tree with blossoms and a bluebird](orchard-trees/first-day.jpg) | ![Honey-coloured heart carved into the trunk](orchard-trees/back.jpg) |

[See the ordinary walking view](orchard-trees/approach.jpg). The other three pictures use a closer camera for inspection with the cutaway off. The touch study restores normal play and cutaway before tapping.

The tree still shows up to twelve apples and five bows. A quiet unit has no bow. The Bible tree carries no learning score. The child's existing activity record and keepsakes are the only sources for these decorations. No new save keys, awards, gates or lesson requirements.

## Four clearings

Tap the picture or its name. **More trees** turns the page, **Back** retraces the path and **First trees** returns to the opening. The first clearing has the abacus, the pile of books and the open Bible. Reading now has its own lessons. Both **Reading → Sharing** and **Numbers → Sharing** lead to the paired story and bread activity.

![A pear tree with spelling blocks, the writing willow and the maple with a globe](orchard-trees/words.jpg)

![A harp among the wisteria, the painter's rainbow and a garden toolbox](orchard-trees/making.jpg)

![A tree with gears and a telescope, and a butterfly by a flowering tree](orchard-trees/wonders.jpg)

## The branch remembers the way back

**Keep growing** takes the child to a suggestion in the last subject. On opening, it uses the existing record. During a visit it follows their choice of tree. Leaving a lesson returns to the very same picture. The name of the skill opens its full card. **Where is it?** goes to that card for activities such as decorating the rose window. **Art** starts with a thank-you card a child can make right away.

| Spelling | Reading |
| --- | --- |
| ![A bluebird and four distinct spelling pictures](orchard-trees/spelling.jpg) | ![Reading with a choice of activities or the Sharing book](orchard-trees/reading.jpg) |
| **Art** | **Nature** |
| ![Decorating a card on the bough with golden bells](orchard-trees/art.jpg) | ![Birds and other animals on the bough over the watermill](orchard-trees/nature.jpg) |

[Helping hands](orchard-trees/helping.jpg) · [Music on a 4:3 display](orchard-trees/music.jpg) · [Writing with large text on a smaller screen](orchard-trees/writing-small.jpg)

**All the trees** keeps the paths through the curriculum. Every subject on the hillside has the same visual clue as its full-size tree. Small fruit, blossom and ribbon markers reflect the child's own work. An olive tree opens the Bible arbour.

![All eleven painted trees on the subject map](orchard-trees/map.jpg)

| Portrait with enlarged text | Music in portrait |
| --- | --- |
| ![Tree names below the full picture, with no need to scroll](orchard-trees/words-tall.jpg) | ![Music choices with a large Try it button](orchard-trees/music-tall.jpg) |

## Touch and performance checks

Godot 4.3 on Linux, OpenGL Compatibility with Mesa software rendering, dummy audio. The trial fixtures give us repeatable records. The taps go through Godot input and open actual practice activities. These captures do not measure Safari performance or a physical tablet's frame rate.

| Window | Fixture | Input checked |
| --- | --- | --- |
| 1280 × 720 | Begun, first level | Tap the painted trees |
| 768 × 1024 | Begun, first level, 1.6× text | Tap the painted trees |
| 960 × 600 | New, middle level, 1.6× text | Tap the names |
| 1024 × 768 | Grown, oldest level | Tap the names |
| 1024 × 768 | Low scenery, first day | Tap the bird from the pond path |
| 1152 × 768 | Low scenery, decorated tree | Tap the crown from the cottage side of the path |
| 1280 × 720 and 768 × 1024 | Low scenery, both trees | Walk to the village turn and back, then tap the bird with the fig tree beside it |

Each of the first four tours opened a practice activity for all ten school subjects, set it aside, checked the return, opened the Bible arbour and reached the full map. A separate walk through the 26 branch pages found **114 choices**. All 104 illustrated choices and ten number or symbol choices resolved. There were 103 practice actions and 11 directions to a skill card in that trial record. The suite also checks that two pictures on one branch page never use the same clue.

- The yard study counted three visible mesh surfaces on both trees. It found 2,380 triangles on day one and 4,716 with twelve apples and four ribbons. Surface counts describe the model. They cannot predict the number of draws in a frame.
- The bird uses one brief tween on a change of focus. Reduced motion skips it. There is no new per-frame script. The decorations rebuild only when the displayed counts change.
- Three new paintings load on demand. A resource-cache check after each turn found only the current clearing retained. Its branches stay ready for a return trip. The next clearing can reuse the bough sheet. The subject portraits share one 1024 × 768 sheet. The three extra branch backgrounds share another sheet. The five newly imported textures total about 2.22 MiB on disk. The screenshot folder is excluded from import.
- A temporary headless probe measured just the page-building function. Across eight returns to the three new clearings, the median dropped from 43.2 ms when decoding the painting each time to 4.3 ms with the current page held. First visits still paid a decode cost. These timings exclude frame presentation and device input.
- Opening a story or skill directly used to create a map outside the page's lifetime. The page now owns it even when hidden. Four direct-entry cases check that the map is freed on close. A focused verbose run no longer reported the map or texture sheets as retained at exit.
- The tree reuses the existing foliage and baked accessory materials. Running the rehearsal bake on the combined build found the same material variants as the sheet on main. The tracked sheet stays intact.
- The trial gate and the regular garden checks remain in place. The 84 additional checks bring the suite floor to 9,904 before the count check. Three guard the views along the lane and the pond path and the space for a child to approach the tree. The full run passed 9,905 checks with zero failures. Godot still logged headless mesh, tree and shutdown diagnostics. The four rendered yard runs completed with no engine errors.

## Repeat the study

Use fresh throwaway data directories. On Linux with a display, from the project root, run the following commands.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --audio-driver Dummy --resolution 1280x720 \
  res://tools/orchard_preview.tscn -- --trees --who=begun --out=/tmp/painted-orchard
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --audio-driver Dummy --resolution 1024x768 \
  res://tools/orchard_preview.tscn -- --trees --labels --level=oldest --who=grown --out=/tmp/orchard-labels
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --audio-driver Dummy --resolution 1152x768 \
  res://tools/orchard_yard.tscn -- --tier=low --out=/tmp/orchard-yard
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --audio-driver Dummy --resolution 1024x768 \
  res://tools/orchard_yard.tscn -- --tier=low --new --bird --out=/tmp/orchard-bird
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --audio-driver Dummy --resolution 1280x720 \
  res://tools/orchard_yard.tscn -- --tier=low --walk --bird --out=/tmp/orchard-walk
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

For the portrait walk, repeat the last yard command at 768x1024 with a new data directory. To try enlarged text, add `--text=1.6` after the scene's `--`. On an iPad, check the first turn into each clearing, rotate the device while on a branch, and try returning from a practice activity. Watch whether a child can find the next tree and make their way home without a spoken instruction.

## The lead's review

27 December. Merged with [the planting](VILLAGE_PLANTING.md) and walked again as one garden, on Godot 4.3 for Linux with software rendering. **Simulated, no tablet.**

![The fig tree, the apple trees and the bluebird tree together, landscape and portrait](orchard-trees/lead-together.jpg)

- **The tree in its new place:** seen from the door, the beds, the fork, the lane and the pond path, in both shapes. It hides neither the child nor the way to the village, and it stands beside the fig tree without covering it. A tap on the bird and a tap on the crown both opened the meadow.
- **The paintings:** all four clearings, ten boughs, the arbour and the map looked at in 1280 × 720, 1024 × 768 with the oldest level, and 768 × 1024 with text at 1.6. Nothing cut off, nothing stretched, no scrolling. No two pictures on a bough look alike.
- **The gate:** still the trial garden only. In a child's own garden there is no tree, no button and no shelf; the test that holds this passed.
- **Cost:** the five paintings add 2.35 MB to the download, which was 76 MB before. They are read only when the orchard is opened.
- **Nothing was changed.**
