# Choosing learning levels

Live on [ToshiroPlay](https://toshiroplay.com/play/the-good-garden/) as `7e099d2`, 30 December 2026. [Tests and web build](https://github.com/Dsoto1/goodgarden/actions/runs/52776486984) · [Publication](https://github.com/Dsoto1/toshiroplay/actions/runs/52777424184).

**New garden** — On the first page of My gardener, tap the padlock beside **Learning level**. Use the parent PIN or, without a PIN, hold the button for three seconds. Tap a level to return to the same gardener. The choice takes effect when you press **Begin my garden**. Back leaves the draft as it was. When a parent adds a sibling or confirms a restart, the picker opens right after parent approval.

| My gardener | Three starting points |
|---|---|
| ![The Learning level button above family setup](garden-levels/creator.jpg) | ![The three levels with ages and an example of each](garden-levels/choose.jpg) |

**Existing garden** — Choose **Pause → For grown-ups** and tap **Level** under the garden name in Overview. The same controls are in **Settings → Learning**. Open the child's garden to change their overall level. The dashboard follows the child selected in the menu.

| Level | Approximate ages | Examples |
|---|---|---|
| First steps | 5–6 | Counting with pictures and reading first words |
| Growing | 7–8 | Adding larger groups and reading half hours |
| Reaching | 9–10 | Fractions, elapsed time and reading letters |

**Level by subject** — For a child who loves fractions and is learning to read, try Reaching for Math and First steps for Reading and writing. Leave the other subjects on Overall. Later, [changing the garden's overall level](garden-levels/menu.jpg) updates the subjects that follow it. Choosing Overall again removes a subject's separate setting. A parent can also choose a level for an individual lesson. Bible stories have no difficulty level.

| Overview | Learning |
|---|---|
| ![Tap the current level on the season painting](garden-levels/overview.jpg) | ![Overall level and separate settings for each subject](garden-levels/learning.jpg) |

## Save behavior

The creator keeps a draft level outside the character profile. The final slot check still comes before any write. A confirmed choice sets the existing `family.settings.work_level` fact after the garden reset and before the first day starts. Skipping the choice preserves the previous default, including the first garden's legacy device preference. The bedroom mirror, backups, existing gardens and subject placements use the same data as before. The game stores no birth date or exact age.

## Checks

In a fresh Chromium profile on the published player, I chose Growing at setup, read the first letter and closed the tab as soon as it was saved. After reopening, the garden kept Growing and one journal entry. Keyboard input, touch, audio output, fullscreen and simulated rotation also passed.

Godot 4.3 ran 10,315 checks including the count guard with zero failures. Content validation found zero problems in 225 activities, 253 days and 10 dialogues. All three parent walks below passed. The suite exercises cancellation, sibling setup, the first save, the bedroom mirror, two different children in Overview and a Math override across changes to the overall level. The headless logs include the usual dummy renderer and shutdown diagnostics.

The pictures above come from one disposable garden in a Linux Chromium browser at 768 × 432. The new garden began at Reaching. I opened Learning from Overview, chose Growing for Math, then changed the overall level to First steps. Math stayed at Growing. Reading and writing followed the new overall level. The last picture shows the result. Physical iPad and Safari checks remain open.

In a separate Godot check with a fresh profile, I created Fern at Reaching, set a parent PIN, then unlocked Add a gardener. The same approval opened the level picker for Pip. Starting Pip at Growing left every field of Fern's saved garden unchanged. Opening Fern again restored Reaching and Pip kept Growing.

The parent walk opens the creator, checks the parent gate, taps Growing and returns to the new gardener. It also opens Learning from Overview and checks its width. Use a separate data directory for each run with Godot 4.3.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1024x768 res://tools/parent_walk.tscn -- --out=/tmp/levels-tablet
XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 res://tools/parent_walk.tscn -- --out=/tmp/levels-wide --large
XDG_DATA_HOME="$(mktemp -d)" godot --resolution 768x1024 res://tools/parent_walk.tscn -- --out=/tmp/levels-tall --large
```
