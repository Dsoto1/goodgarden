# Claude assignments for the cottage and garden

[Read the illustrated walkthrough](CURIOSITY_AT_HOME.md). These are proposed assignments. Sending a prompt starts that assignment. The first two can run in parallel in separate checkouts. The third is a joint playtest after the first two return their commit IDs. With two sessions, reuse either one for the joint playtest.

## 1. The kitten and the sunspot

```text
Work on Dsoto1/goodgarden in your own checkout. Fetch origin and start a fresh branch claude/cottage-sunspot from the latest origin/main. Read HANDOFF.md including “Claude and Codex side by side”, docs/ROADMAP.md, docs/design/GAMEPLAY.md and docs/design/CURIOSITY_AT_HOME.md. Own only the cottage discovery.

Build the amber curtain ornament and the kitten's sunspot. Tap the ornament and the light slips across the blue rug. Let the family's actual kitten notice, crouch, pounce and peek under one paw. Give a second tap a small variation. The child can walk away immediately. The ground stays walkable. If the kitten is outside, the light can play by itself. In rain or evening, respond with a droplet or glint appropriate to the scene.

Start with scripts/world/regions/cottage.gd, cottage_room.gd, home_region.gd, pet_follower.gd and pet_moments.gd. Follow the existing morning route, pet ownership and water-bowl visit. Never create another kitten, summon it through a wall, delay the letter or steal taps from the mirror, basket, table, pet or door. Preserve pet settings and the child's chosen look. Keep new logic local. No new UI, rewards, save fields, audio assets or always-running effects. Respect Less motion.

Add focused tests in tests/pets.gd or a helper it calls. Use a disposable garden. Check real taps, a normal morning, a walking cat, a cat outside, an interrupted chase, weather and Less motion. Follow the Godot 4.3 test and rehearsal instructions in HANDOFF.md. Coordinate shared generated files and the check count with the joint review. Leave the garden and shared input code alone.

Return the branch, commit ID, game captures, test results and anything unverified. Fetch before pushing your feature branch. Leave main and publication to the coordinator.
```

## 2. The garden pinwheel

```text
Work on Dsoto1/goodgarden in your own checkout. Fetch origin and start a fresh branch claude/garden-pinwheel from the latest origin/main. Read HANDOFF.md including “Claude and Codex side by side”, docs/ROADMAP.md, docs/design/GAMEPLAY.md and docs/design/CURIOSITY_AT_HOME.md. Own only the outdoor discovery.

Make one folded paper pinwheel with a brass centre among the daisies beyond the left edge of the child's garden. Let a blade reflect the chosen garden trim. Give the stationary wheel a generous touch target. A tap spins it, nearby daisies nod in sequence and a second tap adds a gentle push with a speed cap. Let it coast to rest. If the existing butterfly is already there, let it lift and return to a real flower. An empty garden should be fun on day one.

Start with scripts/world/cottage_garden.gd, seed_garden.gd and bloom_visits.gd. Preserve the original butterfly's weather rules and bouquet flight. No second insect, new job, tutorial, save fields, extra sound assets or reward. Keep all eight plots, pennants, sign, path and hen house accessible. Keep the new animation idle at rest and offscreen. Provide a still, visible response with Less motion. Leave the cottage, pet and shared input code alone.

Add focused tests in tests/cottage_garden.gd and tests/bloom_visits.gd as appropriate. Check actual touches with empty and full beds, rapid taps, harvesting mid-flight, changing trim, bad weather and Less motion. Follow the Godot 4.3 test and rehearsal instructions in HANDOFF.md. Coordinate shared generated files and the check count with the joint review.

Return the branch, commit ID, game captures, test results and anything unverified. Fetch before pushing your feature branch. Leave main and publication to the coordinator.
```

## 3. The first visit

```text
Review the two discovery branches in Dsoto1/goodgarden after the cottage and garden sessions finish. Read HANDOFF.md, docs/ROADMAP.md and docs/design/CURIOSITY_AT_HOME.md. Fetch origin. Verify the exact feature commits against the two handoffs. Combine them on a disposable review branch from current origin/main. Preserve unrelated work. If either branch is missing, stale or ambiguous, identify what is missing before combining. Do not push to main or publish.

Try two visits in disposable gardens. First ignore both discoveries, read the letter, walk outdoors, plant, water and leave. Then experiment in either order using touch alone. Check rapid taps, dragging past, leaving mid-pounce, opening a menu, sleeping, reloading, pet settings, switching gardens, weather, winter, an empty bed, a bouquet and Less motion. Check that ordinary targets and paths still work and no new task, score, duplicate pet or save dependency appears.

At tablet size, capture what the child sees before, during and after each response. Compare idle and active frame cost with the same camera and settings on main. Distinguish simulation from physical hardware. Follow the shared-file rules in HANDOFF.md. Reconcile tests/test_runner.gd MIN_CHECKS with the combined suite and regenerate assets/rehearsal.tres from the combined tree if required. Run the Godot suite and a browser touch check.

Return a short verdict with the exact commits reviewed, screenshots, measurements, any blockers, and steps to reproduce them. Identify the first confusing moment and the smallest fix. Keep observations separate from guesses about what children will do.
```
