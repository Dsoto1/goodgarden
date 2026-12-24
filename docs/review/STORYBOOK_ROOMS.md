# A walk around the village interiors

These pictures document the earlier three-pose displays. See [room games and the picture book](PLAYROOMS.md) for the current rooms.

Start at the Wool Cottage. The rug shows a lamb in a red scarf. Look through the curtains for the flock. Tap the knitting needles to find a lamb, then tap again to wrap it up warm. Walk away and come back. The lamb should still have its scarf.

These are captures from the game, with the HUD hidden to make the room details easier to see. Open a picture for the full view.

## Two little stories

| Before this update | On arrival | After two taps |
| --- | --- | --- |
| ![Wool Cottage with the old daisy rug](storybook-rooms/before-5.jpg) | ![Wool and needles on Ruth’s worktable](storybook-rooms/arrival-5.jpg) | ![A lamb wearing the scarf pictured on the rug](storybook-rooms/room-5.jpg) |
| ![The old workshop with a bare cutting board](storybook-rooms/before-8.jpg) | ![An unfinished wooden house on the right bench](storybook-rooms/arrival-8.jpg) | ![A bluebird shelters under the new roof](storybook-rooms/room-8.jpg) |

In Mr. Amos’s workshop the first knock fits a roof. The next brings the bluebird home. See if you can find the little wooden train on the crate. The train is scenery. One main discovery per room keeps the child’s choices clear and leaves the other areas free for letter activities.

## Six more places to explore

| Honey House | Blue Music Room |
| --- | --- |
| ![A bee hovers over jars beside a beeswax comb](storybook-rooms/room-1.jpg) | ![Bells, books and swallows over a blue valley](storybook-rooms/room-2.jpg) |
| Fill one jar for yourself and one for a friend. Look for the hives through the window. | Follow the moving note from the big bell to the little one. Listen for the pitch rising. |

| Quilt Maker’s | Clockmaker’s |
| --- | --- |
| ![A star sewn from little patches](storybook-rooms/room-3.jpg) | ![The cuckoo peeks out above the little clock face](storybook-rooms/room-4.jpg) |
| Match the star on the rug to the pieces of cloth on the frame. | Watch the hand turn, then spy the cuckoo. Can you find three clocks in the room and the view beyond? |

| River Cottage | Bakery |
| --- | --- |
| ![Two sails above a miniature boat and a river beyond](storybook-rooms/room-6.jpg) | ![Warm bread at the brick oven and the mill in the distance](storybook-rooms/room-7.jpg) |
| Hoist the striped sail, then the white sail. The wheel hangs to the left. | Tap the oven by the wooden peels. Follow the bells from rising dough to golden rolls to a tray to share. |

## A reason to return

Pick flowers, give them to a friend and sleep. Check that friend’s window from the square and again from the room. Both sides share the same stems, seasonal colours and little pennants. Gifts stay with their recipient on the day they are given. The next morning the window remembers the last five stems, using the existing journal.

Miriam’s window is at the Honey House, Pip’s at the Blue Music Room, Rosie’s at the Quilt Maker’s, Tom’s at the Clockmaker’s and Ruth’s at the Wool Cottage. Other friends and travellers share the River Cottage. Tobias and Amos have their shop windows. See [Kindness blossoms](KINDNESS_BLOSSOMS.md) for the gift route.

## Touch and rendering checks

- Use the tabletop or the raised model from the arrival point. The child walks up and the discovery changes. The third tap returns to the beginning. Leave via the green arrow. A later visit restores the last pose from the same garden. No new tasks or save fields.
- Tested all three stages and the exit at all eight locations using projected screen points through the player’s pointer and walking code. Captures include [960 × 720 tablet](storybook-rooms/room-4.jpg), [1280 × 720 landscape](storybook-rooms/bakery-wide.jpg) and [720 × 960 portrait](storybook-rooms/honey-tall.jpg). Portrait brings the centre closer and trims side shelving. Check the discovery and exit remain in view when the HUD is visible on a device.
- Reduced motion skips the settling tilt. The model, sound and caption still change. The shops retain their original job and seating areas. The six cottages are still built one at a time.
- The two original AI-generated illustration sheets each contain eight square tiles. The 1024 × 512 WebP imports use mipmaps. A window is a picture of a scene, so a moon or morning sun in the painting stays there through the day. The flowers on the sill do change. The two pictures use the existing solid shader. There is no extra camera, real-time reflection, new light, or continuous animation loop.
- The first time a child sees a pose, its parts are combined into one mesh. Each active toy caches at most three. The cottage cache goes away when its room is replaced. Static shop carvings are grouped together so they stay in one batch across outdoor region boundaries.

### What changed on the renderer

The same arrival frame in each room, before and after, from commit `8dc84ad` as the baseline. Godot 4.3 Compatibility renderer, software OpenGL, 960 × 720, low scenery, reduced motion, day six, HUD hidden. These counts include the child and other visible objects. They describe one view per room. Physical tablet frame times, memory pressure and input latency still need device testing.

| Room | Draw calls before | Draw calls now | Primitives before | Primitives now |
| --- | ---: | ---: | ---: | ---: |
| Honey House | 41 | 37 | 32,622 | 30,508 |
| Blue Music Room | 54 | 32 | 32,590 | 30,772 |
| Quilt Maker’s | 73 | 35 | 34,008 | 30,946 |
| Clockmaker’s | 77 | 35 | 34,918 | 31,124 |
| Wool Cottage | 46 | 35 | 35,160 | 31,230 |
| River Cottage | 66 | 32 | 32,144 | 28,708 |
| Bakery | 49 | 47 | 46,502 | 46,836 |
| Workshop | 48 | 50 | 39,280 | 39,002 |

### Where to go next

1. **[From seed to supper](SEED_TO_SUPPER.md)** now covers the potting shed, both hen houses and all three mills.
2. **From the hills to the harbour.** Give the farms, shepherd’s hut and waterside buildings their own working details. Let the child recognise a lamb they helped or a boat they rigged. Keep the chapel and monastery quieter.
3. **Bellhaven and the farther roads.** Make regional workshops and homes remember the child’s work. Use one discovery and one clear route out per room. Review each group on a tablet before extending the pattern to the next group.

The next two groups are proposals. Twelve of the 52 numbered visits now have individually illustrated interiors, alongside the bakery and workshop.
