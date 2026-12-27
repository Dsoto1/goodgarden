# A walk through the painted Orchard

> **Integrated on 26 December** as the front of the one Learning Orchard, in the trial garden: [how it is now](../design/ORCHARD_PROTOTYPE.md).
> *Keepsakes* opens the case as painted, with what the child has really earned, and *Display at home* puts a piece on the shelf over
> the bed. All six can be earned ([how](../design/MILESTONES.md#astras-six-pieces)). Two things differ from the text below. *All the trees* leads to the wide orchard with every subject. The standalone tool is
> gone: `tools/orchard_preview.tscn` shows these pages, and its checks are in `tests/orchard.gd`.

Godot 4.3 preview for the Lane A lead. Based on main `0a986f8`. Compare the [approved studies](https://github.com/Dsoto1/goodgarden/tree/codex/orchard-art/docs/review/orchard-art). The game uses clean paintings with independent controls. The studies themselves stay on the reference branch.

| Godot captures | Wide | Tablet | Upright |
|---|---|---|---|
| Choose a tree | [Meadow](painted-orchard/1280x720/meadow.jpg) | [Meadow](painted-orchard/1024x768/meadow.jpg) | [Meadow](painted-orchard/768x1024/meadow.jpg) |
| Follow the bird | [Numbers](painted-orchard/1280x720/branch.jpg) | [Numbers](painted-orchard/1024x768/branch.jpg) | [Numbers](painted-orchard/768x1024/branch.jpg) |
| Work and story | [Sharing](painted-orchard/1280x720/sharing.jpg) | [Sharing](painted-orchard/1024x768/sharing.jpg) | [Sharing](painted-orchard/768x1024/sharing.jpg) |
| Six sample awards | [Case](painted-orchard/1280x720/case.jpg) | [Case](painted-orchard/1024x768/case.jpg) | [Case](painted-orchard/768x1024/case.jpg) |

## Try the actual UI

Run from the repository root with a Godot 4.3 project import. Use a graphical display. The second command exercises the view with injected screen touches and exports a capture of each page. Omit `--out` to explore by hand.

```sh
godot --path . res://tools/painted_orchard.tscn
godot --path . --resolution 1024x768 res://tools/painted_orchard.tscn -- --touch --still --text=1.6 --out=/tmp/painted-orchard
```

The standalone tool sets up an isolated practice garden. It shows six samples and previews a selection without awarding or saving a pin. Do not instantiate the tool inside a real garden.

- Touch any tree or its sign. Numbers begins on the first five pictures. Keep growing picks a suggestion using the existing model. Earlier and More reach the remaining skills. A tap moves the bird and shows the selected skill's name. Try it launches the first lesson returned by the model. No pinch or scroll is required.
- Reading opens one paired book. Sharing on the branch opens the same spread. Share bread opens `share_rolls`. Read together opens `five_thousand`. Its source file explicitly follows **John 6:1–14**, so the heading has changed from the draft mockup. Respect the story's editorial review flag. The Bible stories tree still opens the prototype's five stories from Mark.
- The case uses one atlas. Its six keys in display order are `apple`, `book`, `oak`, `bird`, `tools`, `bookmark`. Use `painted_keepsakes.gd`'s static `picture(id)` for the scrapbook, unit ceremony or bedroom.

## Lead integration

Keep this in the adult-gated trial garden for review. No entry point in normal play has been changed. The existing prototype-isolation test is intact. Update that test deliberately for a trial-only entry and continue to check that ordinary play cannot reach a trial profile.

1. Add `scripts/ui/orchard/painted_orchard.gd` under a full-rect host with the game's theme and modal input handling. The two new scripts sit beside the other Orchard scripts to match the isolation check.
2. Pass a ready, already read OrchardBranch to `setup(model, earned_ids, allow_pair)`. Supply a unique list of known award IDs earned by this child. Pass false when the pair cannot be offered. The reading tree then routes to the shelf. This slice covers the existing math strand and a paired spread. Keep the broader curriculum browser accessible separately.
3. Connect `practice(activity, level)` to the existing allowed practice flow. Hide the view when practice starts. On return reread the same model, call `refresh(earned_ids)` and show the view. Preserve the selected skill. Connect `shelf` to the child's current library and `leave` to modal close. The host can route back actions to `back()`.
4. Connect `display_keepsake(id)` to your child's saved bedroom selection after checking ownership. The UI holds no award or family record. Reuse the lead's unit completion path. Test once-only awards, immediate close and reopen, plan replay, two siblings and backup restore. A bookmark remembers reading, never spiritual merit.
5. Verify new and saved gardens, lesson return, narration, applicable parental controls and the two tablet orientations on the integrated build. No publishing from this branch.

## Performance and coverage

Only the active painting is requested. Five skill controls at most are placed at once. No background processing loop, new shader or material. The existing Board suppresses 3D while visible. A short bird landing tween respects Less motion. Table edges fill extra space and portrait stacks the pages. The four Godot-imported textures together occupy about 1.6 MiB on disk with the same 0.82 lossy setting as the existing meadow. Decoded texture memory and browser download size are separate measurements.

The tool checks the five-story shelf, the paired book, paging, lesson launch and set-aside, return, the suggested route, an empty case, all six choices and the display signal. These are standalone graphical checks outside the shared suite's counter. The screenshots show Linux software rendering. Real iPad Safari, family persistence and integrated performance remain for the lead's test.

### Verification on this branch

- Simulated touch with text scale 1.6 at 1024×768 and 768×1024 with Less motion, plus 820×1180 and 1366×1024 with motion. At each size the Godot event path reached the real boards and the book, returned to the branch and selected the six samples.
- Pointer input at 1280×720 with regular text. These screens use the existing trial model, with no artificial progress beyond the standard test child.
- The changes live alongside the pre-existing prototype in `scripts/ui/orchard/`. The game's isolation test treats files in child directories as external callers. Keep the two scripts here. The first run caught that distinction and the existing test stayed unchanged.
- Godot 4.3 headless fixed-step suite on the final game and UI files reported 9,317 checks, zero failures. The standalone preview checks are additional. Headless output includes renderer diagnostics and the future-save rejection test. Graphical checks were run separately.
