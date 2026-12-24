# From seed to supper

Turn the little wheel in the watermill. A small green wheat badge appears on a sack. After a night's sleep, look for the same badge at the left end of Mr. Tobias's kneading table. Tap the sack and the flour becomes a warm loaf. The oven bell on the right still works.

| Grind the grain | Visit the next morning | Tap the flour |
| --- | --- | --- |
| ![A water wheel under a stone arch and a smaller working mill on the table](seed-to-supper/water.jpg) | ![The green wheat badge on a sack by the dough](seed-to-supper/morning.jpg) | ![One more loaf, sitting on a green cloth](seed-to-supper/loaf.jpg) |

Both the grain-sorting and weighing activity and the first turn inside any of the three mills send flour. Each garden receives one delivery on the following game day. Grinding again before breakfast leaves today's sack in place. The sack or finished loaf stays until bedtime. Free play leaves the mill and oven lessons available. No score, new task prompt or extra stop on the way outside.

## Six country rooms

These are Godot captures with the HUD hidden. Compare the [previous watermill](seed-to-supper/before.jpg) with the new one above. The tabletop is the main discovery in each room. The woven green arrow always leads back outside.

| In the potting shed | After a sunflower harvest |
| --- | --- |
| ![A flowering pot and bee in the green framed conservatory](seed-to-supper/pot.jpg) | ![The garden sunflower grows in the child's pot](seed-to-supper/sunflower.jpg) |

Tend the pot twice. The last variety picked at home grows here, even if the child gave away the flowers. Earlier gardens use the most recent flower variety recorded in the journal. Before the first harvest a bee visits a mixed pot.

| Home hen house | Farm hen house |
| --- | --- |
| ![Chicks peeking out below scalloped red nest boxes](seed-to-supper/chicks.jpg) | ![A white gambrel frame, ladder roosts and three chicks](seed-to-supper/loft.jpg) |

Call the chicks one by one. Count the beaks at the cottage or look for the pale chick among the two golden ones at the farm. Dot, Hetty and Pearl can still be petted and fed outside.

| The windmill | The harvest mill |
| --- | --- |
| ![Two wooden gears in a blue braced tower](seed-to-supper/wind.jpg) | ![Twin grain hoppers and a tied sheaf of wheat](seed-to-supper/harvest.jpg) |

The blue sails echo the blue tower beams. The red sails echo the grain chutes at the farm. Each table remembers its last position.

## From the path

| The potting shed | The watermill | The harvest mill |
| --- | --- | --- |
| ![Roses over the potting shed door](seed-to-supper/rosedoor.jpg) | ![A blue door at the foot of the big wheel](seed-to-supper/waterdoor.jpg) | ![The striped cornice and carved wheat](seed-to-supper/harvestdoor.jpg) |

| The cottage ramp | The farm loft |
| --- | --- |
| ![The child stands beside the ramp with the hens on either side](seed-to-supper/henhatch.jpg) | ![White loft trim, a round window and a rooster above the farm hatch](seed-to-supper/farmdoor.jpg) |

The child steps to the side on leaving the cottage coop. The hens' usual pecking spots keep the hatch clear. The farm loft, ramp and doorway share the entrance.

## A bed for the cat

| Inside the cottage | At the grove |
| --- | --- |
| ![Mittens on the name tag and cat on the pillow of a teal bed](seed-to-supper/cat.jpg) | ![Painted log and ladybird signs just above the child's eye level](seed-to-supper/grove.jpg) |

The cat [starts its morning stretch](seed-to-supper/waking.jpg) in its own basket. Tap the paw cushion for a different blanket and a purr. Complete the animal word activity to stitch **cat** on the pillow. The tag keeps the pet's own name. The four other plain word stakes were in the grove. Turn around and check the picture clues for **bug**, **log**, **web** and **fox** from the other side.

## Touch and performance checks

The rooms share a single 768 × 512 WebP of six original illustrated views. The trim, furnishings and rug are built into one static mesh for the active room. A harvested flower reuses the corresponding garden mesh. The working parts move only in response to a tap, and switch directly to the next pose with Less motion. There are no new dynamic lights, viewports or background animation loops.

| Arrival view | Draw calls on 41e3670 | Draw calls after | Primitives before | Primitives after |
| --- | ---: | ---: | ---: | ---: |
| Potting shed, first visit | 90 | 24 | 34,114 | 40,932 |
| Windmill | 57 | 24 | 31,792 | 30,632 |
| Watermill | 79 | 24 | 31,808 | 30,268 |
| Home hen house | 55 | 24 | 33,636 | 30,284 |
| Harvest mill | 57 | 24 | 31,792 | 29,204 |
| Farm hen house | 53 | 24 | 33,636 | 27,804 |
| Bakery with delivery | 47 | 50 | 46,836 | 47,478 |

Measurements used Godot 4.3, the Compatibility renderer on a software display, Low scenery, 960 × 720, the same camera and the HUD hidden. The first potting shed has more geometry, mostly flowers. The bakery adds a few draws for the interactive delivery. Actual frame time on an older tablet still needs a device check.

A separate save test loaded the day 74 autosave immediately after the windmill turn, slept to day 75, tapped the sack and reopened the finished loaf. This exposed a difference between integer day values and the floating point values returned by the JSON reader. The regression in `tests/tablet_play.gd` passes the delivery list through the JSON writer and reader before advancing the day.

### Try on a tablet

1. Tap the door on arrival, the tabletop three times, then the green exit in each room. Repeat the home coop from the return point. A tap on the middle of the hatch should enter the building. A tap on a hen should pet her.
2. Close after milling, reopen, sleep and check the bakery. Grind a second batch before collecting the first. Reload the loaf. Check the second delivery tomorrow and the empty bench a day later.
3. Play on the meadow keys on a rainy day. Open the backpack keyboard while still standing there. Tap and slide, then close and walk away. Check that the rain returns smoothly. Repeat with ambience or effects muted. The keyboard and meadow use the Effects slider. The rain uses Ambience.
4. Check the cat tag with a long name. Tap the bed, leave, reload and see whether the chosen blanket stayed. Verify that the nearby supper table, letter and exit still work.
