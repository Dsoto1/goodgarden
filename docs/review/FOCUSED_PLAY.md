# A picture book, a parade and Christmas in the village

Review for the lead, 28 December. Game code `14b7766` on `codex/one-at-a-time` from `f5cd93d`. These are Godot game captures. The first pictures use a sample journal. The parade memory farther down comes from doing the parade in a disposable garden.

## Open the scrapbook

Open **My scrapbook** to choose a group. Tap a picture of a moment you remember. Each one has a name, even when you did several things on the same day. You can also start with a friend, a story, something you did or something you found. **Back to pictures** brings you to the group and page you left. The right arrow advances to [page two](album/second.jpg). An arrow goes dim at the end of the book. **My daily journal** keeps the days in order. Tapping its large print or one of the little postcards opens that specific entry.

![The open book has five illustrated choices on the left and six named memories on the right.](album/shelf.jpg)

| Making a birdhouse | Jesus calms the storm |
|---|---|
| ![Birdhouse, tools and the child's journal entry](album/birdhouse.jpg) | ![A wide illustration of the boat in the storm](album/storm.jpg) |

[Friends and pets in portrait with larger text](album/friends.jpg)

When matching titles appear on one sheet, a second line gives the day. Ordinary parades carry a flag and festival parades have a star.

The book borrows the chapel covers, activity paintings and village scenes. The little hammer stays on the seal. A small pin sits on a rosette at its own size. Wide pictures keep their shape. Some older entries share a general painting. Saved stitching and flower choices still come from the child's work.

At most six pictures are built for a sheet. There are no new art downloads. The pages filter the existing journal by stable references without rewriting it. Parades and gifts belong with friends even when recorded as work. The Learning Orchard trial keeps its own five sections, lesson record and keepsake replay.

## Give a choice time to unfold

The parade could end because the friends followed the child too far from the sun. The check for everyone standing within 5.6 metres of the starting point was still running on the far side of the fountain. It now applies while gathering. Try the star before the heart, tap the sun twice, or pause and let the dog catch up.

| Wait on the far side | Follow the parade |
|---|---|
| ![The parade continues after waiting for the last friend](focused-play/far-side.jpg) | ![Marching out of the square](focused-play/march.jpg) |

- Take a wide turn and Tom will wait. Tap the next picture to come back. Walking farther away or choosing Stop leaves the game with a hint about where to start again.
- During the automatic tour an incidental tap leaves the march running. Stop, deliberate steering and Pause stay available. Returning to the sun completes the festival. [Tom announces the new road in the square](focused-play/home-again.jpg).
- Tap Rosie, stop during the invitation, then tap her again. [Find a friend in portrait](focused-play/found.jpg). A direct tap on Rosie or the sun takes priority over nearby greetings. Friends walk around the fountain to get home.
- An approach remembers the child's chosen target. During the parade, hide-and-seek and skipping stones, other invitations wait. The dog can still march. The guide, pet invitation and evening prompt yield while the child plays. Leaving or finishing restores ordinary exploration. This state lasts only for the current game.

### From playing to remembering

Open the backpack after finding the last friend. Choose **Scrapbook**, then **Friends & pets**. Both completed parades and the game with Rosie are here. The entry for the festival includes the road the child opened and the animal friends who marched. The portrait run left the festival early and only the two games it finished appear there.

| Games just played | The child's festival page |
|---|---|
| ![Hide-and-seek, the short parade and the festival have separate places](focused-play/my-games.jpg) | ![The festival memory includes the road to the Wilderness](focused-play/my-parade.jpg) |

## Hang the greenery on the wood

Miriam's fence and potting shed had moved. Their Christmas decorations still used the old positions. The gate, fence and shed now share placement values with the garden. The garland ends at the pickets, the coils wrap the gate posts, the lights follow the roof and the wreath sits on the green door.

| Earlier fence | Fence today |
|---|---|
| ![Garland floating in front of the old fence line](christmas-ties/before.jpg) | ![Garland attached to the pickets](christmas-ties/fence.jpg) |
| **Potting shed** | **Garden gate** |
| ![Wreath and lights on the shed](christmas-ties/shed.jpg) | ![Lit greenery winding around the posts](christmas-ties/gate.jpg) |

Also checked the cottage, [pet pen](christmas-ties/pen.jpg), bridge, chapel, market, [bakery](christmas-ties/bakery.jpg), monastery and [Bellhaven wall](christmas-ties/wall.jpg) and gatehouse. Arched and flat doorways have different depths. The existing Christmas batches carry the adjusted trim. There is no new material, shader or per-frame decoration logic.

## Tested on 28 December

Godot 4.3 ran 9,955 checks plus the guard, 9,956 in total, with zero failures and no script errors. The headless dummy renderer still emits its mesh diagnostics. Content validation found zero problems in 225 activities, 253 days and 10 dialogues. The three book walks and three play walks passed. The Christmas captures were inspected visually.

## Reproduce the checks

Use Godot 4.3 on an imported project with a display. Give each walk a fresh data directory. For example, in Bash on Linux run

```bash
walk() {
    local scene="$1" size="$2" dest
    shift 2
    dest=$(mktemp -d)
    echo "$dest"
    XDG_DATA_HOME="$dest" godot --path . --fixed-fps 30 --resolution "$size" --audio-driver Dummy \
        "res://tools/$scene.tscn" -- --out="$dest/shots" "$@"
}
walk scrapbook_walk 1280x720
walk scrapbook_walk 1024x768 --large
walk scrapbook_walk 768x1024 --large --still
walk focus_walk 1024x768 --finish
walk focus_walk 768x1024 --still
walk focus_walk 1280x720 --still --finish
walk trim_walk 1024x768
```

- The book walk uses eight entries across two days. It taps through a full and a partial sheet, opens a picture, changes groups, returns to the group and checks the daily journal. It then opens the first postcard and the large print, returns through My scrapbook, and adds a ninth entry to check [two of the same event on different days](album/return.jpg). Large text is 140%.
- The square walk uses the game and simulated screen touches. On day 19 it tests all eight pictures, the dog, the far-side wait, a stray ground tap and either finishing the tour for the road and memory or leaving without a reward. It then tests the short parade and two invitations from Rosie. For the search it places the child beside each hiding spot and taps the on-screen action. It does not navigate every route to the hiding places. Finally it opens the backpack, filters the actual game's scrapbook and opens the parade that just finished.
- The trim walk uses Christmas mode, low scenery and a mix of normal and angled views for visual inspection.
- All runs used Linux and Mesa software rendering. The fixed step tests behavior and layout. A physical tablet, browser touch and frame pacing remain to be checked on the combined build.

### Integration

The main shared edits are in Interaction, player, HUD, the village and garden regions, the journal panel and scrapbook sections, and the test runner. Keep both the ordinary and trial scrapbook layouts when combining changes. No save migration is required. The review screenshots stay out of the game import with `.gdignore`. The branch raises the minimum by 27 checks. Keep the 14 for play, 3 for the Christmas trim and 10 for the scrapbook when combining the count with other work.

## The lead's review

![The parade in the browser build, the friends group with its new page, and Miriam's fence at Christmas before and after](focused-play/lead-together.jpg)

*Above: Chromium, by touch. Below: the fence in the game that was live before, and now.*

28 December. Merged as `854d59f`, the same game code as this branch. **Nothing was changed.**

- **The suite:** 9,955 checks and the count guard, no failures, here and on GitHub. Content validation found nothing.
- **The code:** a game that ends, is left, or goes away with its scene always gives the world back. Nothing about play is saved, and no garden needs converting.
- **The seven walks** above passed again, and so did the market's shopping, labels and helping (also at Christmas), the lanes, all twelve doors and the winter view. The path survey is as before: 538 stops, 274 targets, no mismatch.
- **By touch in Chromium,** in a throwaway garden: the sun, Stop, the whole small parade with the picture button, Backpack, Scrapbook, Friends & pets, and the page of the parade just led. No errors.
- **Both scrapbook layouts** were looked at. The trial garden keeps its own five sections.
- **Drawing work at Christmas against the game that was live before (`918d35c`),** thirteen views, 1024 × 768, Light scenery: the same number of draws in every view, and the same or up to 0.7% fewer primitives.
- **The Web build** opened a new and a saved garden with sound and kept both after a reload. The download grows by 13 KB.
- **Still open:** a real iPad and Safari. Everything here is simulated.
