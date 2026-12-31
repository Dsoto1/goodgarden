# When to try the next level

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Main tests and web build](https://github.com/Dsoto1/goodgarden/actions/runs/52822774772) · [Published revision 9eccf66](https://github.com/Dsoto1/toshiroplay/actions/runs/52823936027)

In your child's garden, open **Pause → For grown-ups → Overview**. If the garden has a suggestion, choose **Review**. You can also find it under **Settings → Learning**. The suggestions work in Free play, Guided and Homeschool. Nothing pops up while the child plays.

![A parent can review a Math suggestion on Anna’s Overview](subject-levels/overview.jpg)

In this example Anna counted, measured plants, continued a pattern and practiced telling time. At Growing she can try setting the clock to the half hour. The review lists the activities and the garden days when she did them. Open an activity for details or try **Preview** to play a familiar lesson at the proposed level without adding to her record.

![The suggestion, examples, preview and two choices](subject-levels/review.jpg)

- **Use Growing** changes only Math. Lessons that follow the Math setting use the new level. The garden's overall level and other subject settings stay as they were.
- **Keep First steps** keeps her setting and waits for fresh evidence from later garden days. **Back** leaves the suggestion for later.
- **Undo** reverses either decision. You can always [choose a level yourself](GARDEN_LEVELS.md) without waiting for a suggestion.

![Undo is beside the confirmation and the garden still shows First steps](subject-levels/approved.jpg)

## What counts

The parent review can also suggest [practice at the current level](PRACTICE_IDEAS.md). If practice and moving up would both be offered in one subject, parents see the practice idea first.

This is a prompt to take a look. A child may have worked with a sibling, asked a grown-up for help, or found a favorite activity easy. The game can't see that context.

The garden looks at up to five recent, comparable completions at the current subject level within 28 garden days. At least four, including the latest, must show work without in-game help. Those examples must cover at least three different lessons across three or more garden days, and at least two skills. Maps uses several routes because its directions have one skill at each level.

Only one completion of the same lesson per day can count. A hint or a returned piece during a repeat rules out that lesson for the day. Reading aloud does not establish independent reading. Missing levels, incomplete records, parent previews, lessons marked done by hand, stories and prayers never establish readiness. At least one example needs a different version at the proposed level that the subject setting would actually change.

The check runs in Parent Academy using records the garden already keeps. The child's plan remembers the last garden day a parent reviewed each subject. It stores no new scores, mistakes, birth dates or time spent. It never moves a child up or down on its own.

## Verification

The [Godot branch run](https://github.com/Dsoto1/goodgarden/actions/runs/52821926440) and the local release build cover the same commit, [9eccf66](https://github.com/Dsoto1/goodgarden/commit/9eccf66bd82b39c47106108461a2de7574ac6555). The local build ran 10,377 checks including the count guard with zero failures. Validation covered 225 activities, 253 days and 10 dialogues. The headless renderer logged its usual missing shader globals and dummy mesh messages. There were no script errors.

The screenshots above come from a disposable garden in the Chromium web export at 768 × 432, with four example lesson records. I opened Overview through the parent gate. Preview opened A Day at the Monastery at Growing. Returning left the level, placement and eight observation entries unchanged. Approving the change stored only the Math override. Undo restored the earlier settings. Keeping First steps stored the decision day without setting an override.

On ToshiroPlay, a separate fresh Chromium profile loaded 9eccf66. After choosing Growing, I closed the tab as soon as the first letter was saved. Reopening restored Growing and one journal entry. Input, audio output, fullscreen and rotation checks passed.

The parent touch walk also passed at 1024 × 768, 768 × 1024 and 1280 × 720, the last two at enlarged text. The automated checks include two eligible subjects at once, all five subjects individually, supported work, older saves, sibling isolation, the level cap and fresh evidence after a decision. Physical iPad and Safari testing remains open.

**Existing preview issue** — The Godot 4.3 engine logged `!is_inside_tree()` from `can_process` while advancing the introduction in the browser. I reproduced this on the previous code (`81bd4aa`, game revision `7e099d2`) by opening the same activity from the ordinary lesson preview and tapping the introduction. Both continued. Check focus when a prompt replaces its own button in `activity_workspace.gd` in a separate input pass.
