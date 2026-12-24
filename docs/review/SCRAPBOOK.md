# My scrapbook

These are the first album screens. See [room games and the picture book](PLAYROOMS.md) for the current controls.

Open **Backpack → Journal**. Touch a postcard to open that moment, or tap **My scrapbook** to start with the picture on the left. **Pick a picture** opens six at a time. **Pin to pause** keeps a favourite beside the child's portrait. Tap **Unpin** to follow the latest memory again.

![A watercolour bouquet, Miss Miriam’s portrait and her note about a bee](scrapbook/fgift.webp)

The bouquet painting is shared. The pressed flowers on the right show what the child actually carried, in order. An older garden that only kept the count uses the game's original wildflower colours. The handwritten replies are story text supplied by the game.

| Choosing a page | The pinned picture on pause |
| --- | --- |
| ![Six pictures the child can tap](scrapbook/fshelf.webp) | ![A still of the child, today’s weather and a favourite picture](scrapbook/fpause.webp) |

| After the chapel story | After the parade |
| --- | --- |
| ![Jesus Calms the Storm with its link to the reading](scrapbook/fbible.webp) | ![A lamb brings a cart of flowers through the square](scrapbook/fparade.webp) |

Where a story already includes a Scripture excerpt, tap the reference for the existing CSB reading. A family assignment can show the child beside a relative placed in their household. The pictures use today's local appearance. The game stores no snapshots or copies of family records.

## Out in the village

![Rosie's four corner pennants and the clear paths between the beds](scrapbook/dflags.webp)

Harvest something, pet an animal, give a bouquet and lead a parade. Each first event adds a little cloth pennant to an existing post. There's no order to follow. If a garden already contains these entries, the corresponding pennants are there when it opens. For petting, an older save knew only the most recent day. The next pat creates the first dated page of that kind. Further pats still count for the day's jobs.

| Tobias's bakery | Amos's workshop |
| --- | --- |
| ![A scalloped cream edge echoes the striped bakery blind](scrapbook/dbakery.webp) | ![Two pierced diamonds and their brass centres on the woodcarver's roof](scrapbook/dworkshop.webp) |

The explorer's neckerchief and the satchel's blanket and flower change with the weather or season. The child's mirror choices stay intact. Look for the different reactions from the cat, the lamb and the larger animals. Try the trail on a wet morning and along the two sandy shores.

## Tablet checks

The pictures above are Godot 4.3 captures in disposable gardens with example pages and planted beds. The village views use low scenery detail and a camera placed for comparison. The menu views are 1280 × 720, with one 1024 × 768 check below at the largest text setting.

![The More button on a longer note with larger type](scrapbook/hgift.webp)

In a separate local browser run at 960 × 720, simulated Chromium touches selected the parade postcard, pinned it, opened the sheet, turned back a page, selected the lamb and changed the favourite. Both saved indices and the pause portrait were checked. The browser reported no game errors. Both the postcard and the picture stay mounted until Godot has finished handling the release.

| Tapping the lamb | After changing the favourite |
| --- | --- |
| ![A new friend, on the original day](scrapbook/touch-lamb.webp) | ![The lamb on the web pause page](scrapbook/touch-pause.webp) |

- On a physical tablet, tap a postcard and then swipe starting on the same card. The swipe should turn into scrolling without opening a picture. Check **More** with large text and try the arrows on the last partial sheet.
- Pin a favourite and close immediately. Reopen the same garden and pause. Switch gardens and check that the other child's page stays theirs. Open the scrapbook from pause during a job. On closing the book the job should still be paused.
- Try the first opening offline after the whole game loads. Check that turning through a long journal never makes more than six thumbnails at once. Try the same book after resizing and switching to portrait.
- Try **Less motion** before petting a lamb and walking on wet ground. The page should still appear. Neither the jump nor new tracks should play.

## What the tablet draws

The nine new illustrations share one 972 × 972 sheet. The imported texture is 363,126 bytes in the local Godot build and loads on first use. It is outside the startup art list. A portrait uses one frame at 160 × 200 without multisampling. Page decorations redraw on changes. The four pennants share one mesh. The gable trim joins the existing static buildings. Footprints reuse the sixteen snow slots and update only on a stride.

The garden stores one optional number for the favourite, an index into the append-only journal. Preserve entry order when migrating a save. Out-of-range favourites fall back to the latest page. See [the automated checks](../../tests/scrapbook.gd).
