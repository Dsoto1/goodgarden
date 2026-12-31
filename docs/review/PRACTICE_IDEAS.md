# Practice together

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Choosing a level](GARDEN_LEVELS.md) · [Trying the next level](SUBJECT_LEVELS.md)

In your child's garden, open **Pause → For grown-ups → Overview**. Look for **Practice together** and choose **Review**. If several subjects have suggestions, open **Learning ideas** and pick a subject. You can also find the invitation in **Settings → Learning**. It appears only when the garden has a suggestion for the selected child.

![A practice idea in Parent Academy](practice-ideas/overview.jpg)

Anna asked to see how to share bread, then how to share seeds on another garden day. Her grown-up can see both examples underneath the practice ideas. They might try sharing blocks with two toy friends right there at home.

![Sharing equally at First steps, with two practice activities, a game with blocks, and the two garden days that prompted the idea](practice-ideas/sharing.jpg)

- **Preview** opens the actual activity at the child's subject level. Have a look and come back. It leaves the garden alone.
- **Schedule** opens the usual choices. Check who it's for, choose a day and decide how to offer it. Only **Assign** adds the lesson.
- **Not now** waits for fresh work. **Undo** brings the invitation back after either decision.

![A preview of Bread for Every Family with five baskets and bread to share](practice-ideas/activity.jpg)

![Choosing Tomorrow and Optional before assigning](practice-ideas/optional.jpg)

[After assigning](practice-ideas/assigned.jpg) · [After Undo](practice-ideas/undo.jpg)

There is no change to the child's level and nothing interrupts play. The child may have liked watching a demonstration, been curious, or wanted help. A parent can decide what fits.

## How a suggestion appears

The garden looks back up to 28 **garden days**. It looks for two different days when the child used **Show me** and finished work on the same identifiable skill at the current subject level. The activities can be different. A single busy day counts once. Reading aloud, putting a piece back, a break, unfinished work, parent previews and manual checkmarks cannot create this suggestion. Stories and prayers are excluded.

A later independent finish on the skill clears that pattern. A review decision waits for fresh work in that subject. When there is a choice between practice and moving up for the same subject, practice takes priority. There can still be practice ideas at Reaching.

One or two activities come from the lesson library. Each must teach the skill in its regular version at the child's level. The garden skips lessons already in the plan, including Unscheduled, and prefers a different activity from the two examples. When there is no suitable match it stays quiet.

On a longer lesson, the local notebook can now remember which numbered part was demonstrated. The parent sees that number next to the day. The game skips unclear older notes. It keeps no answer, attempted word or finger position for this feature.

[Portrait layout](practice-ideas/portrait.jpg) · [Large text in landscape](practice-ideas/large.jpg)

## How to check it

For the tablet examples, run `tools/parent_walk.tscn` at 1024 × 768 and again with `--large` at 1280 × 720 and 768 × 1024. The walkthrough supplies two requests on garden days 103 and 104. Check the name, skill, activity controls and buttons, then assign and undo. These are test gardens.

The pictures and checks below describe the original release. [Straight to play](ACTIVITY_STARTS.md) has since removed Next and Begin from hands-on lessons, including practice previews.

The browser examples use a separate disposable garden on days 2 and 3 in a 768 × 432 Chromium viewport with touch enabled. Six example observations were loaded. Review opened from the parent gate. Next and Begin showed the five baskets in **Bread for Every Family**. Closing the preview left the record untouched. Choosing Tomorrow and Optional made no assignment until **Assign** was pressed. That added one lesson, with a Math review on day 3 and the level unchanged. **Undo** restored the original plan. **Not now** recorded the decision without an assignment. Its Undo worked too.

Godot 4.3 logged the existing [preview warning](SUBJECT_LEVELS.md) from `can_process` while advancing the introduction. The activity opened and the return worked. These checks use simulated touch. A physical iPad and Safari remain untested.

The [branch tests](https://github.com/Dsoto1/goodgarden/actions/runs/52879064318), [main build](https://github.com/Dsoto1/goodgarden/actions/runs/52879675901) and [ToshiroPlay release](https://github.com/Dsoto1/toshiroplay/actions/runs/52880478879) use [87b4f7a](https://github.com/Dsoto1/goodgarden/commit/87b4f7aebc29c64e534c862eff41b1ab533053fb). The local Godot 4.3 run validated 225 activities and completed 10,466 checks including the count guard with zero failures. The single-threaded web build passed. The headless run printed the usual dummy renderer and test fixture diagnostics, with no script errors. This change adds no new art, materials, shaders or per-frame work.

## On ToshiroPlay

The public page and iframe both served 87b4f7a. In a fresh Chromium profile I chose Growing and closed the tab immediately after the first letter saved. Reopening restored the level, read letter and journal entry. Walking, keyboard focus, pause, audio output, fullscreen and rotation passed.

In a second disposable profile with two sample lessons, I used the parent gate, reviewed **Sharing equally** and selected **Bread for Every Family → Tomorrow → Optional**. The plan stayed empty until Assign. It then contained exactly one lesson, with no level change. Undo restored the suggestion, empty plan and six observations.

![The live practice review in the ToshiroPlay player](practice-ideas/live.jpg)
