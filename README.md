# The Good Garden

A calm, Christian, Montessori-inspired learning adventure for ages 5–10, built in **Godot 4.3** with GDScript. Three seasons span 252 days. Children explore the valley, notice a need, work with their hands and return to see the world change. The [original vertical slice](docs/design/VERTICAL_SLICE.md) describes the first of these experiences.

Picking up the work? Read [`HANDOFF.md`](HANDOFF.md) first. Design direction lives in [`docs/design/`](docs/design) (start with `AGENT_START_HERE.md`); progress and next steps are in [`docs/ROADMAP.md`](docs/ROADMAP.md). How the code is organised is in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), and how to write new days, activities and dialogue is in [`docs/CONTENT_GUIDE.md`](docs/CONTENT_GUIDE.md).

Children can create their own gardener, pick a pretend name or leave it blank, and change their look at the bedroom mirror. The same child walks through the village. Look for the nickname on the mailbox, in letters and greetings, and on the journal.

The gardener and playmates share a young child's proportions. Watch how neighbours greet them. Pip nudges his glasses up, Captain Mara salutes and Finn shows just how big that fish was. Turn on **Less motion** in Settings for a quieter visit.

On the first Monday, linger outside by the garden gate to see Mr. Tobias bring Miss Miriam fresh bread. Pause near the fountain to watch the children play catch and shoppers greet one another. On a dry Sunday, come out of chapel and sit down for a conversation over lunch.

## Parent Academy: the grown-ups’ side

After starting your first garden, choose **Family gardens → Add a gardener** on the title screen. Hold for three seconds, then create the next child. Up to six gardeners can play on one device. With siblings, choose **Choose my garden** at startup. Return through **Pause → Save and go to the main menu** to switch.

Open your child's garden, then **Pause → For grown-ups** and hold for three seconds, or enter your PIN. The **Parent Academy** opens. Its menu has six sections: **Overview** (every child, today, this week), **Schedule**, **Lessons**, **Progress**, **Family** and **Settings**. Choose a child at the top of the menu. Everything is kept at once, and **Undo** takes back the last change. More in [Parent Academy](docs/design/PARENT_ACADEMY.md).

For a note in the morning letter choose **Family → Letters**. Write a small invitation or adapt an idea, and tap **Add to letter**. You can edit or remove up to five pending notes per child. Each weekday letter they open carries one note, including today's if still unread. The journal keeps it. “I tried it” is optional and self-reported.

These are local saves. Anyone with access to this browser profile can open any garden and see its notes. Use pretend names and avoid private information. Clearing browser data can erase every garden.

### Learning and playtime

Under **Settings → Learning**, choose the child’s level, a level for a single subject, and focus subjects for lesson suggestions. Under **Settings → Play and time** are the daily limit and the play aids. The optional daily playtime limit starts off. When enabled, it counts active play on this device’s calendar day. The child gets a warning and can finish a story or activity. A grown-up can add 10 or 20 minutes for today. Each child has separate choices.

### Christmas Mode

Under **Settings → This device**, turn on **Christmas Mode** to put the whole valley under snow, with lights, carols, a big tree to decorate and a present to open each day. The days, letters and jobs go on as usual. It applies to every garden on the device, and turning it off brings back the valley as it was.

### Siblings and relatives

In the Parent Academy open **Family → Siblings and family tree** inside a child’s garden. Choose **Connect** beside a sibling on the same device and browser profile. That one choice connects them both. **Kindness ideas** adds an optional activity for the current child to do for their sibling. You can edit or remove it under **Family → Letters**.

In **Backpack → Family**, tap a gardener, choose a picture gift and a preset note, then review it and tap **Send with Bluebird**. Each child can send one card per sibling per game day. The other child sees the latest card when they open Family. Wording uses the gardens’ younger or older work levels. No birthdays, chat or purchases are involved. Disconnecting hides both cards. Already queued or delivered parent letters stay in the garden.

To share family stories, choose **Add a relative**, select the relationship and whom it connects to, and optionally add where they grew up, a short memory and a remembrance flower. For example, add Papa as a parent of the children, then Grandma Rose as a parent of Papa. Tap **Show the tree in this garden** for each child who should see it. Open **Backpack → Family → Our family tree** and tap a name. Relatives do not need accounts or saves.

The tree is shared by all gardens that opt in, so use relationships that fit those children. Anyone using this browser can open a child's garden. Keep private details out. The tree and permissions are device settings outside garden backups. Clearing site data can erase them. Restarted and restored gardens need fresh permission.

