# What can I do in here?

Start at the Wool Cottage. Tap the painted lamb or the yarn. Touch each patch once and tap again to change a colour. When all six are filled, choose **All done**. The design stays on the worktable and on the picture. Tapping the lamb opens that page in the scrapbook.

| Wool Cottage | A child's scarf | Back in the cottage |
| --- | --- | --- |
| ![Yarn, basket and a lamb painting](playrooms/wool.webp) | ![Six patches to colour](playrooms/scarf.webp) | ![The six colours sewn along the table](playrooms/return.webp) |

A quiet hand shows where to start after a short wait. It gets out of the way on the first touch. With reduced motion the hand stays still.

## A change of scenery

Look through the red gates at the farm. The coast has a view across the water, a sailboat underfoot and baskets of rolls for supper. The florist looks out through hollyhocks. Other buildings share these materials and motifs.

| Red Barn | Sailors’ Inn | Florist |
| --- | --- | --- |
| ![Hay and a painted lamb](playrooms/barn.webp) | ![Boats at the harbour](playrooms/sailors.webp) | ![Flowering cottage garden](playrooms/florist.webp) |

## Eight ways to play

| Inside | What to try |
| --- | --- |
| Hen House | Look for three heads peeking out of the hay. In the farm hen house, look for eggs instead. |
| Honey House | Pack the three picnic things pictured under the painting. |
| Clockmaker’s | Turn over the tiles to find pairs. A mismatch stays up for a look and the next touch still counts. |
| River Cottage | Tap or slide along the lights to sail the little boat home. |
| Windmill, Watermill and Harvest Mill | Turn the wheel or tap it four times. Look for the flour at the bakery tomorrow. |
| Blue Music Room | Ring the bell with the matching picture. The child can take as long as they like. |
| Wool Cottage and Quilt Maker’s | Choose a colour for every patch. Finish, or keep decorating. |
| Abbey Church and Cathedral | Choose someone to pray for. The picture remembers the visit. The game keeps the choice private. |

| Hen House | Find the chicks | River Cottage |
| --- | --- | --- |
| ![Painted chicks behind a nest](playrooms/hen-house.webp) | ![Chicks peeking over the straw](playrooms/peek.webp) | ![A boat follows lights across the water](playrooms/river.webp) |

## Finding a memory again

**Backpack → Scrapbook** opens the pictures. A new book offers four pictures to start with. One page opens directly. A bigger book shows the newest six first. Touch a picture, then **My favorite** to put it on the pause page. Tap the picture on Pause to return. **My daily journal** still has the letters, earlier days and discoveries.

| First picture | Pick a memory | A favourite |
| --- | --- | --- |
| ![An empty garden offers four pictures](playrooms/first.webp) | ![The newest pictures appear first](playrooms/gallery.webp) | ![A heart on the child's saved design](playrooms/heart.webp) |

## What is saved

The 52 visit rooms and six optional activities in job rooms use the permanent numbers in `scripts/ui/visit_pages.gd`. A replay updates the same journal entry. Keeping entries in order protects older favourite indexes. Only finished games change the room. Existing partial displays still load. No lesson, score or daily requirement depends on these games.

One shared 1024 × 1024 sheet provides sixteen paintings. The game mounts one activity at a time. A completed strip of patches in a visit room uses one baked surface. The gallery builds at most six choices at once. There is no second 3D scene running in the scrapbook.

## How we checked

Godot 4.3 walked to projected touch targets, opened games, solved shuffled boards through button signals and checked the return route. The suite also covers the first picture, six-picture sheets, replay, changing a scarf, the saved colours and the next morning at the bakery.

The 960 × 720 Chromium captures use simulated touch and disposable saves. We walked to the Wool Cottage table by touch, changed a colour, saved the scarf, opened the picture from the result, pinned it, found it on the first sheet and reloaded the garden. The six colours, one journal entry and favourite survived. In a separate save a continuous circular touch turned the windmill on day 74 and queued flour for day 75.

| During the drag | When the flour is ready |
| --- | --- |
| ![The wheel part of the way round](playrooms/mill-half.webp) | ![A picture for the book and a reason to visit the bakery](playrooms/mill-after.webp) |

The room views, trail, chick hunt and empty book are native game captures. The first picture chooser uses 1.6× text. A physical iPad and a first visit by a child are still important checks. Let the child choose where to go, and see whether they can bring a favourite picture back without being told where it went.
