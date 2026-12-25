# The Learning Orchard

A map of what a child can learn in the garden: how the skills join, which work grows each one, and what a garden can honestly say about a child. This page is the design. The rest:

- [Curriculum inventory](CURRICULUM_INVENTORY.md): everything in the garden today, generated from the game's files
- [Gaps](CURRICULUM_GAPS.md): what is missing or uneven, in order of importance
- [Data and calls](CURRICULUM_DATA.md): the files, the ids and how to ask
- [Nine questions, answered](CURRICULUM_ANSWERS.md): the calls at work on a made-up garden
- [Handoff](LEARNING_ORCHARD_HANDOFF.md): what the lead, the Parent Academy and Astra need to decide or connect
- [Learning contract](https://github.com/Dsoto1/goodgarden/blob/claude/nifty-brown-a73kyb/docs/design/LEARNING_CONTRACT.md) (the lead's page, on the lead's branch): who owns the catalog, the record and the plan

## What it is for

A child wanders, helps and plays. A parent can look behind that and see an orchard: eleven trees, one for each subject, with branches that lean on one another. They can follow a branch as far as it goes, see which jobs and stories grow it, choose some, and read plainly what their child has done.

The orchard never steps between the child and the garden. No skill opens or closes anything. What "usually comes after" is advice for a grown-up, and a child who tries something early has done nothing wrong.

## How it is built

```
Subject ─ Strand ─ Skill ──"usually after"──▶ Skill   (often in another subject)
                     ▲
                     │ touched as checked · guided · practised · met
                     │
Lesson: a job, story, room, book, thing in the world, or something for home
                     │
                     └ when, where, which season, how to come to it
```

**155 skills in ten subjects, and 25 Bible passages.** 103 skills and 17 passages are in the garden today. The other 52 and 8 are *proposed*, and say what is missing. Whether a skill is there is worked out from the work that touches it. The file can't claim it.

**Most links are worked out, not written.** The map reads each board's own settings: how many groups, whether dots or numerals show, whether something is left over. When someone changes a number or adds a level, the map follows. Only subject knowledge that a board can't tell (this sorting job is about winter birds) is written by hand.

**A job may touch many skills.** Buying at the stall is money, counting and a list to read. 19 jobs already join three subjects or more, counting only what the child does.

**Levels.** First steps, Growing and Reaching, as the contract names them. Each skill says which it suits, and the map also knows at which levels the garden really offers it. A level can be chosen for each subject. Until the game can lay out Reaching, such a wish plays the nearest level it has.

## Finishing is not showing

This is the heart of the design. Twenty kinds of boards behave in two ways. Some wait for an answer. Others hand back every piece that doesn't fit, so any child who keeps trying will finish. Both are good work. Only one says something about understanding.

| How a lesson touches a skill | What finishing it alone can say |
|---|---|
| **Checked**: the child gives an answer, and it must be right | did it alone |
| **Guided**: wrong pieces come back at once | did it alone, only if the garden noted that nothing came back |
| **Practised**: the board helps, or there is no single answer | tried it |
| **Met**: seen or heard on the way | met it |

From these the map judges a skill, each time it is asked. Nothing is stored.

| State | Shown as | Needs |
|---|---|---|
| Encountered | Met it | opened, seen or heard |
| Attempted | Tried it | worked at it |
| Assisted | Did it with help | finished after "Show me" |
| Independent | Did it alone | once. One occasion, not mastery |
| Reviewed | Came back to it | alone on a second garden day |
| Applied | Used it somewhere else | alone in another lesson, with another board or in another place |

A child can have several at once: alone on Monday, with help on Friday. Every state keeps the occasions behind it, so a parent can ask why.

**What isn't known is said.** The garden doesn't note when words are read aloud by tapping, so skills that need the child's own reading stop at "tried". Work finished before the record began is "finished, and how isn't known". A skill only older work asks for isn't guessed when the level wasn't kept.

**No percentages, no totals of skills, no comparison.** A count appears only for a list that can be opened: "2 of the 15 sharing lessons". Suggestions come in an order, without the number that made it.

## Scripture

Scripture is a shelf, not a ladder. Passages have a book, chapter and verses, the place they hold in the whole story, and themes for gathering lessons. They have no levels and no skills.

The garden can say that a story was opened, heard to the end and retold with the figures. It says of understanding "not known", because it never asks. A parent may add their own words. Prayers, the quiet rooms and what a child says to God aren't read at all, and a test holds that.

Faith, prayer, kindness, honesty and a child's worth are never skills. The checker refuses them as names, and refuses any field called score, grade, stars or mastery.

Every story presentation is still a draft waiting for theological review, and so are the themes here. The eight proposed passages are suggestions for that review, not planned work.

## At home

44 invitations for home are on the map. A child may tick one, which counts as met. A parent may mark any lesson as done away from the screen, or one of their own. Their words stand beside the garden's evidence marked as theirs with the real date, and never turn into it.

## Units

A unit is a name and a list of lessons, as the family's plan keeps it. A parent can start one from a topic, a theme, a skill or a Bible chapter. The map shows what each lesson touches, whether it is there now and where. When it isn't, it offers up to three others for the same skills. Prayers and private rooms can't be put in a unit. Three samples are included: From Seed to Bread, Bees and Honey, and Life by the Sea.

## How it grows

1. **Now.** The map, the judgement, the planner, the checker and this inventory, with tests. Nothing in the game uses them yet, and nothing in the game changed.
2. **With the record and plan.** The Parent Academy shows real lessons with real evidence. This needs the lead's branch.
3. **With the third level.** The lead's new boards fill in tens and ones, the clock, fractions and multiplication. Each gets a rule, and its skill stops being proposed.
4. **The living orchard.** Astra designs what the child sees. My suggestion is to grow it from things done, never to show bare branches as something the child lacks.
5. **New subjects from the gaps**, in the order of the [gap report](CURRICULUM_GAPS.md), each tried with a family before the next.

## Cost

The files aren't read when the game starts. The first page that asks reads them, everyone shares that copy, and it is freed when the last page closes. On the build machine that takes about 0.1 seconds and 3 MB. A tablet will be slower and hasn't been measured. Nothing runs from frame to frame. An open page can listen to the garden's notes as they are written.
