# The Good Garden · Orchard art studies

[Meadow](meadow.webp) · [Numbers](branch.webp) · [Sharing](sharing.webp) · [Keepsakes](keepsakes.webp)

Open index.html locally beside the four WebPs. The four tabs always work. Selected areas link the illustrations for review. The paintings contain sample controls, lesson names and links. This is a storyboard, with no game logic, assessment or save access.

## A child's first visit

1. Look for the bluebird. Let the whole tree, sign and prop open the same subject. Show three nearby trees at once. Keep an obvious way to visit other subjects without requiring pinch gestures.
2. Bring the branch close. Five large pictures fit in a single view. The bird indicates a suggestion. Use the child's actual record to add buds, blossoms and fruit. Offer any available lesson without a lock. Keep the selected picture and its label together.
3. Open a book when two activities share a theme. Bread and Mark 6:30–44 illustrate the idea. Confirm the real catalog pairing before wiring it. The existing seed and sea links are good starting points. Preserve the child's place on return.
4. Let a child display one favorite unit keepsake. Give the apple rosette for a finished math unit. The other studies represent reading, nature, music, making and Bible reading. The bookmark remembers time spent reading. Never score faith.

## Implementation notes for the lead

These are composition references. Separate scenery, labels and interactive controls for shipping. Keep text live, respect larger type and use a minimum 48 logical pixel touch area. At 4:3 extend the scenery or fit with margins. In portrait stack the two book pages with visible navigation. Avoid stretching, edge cropping or hidden scrolling.

Only the keepsake sheet is a transparent art resource. Its six objects have uneven margins. Use individual atlas rectangles in the 1536 × 1024 source, in pixels (x, y, width, height).

| Item | Rectangle |
|---|---|
| Apple | 0, 0, 512, 492 |
| Book | 512, 0, 512, 462 |
| Oak | 1024, 0, 512, 480 |
| Bird | 0, 492, 512, 532 |
| Tools | 512, 462, 512, 562 |
| Bookmark | 1024, 480, 512, 544 |

Keep this review folder outside the shipping asset set. If adopted, import a scaled atlas on demand and verify touch, legibility, alpha edges, reduced motion, and first open on a physical tablet. The preview does not establish Godot or Safari performance.
