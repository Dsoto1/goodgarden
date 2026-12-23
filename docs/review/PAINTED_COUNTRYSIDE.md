# Through the bellflowers

These are in-game captures from Godot 4.3. The earlier build is `5a0a239`. Fern is a test character.

## The village overlook

The player can already visit Bellhaven later in the story. The challenge was to hint at the place while the road is still closed. The towers used to sit beyond an empty stretch of grass, with the bunting right across the view.

![Earlier view from the village](countryside/past_watch.jpg)

Now the trees frame a glimpse of the towers, the road name starts beyond the hedge and a bank of wildflowers marks the end of the walk. The child can still sit at the overlook or tap the ground behind them to return to the square.

![A flowering hedge frames the distant spires](countryside/release_gate.jpg)
![Last light through the trees](countryside/release_dusk.jpg)

The existing unlock rolls the mist in. Two banks of flowers slide out under the trees, and the road paints itself toward the houses. Less motion goes straight to the open view. The road sign, travellers, land on the map and the road itself still follow the same progression.

![The open road through the same trees](countryside/release_open.jpg)
![Walking toward the watchtower, with drifts of flowers on the verges](countryside/release_trail.jpg)

On the walk out of the village, one tap toward the trees could send the child nearly three metres back into the square first. The collision check was catching the slope of the road. It now checks for a clear crossing just above the ground, with the same walls, gates and people in the way. The route tests follow the child in both directions and check for a detour on the way to the first bend.

## At home

Look across the eight planters to the cottage door. Both views use Low. The name and picture are now on a small wooden plaque on the outer post. The matching trim, picture choices and existing garden facts stay with the child.

![Earlier layout and large board](countryside/baselow_front.jpg)
![Garden after moving the coop, workbench and sign](countryside/checklow_front.jpg)
![The hens have their own space and a tiled coop with a little ladder](countryside/checklow_hens.jpg)
![The sign-making bench on the cottage side of the path](countryside/checklow_bench.jpg)

## Across the valley

The hillside, trees and grass use the existing brush texture. The two drifts of meadow flowers share meshes across regions. Taller bunches are still pickable and keep their original save keys.

![Across the river toward the woods](countryside/finallow_river.jpg)
![Daylight in the fields](countryside/finallow_fields.jpg)
![Last light on the same hillside](countryside/finallow_lastlight.jpg)

## Rendering checks

One frame per view with Less motion, 1008 × 626, Godot Compatibility on Mesa software rendering. Counts include whatever is visible in that frame, including the HUD. The lookout framing changed deliberately. These samples show the rendering work in each scene. They cannot predict frame time on a physical tablet.

| View | Tier | Draw calls before → after | Primitives before → after |
| --- | --- | ---: | ---: |
| Garden | Low | 636 → 628 | 580,993 → 577,665 |
| Hen house | Low | 671 → 667 | 593,410 → 584,762 |
| River | Low | 587 → 573 | 537,803 → 531,451 |
| Fields | Low | 413 → 405 | 443,008 → 445,414 |
| Overlook, closed | Medium | 198 → 180 | 315,801 → 287,884 |
| At the hedge | Medium | 141 → 141 | 232,181 → 237,917 |
| Overlook, open | Medium | 253 → 236 | 375,685 → 350,468 |
| Inside the new wood | Medium | 140 → 144 | 209,572 → 217,436 |

Two instanced meshes draw the trees on the northern road. Only the front pair have hanging flower clusters. The trees in the distance use fewer than half as many triangles per tree. The short trail of blue and gold flowers uses one draw call when open. The new trees and drifts skip dynamic shadow casting. The shader adds a filtered texture sample on the canopies and a painted patch of shade under the grove.

### Playtest and integration notes

- Test a first morning and a later garden on the same device. Walk from the mailbox to the grain bin, around the nest and across to the bench. From the garden, try each bed and the smaller plaque. Try both a long nickname and the picture-only target.
- At the hedge, tap back toward the village at both ends and in the middle. Repeat on the day the road opens and after loading a garden where the road is already open. Look for hitches as the mist rolls in and after it clears.
- When integrating `claude/nifty-brown-a73kyb` at `da9d498`, take care with the hen sign. Keep one hen sign and place it beside the new ladder, clear of egg collection and the feed tub. Keep the coop, chick and grain positions relative to `HomeSurprises.COOP`. Review the changes to the valley trees and the particle positions in `valley_air.gd` together.
