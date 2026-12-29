# The parent journal

For lead review, 29 December. Game code `029fa2b` on `codex/parent-storybook` from `2a67bb8`. These are Godot captures of fictional families in temporary gardens. The two pictures below show the same child on the same garden day.

| Before | Overview with the child's own season |
|---|---|
| ![Earlier Overview with plain rows](parent-storybook/before.jpg) | ![Anna's winter garden, three meters and her schedule](parent-storybook/overview.jpg) |

## What has my child done?

In **Pause → For grown-ups**, choose a child at the top left. The picture follows that child's season and chapter. Under it, the three large areas are buttons. You can open them on **Overview** and **Progress**.

| Tap | What fills the bar | What opens |
|---|---|---|
| Sun · gold | Current story day out of the last garden day | This chapter and the next, with day ranges |
| Seedling · teal | Distinct activities finished at least once, excluding quiet moments | Completed work, with a way back to this child |
| Map · blue | Reachable regions visited on the world map | [Visited and still to visit](parent-storybook/regions.jpg) |

Tap the sun or map again to close it. The separate purple bar under **Today** fills as planned work is marked done. It leaves out skipped work and disappears on an empty day. The date here is the family's calendar date. **Try a day** and **Preview Learning Orchard** use a sample garden with its own progress.

## From one subject to a specific skill

![Progress for the same child with a picture and a count beside each subject](parent-storybook/progress.jpg)

In this example Anna explored 25 of the 42 available math skills. She demonstrated 14 independently (solid teal) and encountered or practiced 11 others (striped gold). The remaining 17 are the unfilled part. The 91 new lessons are separate. A skill may turn up in several lessons and a lesson may draw on several skills.

Tap **Math → Number** to see the steps. Each skill has a written description of the evidence. Future topics stay available for family assignments and are left out of the totals until they have work in the game. Bible stories have their own record of stories heard. There is no grade for faith or comparison between children.

| Math | Number |
|---|---|
| ![Skill groups in Math with matching bars](parent-storybook/math.jpg) | ![Number skills with individual marks and labels](parent-storybook/number.jpg) |

[Large print in portrait](parent-storybook/portrait.jpg) · [Large print in landscape](parent-storybook/large.jpg) · [A new garden in spring](parent-storybook/spring.jpg)

## Integration

- The same six sections, planner, parent gate and save format remain. The overview and progress summary share `journey_meters()` in `scripts/ui/academy/academy_page.gd`. Counts read the selected child, including a sibling whose garden is closed.
- The seasonal scene, orchard trees, bluebird and stamps use existing art. The fills and binding are static Godot controls. No new animation loop, shader, material, save migration or gameplay asset. The review images are in a folder with `.gdignore`.
- On a physical tablet, still check the large print controls with a long name, switch gardens, tick and undo an assignment, and open a subject. Verify that a finger can scroll without opening a card. Check VoiceOver in Safari separately.

## Testing

Run after the normal Godot 4.3 import. Use a fresh user directory for each run. The walk creates sample records, goes directly into the parent pages, sends screen touches, checks horizontal fit and saves pictures.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 1024x768 --audio-driver Dummy res://tools/parent_walk.tscn -- --out=/tmp/parent
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 768x1024 --audio-driver Dummy res://tools/parent_walk.tscn -- --out=/tmp/parent-large --large
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . res://tools/validate_content.tscn
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

**Observed on Linux with Godot 4.3, using simulated screen touches and Mesa software rendering**

- Parent walk passed at 1024×768 and 1280×720 with normal text, and at 1280×720 and 768×1024 with 1.6× text. It checks the tap targets, opens and closes both detail lists, returns from completed work, drills into Math and Number and checks horizontal fit.
- The separate `tools/picture_walk.tscn` run passed at 1024×768 with a disposable save. It opens the pages from play and checks that a later sample day leaves the child's Saturday and work intact.
- The parent group passed 874 checks. That includes 20 new checks for the skill fills, today's assignments, sibling changes and the new paths through the three meters. Content validation found zero problems across 225 activities, 253 day entries and 10 dialogues.
- Full suite on `029fa2b` passed 10,040 checks plus the count guard (10,041 total, zero failures, exit 0). The log contains dummy renderer, scene tree and shutdown diagnostics along with the deliberate save error cases. No GDScript errors appeared. Keep the count floor at 10,040 when testing this branch alone and reconcile it against the combined run at integration.
- These are desktop checks. Physical touch latency, browser rendering and screen readers still need a device pass. The preview ran without the Linux speech service.

## The lead's review

![Regions on the Overview, the Progress summary, a planned lesson ticked off, and the Number skills, in the browser build](parent-storybook/lead-together.jpg)

*Chromium, by touch, 1024 × 768, a throwaway garden.*

29 December. Merged and live as `5be14b9`. The look is as this branch made it.

- **Changed for speed, not for the eye.** The weave behind the menu was drawn dot by dot: 383 of the 552 drawing calls on Progress. It is one call now, and the pages take 111 to 172, about what they took before the redesign. The seasonal scene and the subject trees are read while a grown-up holds the gate.
- **First opening,** simulated, 1024 × 768, two runs each: 69 and 75 ms in the version live before, 151 and 173 ms on this branch, 111 and 123 ms now. Later pages take some 10 to 20 ms more than before. The pages use 15 MB of textures, before 7 MB.
- **The suite:** 10,040 checks and the count guard, no failures, here and on GitHub. This is also the combined count. Content validation found nothing.
- **Walks:** the parent walk in all four shapes, all 55 pictures of the Academy preview, and the walks of the map, the square, the scrapbook, the market, the lanes and the doors.
- **By touch in Chromium,** through the real gate: all three meters, Completed work and back, Math → Number, a lesson added, ticked and unticked. **Try a day** opened its page and the child's garden was unchanged to the letter. A finger that starts on a meter or a subject card scrolls the page and opens nothing.
- **Large print** with a name of fourteen letters fits in portrait. In the menu the name lost its last letter; since `f58deea` it gets letters just small enough to stand there whole. Shorter names keep their size. Eight checks came with it (10,048).
- **The Web build** opened a new and a saved garden with sound and kept both after a reload. The download grows by about 12 KB.
- **Still open:** a real iPad, and VoiceOver in Safari. Everything here is simulated.
