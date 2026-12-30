# A child's progress in six pictures

Live on [ToshiroPlay](https://toshiroplay.com/play/the-good-garden/) in the sample garden on 30 December 2026 as `0ac98f7`. [Tests and web build](https://github.com/Dsoto1/goodgarden/actions/runs/52664532281) · [Publication](https://github.com/Dsoto1/toshiroplay/actions/runs/52665642510). Previous release `f58deea`.

Game code `145afb8` on `codex/orchard-storybook` from `859250a`, the live game `f58deea` plus notes. All pictures are Godot captures from disposable gardens. [Design and navigation](../design/ORCHARD_PROTOTYPE.md).

## One choice, then play

The old Numbers pages asked children to interpret [picture tokens](learning-book/tokens.jpg) and a [branching map](learning-book/before.jpg). The new cover puts all six subjects on the screen together. A tap anywhere on a picture, label or meter has the same effect.

![The learning book, with six pictures and a key for exploring and working independently](learning-book/cover.jpg)

Choose **Numbers**. The wide green invitation starts one activity. A child who wants to pick something else can tap **Counting** instead. All the named skills have their own picture or number clue. Finishing a game updates the record. If a topic's fill changes on the way back, it grows once over 0.48 seconds. Reduced Motion shows the result immediately.

| Numbers | Counting |
|---|---|
| ![One suggestion to play above six topics](learning-book/numbers.jpg) | ![The first six counting skills, with status words and a More button](learning-book/counting.jpg) |

**Bible stories** opens a shelf of paintings with names and references. A child can start any story with one tap and return to the same page. Hearts mark stories heard. The case and the bread story remain available.

| Bible stories | Keepsakes |
|---|---|
| ![Six stories, one with a heart beside its reference](learning-book/stories.jpg) | ![Six keepsakes and the choice to display one at home](learning-book/keepsakes.jpg) |

[Portrait with larger text](learning-book/portrait.jpg)

## What a parent can try

Choose **Pause → For grown-ups → Overview → Preview learning book**. This enters a sample garden. The six pictures follow the same subject grouping and colors as the parent journal. The sample garden starts with its own history. The parent journal continues to report the selected child's actual work.

| The new button | The sample garden it opens |
|---|---|
| ![Preview learning book in the sample section](learning-book/parents.jpg) | ![A fresh sample with some skills explored](learning-book/sample.jpg) |

The gate remains in place for the release. Check whether a child can find Numbers, start a game, pick a different topic and find the cover again. On a real tablet check the first opening, the first math tap, the largest text, a canceled lesson and one completed lesson. Physical iPad and Safari checks remain open.

## Browser checks on the release

I verified `0ac98f7` in the live player in two fresh Chromium profiles on Linux. The first saved the morning letter even when I closed the tab at the instant the browser wrote it. After reopening, the journal had one entry and the invitation was cleared. I checked keyboard input, pause, backpack, browser audio output, fullscreen and rotation at 960 × 720, 720 × 960 and 1360 × 600. In the second I opened the parent gate, tapped Preview learning book, Numbers and Counting, then returned with My book. These screenshots show the published player with simulated touch.

| Live parent preview | Live learning book |
|---|---|
| ![The Preview learning book button in Overview](learning-book/live-overview.jpg) | ![The six subjects in the published sample garden](learning-book/live-book.jpg) |

### Completing a lesson in the local browser build

I exported the merged revision locally with Godot 4.3 after the GitHub artifact host denied the download. The [main workflow](https://github.com/Dsoto1/goodgarden/actions/runs/52664532281) passed and ToshiroPlay built the same revision from source.

In a fresh Chromium profile on Linux at 768 × 480, I used the parent preview, Numbers → Counting → More → Adding within 20 → Collecting the Eggs. I put four, two and three eggs in the baskets by touch, chose nine and tapped Done. The activity showed Play again. Back returned to page two of Counting. My book showed 21 of 42 explored, up from 20. The ordinary garden's stored revision and journal count stayed the same through the lesson.

| Collecting the Eggs | Back on the cover |
|---|---|
| ![The answer nine above three baskets in the browser game](learning-book/web-eggs.jpg) | ![A new teal segment in Numbers and 21 of 42 explored](learning-book/web-progress.jpg) |

Finish later in Stooking the Sheaves returned to Numbers. Opening a new skill counts toward Exploring even if the child sets the game aside. A completed activity and independent work have separate records. I also checked the cover, story pages and keepsakes upright at 560 × 840.

**Follow-up for activity prompts.** Godot logged `!is_inside_tree()` at `can_process` on touch advances in both activities, including Begin and Done in Collecting the Eggs. The keyboard advance was quiet. The book returned to the right place and the lesson worked. The shared prompt code in `scripts/activity/activity_workspace.gd` was unchanged in this release. Check the timing of removing a button during its own touch release before attributing a cause.

## Automated and rendered checks

Use a clean data folder for each run after importing with Godot 4.3. These commands use Linux paths.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 1024x768 --audio-driver Dummy res://tools/orchard_preview.tscn -- --out=/tmp/book --who=grown --trees
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 768x1024 --audio-driver Dummy res://tools/orchard_preview.tscn -- --out=/tmp/book-large --trees --text=1.6 --who=grown --level=older
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 1024x768 --audio-driver Dummy res://tools/picture_walk.tscn -- --out=/tmp/garden --orchard
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . res://tools/validate_content.tscn
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

- Simulated screen touches in desktop Godot with Mesa software rendering. All six activities opened and returned to the right subject at 1024×768, 1280×720 with 1.6× text and 768×1024 with 1.6× text. A separate 1280×720 walk used an empty record and checked the case and gifts. The walk from the game through the parent preview into Counting and back to the cover also passed.
- The full suite on `145afb8` ran 10,288 checks plus the count guard, 10,289 total, with zero failures and exit 0. The original floor was 10,048. The headless run still prints dummy mesh and scene diagnostics, deliberate save error cases and shutdown warnings. No script error appeared. Reconcile the floor with the combined suite if other branches also add checks.
- The Orchard group passed 482 checks, with 63 more for milestones. All 114 available skills occur once in the five practice subjects. The story shelf counts distinct stories heard. Tests also exercise the older map for diagnostics, the gate, lesson and story links, work completed and canceled, all three learning levels and a garden-only experience.
- Content validation found zero problems across 225 activities, 253 day entries and 10 dialogues. The captures reuse existing paintings and are excluded from game import.

## Tablet budget

The cover and topic pages reuse paintings and small atlases, including the village and scrapbook art. The book lays out on entry, page changes, record changes and resizing. It has no frame loop. Only a changed meter needs a short tween. The diagnostic map loads through `tools/orchard_map.gd` only in tests and optional probes. This also removes its gesture handling and advance loading from the child's page.

I ran three alternating pairs of the same headless probe on `859250a` and `145afb8` on this Linux worker. Another Godot test was running. Each number below is the median of three per-run **longest frames** in that window, in ms. A smaller number means a shorter pause in that window. This test measures CPU work only. It does not measure iPad drawing or the full time until a child sees the last button.

| Measured window | Previous | Book |
|---|---:|---:|
| First opening, 20 frames | 143.38 | 139.00 |
| Open again, 20 frames | 84.00 | 53.71 |
| Standing open, 60 frames | 35.39 | 1.98 |
| First Numbers choice, 45 frames | 81.33 | 68.99 |

The previous Numbers window opens the painted five pictures. The new one opens the suggested lesson and topics. First opening is roughly even. The three new Numbers peaks were 53.35, 68.99 and 147.58 ms. The slow one is worth checking on Safari before any decision to offer the feature outside the sample garden.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . res://tools/guardian_probe.tscn -- --only=learning --frames=60 --tier=low
```