### Saving, copies and the parent PIN

The garden saves by itself: after every step, about once a minute on a walk, and when the tablet goes to sleep or the page is closed. A small **Saved** sign shows now and then, and **Pause** says whether the last save worked. Gardens live in this browser on this device. Clearing website data deletes them, and Safari may do the same when the site isn't opened for a week, so keep a copy.

**Pause → Save a copy…** and, on the title screen, **Save or bring in a garden** open the page for it. Hold for three seconds first, or enter the PIN.

- **Save a copy** hands over one file with everything in the garden: letters, pets and names. A tablet opens its share sheet (Save to Files, AirDrop), a computer downloads the file. With more than one garden you can choose one or all of them. The file isn't encrypted, so keep it somewhere private.
- **Bring in a garden**, on the title screen, opens such a file here or on another device. Pick the child, check the day and confirm. The garden goes into an empty spot, and the ones you have stay as they are. If all six spots are taken, use another browser profile or device. Use only your own trusted files. Open the garden and check its day before you give up the old device.

**Set a PIN…** on the same page puts six digits in place of the three-second hold. Write down the recovery code somewhere private before confirming. It works in place of a forgotten PIN, there is no online reset, and neither goes into a copy. The gate protects the grown-ups' pages, adding a gardener and starting over. Children can still open every garden without it.

## Running it

