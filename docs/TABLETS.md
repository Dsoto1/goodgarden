# Playing on a tablet

Three ways to get The Good Garden onto a tablet for playtesting. All of them
play the same game as the desktop builds; touch works everywhere (tap to walk
and use, drag pieces, hold a button to hear it).

## Pencil and touch (`2fa1a12`)

[Pictures, automated checks and an iPad retest](review/TABLET_PLAY.md). A completed glass stays at the line. A correctly matched or sorted piece stays where the child put it. Try switching apps during a pour, then immediately using the jug again. On iPad, compare the [two screen options](#on-an-ipad-from-toshiroplaycom).

## A breeze in the valley (`ee6cc1b`)

[Motion checks and rendering costs](review/STORYBOOK_BREEZE.md) repeat the ten lighting views. Try a still moment by the river under a tree, the short grass by the child's garden and the farm entrance. On Light, moving patches of sunlight and the traveling glimmer across the grass switch off. With Less Motion, the new movement stops at every quality setting. Check for a visible hitch when leaving a room, then repeat the walk below on the same device.

## Light in the valley (`3ac271f`)

[Matched views and measurements](review/STORYBOOK_LIGHT.md) cover Balanced at the garden, the cottage, the square, the chapel and the farm. The same study can force the shadow map off. It records the work submitted to the renderer and software frame times.

For the next physical check, use the same tablet and Safari version for both builds. Use a disposable garden and keep the screen orientation, Auto setting and weather the same. After one warm-up walk, time three trips from the cottage past the planted beds and through the square, then into the chapel and out to the farm. Record median and slowest 5% frame times, detail changes and any visible hitch at a doorway. Check the child’s face in passing shade, the path around the stalls, and the Home arrow at the farm.

## The scrapbook and the pause menu

Tap **Backpack → Scrapbook**. Choose a picture. If the book is empty, pick a picture to start it. With one memory the page opens directly. Pause shows the newest picture. Tap it there to open the same page. **My daily journal** goes to the original letters and activities.

Try tapping the picture above the yarn at the Wool Cottage. Touch all six patches. Touch any patch again to change its colour. Choose **All done**, then tap the lamb. Check its colours on the page and on the front of the worktable. Try leaving another design unfinished and returning to this one. [See the rooms and the touch checks](review/PLAYROOMS.md).

## Activity pictures and labels

[Tablet views of the activity tables](review/ACTIVITY_ART.md) show the new drop targets. Try the paper tag as well as the bin. The eight new textures load on demand and share a cap of 3.5 million imported pixels in the regression test. Check the first opening of a board separately from a return visit.

## The Learning Orchard and the parents' summary (2026-12-26, `9e16b7c`)

**All of this is simulated**, as below: Chromium without a graphics card, day 97, 900 things in the plan, one run. Longest frame, from the tap until the page is still. **Nobody has measured an iPad or Safari.**

| | The first time | Again |
|---|---|---|
| Open the orchard, with Astra's painting (preview only) | 133 ms (the first prototype: 155 to 238) | 116 ms (65 to 101, with one tree instead of the painting) |
| The bough of numbers; the next five; the book of sharing | 100, 28, 18 ms | 67, 16, 11 ms |
| All the trees | 83 ms | 30 ms |
| Into a subject's trees; out again (eleven subjects) | 10 to 30 ms; 25 to 47 ms | 10 to 52 ms; 28 to 56 ms |
| Moving about; zooming; standing still among the trees | 18, 10, 16 ms | |
| Parents' **Progress** summary | 111 ms | 133 ms |
| All of math; Bible stories; one skill | 128, 70, 133 ms | 79, 56, 64 ms |
| Library; a word typed into it; week; units | 96, 63, 51, 59 ms | 44, 62, 33, 28 ms |
| The Academy itself | 150 ms | 123 ms |

**What a child does all day** (no change to its code in this round):

- **Loading:** from the button to a saved garden 13.8 s on this slow machine. The download is 1.6 MB larger, about 4 in 100, for the four paintings.
- **Touch:** taken in after 3 to 4 ms (8 at most). The child sets off 3 to 4 steps of the world later, 60 of which make a second.
- **Walking:** three long walks, 21 to 32 ms, no frame over 33.
- **The square at sunset:** 21 to 27 ms, from the first stall to nightfall, no frame over 33.
- **Piano:** the first key 91 ms, sliding over the keys 31, the meadow's keys 22.
- **Backpack, journal, scrapbook, calendar, map, pets, library, pause, settings:** 10 to 61 ms. The looking glass 97 to 156.

**Memory after going round again and again** (`--only=memory`, without a browser): the orchard with five of its trees, seven pages of the Academy, every part of the valley, the backpack's pages and a new morning leave nothing behind. Eight rooms keep 0.04 MB a visit, three boards 0.01.

What changed for speed: the painted pages keep their pictures and fit their words with one measurement instead of up to forty. The next painting is read while a child looks at the first. The learning tree reads the orchard's scripts one at a time while the child stands still.

## The one-place Parent Academy (2026-12-26, against `486fa09`)

**All of this is simulated**, in the same way as the next section: Chromium without a graphics card, day 97, 900 things in the plan. Longest frame.

| | Live `486fa09` | Now |
|---|---|---|
| From the gate to the Academy, the first time | two pages: **This week** 57 to 89 ms, then the Academy 94 to 129 ms | one page: 134 to 151 ms |
| again | 77 to 108 ms | 86 to 92 ms |
| While the button is held for three seconds | reading ahead came later, on **This week** | 70 to 84 ms at most, 12 frames over 33 ms |
| Library; a word typed into it | 47 to 94 ms | 50 to 133 ms; 64 to 79 ms |
| Schedule, units, completed work, settings | 21 to 91 ms | 22 to 87 ms |
| All of math; one skill | 63 to 100 ms; 47 to 104 ms | 81 to 152 ms; 58 to 107 ms |

The Overview now holds what two pages held, so its one first frame is longer and there is one page less to wait for. Everything the child uses measured as before. `tools/guardian_probe` waits the three seconds of the hold, as a grown-up does.

## First pages and the learning pages (2026-12-26, against `5aedfe7`)

**All of this is simulated.** Chromium on a computer without a graphics card, with the drawing itself left out, so it counts the game's own work. Nobody has measured an iPad, an Android tablet or Safari yet. The garden is on day 97 with 900 things in the plan. Longest frame; four runs of this version and two of the live one, unless it says otherwise.

| | Live `5aedfe7` | Now |
|---|---|---|
| "Begin a new garden": the tap (one run each) | 367 ms | 51 ms |
| and the longest frame while the looking glass comes | 260 ms | 135 ms |
| Pause, the first time (one run each) | 98 ms | 40 ms |
| Parent Academy, the first time | 307 to 343 ms | 94 to 129 ms |
| Parent Academy, again | 306 to 323 ms | 77 to 108 ms |
| Records | 56 to 75 ms | 43 to 46 ms |
| Library; a word typed into it | 48 to 70 ms | 47 to 94 ms, no better: it holds more now |
| Week, units, choices | 18 to 77 ms | 21 to 91 ms, no better |
| **This week**, with the Academy's button | 72 to 77 ms | 57 to 89 ms, no better |
| All of math; one skill with its evidence | weren't there | 63 to 100 ms; 47 to 104 ms |
| Looking glass in the garden | 107 to 144 ms | 100 to 153 ms, no better |
| Backpack, journal, scrapbook, calendar, map, pets, settings | 12 to 54 ms | 12 to 75 ms, no better |
| The Learning Orchard (a prototype no child can open): first, again | wasn't there | 155 to 238 ms; 65 to 101 ms |
| standing in it; moving about in it | | 13 to 18 ms; 10 to 21 ms |

**A finger, walking, Christmas** (one to three runs, no change to their code in this round):

- The game takes in a touch in 4 to 5 ms (9 at most), in the cottage, in the garden and on the square. The child has moved a centimetre after 3 to 4 steps of the world, 60 of which make a second. The live version does the same.
- Three long walks: longest frame 33 to 47 ms, one or two over 33.
- Christmas Mode on: longest frame 50 to 72 ms, spread over 9 to 18 frames. Off: 59 to 79 ms. Standing in the snowy garden 29 to 34 ms, on the square 22 to 24.

**Sound.** No change either. The browser's real output was recorded: the meadow at the first touch, sound coming back after another page was in front, after a stopped clock and after an interruption, a walk over the keys, the backpack's keys, drum and cat were all heard. How long a real speaker takes can't be measured this way.

**What was done**

- `HeadStart` gets the looking glass ready while the title is up: its two pictures, the new child's figure, and one small picture of the child out of sight, for the shader programs of the glass's own light. Without a garden on the device this comes first, otherwise last. The first Pause shows the same small picture, so it gains as well.
- `academy_ahead.gd` reads the Academy in pieces while **This week** stands open (since then: while the gate is in sight). Its longest piece takes 70 to 82 ms, while a parent is reading. A tap in the middle only waits for what is left.
- The map's index is made once and only when a page asks for it. A child's evidence is worked out for the child being looked at, once, instead of for the whole family at each opening. Catalog, index and scripts take about 5 MB, and all but the scripts go when the grown-ups' page closes.
- The orchard and the looking glass lay themselves out over several frames: what is in sight first.

**What only a tablet can say:** whether the looking glass comes quickly on a first visit, when a new child taps before the title has had its few seconds; the Academy's search with the keyboard on the screen; whether 100 ms before a grown-up's page is felt at all; heat after half an hour.

**Next:** the looking glass in the garden (its two pictures take 35 to 50 ms to read, the large book the rest), then the library's first page.

Repeat: `python3 tools/check_web_pace.py build/web -- --only=pages,taps,learning`, or without a browser `godot --headless --path . res://tools/guardian_probe.tscn -- --only=learning`.

## The levels, the learning map and the Parent Academy (2026-12-25, against the live `417b654`)

Measured on a computer without a graphics card, so the numbers only compare the two versions. **No tablet has run this yet.** `tools/guardian_probe.tscn`, day 97, medium scenery, four runs each, the middle value.

| | Live | Now |
|---|---|---|
| Scripts per picture, in the garden | 0.81 ms | 0.81 ms |
| Scripts per picture, evening in the square | 0.82 ms | 0.84 ms |
| From the button to a saved garden | 3.7 s | 3.2 s |
| Building a new garden | 3.7 s | 3.5 s |
| Going into rooms 14 and 42 | 53 and 31 ms | 14 and 15 ms |
| A morning with rain | 25 ms | 31 ms |
| Memory of the game's own data | 618 MB | 611 MB |
| Draw calls, garden with 8 beds | 770 | 789 |
| Draw calls, busy square | 695 | 704 |

- **First opening of a new board:** 26 to 42 ms, like the old boards (18 to 42). The second time takes about 1 ms.
- **Growth:** eight rooms, five boards, the backpack and a new morning leave nothing behind.
- **Learning map and Academy:** nothing of them is read before a grown-up opens the Academy.
- **Layout:** every board at all three levels, at 1280 × 720 and 1024 × 768, over 8,600 screens: every button is large enough and inside its board, no loose piece lies off the table or on top of another, no dialogue reaches past the screen. `tools/tablet_layout.tscn -- --level=younger|older|oldest`, one level at a time, with the two flags in the script's head.
- **A family's gardens:** two gardens and a backup were made by the live version and opened by this one: 27 checks for old facts, levels, siblings, closing right after a job, a new morning, and restoring an old and a new backup. All passed.

**With the villagers' stories and the skipping stones** (`c292c2d`, later the same day): scripts per picture 0.81 ms in the garden and 0.85 ms in the evening square, a saved garden in 3.4 s, memory 618 MB. Draw calls 792 in the garden with 8 beds and 719 in the busy square, with 3 to 4% more triangles than live. A save takes 1.8 ms and nothing grows over repeated visits. On a nearly full disk two of the four runs waited up to 345 ms for a save, so those two are left out.

**To try on an iPad:** open a letter for "Reaching" and lay the number tiles; drag the saw and the clock's long hand; open the Academy, search, and plan a lesson for a child whose garden is closed.
## A whole day's play, measured (2026-12-25, against `417b654`)

**Simulated.** Chromium on a Linux computer without a graphics chip, 1180 × 820, Balanced, day 97 of a grown garden with all eight beds planted. The drawing calls are counted and left out, so the milliseconds are the game's own work. They say nothing about how fast a tablet draws. No iPad and no Safari was measured.

| Longest frame, or what is drawn | Before | After |
|---|---|---|
| Into the Grain Store (14), first / second visit | 122 / 116 ms | 41 / 35 ms |
| Into room 42, first / second visit | 68 / 69 ms | 39 / 52 ms |
| Into room 9, second visit | 70 ms | 27 ms |
| Pause, first / later | 140 / 72 ms | 83 / 33 ms |
| Mirror, opening | 178 to 227 ms | 109 to 137 ms |
| Mirror, while open | 1,286 draws, 414,000 triangles | 976 draws, 96,000 |
| Map, while open | 379 draws, 327,000 triangles, 8.2 ms | 69 draws, 4,000, 5.5 ms |
| Christmas Mode switched on | ten or more frames of about 72 ms, one of 205 | four over 33 ms, one of 188 |
| Christmas Mode switched off | 139 ms | 48 ms |
| One remembered fact, days 12 and 35 (native) | 121 and 148 new nodes, 3.0 ms | none, 1.7 ms |

What was already good and was left alone: walking (median 9 to 11 ms, no program built on the way), rain, snow, evening, the busy square, the backpack, the piano (a touch is answered within 0.1 ms), saving (2 to 3 ms) and memory (at most 0.04 MB more for each round through eight rooms, nothing for boards, pages and mornings). About 130 of 27,000 nodes work in a frame.

What did it:
- People who share a look share finished clothes (`CharacterModel`), and the child's portrait wears the child's own.
- The two picture sheets of the rooms stay in memory between visits (about 7 MB).
- The mirror and the map rest the garden's picture behind them.
- `Region.due()` leaves the orchard, oak seedlings, stepping stones and bean row standing until something about *them* changes. **Use it for whatever is built from facts.**

**With the evening, the kept patterns and the first two wonders** (`e862856`): the garden, the square and the walks take as long a frame as before, with 2 to 9% more draws. Sunset, neighbours walking home, roosting birds and nightfall stay under 33 ms a frame. The ladybug and the fish sleep before and after play. The eight kept patterns change no tap in 25,200. The fish took 18 of 831 taps near the fountain that would have meant the long table, the bench or the cat behind it.

Again: `python3 tools/check_web_pace.py <export> -- --only=walk,dusk,wonders` on an export that keeps `tools/`, or natively `godot --headless --fixed-fps 60 --path . res://tools/guardian_probe.tscn -- --only=rooms`. Scenarios are listed at the top of `guardian_probe.gd`.

**Next, in this order:**
1. Play the same route on a real iPad: garden, square, Grain Store, Christmas Mode, sunset. The 700 to 970 draws outdoors are the likeliest limit there, and only a tablet can say.
2. The wait from the button to the garden: 7 s after the title has had its time, up to 12 s for a child who taps at once.

### First openings and the Christmas switch (against `1e77e13`)

**Simulated**, as above. Longest frame in the browser, three runs of each version.

| The first time | Before | After |
|---|---|---|
| Christmas Mode switched on | 148 to 210 ms | 48 to 62 ms |
| Christmas Mode switched off | 43 to 56 ms | 49 to 60 ms, no better |
| Journal | 98 to 152 ms | 43 to 83 ms (32 to 54 ms from then on, in both) |
| First board of the day | 44 to 73 ms | 25 to 44 ms |
| A Bible story opens | 77 to 109 ms | 41 to 56 ms |
| Pieces: a Bible story | 37 to 48 ms | 35 to 38 ms |
| Pieces: picture cards in order | 76 to 105 ms | 23 to 46 ms |
| Pieces: following directions | 57 to 83 ms | 13 to 31 ms |
| Pieces: the magnifying glass | 50 to 70 ms | 14 to 20 ms |
| Pieces: words, sorting, counting | 38 to 51 ms | 11 to 17 ms |

- `Storybook.EVERYDAY` has four more sheets (9 MB), read while the title or the loading picture is up, and `JournalPanel.read_ahead()` reads the pictures the journal opens on.
- `paintings_ahead.gd` unpacks the sheets of the boards (15 MB) one at a time during the opening words of the first board. Its longest frame there is 36 to 39 ms, while nothing moves. It stops as soon as there are pieces to pick up. All of these sheets stayed in memory after their first use before too, so a day with many boards ends with as much as it did. **A new sheet for boards goes into its `SHEETS`.**
- `ChristmasTown` hangs everything up as a row of jobs, about 5 ms of work in each frame, the nearest place first, and then changes everybody's clothes the same way. A garden that is being opened still has it all at once. A test that switches Christmas on waits for `world.christmas.is_done()`.
- The magnifying glass is tried out at the title (`Rehearsal`), so its five programs are built there.

A child who taps past the opening words within about a second still waits for the sheets that are left, as before. Open then: Pause (58 to 87 ms) and the mirror (109 to 169 ms). [What became of them](#first-pages-and-the-learning-pages-2026-12-26-against-5aedfe7).

## Smooth edges (2026-12-25, against `3f61410`)

The owner sent a close-up of the market stall with steps along every stripe. In a browser "Automatic" starts at Balanced, and Balanced drew the 3D picture without any edge smoothing at 31% of the pixels of a MacBook Air's screen or 38% of an iPad mini's, and enlarged it. A device that had once stepped down drew 15 to 27%. Only the letters and buttons have the screen's full sharpness.

![The stall and the bakery, before and now](review/smooth-edges/close-up.jpg)

| Step | Most pixels | Smoothing before | Now |
|---|---|---|---|
| finer (new) | 2.4 million | | 2 samples |
| normal | 1.28 million | none | 4 samples |
| slow | 0.9 million | none | 4 samples |
| slower, no moving shadows | 0.62 million | none | 2 samples |
| last (new) | 0.62 million | | none, exactly as before |

- The steps look right in Chromium at iPad mini size, and in WebKitGTK (Safari's engine, not Safari) at 1024 × 730. Left alone on this slow computer, Automatic went down to the last one within 30 seconds.
- **Not measured: the cost on a real tablet.** Software drawing says nothing about it. By calculation the smoothed picture takes about 40 MB of graphics memory instead of 10. Some older iPads have been [slow with it in Safari 15](https://bugs.webkit.org/show_bug.cgi?id=235515).
- **To try on the family's iPad:** walk about in the garden and the market for a minute. Look at the stripes and the white roof trim, and whether walking stays as smooth as before. After about ten seconds outdoors a fast device goes on to the finer picture. If it stutters for longer than a few seconds, **Settings → Scenery → Light** draws without smoothing.

## Sound, small fingers and first openings (2026-12-24, against `be4af82`)

Everything here is a **simulation** on a Linux computer without a graphics chip: Chromium for the pictures, WebKitGTK (the engine Safari is built on, but not Safari) for the sound, a scripted finger for the touches. Compare the two columns with each other, not with a tablet.

**Sound coming back.** `python3 tools/check_web_audio.py --away build/web` takes the sound away in the four ways an iPad does it, and measures the signal that leaves the browser afterwards.

| What happened | Before | After |
|---|---|---|
| Says "running", but its clock stands still (after sleep) | silent for good, ten more touches don't help | back by itself in about 3 s |
| Suspended by the browser | silent until the next touch | back without a touch |
| Interrupted (a call, Siri) | back at the first touch | back at the first touch |
| Another page in front | the garden goes on sounding behind it | quiet, and back with the page, without a touch |

The notes that had piled up meanwhile came out all at once, at 2.8 times full level. They are dropped now. In rain at two pictures a second, all the keys a child walks over still sound. From the touch to the start of the sound: 0-1 ms waiting, 1-5 ms in the game, at most 3 ms in the browser. What the loudspeaker adds can't be measured here.

**The iPad's silent mode** also mutes a game in the browser. The game respects that switch. If a tablet has no sound at all, look there first.

**A small, imprecise finger** (22 pt spread, iPad mini, 1133×744). How often it picked up the piece it was aimed at, and how often two taps put a piece where it was meant to go:

| Board | Piece, before | Piece, after | Two taps, before | Two taps, after |
|---|---:|---:|---:|---:|
| Sorting into bins | 71.5% | 94.7% | 72.6% | 96.4% |
| Sharing equally | 72.7% | 99.2% | 72.7% | 99.0% |
| Matching outlines | 76.4% | 93.5% | 61.8% | 86.6% |
| Going on with a pattern | 76.9% | 97.4% | 72.5% | 96.4% |
| Building a word | 84.6% | 97.8% | 85.1% | 98.7% |
| Labelling pictures | 83.9% | 98.5% | 89.3% | 94.6% |
| Paying with coins | 75.6% | 98.5% | | |
| Giving change | 79.3% | 98.4% | | |

By two taps the two sorting boards at the harbor were at 56% and the flour board of the mill at 69%; the older sorting boards are at 95% now, on average. Weakest then: the word cards of a letter for older children (82%), [since given more room](#word-cards-and-the-calendar-2026-12-24-against-8c44193).

**Swiping a long page.** On "Things I've Found", 19 of 40 places to begin a swipe moved the page. All 40 do now, and none of them presses anything.

**First openings**, simulated Chromium, longest frame:

| | Before | After |
|---|---:|---:|
| The map, first time | 321-366 ms | 105 ms |
| Into the chapel, right after loading | 126-193 ms | 65-89 ms |
| Shapes drawn for the calendar | 674 | 216 |

Script time without a browser: the calendar opens again in 19 ms instead of 29-33; a painted country room (7, 8, 9, 10, 12, 16) is built in 39-50 ms instead of 55-96, and in 33-41 ms on a later visit. Making the map and the chapel ready adds about 0.2-0.3 s to a loading time of over 20 s here. Not better: the time to load a garden. The first opening of the calendar still took 120-140 ms here; [that came next](#word-cards-and-the-calendar-2026-12-24-against-8c44193).

**Closing the page at once** (the browser's process killed, as an iPad drops a page): a setting changed up to 300 ms before was lost and is kept now; so is what happens during the quiet moment after an activity. A finished activity, a planted seed, a gift and a letter are kept. So is everything after a reload, a spell in the background and a page dropped while a garden was opening. Only throwaway gardens were used.

**Try on the iPad and the MacBook:**

1. Lock the screen for a minute in the middle of a tune, come back and touch a key. Then the same with another tab in front.
2. Walk along the meadow keys in the rain. Does each key sound as the foot lands?
3. Let the child sort the flour at the mill, and the rock pool and the boat's load at the harbor. Which pieces take a second try?
4. Swipe through "Things I've Found", beginning on the pictures.
5. Open the map as the first thing after loading, then walk into the chapel.

## Word cards and the calendar (2026-12-24, against `8c44193`)

Simulated, like the numbers above. Not yet tried on a real tablet.

**The word cards of a letter**, all 18 letters, a small, imprecise finger (22 pt spread, iPad mini):

| | Older children, before | after | Younger, before | after |
|---|---:|---:|---:|---:|
| The right card, first tap | 85.2% | 95.0% | 93.4% | 96.9% |
| Card and place, two taps | 81.1% | 93.8% | 92.1% | 94.6% |
| By dragging | 96.7% | 96.5% | 98.3% | 98.3% |
| The right space in the letter | 92.3% | 91.4% | 95.2% | 95.2% |
| Weakest letter, first tap on a card (the spring festival) | 80.6% | 87.0% | | |

![The two longest letters, before (left) and after (right)](screenshots/letter_cards_before_after.jpg)

**The calendar**, longest pause at each opening, middle of three runs (Chromium, a garden on day 97, old and new measured in turn):

| | Before | After |
|---|---:|---:|
| First opening | 115 ms | 59 ms |
| Second | 96 ms | 74 ms |
| Third | 79 ms | 63 ms |

The page was drawn three times over while it found its size, and now once. It looks the same to the pixel on days 4, 40 and 97 and with large text. What is left is putting the page together and drawing it that once. Laying the page out during loading costs less than the loading time varies by here from run to run.

**The cottage, spread out.** Distance on the screen from each thing to its nearest neighbour, iPad mini, seen from the letter in the morning:

| | Before | After |
|---|---:|---:|
| Bed | 125 pt (the mirror) | 204 pt (the calendar) |
| Mirror | 125 pt (the bed) | 165 pt (the hat pegs) |
| Calendar | 165 pt (the bed) | 204 pt (the bed) |
| Hat pegs | 178 pt (the table) | 165 pt (the mirror) |

From the letter an imprecise finger found all four before (99% and more) and still does. From the door the hat pegs are a little harder now (99.8% before, 97.2% after, 94.8% with visitors in the room, where the version before was not measured); most of those misses reach the floor, and the child simply walks there. The distances and shares are simulated. The child is at each of them within about a second, from the letter and from the door, with Christmas things and visitors in the room as well.

## Playing the two pianos

In **Pause → Settings**, leave **All sound** and **Piano & pads** up. Turn **Little sounds** and **Music** down to zero. The floor keys, Backpack piano, Bells, Listen and all eight sound buttons should still play. Village cues and background music should stay quiet. Switch **Piano & pads** off and reopen the keyboard. The hint should name the muted setting. Repeat with **All sound** off. Restore the family's choices afterwards.

With Playwright and Chromium installed, run `python3 tools/check_web_audio.py --piano build/web` on the processed export. This uses a fresh browser profile with the other faders down, checks for quiet before each action and measures the signal feeding the browser output after a step, a tap, the drum and the cat. Omit `--piano` for the original title ambience check. Both tests stop at the browser output. On Mac Safari and a physical tablet, listen on the speakers again after switching tabs and returning.

On 24 December the WebKit comparison used the same rainy garden with Music and Little sounds muted. On `74d25aa` the effects signal stayed below 0.0002 during seven steps, 16 taps, an eight-key slide and the eight sound buttons. With the separate instrument fader, the signal exceeded 0.07 for each action. A bell also sounded after switching tabs. In Chromium the isolated test measured peaks of 0.412 for a step, 0.410 for a tap, 0.405 for the drum and 0.178 for the cat. These are digital signal levels in a Linux browser test. They cannot measure speaker latency on a Mac.

Open **Backpack → Music**. Tap a key quickly, then play with two fingers and slide along the row. The little light shows even a tap that starts and ends within one frame. Try the raised keys, switch voices, open the songbook and leave. The game restores the previous input setting for scrolling and walking.

In the meadow, walk from the low end to the high end in the rain, stop, then turn around. Listen for a single attack per key with no boot sound over it. The player now checks the center of the step immediately after movement. The wider area around the instrument still handles the rain and background music.

The web build registers the two sets of key samples while loading. Keep `tools/web_sound.gd` in the release path. A raw Godot 4.3 export copies each buffer during playback and handles ambient loops differently. For a useful comparison measure touch dispatch, the browser's source start and actual speaker output separately. A screen capture and a microphone on a real device can catch the last interval. Try built-in speakers first, then Bluetooth if relevant.

A Chromium check on the published `fe95c3a` build recorded one new piano buffer on landing, six more during a timed walk, then six when the music panel opened. The updated packaged web build created all 13 piano buffers ahead of the first note and none during walking, opening, tapping or sliding. Sixteen touches started 16 notes and a slide started eight. The timing here uses software rendering, and a timed walk covers a different distance at different frame rates. Measure a complete crossing separately. Browser event dispatch to source start was already fast in this setup, with more variation before dispatch. It does not measure the child's speaker latency.

## Current baseline and next run

The live build verified on 2026-12-19 was `90153ea`. On 2026-12-20, `2c811fe` (the camera fixes below) replaced it on the site; its download is 70,800,264 bytes. The download grew by 1,075,552 bytes to 70,799,352 bytes. Local Godot 4.3 headless measurements on Balanced gave the following single-run comparisons. Repeat before making performance claims on a device.

| Measurement | Before | After |
|---|---:|---:|
| Synchronous world construction | 9.61 s | 8.17 s |
| Looking up all 13 keys in both voices, including any synthesis needed | 178 ms | 0.09 ms |

These exclude the full network and startup wait. On the published game, Chromium touch simulation triggered eight audio starts from eight taps. The browser recorded 1–10 ms from the touch event to starting the audio source. Speaker latency, tablet frame pacing and real finger accuracy are still unknown. Balanced and Light hold a still background behind the piano and reading panels. Fixed Full keeps rendering.

**Update, 2026-12-23:** live is `981ed4e`. The current numbers are under [Walking, touching and waiting](#walking-touching-and-waiting-2026-12-23-against-981ed4e). Both experiments below are settled: the camera was fixed on `main`, and the sky keeps a small reflection.

### Recover the earlier measurements

Claude’s [route probe and observations](https://github.com/Dsoto1/goodgarden/blob/baf4f77/docs/TABLETS.md) are on a separate branch. The probe and proposed patches are absent from `90153ea`. In a clean test worktree at current main, inspect the files and bring over only the probe for comparison.

```sh
git fetch origin claude/tablet-performance
git show baf4f77:tools/route_probe.gd
git restore --source=baf4f77 --worktree -- tools/route_probe.gd tools/route_probe.tscn
godot --headless --path . --import
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1024x768 res://tools/route_probe.tscn -- --tier=medium --trace=-5,-10,4
```

Run the same dusk walk twice on each build. Compare the longest frame and the camera distance near the tree at world x = −5, z = −10. Inspect `git show baf4f77:docs/patches/camera-thin-obstacles.patch` against current `CameraRig._clearance`. Confirm walls still pull the camera in and the altar stays visible. Separately inspect `git show baf4f77:docs/patches/sky-reflections-off.patch` and compare water, windows, dusk and rain. Keep the old results separate from new measurements. For fixed views use `tools/perf_probe.tscn`.

### Camera jumps on the garden path (2026-12-19, on 6ea6ece)

Reproduced on current code, then fixed in two separate commits
(`cb5a6c4`, `8e820a6`), now on main and published to the site as `2c811fe` on 2026-12-20. `tools/camera_steps.tscn` walks the child from
the chapel side to Miss Miriam's gate in 1/60 s steps, as a tablet would,
and prints the camera's largest one-step move. It needs no graphics.

| Build | One-step moves over 0.5 m | Largest one-step move | Steps pulled in close |
|---|---:|---:|---:|
| Main (`6ea6ece`, game code as live `90153ea`) | 4 | 6.29 m | 51 |
| Tree fix only | 2 | 6.29 m | 44 |
| Tree fix and glide | 0 | 0.32 m | 66 |

- **The tree** at about (−4.5, −8): its trunk crossed the line from the
  child to the camera for six steps (a tenth of a second), and the spring
  arm jumped 6.3 m into the leaves and back. The arm now ignores box
  colliders no wider than 0.8 m (trunks, posts) and still stops for walls.
- **The cottage's back wall**: the arm correctly pulls in there, but it
  snapped 6.1 m in and 6.3 m out. The arm's length now glides
  (`CameraRig._clear`, a damped spring): about 0.22 s to close in and 0.6 s
  to ease out. During the glide in, the see-through hole keeps the child in
  view while the room passes by. "Less motion" still cuts straight there.
  Framing a conversation, a seat or the altar bypasses the spring arm as
  before. If the camera was pulled in at that moment, it now eases out
  instead of snapping.

Frame times did not change. One dusk walk each with `tools/route_probe.tscn`
on software graphics (llvmpipe, Balanced, 1024 × 768) gave a mean of 236 ms
on main and 257 ms on the branch. The branch was 6–9% slower on every
stretch, including stretches where the camera behaves the same, so that is
run-to-run noise. Earlier runs put the noise near 15%. On this build the
frame at the tree was no longer among the slowest natively (garden worst
269 ms on main). At about four frames a second, a 0.22 s glide finishes
within one frame, so the route probe still prints the wall as a "pop". Use
`camera_steps` for the jolt and the route probe for frame time. Not yet
checked: the same walk in a browser, and how the glide feels on a real
tablet. `tests/camera_glide.gd` guards both fixes. The sky-reflection
experiment is untouched and still separate.

### Opening a garden (2026-12-21, on 27a60d8)

A playtester (aged 5) found the loading "long and boring". Measured with
throwaway saves (a scratch tool timing `Main.start_new_game`,
`continue_game` and the full `_with_loading`), headless on this 4-core
container, Balanced:

| What | Time |
|---|---:|
| New garden, world build only | 9.5–10.6 s |
| Continue, world build only | 8.1–11.9 s |
| `_with_loading` (cover, build, first view) | 7.9–8.3 s, of which one frame of 7.5–7.8 s |
| Same with software graphics (llvmpipe, 1024 × 768) | 9.8–12.1 s |

Where `World._ready` spends it (second run, files already read): the 20
region scenes about 5.2–5.7 s, almost all in their own `_ready` (village
1.3 s, valley 0.8–1.2 s, city 0.5–0.6 s, farmlands 0.2–0.5 s, monastery 0.3 s,
coast 0.2 s). Reading the scene files is about 1.2 s on the first open only.
Then ground cover 0.8–1.3 s, the roadside 0.5–0.6 s, navigation 0.45 s,
forest 0.2 s; everything else together is under 0.5 s.

Nothing is deferred yet. Splitting the build across frames would let
calls queued with `call_deferred` during region set-up run before the rest of
the world exists. `SaturdayFun` waits for "every region built", Sunday lunch
and the chapel bells do the same, and a new garden would see them before
`Days.start_day(1)`. The cover therefore stays over one long frame:

- On desktop and Android, World reports each finished step (`build_progress`)
  and Main redraws the cover at most every 0.25 s with
  `RenderingServer.force_draw`, so the seedling grows and the line changes
  ("Waking the hens…", "Watering the beans…"…). Each redraw cost 35–85 ms on
  software graphics (about 1 s extra in total there); on a real GPU it should
  be a few milliseconds. No redraw happens in the browser or headless.
- In the browser, the current [loading screens](review/OPENING_THE_GARDEN.md#before-the-menu)
  reuse the title painting in Godot. The page animates only the flower and
  four lines over that painting while the main thread builds the garden.
  The system's reduced motion setting applies from the first download.
  The game's Less motion setting also applies once the garden opens.
  Test a cold start and a return to a saved garden in Safari on a real tablet.

**A third less waiting in a browser (2026-12-22).** The same build takes a
browser two to three times as long as the desktop, and a third of that was not
work at all. To join small pieces into one shape (`StaticBatch`), the engine
reads their points back from the graphics card, and a browser stands still for
every answer: 54,500 times while a garden opens. A script in `html/shell.html`
now remembers each shape of up to 4 KB when it goes up (9 MB in all) and
answers in the card's place. Whoever changes that page must keep its two
scripts in front of the engine; `tests/draw_ahead.gd` looks for them.

A well-filled garden, both versions in turn, twice, in Chromium on this 4-core
container with the drawing calls left out:

| | Live (`224aaa6`) | This version |
| --- | ---: | ---: |
| From **Continue** to the garden | 31.7 and 32.2 s | 20.1 and 22.3 s |

Without the script this version took 30.2 and 31.3 s.

To be sure of the copies, a test page asked the card as well and compared every
answer, 163,294 of them, in an old and a new garden: the loading, My pets, the
mirror, the map, Christmas on and off, a rainy day, the bakery and the
farmhouse. None differed. What a browser still waits for is its programs, about
2 s here. The rest is the engine's own work. A real tablet asks the same
questions, but how long it waited for each answer hasn't been measured.

The next step for item 2 of the queue is still to try one deferral that
does not touch deferred calls, such as far-region ground cover, behind its
own test.

### The first minutes in a browser (2026-12-22)

The owner still felt stops "when leaving the house or doing something after
loading". Four causes, each measured in Chromium at 1180×820 with the drawing
calls left out, so that counts are exact and times can be compared with one
another (not with a tablet's):

Two visits of 20 seconds, one to a well-filled garden (rain, evening, village,
chapel, farmhouse) and one to a new garden, both versions right after one
another:

| | Live (`224aaa6`) | This version |
| --- | --- | --- |
| Longest frame | 633 and 712 ms, on the first walk | 64 and 63 ms |
| Frames over 100 ms | 10 and 6 | 0 |
| Programs built after loading | 97 and 59, 26 in one frame | 15 and 5 |
| Sound copied while loading | 701 and 693 MB | 118 and 114 MB |
| Sound copied in those 20 s | 502 and 973 MB | 17 and 12 MB |
| Long sounds started again | 18 and 47 times | 0 |
| First step into the chapel | 304 ms | 38 ms |

The front garden, the seeds, the garden's sign and the Saturday page
(`eedd5c1`, `224aaa6`) build no program after loading. Each of the two sheets of
Nativity paintings stops a browser once, for about 70 ms, at a page turn.

- **Drawing.** A browser builds a small program for a material when it is
  first drawn. `DrawAhead` draws what a walk needs while the loading picture is
  up, in both lights a tablet may use. `tests/draw_ahead.gd` says if something
  new that starts hidden is missing.
- **Sound.** Godot 4.3's browser code copied a whole sound for everyone who
  played it, 30 MB for the river, and started a loop again (one more copy) from
  wherever it had first begun. With seventeen pieces of water in the valley
  that was a stop every second, for as long as the game ran.
  `tools/web_sound.gd` mends the exported `index.js`; `tools/build_web.sh` runs
  it. If a newer Godot is used one day, it says so and stops the build: look
  whether the new version still needs it.
- **Sounds worked out in code.** The chapel's pad (0.27 s) and the bells
  (0.43 s) were made the moment they were first heard. They are small files now
  (`AudioService.KEPT`). The three longest recordings of a first walk are
  unpacked behind the loading picture (`AudioService.LONG`).
- **Paintings.** A page read its painting again on every opening, which stops a
  browser for 20 to 50 ms. They stay read now, 30 MB at most, and the everyday
  ones are read behind the loading picture (`EVERYDAY` in `storybook.gd`). The
  stop at the tap that opens a page, before (`5b596c1`) and now, the middle one
  of three openings: backpack 52 and 3 ms, journal 47 and 12, My pets 99 and 8, library
  50 and 10, calendar 63 and 32, music 41 and 15, Pause 41 and 19. A pet or a
  bird is shaped once for each look, too (`PetModel`), not once per bird.

Still long, each once: the map's first opening (190 ms, 350 before) and
switching Christmas on (350 ms, 930 before). The calendar needs 60 to 90 ms for
its own drawing whenever it opens.

### Walking, touching and waiting (2026-12-23, against 981ed4e)

**All of this is simulated**, on a 4-core computer without a graphics card. It
compares two versions; it does not say what a tablet does. "This branch" is
`bea7676` on `claude/play-performance`; walks and taps marked * were run on
`a2c7e6f`, which has the same code for them.

Walks and taps, Godot without a window, 1180×820, a garden of day 200:

| | Live (`981ed4e`) | This branch |
| --- | --- | --- |
| Taps on things that arrive * | 513 of 523 (98.1%) | 536 of 538 (99.6%) |
| Taps on open ground that arrive * | 478 of 480 | 478 of 480 |
| Taps where nobody can stand, ending close by * | 397 of 480 (82.7%) | 470 of 480 (97.9%) |
| Walks with a box left in the way | 42 of 120 (35%) | 118 of 120 (98%) |
| Gaps in the invisible walls | 14 | 0 |
| Taps on something tall that walk far past it | 14.7% | 2.0% |
| Finger chooses the thing that was meant * | 84.6% | 92.6% |
| Finger chooses another thing * | 5.1% | 4.8% |
| Finger only walks, or does nothing * | 10.2% | 2.7% |
| Tap on grass 3–6% of the screen beside a thing chooses it * | 21.1% | 33.6% |

The finger taps miss their aim at random, as a small finger would (a spread of
2.5% of the screen). That spread is an assumption.

Seconds from the button to the garden, Chromium with nobody steering it, the
drawing left out, a well-filled garden, three runs each in turn (median):

| | Live | This branch |
| --- | --- | --- |
| Pressed as soon as the title is up | 32.4 | 16.8 |
| Pressed after 8 seconds at the title | 32.9 | 11.7 |
| Until the title is up (all six runs) | 5.6 | 5.4 |

The game's own data is 33.9 MB instead of 40.4 MB.

Frames in Chromium, CPU only, two rounds in turn. Each place is 240 frames after
arriving, with the way there:

| | Median, live | Median, this branch | Longest, live | Longest, this branch |
| --- | --- | --- | --- | --- |
| Cottage | 11.5, 14.0 ms | 10.3, 11.0 | 109, 146 ms | 46, 30 |
| Garden | 11.2, 13.4 | 9.9, 9.5 | 110, 130 | 35, 60 |
| Village | 10.2, 11.7 | 8.6, 8.5 | 464, 467 | 45, 57 |
| Chapel | 8.5, 9.4 | 7.6, 7.3 | 35, 23 | 22, 33 |
| Farmlands | 9.5, 10.3 | 7.9, 7.2 | 30, 48 | 17, 16 |
| Walking | 12.9, 14.1 | 11.7, 11.1 | 185, 108 | 38, 46 |

Opening a numbered door takes about 18 ms in all instead of 55 (Godot itself,
not a browser). From touch to sound the piano keys take 1 to 2 ms, and 2 to
4 on the live version; what a tablet's speaker adds is unknown. Weather and effects cost
about the same in every weather (2.0 to 2.3 ms).

Still long, each once: the pets' page (65 to 67 ms) and the calendar (55 to 59).

Doors and a held finger, Godot without a window at 60 frames a second. "Before"
is this branch at `477e24f`; the live game does much the same at the doors and
with a held finger. "Now" is the branch with the six doors done:

| | Before | Now |
| --- | --- | --- |
| Coming out of a room: time until the view is at the door | 3 frames nearly 2 km away, then about 1 s of flight | at once |
| How far the view spins meanwhile, in the farmlands | 181 to 282° | 0° |
| Camera behind the child on the step of doors 12, 23, 27, 39 | 2.0 to 3.1 m | 6.7 m |
| Finger held for 5 s, into the farm | 3.8 m, 7 turns on the spot | 16.8 m, none |
| Out of the farm | 4.7 m, 8 turns | 13.9 m, none |
| Into the coast | 4.8 m, 8 turns | 11.6 m, none |
| Out of the coast | 4.6 m, 5 turns | 13.0 m, none |
| Small finger finds the crate for the coop's roof | 55% | 93% |

Walking away from those four doors, the view comes round by at most 59° a
second, or in one cut with Less motion. On the way in it does not turn at all:
191 of 191 taps on the six doors that were looked at led in. The held finger
was also tried by touch in Chromium: 20.1 m into the farm and 14.7 m into the
coast in 5 s, without turning back.

### Device checklist

- Compare the live game with this branch on the same iPad: seconds from the button to the garden, then the first walk from the cottage to the village. Tap a roof, the river and a hedge. Put a friend or a wagon in the way. Tap two things that stand close together, and the grass right beside them.

- Record model, OS, browser, quality tier and build. Use a disposable profile with fictional gardens. Compare a cold start, a warm Continue at home and a Continue in a distant room. Time through the first successful movement. Never clear a family's browser storage.
- Walk cottage → square → chapel → garden on Automatic, then Light. Try short taps, reversing a drag, releasing over the HUD and returning from both sides of a locked gate.
- In Backpack → Music, play all eight white keys quickly, alternate black and white keys, switch to Bells and try Listen. Close and reopen. Record missed notes, delay and whether the world resumes.
- Tap the spines and reading table in the chapel and Bellhaven. Turn a page, return to Shelf and choose another book. In the Atrium try both walls and all four pages. Open Jesus Calms the Storm. Repeat with large text.
- Try a gold selection outline followed by a destination tap, a wrong destination, a second tap to cancel and an ordinary drag. Cover matching, sorting, counting, sharing, sequencing, patterns, words and labels.
- Reading voice (branch `claude/voice-picker`): open For grown-ups → Settings → Sound. Note which voices the list shows and which one "Best on this device" names. On an iPad, check that no joke voice (Albert, Bubbles, Zarvox) or old one (Rocko, Grandpa) is chosen. Download an Enhanced voice as the card's steps say, reload the page, choose Look for new voices and confirm it appears as "softer" and reads. On Android, note whether Google's offline voices appear at all in Chrome; the game drops any voice the browser does not mark as on the device. Tests use made-up voice lists, so these are the first real ones.
- Check an immediate close after progress, sibling isolation and a day 167 parade. Use the [handoff](../HANDOFF.md) for the festival dates and save cases.

## Android tablet (or Amazon Fire)

`GoodGarden.apk` installs directly. It needs Android 5.0 or newer and asks
for no permissions.

1. Copy `GoodGarden.apk` to the tablet (email it to yourself, or use a USB
   cable or cloud drive) and tap it.
2. Android asks whether to allow installing apps from that source (Files,
   Chrome, Gmail…). Allow it for this one install. On a Fire tablet:
   **Settings → Security & Privacy → Apps from Unknown Sources**.
3. Tap **Install**, then **Open**. The Good Garden appears on the home
   screen with its sprout icon.

Playtest builds are signed with a playtest key. A newer build signed with the
same key installs over the old one and keeps the child's garden; if Android
refuses to update, uninstall the old one first (this clears the save).

## iPad, in Safari (no Mac needed)

`GoodGarden-Web.zip` is the web version. It needs to be put on a website once;
then the iPad opens a link.

The easiest free host is **itch.io**:

1. Make a free account at itch.io, then **Upload new project**.
2. Kind of project: **HTML**. Upload `GoodGarden-Web.zip` and tick **This file
   will be played in the browser**.
3. Under *Embed options* choose **Click to launch in fullscreen**, and under
   *Visibility* choose **Restricted** with a password, so only your
   playtesters can open it.
4. Save, then open the page's link in Safari on the iPad. Tap **Share → Add to
   Home Screen** for an app-like icon.

The first load downloads about 40 MB (the game files are 67 MB before the
host compresses them), so use Wi-Fi the first time; after that it loads from
the browser's cache. The game saves in Safari's storage for
that site; clearing Safari's website data clears the garden.

### On an iPad, from toshiroplay.com

The owner reported missed Apple Pencil drags and browser bars during play. The
website now offers two choices for The Good Garden on iPad.

- **Fill window** uses the space Safari makes available. Its bars can stay
  visible. Start here for pouring, sorting and repeated drags.
- **Full screen** appears where Safari supports a request to hide browser
  controls. Safari has the final say. A downwards drag can exit native
  fullscreen and rapid taps may trigger a warning. If Safari exits or
  declines, the page keeps the same game running at window size.
  **Back to page** returns to the guide.
- **From the Home Screen** (Share → Add to Home Screen) the game opens without
  any of Safari's bars. It has its own storage there, apart from Safari's
  ([WebKit](https://bugs.webkit.org/show_bug.cgi?id=181849)), so the garden
  comes along as a file: **Save a copy** in Safari, **Bring in a garden** in
  the new one.
- **Safari may clear a site's storage** when the site hasn't been opened for
  seven days of using Safari
  ([web.dev](https://web.dev/articles/storage-for-the-web)). The game asks the
  browser to keep it, which it may or may not grant. A copy now and then is
  the only safe way.
- **Touch and hold** opens no menu, magnifier or selection over the game, and
  the page doesn't bounce (`html/shell.html`).
- **The keyboard** opens only for a real text box of the page, under the
  finger that touched it. `scripts/web_typing.gd` lays one over every field.

To try on a real iPad: hold a finger down and slide it, tap fast twenty times,
swipe in from the left edge, type a name and a letter, lock the screen in the
middle of a walk and come back, and carry a garden over to the Home Screen.

## iPad, as a real app (needs a Mac)

`GoodGarden-iPad-Xcode.zip` is a ready Xcode project. Apple only allows
iPad apps to be built on a Mac with Xcode.

1. On a Mac, install **Xcode** from the App Store, and unzip the project.
2. Open `GoodGarden.xcodeproj`. Select the **GoodGarden** target, then
   **Signing & Capabilities**: tick *Automatically manage signing* and choose
   your **Team** (sign in with your Apple ID; the project's placeholder team
   is replaced).
3. Connect the iPad with a cable, choose it as the run destination at the
   top, and press **Run** (▶). The first time, the iPad asks you to trust the
   developer: **Settings → General → VPN & Device Management**.

With a free Apple ID the app runs for 7 days before it must be installed
again from Xcode. A paid Apple Developer account ($99 a year) removes that
limit and allows TestFlight, which sends the app to other families' iPads
without a cable.

## Historical performance check before the keyboard cache

`tools/perf_probe.tscn` on the tablet ("low") tier, compared with the build
before the play features (fishing onward), with the same imported assets:

| View | Draw calls before | Now | Triangles before | Now |
| --- | --- | --- | --- | --- |
| Home | 254 | 259 | 307k | 309k |
| Garden | 938 | 913 | 740k | 741k |
| Village | 546 | 517 | 652k | 662k |
| River | 775 | 752 | 549k | 550k |
| Overlook | 275 | 272 | 441k | 454k |

This earlier build synthesized notes incrementally. The current build ships a prepared keyboard bank and a terrain grid. See [the rebuild instructions](ARCHITECTURE.md#listening-and-sitting). When measuring an older commit in a git worktree, copy the
`*.import` files across (they are git-ignored), or models fail to load and
the numbers come out too low.

## Performance pass (December 2026)

Draw calls from `tools/perf_probe.tscn`, before and after the pass. "Medium"
is what tablets, phones and the web choose by themselves ("auto"):

| View | Low before | Low now | Medium before | Medium now |
| --- | --- | --- | --- | --- |
| Home | 270 | 258 | 292 | 272 |
| Garden | 961 | 789 | 1117 | 912 |
| Village | 546 | 482 | 761 | 611 |
| River | 791 | 706 | 862 | 735 |
| Overlook | 271 | 224 | 309 | 258 |

What changed:

- **People far off** are no longer drawn on the low and medium tiers
  (`Quality` "character_range": 45 m and 70 m); they are a few pixels there.
- **The see-through walls and roofs** of the cottage and the chapel (the
  "cutaway", which hides and shows as one) are merged into a few meshes,
  and so is the grove's leaf pile.
- **Faces don't cast shadows** (eyes, brows and mouths are lost inside the
  head's shadow anyway).
- **Signs and name boards** stop drawing beyond 30 m (`World.LABEL_RANGE`).
- **Choosing what is in reach** (`Interaction.update_focus`) checks
  distance before anything else: 0.44 ms a frame down to 0.05 ms. It was
  most of the game's steady CPU work.

The game's own CPU work is small: under 1 ms a frame on this machine
(headless Godot sleeps about 6.9 ms a frame by itself, so subtract that when
timing frames). The GPU is the budget that matters on a tablet.

## My pets: the pen and the walking pet (December 2026)

Draw calls from `tools/perf_probe.tscn` (1280×800). "Without" is the same
build with the pen left out; "full" is `--pets`: all five pen animals home,
the sign mended and painted, the puppy walking along (`--walk=<kind>` picks
another walker, `--walk=` none; `--views=pen,garden` measures only those).
The new **pen** view stands on the path south of the pen, looking at it.

| View | Low without | Low, empty pen | Low, full | Medium without | Medium, empty | Medium, full |
| --- | --- | --- | --- | --- | --- | --- |
| Home | 317 | 321 | 332 | 354 | 358 | 372 |
| Pen | 577 | 589 | 621 | 704 | 716 | 748 |
| Garden | 679 | 680 | 685 | 836 | 840 | 846 |
| River | 679 | 682 | 687 | 753 | 755 | 761 |

- **The walking pet** costs 2 to 4 draw calls anywhere (village 473 → 477
  on low with the puppy, the bird or the cat; the cat at home costs nothing,
  as the yard cat hides while it walks).
- **The full pen** adds 15 at the cottage (18 on medium) and 44 standing on
  the path right in front of it, over the ~30 hoped for in that one close
  view. Roughly: the five pets two each, their names one each, the sign
  three (its loose letters are one each until mended), the houses one or
  two, and the tap markers of the animals in reach. The fence, trough and
  straw are drawn with the rest of the yard (plain scenery in the region's
  merge, 12 for the empty pen with its broken sign and markers), and all the
  houses and boards are one merged mesh, rebuilt when an animal comes or
  goes. Pets and names aren't drawn beyond 20 m, houses beyond 40 m, the
  sign beyond 30 m.
- Not measured on a real tablet.

### The bigger pen (December 2026)

The pen read too small from the play camera, so it grew from 3.2 × 3.0 m to
5.0 × 4.0 m and moved north-west to (-10.0, 0, -3.6) in the home yard. The
five houses stand in an arc along the back (the corner shelters turned in
from the sides), each pet potters in front of its own door, the trough runs
along the east rail, and the PETS sign stands by the east front corner post
instead of in front of the animals. A pet named at the gate now walks over
to its house. The **pen** view in `tools/perf_probe.tscn` now stands where the
child stands at the gate, 1.3 m south of it (`home_door` + (-10.0, 0, -5.3)).

Draw calls, 1280×800, same build for each column (pen left out for "without"):

| View | Low without | Low, empty | Low, full | Medium without | Medium, empty | Medium, full |
| --- | --- | --- | --- | --- | --- | --- |
| Pen, before (old pen, old view) | 581 | 590 | 622 | 709 | 724 | 756 |
| Pen, after (at the new gate) | 539 | 551 | 566 | 677 | 688 | 705 |
| Home, after | 309 | 311 | 313 | 349 | 351 | 356 |
| Garden, after | 670 | 672 | 677 | 827 | 830 | 836 |
| River, after | 674 | 684 | 685 | 745 | 753 | 755 |

- The full pen now costs **+27 on low and +28 on medium** at the gate (was
  +41 and +47 in front of the old pen), inside the ~30 budget, although the
  pen is twice the size. Of that, about 5 are the tap markers of the animals
  in reach (a gem and a rim each), which the marker work on another branch
  changes.
- Where it came from: the five names were glyph meshes (`TextMesh`) merged
  into the houses' one mesh; the bird house is plaster, not cloth, so it
  merges too; the
  sign post is plain scenery in the region merge; the cat, bunny and bird and
  a farm pet's collar use one soft finish so each merges into one draw
  (`PetModel._one_finish`); and on Balanced and Light the pen pets skip the
  shadow pass like the yard's other small things (about 8 draws).
- The farm pets (lamb, puppy, piglet) are still two surfaces each.
- Later in the same month the names went back to labels, one draw each: a
  `TextMesh` leaves the W and the g of the game's font blank, at any size.
  Today's costs are in the table for the whole round, below.

### Roads and places that aren't open yet (December 2026)

Closed roads' signs and travellers, the closed far places and the buildings
on the Bellhaven road are no longer drawn, and a thicket (three or four
instanced plants) replaced each fence. On day 1 every view is lighter. Draw
calls with `tools/perf_probe.tscn -- --tiers=low,medium`, 1280×800, on
`e8135b9` and on the calendar branch:

| View | Low before | Low after | Medium before | Medium after |
| --- | ---: | ---: | ---: | ---: |
| Home | 311 | 297 | 351 | 334 |
| Pen | 551 | 524 | 688 | 661 |
| Garden | 672 | 644 | 830 | 804 |
| Village | 469 | 438 | 522 | 489 |
| River | 692 | 649 | 766 | 724 |
| Overlook | 233 | 189 | 265 | 211 |

The saving shrinks as places open and is gone by day 71 (`--day=71` measures
that). The mist adds a few sums per pixel, only beyond the village's north
wall and only until Bellhaven opens. The wall calendar is one mesh. Not
measured on a real tablet.

### The whole round against the live game (2026-12-22)

Draw calls on the low tier, 1280×800, from the same views in the live build
(`ec5d2a6`) and in this round (pets, family tree, clear views, glow, calendar
and quiet edges together). "All pets" has five pets at home, the sign painted
and the puppy walking along.

| View | Day 1 live | Day 1 now | Day 71 live | Day 71 now | Day 71, all pets |
| --- | ---: | ---: | ---: | ---: | ---: |
| Home | 314 | 306 | 319 | 314 | 316 |
| Pen | 541 | 510 | 544 | 550 | 569 |
| Garden | 678 | 646 | 701 | 708 | 713 |
| Village | 473 | 438 | 521 | 529 | 533 |
| River | 686 | 643 | 692 | 682 | 689 |
| Overlook | 226 | 193 | 218 | 243 | 247 |

So a new garden draws less than before, and the busiest view (the garden, with
everything open) about the same. The overlook draws a little more once
Bellhaven is open, because the tower, the cottages and the road on the way
there now wait for their day as separate pieces. It stays far below the
others. On the medium tier the busiest view is 896 live and 895 now (905 with
all pets).

A signpost is some thirty small pieces. Merge each one as it is made
(`StaticBatch.merge(sign, INF)`), or a single sign costs that many draws.
Trees that step aside (see the handoff) cost no draws, only a few sums per
leaf. Speed on a real tablet is still to be measured.

### Christmas Mode (2026-12-22)

Draw calls (and triangles) on day 1 with the switch off and on, 1280×800,
from the same views (`tools/perf_probe.tscn -- --tiers=low,medium --day=1`,
then again with `--merry`):

| View | Low, off | Low, on | Medium, off | Medium, on |
| --- | ---: | ---: | ---: | ---: |
| Home | 306 (241k) | 310 (337k) | 338 (281k) | 336 (377k) |
| Pen | 511 (494k) | 528 (641k) | 648 (751k) | 663 (929k) |
| Garden | 647 (564k) | 657 (723k) | 799 (868k) | 799 (1068k) |
| Village | 440 (686k) | 454 (850k) | 491 (741k) | 502 (906k) |
| River | 644 (547k) | 663 (719k) | 712 (647k) | 729 (827k) |
| Overlook | 195 (258k) | 201 (356k) | 216 (302k) | 209 (397k) |

With the switch off nothing is built, and every view stays within two draws of
the round above. With it on, a view takes at most 19 more draws, because each
place's garlands, bows and presents are one mesh and its bulbs one call. It
takes a quarter to two fifths more triangles. Two kinds of thing cost far more
than they showed, and look the same with few-sided parts: a knitted hat and
scarf (as much as the neighbour wearing them) and bows.

Loading takes as long as without it (about 12.4 s either way on a desktop
without a graphics card), and turning the switch on in the middle of play
takes 0.18 s there.

In software-drawn desktop Chromium the finished web build (`53c9992`) draws
1.7 to 2.2 pictures a second with the mode off, the same as the round before
it (`f94a536`, 1.7), and 1.3 to 1.7 with it on: up to a fifth slower. The
same view wanders by about 10% from run to run, so read these as rough.
Switching the mode seven times left no nodes, memory or draw calls behind,
and seven minutes of standing still didn't slow it down.

### Daylight without shadows (2026-12-22)

When the frame rate stays below 25, the world stops drawing real-time shadows.
Average brightness of the same view (0–255, medium scenery, 800×600), before
and after matching the sun and sky to it (`World._without_shadow_pass`):

| View | With shadows | Without, before | Without, now |
| --- | ---: | ---: | ---: |
| Spring day | 162 | 122 (−25%) | 155 (−5%) |
| Rain | 154 | 120 (−22%) | 147 (−4%) |
| Dusk | 113 | 89 (−21%) | 108 (−4%) |
| Christmas Mode | 214 | 156 (−27%) | 209 (−3%) |
| Christmas Mode, dusk | 136 | 101 (−26%) | 129 (−5%) |
| Cottage | 165 | 121 (−27%) | 172 (+4%) |
| Chapel | 166 | 123 (−26%) | 161 (−3%) |

![Christmas Mode on a slow device, before and now](screenshots/slow_device_daylight.jpg)

It costs nothing per frame. Software-drawn Chromium always ends up on this
level, so browser pictures from before this date look duller than the game.

### The snowy title

The snowy title picture is 16 KB of text and takes about 0.05 s to draw on a
desktop. Not yet measured on a real tablet.

## Layout pass (December 2026)

Every screen was checked at three shapes: an iPad (1024×768), an iPad with
the largest text (1.6), and a phone on its side (1560×720). Fixed:

- **Cards that scroll** (`ModalPanel` with large text) measure after one
  frame, once wrapped words know their width, and the scrolling part is only
  as tall as what it holds. Before, the journal showed a short page over a
  stretch of empty paper. Scrolling text keeps a gutter so words never run
  under the scroll bar.
- **The journal page** uses the screen's height (320 to 560).
- **Speech bubbles** move off the jobs card, the place name and the buttons
  (`SpeechBubbles.avoid`), and hide while a menu or card is open.
- **The bedtime prayer** is wider on wide screens and its lines scroll on a
  short one, so "Amen" stays in view on a phone.
- **The "Done!" banner** has bigger words, sized with the text setting.
- **The corner buttons** (Journal, Map, Music, Pause) are a little bigger,
  with bigger captions.

## Rebuilding

Presets for all of these live in `export_presets.cfg` (see the README). The
Android release build reads its signing key from the
`GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD` environment
variables; the key itself is never committed.

The web build turns off Godot's threaded culling
(`threaded_cull_minimum_instances.web` in `project.godot`): the web build has
no worker threads, and in Godot 4.3 a scene with more than 1,000 objects
otherwise draws nothing but the sky.
