# From an invitation to the first move

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Parent Academy](../design/PARENT_ACADEMY.md) · [Practice together](PRACTICE_IDEAS.md)

**31 December 2026.** A child who has chosen a job should be able to try it right away. Keep a real choice about helping, give the first instruction alongside the pieces and let the child ask for a demonstration.

## A job in the village

On the first morning, read the letter and visit Miss Miriam. Her greeting includes the child's name and the invitation to plant. **Yes, please!** opens the row of beans. **No, thank you** leaves the child free to explore.

![Miriam offers the child a choice](immediate-start/miriam.jpg)

![The measuring stick and bean row are ready](immediate-start/garden.jpg)

Tap the stick, tap one of the pegs, then tap the mark in the soil. Dragging a peg also works.

![After measuring, Anna has placed her first peg](immediate-start/placed.jpg)

Captain Mara has two jobs. A boat and a fish help the child choose. The picture below is a close view of the dialogue panel from the enlarged-text layout test.

![Load the ship, sort the catch or come back another time](immediate-start/mara.jpg)

## A lesson from home

An adult can use the planner to offer **Bread for Every Family**. The letter keeps one planned activity and its **Start** button together. **Later** leaves it unfinished. A parent can also write a message without a lesson. In that case there's nothing to launch.

![The garden job and one planned lesson on the same letter](immediate-start/letter.jpg)

One tap on **Start** brings up the baskets. The first prompt is “Share the loaves so every family has the same.” Try tapping a loaf, then a basket. **Show me** is there if the child wants help.

![Bread for Every Family is ready after one tap on Start](immediate-start/bread.jpg)

![The first loaf is in a basket](immediate-start/loaf.jpg)

If the morning letter is already read, a note from home can offer the lesson. The note uses the same buttons. Parents can preview the invitation safely in the Academy.

![A note from home with Start and Later, enlarged text](immediate-start/note.jpg)

## What stays

- The ten village conversations have 37 ways to accept jobs. A pictured answer starts the chosen activity. When a greeting leads directly to a simple job question, the two share a page. Meeting actions, names, other conversations and the option to decline stay in place.
- 209 activities open on a playable step, including three at mealtime. All 16 reflective Bible stories keep their illustrated opening and story pacing. Story paintings can still load during the cover.
- Lesson levels, prerequisites, completion rules, the child's work and the parent's practice records use their existing paths. The first action alone does not earn a completion. **Finish later** still explains when leaving means starting over.

## Checks

The Godot 4.3 release run validated 225 activities, 253 days and ten dialogues. It passed 10,479 checks including the count guard. The minimum before the guard rose by 13 to 10,478. The web export uses the single-threaded template. No new artwork, materials or per-frame work.

The layout sweep inspected 1,788 screens and 654 dialogue panels per shape at 4:3, 16:9 and portrait 3:4 with zero layout errors. It covers three learning levels and both text sizes. It now inspects the first playable step. The touch tests included **Later**, both job responses, the measuring stick, the bread tray and a basket. The Captain Mara panel and note pictures used isolated game controls. The screenshots with Miriam are from a local web build in 960 × 600 Chromium with touch enabled and a disposable first-day save beside Miriam after reading the letter. Tapping her, choosing Yes, measuring and placing the first peg worked in the village.

On the published ToshiroPlay build, a fresh disposable garden kept its level, first letter and journal entry across an immediate close and reload. The browser check also exercised walking, audio, the journal, pause, full screen and rotation.

In another isolated Chromium profile, a first-day garden with one lesson from home opened the public build in a 768 × 790 window. The letter, bread, first loaf and return images are from its game frame. **Start** went directly to the five baskets. I gave each family three loaves using touch. The lesson was still planned at the last loaf. **Done** marked it complete. After the closing lines the cottage reappeared with the day's bean planting still available. A separate local web run checked that leaving after one loaf kept the assignment planned.

![Back in the cottage with Bread for Every Family complete and the garden job still waiting](immediate-start/returned.jpg)

**Resolved in the [finish update](RIVER_FARM.md).** The following describes the earlier build. In this lesson Greta's second closing line mentions a week in Bellhaven and Lantern Night even if an adult assigns it on the first day. Review story-specific endings in standalone practice. Godot 4.3 also logged `can_process` with `!is_inside_tree()` on Done and the two closing taps. This was previously seen on [advancing a preview](PRACTICE_IDEAS.md). Here it did not occur when opening the lesson or moving pieces. Completion, saving and return worked. The browser used simulated touch on Linux. Check the same steps on an iPad with Safari.

[Branch checks](https://github.com/Dsoto1/goodgarden/actions/runs/52887264589) · [Main build](https://github.com/Dsoto1/goodgarden/actions/runs/52887980076) · [Release](https://github.com/Dsoto1/toshiroplay/actions/runs/52888780973) · [Tested code](https://github.com/Dsoto1/goodgarden/commit/caafc7c80dd05cdb67d3f85359784431dde84a9a)