1. Install [Godot 4.3](https://godotengine.org/download/archive/4.3-stable/) (the standard build, not .NET).
2. Open `project.godot` in the editor and press **Play**, or run `godot --path .` from this folder.

The project uses the **GL Compatibility** renderer and targets tablets, older laptops and the web. See the [device checklist](docs/TABLETS.md) before testing on a tablet.

### Builds

`export_presets.cfg` holds Windows, macOS (universal, ad-hoc signed), Linux, Web, Android and iOS (Xcode project) presets. With Godot 4.3's export templates installed:

```
godot --headless --export-release "Windows" build/windows/GoodGarden.exe
godot --headless --export-release "macOS" build/macos/GoodGarden.zip
godot --headless --export-release "Linux" build/linux/GoodGarden.x86_64
```

Builds leave out `tests/`, `tools/` and `docs/`. See [docs/PLAYTEST.md](docs/PLAYTEST.md) for opening the unsigned builds and for watching a child play, and [docs/TABLETS.md](docs/TABLETS.md) for Android, iPad and the web build.

### Controls

| | Mouse / touch | Keyboard | Gamepad |
|---|---|---|---|
| Walk | Tap the ground or drag to steer | WASD / arrows | Left stick / D-pad |
| Use / talk | Tap the thing (the child walks over), or tap the green prompt | E / Space / Enter | A |
| Watch a neighbour at work | Tap **Watch**, then **Back** to leave | G | X |
| Move pieces in an activity | Drag, or tap a piece and then its place on supported boards | Arrows and **G** | Left stick moves a hand cursor, **X** grabs/drops |
| Scrapbook / Map / Pause | Tap Backpack for Scrapbook, Music and the unlocked Map. Open My daily journal inside the book. Pause stays beside it. | J / M / Esc | Y / Back / Start |

The camera follows on its own. Drag anywhere in the world to bring up a little steering circle. Lift your finger to stop. **Pause → Take me home** returns to the cottage without ending the day.

Tap a bookcase in the chapel or Bellhaven library to choose a book. In the chapel’s other wing, tap either tray shelf to browse four illustrated story covers at a time. **More** and **Back** turn the pages.

On matching, sorting, counting, sharing, sequencing, pattern, word and label boards, tap a piece to give it a gold outline. Tap where it belongs, or tap it again to let go. You can still drag.

### Little things to look for

Pause near the rabbit in the clover outside the cottage. Peek under the cabbage leaves in Miriam’s garden. By the stone bridge, offer the bluebirds a twig and visit on later mornings to see what hatches.

On a dry weekday, look for a chalk sun as you enter the village square. Lead the other children over the heart and star in either order. Finish on different days to add a flower, a paw print and a butterfly. Once the flower appears, tap the sun again after the last picture. Your child leads the procession past the bakery and through each open region before returning past the workshop to the square. A short fade skips the long connecting roads. Look for butterflies in the Wilderness, spinning pinwheels on the farm, bubbles at the lake, lanterns in Bellhaven, monastery bells, gulls at the harbour and snowflakes in the mountains. Each stop has its own music. Tap the ground or steer to leave the march and explore where you are.

Look for a flag in Friday’s letter on days 19, 33, 40, 47, 54, 61 and 68. Finish the parade to open the next road and its map destination three days early. The new stop joins your next march, even if you lead again that afternoon. If you miss it, the road opens on Monday as usual. The Harvest Supper, Spring Festival and Harvest Home still have full parades with animal friends.

Open **Backpack → Music → Songs** to choose a picture. **Listen** plays the tune. Follow the gold arrow at your own pace. Each different song you finish opens another until the book has twelve.

At dusk, follow the road between the bakery and workshop and sit on the bench overlooking Bellhaven.

## The first day

Read the letter by the cottage door. Follow the bluebird's gold line to Miss Miriam. After planting beans, look for the table picture, then the hens. Tap the corner note to call the guide again. The game remembers anything you already did. Pause beside something interesting to see what you can do there, or tap it directly.

The game starts with the device voice off, including on devices that had the old default. Music, animal sounds and captions stay on. Tap a picture in a word activity to see its name. To opt into a local reading voice, open **Settings** and turn on **Read words aloud**.

| Required (VERTICAL_SLICE.md) | Where |
|---|---|
| Begin at Home, receive Miriam's Invitation | Letter on the stand by the cottage door (`home_region.gd`, `content/invitations/`) |
| Walk to the Garden, talk with Miriam | `garden_region.gd`, `content/dialogue/miriam.json` |
| Gardening activity: seed spacing + counting with self-correction | `content/activities/garden_bean_row.json` (spacing stick → three seeds per hole) |
| Planted bed persists and grows | `garden.bed_1` world fact; sprouts on day 2, seedlings on day 3, climbing plants after |
| Practical-life activity reusing the framework | `content/activities/home_set_table.json` (placemat outlines) |
| Chapel/Atrium with a Scripture material | `chapel_region.gd`, `content/activities/good_samaritan.json` (listen, wonder, retell, put away; never scored) |
| Chapel feels different | World "chapel" mood: dimmer warm light, a separate, quiet synthesized soundscape, quieter HUD, tabletop framing |
| Journal / Invitation flow | Journal records letters, the child's work, and optional real-world invitations |
| Save, quit, reload | Versioned save (`SaveService`), restored world facts, journal, discoveries and position |
| Village path, ambient villagers and animals, Bellhaven in the distance | `village_region.gd`, `valley_region.gd`, `bellhaven_vista.gd` (see it from the overlook north of the village) |

Also included: rest-until-morning day advance, an illustrated map that offers travel only to discovered places, settings (text size, read-aloud, less motion, easier dragging, volumes), and a gated grown-ups page with plain-language observations (never grades, never inferences about faith).

## Tests and checks

The [ToshiroPlay playtest](https://toshiroplay.com/play/the-good-garden/) has a separate release step. Check the revision on the player or in [current.json](https://toshiroplay.com/play/the-good-garden/current.json). To publish an approved build, follow the [release and rollback guide](https://github.com/Dsoto1/toshiroplay/blob/main/docs/playtests.md) using the tested commit on `main`. Keep the same host and browser profile when checking a saved garden.

The **Tests** workflow runs on pushes and pull requests. A push to `main` or a
manual run also exports a single-threaded Web release after the checks pass.
Download `goodgarden-web-<commit SHA>` from the run within 14 days. Serve the
whole artifact over HTTPS, including `licenses.txt`.
The page in `html/shell.html` uses Godot's exported splash. It grows a flower
as the game downloads. The [art notes](assets/boot_splash/README.md) explain
how to update the painting and the flower.

On Ubuntu x86-64, run `bash tools/build_web.sh` to rebuild `build/web/`, or
add `--test-only` to skip the export. The script verifies the official Godot
4.3 downloads with SHA-512. Set `GODOT` to your local Godot 4.3 executable
to skip downloads if you already have the matching Web templates installed.

For an audio smoke test, install Python Playwright and its Chromium browser,
then run `python3 tools/check_web_audio.py` against the finished export.
Set `CHROMIUM` to use a system Chromium executable. This checks the meadow
sound at the browser output in a fresh profile. Headless Godot tests alone
cannot detect broken Web Audio routing.

```sh
# Unit tests plus an end-to-end playthrough of the required flow
godot --headless --path . res://tests/test_runner.tscn

# Content validation only (ids, references, effect tokens, speakers, asset manifest)
godot --headless --path . res://tools/validate_content.tscn
```

On a fresh clone, run `godot --headless --path . --import` first. It waits for Godot to finish importing assets and building the class cache. Both test commands exit non-zero on failure. The save compatibility test intentionally logs `ERROR: SaveService: save is from a newer version (99)`.

To render review screenshots (needs a display or Xvfb):

```sh
xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 \
  res://tools/screenshot_tour.tscn -- --out=/absolute/output/dir
```

## Assets

Art is mid-transition from placeholder to final:

- **KayKit (CC0)** models dress the built world: village buildings, mills, fields, fences, everyday props, cottage and Atrium furniture, tableware, and the distant Bellhaven skyline. They're a subset of three packs by Kay Lousberg.
- **Quaternius Stylized Nature MegaKit (CC0, free Standard edition)** provides the greenery: trees, pines, twisted landmark trees, bushes, ferns, grass, flowers, mushrooms, rocks and stepping stones. Large textures are downscaled to 1024 px for tablets, and foliage gets a palette tint (`tint` in `assets/props.json`).
- **Blending and lushness:** a shared storybook shader set lights every source the same way and grades each pack toward one palette. Procedural buildings, paths and soil get painted world-space patterns. Dense instanced meadows (grass, clover, wildflowers) grow everywhere except floors and paths, and leaves, grass and the river move gently unless "Less motion" is on. "Less scenery detail" in Settings thins the meadows for older tablets.
- Every imported file is listed in `assets/third_party/manifest.json` and summarized in `docs/design/THIRD_PARTY_ASSETS.md`.
- `assets/props.json` normalizes every imported model (scale to metres, pivot, collision). Regions place props by name with `Props.place()`, so swapping a model is a data change.
- **Quaternius LowPoly Animated Animals (CC0)** provide the sheep and lambs, cows, horse, pigs and village pug. They breathe, walk and hop. The child can pet them and the cats, and scatter grain for the hens.
- **Still custom or procedural** (the identity pieces ART_DIRECTION.md says should be custom): the cottage shell, Chapel and Atrium shelves, the child's raised beds, the characters, and the activity boards and UI art.
- **Sound:** CC0 recordings from **Kenney** (placing pieces, footsteps on grass, wood and stone) and **Freesound** (meadow birds, a wood stove at home, the river, waterfall and fountain, sheep, hens, cows, pigs, the dog and the cat, page turns). Petting an animal adds a soft synthesized sparkle of notes. Water and animals are placed in the world, so they grow louder as the child walks closer. The Chapel's quiet pad and the gentle "finished" chime stay synthesized, and any sound without a recording falls back to a synthesized one. Credits: `assets/third_party/audio/freesound/CREDITS.txt`.

The content validator fails if any file under `assets/third_party/` is missing from the manifest, or if a catalogued prop's model is missing.

## Review status

The Good Samaritan retelling and wondering questions are an **original draft** written for this prototype (`review_status` in the JSON). Scripture wording, curriculum and child-safety choices need qualified theological, educational and privacy review before any release, as the design docs require.

## Screenshots

Rendered with the software renderer by `tools/screenshot_tour.tscn`. Art pass: KayKit props and Quaternius greenery; characters and identity buildings are still placeholder.

| The stone bridge and the waterfall |
|---|
| ![](docs/screenshots/09b_bridge_waterfall.png) |

| Miriam's garden | Spacing the bean row | Bellhaven from the overlook |
|---|---|---|
| ![](docs/screenshots/04_garden_miriam.png) | ![](docs/screenshots/06_spacing_check.png) | ![](docs/screenshots/11_bellhaven_vista.png) |

| The Good Samaritan (Atrium) | Day 2: the beans have sprouted |
|---|---|
| ![](docs/screenshots/13_story.png) | ![](docs/screenshots/16_day2_sprouts.png) |

| The cast | Mid-stride (smooth skinned bodies) |
|---|---|
| ![](docs/screenshots/lineup_front.png) | ![](docs/screenshots/lineup_walk.png) |

| The child and Miriam | Neighbours at the fountain |
|---|---|
| ![](docs/screenshots/04b_characters_closeup.png) | ![](docs/screenshots/10b_village_people.png) |

| Talking with Miriam | The village |
|---|---|
| ![](docs/screenshots/05_dialogue.png) | ![](docs/screenshots/10_village.png) |

| The cottage | The chapel |
|---|---|
| ![](docs/screenshots/11c_cottage_outside.png) | ![](docs/screenshots/11b_chapel_outside.png) |
