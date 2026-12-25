# A gentle evening, and small things to come across

Claude (lead), 25 December 2026. Part of the round after `417b654`. Follows [Leave room for curiosity](../design/GAMEPLAY.md#curiosity-in-everyday-places).

![The market at dusk, later, at night, and the cottage](evening/evening.jpg)

*Top: 90 seconds and 3½ minutes after the sun began to go down. Bottom: night, and the family at home. Game captures, day 9.*

## How a day goes now

| After the day's work | What happens |
|---|---|
| 4 minutes (7 on a day without work) | Free time in daylight. Everything open, nothing asked |
| then 80 seconds | The sun goes down, shadows grow long |
| the next 5 minutes | Windows and lanterns light one by one, from home outwards. Neighbours lay cloths over the stalls, walk to their own doors and are home. The pigeons roost on the awnings. Family members the parents have placed come home. The cat walks to its basket |
| about 8½ minutes | Night: a blue, readable moonlight. The bedside lamp shines on the quilt, the badge shows a small moon, the bird flies towards home when asked |

There is no bedtime. The child can stay out, work and explore all night. The clock stops in menus and activities, is kept with the garden (`valley.free_play`), and a new day always starts in the morning light. With work still to do it stays day.

Company comes first: nobody leaves in the middle of a talk, a game, a lunch or a parade, and the friends in the square stay until the child has gone. If a child wants something from a covered stall, the cloth comes off. With Less motion nobody walks home in view. They are simply gone the next time the child looks.

## Small things to come across

Two or three each season, out from the first light on, whether the work is done or not: a hedgehog, three singing frogs, dandelion clocks, a leaf pile, a snow lantern to build, icicles that ring, and an owl after sunset. Each answers a touch and goes back to its own day. No marker, count, journal page or save. In free time the nearest one in the picture stirs by itself every 13 seconds. Anything that joins the group `wonders` and has `stir()` takes part. The six discoveries of `claude/valley-wonders` can use that.

## Try it

1. Grown-ups' page → Any day → a day with "in the evening light", or finish a day's work and play on.
2. Stand in the market when the sun sinks. Then walk home along the lane lanterns.
3. Sit at home until the cat comes in. Go out again: it sleeps on.
4. Close the page in the evening and come back. The light is where you left it.
5. The same with Less motion.

## Files

`day_light.gd` (all times), `world.gd` (light), `village_evening.gd` (who goes when), `walk_home.gd`, `stall_cover.gd`, `neighbour_day.gd`, `lane_lanterns.gd`, `window_light.gd`, `household.gd`, `pet_follower.gd`, `free_time.gd`, `finds/`. Shader globals: `gg_night`, `gg_lamps`.

## Checked and still open

- `tests/evening.gd` (58) and `tests/finds.gd` (94). The browser build opens a new and a saved garden without an error (Chromium, software drawing).
- **Not measured on a tablet.** No new real-time lights. New draws are the cloths (one each while they lie), four stones and lanterns that join the merged scenery, and two or three finds in view. The tablet-guardian's before and after is the measure.
- Nobody has listened to the two new sounds (`ribbit`, `hoot`).

For Astra: the night's blue and the lamps' warmth (`world.gd` and `window_light.gd`), the cloth colours, and whether the owl, hedgehog and frogs should get painted looks.
