# The Good Garden: theological and editorial review of the Christian and Scripture content

> **Status.** This is the review as written on 2026-12-12, before the fixes. What was changed since, and what is still open, is in [../REVIEW.md](../REVIEW.md) (part 1). Since then all MUST FIX and SHOULD FIX findings have been settled: S4 by a new story, "Jesus Calms the Storm" (Mark 4:35-41), S6 with a `prayer` flag on the feast graces (no "Done!" seal or confetti) and the day-82 job renamed "Go to the Harvest Supper", S7 by leaving stories out of the work counts on the grown-ups' page. The questions at the end are for the human reviewer. Line numbers refer to the files as they were then.

Independent review, 2026-12-12. This was a read-only review: no file in the repository was changed.

## Scope and method

- **Read first:** `docs/design/CHRISTIAN_FOUNDATIONS.md` and `docs/design/CHAPEL_ATRIUM.md` (the Atrium inspired by the Catechesis of the Good Shepherd, CGS).
- **The 15 Atrium materials** in `content/activities/`. Eight are new drafts: creation, noah, sower, nativity, jesus_and_children, zacchaeus, forgiving_father and empty_tomb. The other seven are good_samaritan, good_shepherd, lost_sheep, mustard_seed, leaven, fishers and five_thousand. For each one I read the title, `source.reference` and `source.note`, the intro, every segment, the wonderings, the journal line, the outro and its real-world invitation.
- **Everything else that speaks of faith:**
  - the bedtime prayer;
  - the graces at Sunday lunch, the Saturday picnic and three festivals;
  - all 36 Sunday letters and every weekday letter;
  - all ten dialogue files;
  - `content/world` (the library books, the Atrium shelf and the characters);
  - every other activity line that names God, Jesus, the Bible, prayer or a blessing;
  - the roadside travellers and the day files;
  - the grown-ups' page (`scripts/ui/parent_panel.gd`) and the observation log behind it.
- **How the retellings were checked:** each one was compared with the cited passage, using the Hebrew and Greek where it matters and NIV, NRSV, ESV, NABRE, RSV-CE and KJV as reference wordings.
- **Quotations** are shown as the child sees them, without JSON escapes. Severity follows the brief:
  - **MUST FIX:** wrong about Scripture, or doctrinally unsound.
  - **SHOULD FIX:** misleading, unsuitable for the age, or one-sided.
  - **CONSIDER:** wording or style.
- **Files changed while I worked.** `scripts/ui/parent_panel.gd`, `autoload/observations.gd`, `autoload/activity_runner.gd` and `scripts/main.gd` were edited after 18:20 UTC. The content files I cite did not change between 18:19 and 18:41 UTC. At 18:31 UTC I checked every quoted string again against the current files. Line numbers in scripts are as of that time. The findings below describe the files as reviewed; the next section says what has changed since.

## Status at 18:44 UTC: most fixes are already in

Between 18:41 and 18:43 UTC another session applied most of this report to the working tree. At 18:44 UTC I checked every finding against the files. All content JSON files still parse.

- **Applied as suggested (27):** M1, S1, S2, S5, and C1, C2, C4, C5, C6, C8, C9 (the Zacchaeus figure is now "short"), C10, C11, C12 (as one part), C13, C15, C16, C17, C18, C19, C21, C22, C24, C25, C26, C30 and C33.
- **Settled another way (4):**
  - C3: the softening is now disclosed in the note.
  - C7: the Gloria now reads "on earth peace to the people he loves", with a note on the critical text.
  - C28: the get-well card now reads "We are {pray}.", with the cards "praying for you" and "thinking of you".
  - C31: Sunday lunch is now "bread baked on Saturday, with butter and honey", so Mr. Tobias's "No baking today" stands.
- **Still open (12):**
  - **S3:** all 12 letters for days 7 to 84 still say "God rested on the seventh day".
  - **S4:** `inv_day_217` is unchanged.
  - **S6:** the day-82 job is still "Give thanks", the three prayer activities are still `"mode": "task"`, and `main.gd` line 486 still shows the seal after them.
  - **S7:** stories still add a "work" entry and an `activity_completed` record (`autoload/activity_runner.gd`, lines 72-74), and `parent_panel.gd` has not changed since 18:31.
  - C14 (left for the reviewer, as suggested), C20, C23, C27 and C29.
  - C32: the shelf is reordered, but `docs/design/CHAPEL_ATRIUM.md` still lists the old order.
  - C34: in progress. "neighbor" appears 38 times and "neighbour" 46; "traveler(s)" 6 times; "toward" twice.
  - C35: the capital "He" is still in the 12 Sunday letters.

## Summary

| Severity | Count |
|---|---|
| MUST FIX | 1 |
| SHOULD FIX | 7 |
| CONSIDER | 35 |
| **Total** | **43** |

**The eight MUST FIX and SHOULD FIX findings:**

1. **MUST FIX: `rw_blessing`.** "The Lord bless you and keep you" is presented as the way Jesus blessed the children. It is the priestly blessing of Numbers 6:24. The Gospels do not record what Jesus said.
2. **SHOULD FIX: nativity.** "Mary had her first child" renders Luke's "firstborn" in a way that takes a side on Mary's perpetual virginity.
3. **SHOULD FIX: lost_sheep.** The retelling rewrites what Jesus says in Luke 15:7, "one sinner who repents", as "one who is found". Repentance drops out, and the note does not say so.
4. **SHOULD FIX: the Sunday letters for days 7 to 84.** The game's week starts on a Monday, so Sunday is day 7. These letters tie it to "God rested on the seventh day". No Sunday letter says why Christians keep Sunday: Jesus rose on that day. The Empty Tomb material, meanwhile, uses "Sunday" for Matthew's "first day of the week".
5. **SHOULD FIX: `inv_day_217`.** The letter sends the child to the chapel to hear Jesus calm the storm. That story is not on the shelf or in the library.
6. **SHOULD FIX: `coast_supplies`.** "The sailors in the Bible trusted God on the wild sea." Jonah's sailors prayed to their own gods, the disciples were rebuked for their fear (Mark 4:40) and Paul's sailors tried to abandon ship (Acts 27:30).
7. **SHOULD FIX: prayer as a job.** On day 82, the letter's job "Give thanks" means writing the grace. Finishing it ticks the job off with confetti and shows a "Done! Giving Thanks" seal. The prayers at the Spring Festival and Harvest Home end with the same seal.
8. **SHOULD FIX: the grown-ups' page.** It counts Bible stories among "pieces of work finished" and lists them under "Done most often (n)". The same page says it only notes which story was chosen.

## What is already sound

- **Wondering and retelling.** Every wondering is an open "I wonder…" question. None is checked. Each story ends in free retelling.
- **No "Done!" after a story.** No seal follows a chapel story, and the observation log reports stories only as "chosen".
- **No morals added to the stories.** None of the 15 has a moral tagged on at the end. "Go and do the same" is Jesus' own command.
- **Hard parts handled gently and honestly:**
  - Jesus' death is named simply.
  - The flood's victims are implied, and the note suggests grown-ups talk about it with older children.
  - The Samaritan story explains the old enmity without blaming "the Jews".
  - The open ending of the Forgiving Father is kept.
- **Careful details:**
  - The Sower keeps Mark's order: thirty, sixty, a hundred.
  - The nativity follows Luke only, and the note says so.
  - The creation days and refrains are faithful.
  - The library's Psalm 23 even keeps the psalm's own shift from "he" to "you".
- **Choice for families:**
  - The get-well card offers a card that isn't a prayer.
  - Grown-ups can turn the bedtime prayer off.
  - The prayer and quiet time in the chapel are not recorded.
  - "Or the day you came home" (`rw_day_you_were_born`) includes adopted children.
- **The other uses of Scripture are accurate:**
  - Matthew 6:26 (bird feeders);
  - Matthew 25:35 (welcoming travellers);
  - Proverbs 11:1 (honest scales);
  - 1 Corinthians 3:6 (seed to bread);
  - Psalm 121:1-2 (mountain trail);
  - Genesis 8:22 (`inv_day_196`).

---

## A. Atrium story materials (`content/activities/`)

### `creation.json` (new draft)

**C1 · CONSIDER** · line 91 · `steps[0].wonderings[2]`
- Current: "I wonder why God said that everything was very good."
- Why: In Genesis 1:31, and in this retelling's own line 82, God *saw* that it was very good. God never *says* it. The question quietly adds to the text the child has just heard.
- Suggested: "I wonder why everything God made was very good."

**C2 · CONSIDER** · line 10 · `source.note` (seen only by reviewers)
- Current: "Day two keeps the text's own silence: "God saw that it was good" is not said of it."
- Why: This is true of the Hebrew (Masoretic) text. It is not true of the Greek Septuagint, which has "and God saw that it was good" at 1:8 and is the Old Testament of the Orthodox churches. The note should not treat one textual tradition as "the text" (see Q3). The child-facing text is fine either way.
- Suggested: "Day two follows the Hebrew text, which does not say "God saw that it was good" of it (the Greek Septuagint, used by the Orthodox churches, does)."

Everything else is faithful: the days, the refrain, the stewardship gloss (which the note discloses), the seventh-day rest and `rw_creation_walk`. "The Spirit of God" in 1:2 is open to reviewer choice (Q5).

### `noah.json` (new draft)

**C3 · CONSIDER** · line 46 · `steps[0].segments[1].text`
- Current: "God told Noah that a great flood was coming. "Build an ark, a big boat," God said. "Then go into it with your family, and take two of every kind of animal, to keep them alive.""
- Why: In Genesis 6:13 and 6:17, God says he will bring the flood. "A flood was coming" turns it into a natural disaster that God merely warns about. Yet the retelling keeps God's part in ending the flood (8:1) and in promising "never again" (9:11). Softening may be right for ages 5 to 10, but the note does not disclose it. Reviewers from every tradition will want to see this choice made on purpose (Q6).
- Suggested, if God's part is kept: "God told Noah, "I am going to send a great flood. Build an ark, a big boat. Then go into it with your family, and take two of every kind of animal, to keep them alive."" (36 words.) Otherwise, add to the note: "God's word that he will send the flood (6:13, 17) is softened to "a great flood was coming"."

**C4 · CONSIDER** · line 10 · `source.note` (seen only by reviewers)
- Current: "…the people lost in the flood are mentioned only gently, in the text's own words ("Only Noah and those with him in the ark were kept safe", 7:23)."
- Why: Genesis 7:23 says "Only Noah was left, and those with him in the ark". "Were kept safe" is the retelling's softening, not the text's own words.
- Suggested: "…mentioned only gently, close to 7:23 ("Only Noah was left, and those with him in the ark"), rendered "were kept safe"."

The rest is faithful: the dove, the olive leaf, the mountains of Ararat, the covenant with every living creature, the altar kept as worship (disclosed) and `rw_rainbow`.

### `sower.json` (new draft)

No findings. The text is faithful to Mark 4:1-9, the explanation is held back as in CGS practice, and `rw_two_soils` is fine.

### `nativity.json` (new draft)

**S1 · SHOULD FIX** · line 55 · `steps[0].segments[2].text`
- Current: "While they were in Bethlehem, the time came for the baby to be born. Mary had her first child, a baby boy."
- Why: Luke 2:7 has *prōtotokos*, "firstborn". It is a word about status; compare 2:23, "every firstborn male". "Her first child" invites the thought "and then she had others". Catholic and Orthodox readers, and many Lutherans and Anglicans, will read that as denying Mary's perpetual virginity. The core experience is meant to avoid denominational claims it doesn't need.
- Suggested: "While they were in Bethlehem, the time came for the baby to be born, and Mary had her baby, a little boy." If Luke's word is wanted, use "her firstborn son", as NIV, NRSV and NABRE do. Do not use "first child".

**C5 · CONSIDER** · line 51 · `steps[0].segments[1].text`
- Current: "…Mary went with him. She was going to have a baby."
- Why: Luke 2:5 says Joseph went "with Mary, who was pledged to be married to him". That is Luke 2's one hint that Joseph is not the father. There is no Annunciation material yet, so the Atrium never signals the virginal conception at all (Q4).
- Suggested: "…Mary, who was going to marry him, went with him. She was going to have a baby." (The whole part comes to 39 words.)

**C6 · CONSIDER** · line 58 · `steps[0].segments[3].text`
- Current: "She wrapped him snugly in cloths and laid him in a manger, the box where the animals eat, because there was no room for them in the guest room."
- Why: Read aloud, "the guest room" points nowhere: no house has been mentioned. Children who know "no room at the inn" will also be puzzled. *Kataluma* means a lodging place, and a neutral phrase fits both readings.
- Suggested: "…because there was no room for them where the guests were staying." Update the note to match: "kataluma (2:7) can mean an inn or a guest room."

**C7 · CONSIDER** · line 79 · `steps[0].segments[8].text`
- Current: "Suddenly there were many, many angels with him, praising God and saying, "Glory to God in the highest heaven, and on earth peace to those he is pleased with!""
- Why: A child is likely to hear "peace for people who are good enough to please God". *Eudokia* means God's favour, freely given. The verse also has a textual variant that divides traditions:
  - the critical text (NIV, NRSV, NABRE): "those he favours";
  - the Byzantine text, sung by the Orthodox and familiar from the KJV and carols: "good will toward men";
  - the Roman liturgy: "people of good will".
- Suggested, either:
  - "…and peace on earth to the people he loves!" (the critical text's sense); or
  - "…and on earth peace, and good will to all people!" (the Byzantine reading).

  See Q3.

The shepherds, the angel's words, "Saviour… Messiah, the Lord" and the wonderings are all faithful. `rw_day_you_were_born` is good.

### `jesus_and_children.json` (new draft)

No findings. "Was not pleased" for "indignant" is disclosed. `rw_blessing` is covered under B.

### `zacchaeus.json` (new draft)

**C8 · CONSIDER** · lines 32 and 51 · `figures[0].label`, `steps[0].segments[2].text`
- Current: "Sycamore tree" / "So Zacchaeus ran on ahead, and he climbed up a sycamore tree to see Jesus, because Jesus was coming that way."
- Why: Luke's *sykomorea* is the sycamore-fig (*Ficus sycomorus*). In British English, which the game uses, a sycamore is a maple, so children will picture the wrong tree.
- Suggested: label it "Fig tree" (or "Sycamore-fig tree"), and change the text to "…he climbed up a sycamore-fig tree to see Jesus…".

**C9 · CONSIDER** · line 36 · `figures[4]`
- Current: `{"id": "zacchaeus", "label": "Zacchaeus", "color": "cloth_purple", "shape": "child"}`
- Why: The children in Jesus and the Children and the boy in Bread and Fish use the same shape. Children may take Zacchaeus for a boy, but he is a grown man and a rich chief tax collector. The point of the story is that he was short, not that he was young.
- Suggested: use a smaller adult figure, not the child shape.

**C10 · CONSIDER** · line 72 · `steps[0].segments[7].text`
- Current: "Jesus said, "Today, salvation has come to this house. The Son of Man came to look for the lost, and to save them.""
- Why: Nothing tells a 5-year-old that "the Son of Man" is Jesus speaking about himself. Heard aloud, it sounds like someone else.
- Suggested: add one narrated sentence: "…and to save them." Jesus often called himself the Son of Man." (31 words.)

`rw_welcome_guest` is fine. The wondering "what changed in Zacchaeus's heart" follows the traditional reading of 19:8.

### `forgiving_father.json` (new draft)

No findings. The text is faithful to Luke 15:11-32, "with prostitutes" is rightly left out, the open ending is kept and `rw_forgiven` is gentle. Note that the readiness range 6 to 10 is not enforced anywhere, so 5-year-olds will meet this story too. That is a judgement for the educational reviewer.

### `empty_tomb.json` (new draft)

**C11 · CONSIDER** · line 47 · `steps[0].segments[2].text`
- Current: "Early on Sunday morning, as the sun was coming up, Mary Magdalene and the other Mary went to see the tomb."
- Why: Matthew 28:1 says "at dawn on the first day of the week". "Sunday" is a fair gloss. Keeping Matthew's phrase as well teaches why Christians gather on Sunday, and it removes the clash with the Sunday letters (S3), where Sunday is the seventh day.
- Suggested: "Very early on the first day of the week, Sunday, as the sun was coming up, Mary Magdalene and the other Mary went to see the tomb." (27 words.)

Everything else is faithful and reverent. `rw_new_life` is covered under B.

### `good_samaritan.json`

**C12 · CONSIDER** · line 45 · `steps[0].segments[0].text`
- Current: "One day, a man asked Jesus, "Who is my neighbor?" Jesus answered by telling a story."
- Why: The cited passage, Luke 10:25-37, opens with a teacher of the law asking how to inherit eternal life and quoting the two great commandments. "Who is my neighbour?" grows out of "love your neighbour as yourself". Without that, the question has no reason behind it and the parable loses its link to the love of God. The note does not disclose the omission.
- Suggested, in two parts:
  - "One day, a teacher of God's law asked Jesus how to have life with God for ever. He knew God's law: "Love God with all your heart, and love your neighbour as yourself.""
  - "Then he asked, "But who is my neighbour?" Jesus answered by telling a story."

  Or disclose the omission in the note.
- US spellings in this file are covered under C34.

The rest is good. The Samaritan is explained without blaming "the Jews", and "Go and do the same" is Jesus' own command.

### `good_shepherd.json`

**C13 · CONSIDER** · line 65 · `steps[0].segments[6].text`
- Current: "Jesus said, "I know my own, and my own know me." The Good Shepherd loves his sheep so much that he would even give his life to keep them safe."
- Why: John 10:11 is a plain statement: "The good shepherd lays down his life for the sheep". In 10:15 Jesus adds "I lay down my life". "Would even" makes it sound hypothetical, while the Empty Tomb material says Jesus did die.
- Suggested: "…The Good Shepherd loves his sheep so much that he gives his life for them."

**C14 · CONSIDER** · line 68 · `steps[0].wonderings[0]`
- Current: "I wonder who the Good Shepherd is."
- Why: Two parts earlier, Jesus says "I am the Good Shepherd". In a game played alone, the question reads as a recall question with one right answer. It is a standard CGS question, but there it is asked by a catechist who knows how to receive the answer; here no one is.
- Suggested: keep it if the reviewer wants the CGS form. Otherwise: "I wonder what it is like to be one of the Good Shepherd's sheep."

### `lost_sheep.json`

**S2 · SHOULD FIX** · line 65 · `steps[0].segments[6].text`
- Current: "And Jesus said that there is joy like this in heaven over one who is found."
- Why: Luke 15:7 reads: "more rejoicing in heaven over one sinner who repents than over ninety-nine righteous persons who do not need to repent." The paraphrase puts different words in Jesus' mouth on a point of teaching and leaves out repentance. The note does not disclose the change.
- Suggested, either:
  - (a) end at 15:6, as the CGS "Found Sheep" does: delete this part and change the reference to "Luke 15:4-6"; or
  - (b) "And Jesus said that in heaven there is joy like this over one person who turns back to God."

  Say which in the note (Q7).

**C15 · CONSIDER** · line 53 · `steps[0].segments[3].text`
- Current: "So he left the other sheep safe together, and he went out into the wild hills to look for the lost one. He looked and looked until he found it."
- Why: Luke says the shepherd leaves the ninety-nine "in the open country"; Matthew says "on the hills". "Safe" is an addition, and it takes away the risk the first listeners would have felt.
- Suggested: "So he left the ninety-nine sheep together, and he went out into the wild hills to look for the lost one. He looked and looked until he found it."
- "Neighbor" (line 38) and "neighbors" (line 61) are covered under C34.

### `mustard_seed.json`

**C16 · CONSIDER** · line 45 · `steps[0].segments[1].text`
- Current: ""It is like a mustard seed. A mustard seed is one of the smallest seeds of all. It is smaller than a crumb!""
- Why: Everything here sits inside Jesus' quotation marks, including "smaller than a crumb", which he did not say (and which isn't reliably true). Mark 4:31 says "the smallest of all seeds on earth", so "one of the smallest" also hedges his words (Q11). Explanations belong outside the quotation marks.
- Suggested: ""It is like a mustard seed, the smallest of all the seeds." A mustard seed is tiny: no bigger than a pinhead!"

### `leaven.json`

**C17 · CONSIDER** · line 40 · `steps[0].segments[0].text`
- Current: "Jesus told another story about the Kingdom of God. He said it is like leaven: …"
- Why: "Another" is faithful to Matthew 13:33, but each material is chosen on its own. A child who starts here hears "another" with no first story.
- Suggested: "Jesus told a story about the Kingdom of God. …"
- "Anymore" (line 53) is covered under C34.

### `fishers.json`

**C18 · CONSIDER** · line 76 · `steps[0].wonderings[4]`
- Current: "I wonder where Jesus might be calling you to follow him."
- Why: Of all the wonderings in the 15 materials, this is the only one that presumes the child's own call. With no grown-up in the room it can feel like pressure, and "calling you" is abstract for a 5-year-old.
- Suggested: "I wonder what it means to follow Jesus."

### `five_thousand.json`

**C19 · CONSIDER** · line 65 · `steps[0].segments[5].text`
- Current: "Jesus took the bread and thanked God for it. Then he shared the bread and the fish with everyone, as much as they wanted."
- Why: John 6:11 says he "distributed" it. "Shared" leans toward the reading in which the crowd simply shared their own lunches, and nearby text leans the same way:
  - the formation theme "giving what we have";
  - `share_rolls`: "sharing is how love grows".

  John calls the event a sign (6:14), but the retelling never says it was more than sharing.
- Suggested: "…Then he gave out the bread and the fish to everyone, as much as they wanted." Optionally, after the baskets, add: "When the people saw this sign, they said, "This must be the one God promised!""

---

## B. Real-world invitations (`content/real_world/`)

**M1 · MUST FIX** · `rw_blessing.json` line 3 · `text`
- Current: "At bedtime, ask a grown-up to say a blessing over you, the way Jesus blessed the children: "The Lord bless you and keep you.""
- Why: The colon presents the quoted words as Jesus' blessing. The Gospels do not record what Jesus said (Mark 10:16). "The Lord bless you and keep you" is the priestly blessing God gave Aaron (Numbers 6:24).
- Suggested: "At bedtime, ask a grown-up to bless you, as Jesus blessed the children. They could use an old blessing from the Bible: "The Lord bless you and keep you.""

**C20 · CONSIDER** · `rw_neighbors.json` line 3
- Current: "Wonder together with a grown-up: who are the neighbors near you?"
- Why: The parable turns "who is my neighbour?" into "which one was a neighbour?" (10:36). Asking about people who live nearby goes back to the question Jesus turned around.
- Suggested: "Wonder together with a grown-up: who could you be a neighbour to this week?"

**C21 · CONSIDER** · `rw_new_life.json` line 3
- Current: "Go outside with a grown-up and look for signs of new life: buds, new leaves, seedlings, eggs or baby birds."
- Why: Children should look at nests and eggs without touching them.
- Suggested: "…seedlings, eggs or baby birds (look, but don't touch nests)."

**C22 · CONSIDER** · `rw_give_thanks_share.json` line 4 · `checkable`
- Current: `"checkable": true`. The text reads: "Before you eat, say thank you to God for the food. …"
- Why: Ticking "We tried it" marks a prayer as done, and the grown-ups' page counts it: "Marked %d real-world invitation%s as tried." (`autoload/observations.gd` line 105). `rw_blessing` is already not checkable.
- Suggested: `"checkable": false`.

No findings in `rw_creation_walk`, `rw_rainbow`, `rw_two_soils`, `rw_day_you_were_born`, `rw_welcome_guest`, `rw_forgiven`, `rw_called_by_name`, `rw_find_the_one`, `rw_mustard_seed`, `rw_watch_dough` or `rw_follow_me`.

---

## C. Weekly letters (`content/invitations/`)

**S3 · SHOULD FIX** · line 4 (`body`) in `inv_day_007`, `014`, `021`, `028`, `035`, `042`, `049`, `056`, `063`, `070`, `077` and `084`
- Current: "Today is Sunday, the day of rest. God rested on the seventh day, and He gives us days to rest, too."
- Why: Day 1 of the game is a Monday, so Sunday is always day 7 (the test suite even says "the seventh day is a Sunday"). The letter invites the conclusion "Sunday is the seventh day, the day God rested". Traditions differ on this:
  - Treating Sunday as the Sabbath is a position some Protestant confessions hold (Westminster Confession 21.7: "the Christian Sabbath").
  - Catholic teaching (CCC 2175) and Orthodox practice distinguish Sunday from the Sabbath.
  - Seventh-day Adventists keep Saturday.

  The letter also clashes with the Empty Tomb, where "Sunday" is the first day of the week. And none of the 36 Sunday letters says why Christians keep Sunday at all: Jesus rose on that day, which every tradition shares (Q2).
- Suggested: "Today is Sunday, the day of rest. Jesus rose from the dead on a Sunday morning, so Sunday is a special day: a day to rest, to give thanks and to be together." In the same letters, change "neighbors" to "neighbours", as in the letters from day 91.

**S4 · SHOULD FIX** · `inv_day_217.json` line 4 · `body`
- Current: "Jesus once stood in a boat and calmed a storm on the sea. The wind and the waves listened to him. Come to the chapel if you like, and hear the story."
- Why: There is no calming of the storm on the Atrium shelf or in the chapel library, so the letter sends the child to hear a story that isn't there. A smaller point: in Mark 4:38-39 Jesus was asleep and "got up", and the wind and waves "obeyed" him.
- Suggested: add a "Jesus Calms the Storm" material (Mark 4:35-41) before this letter comes round. Otherwise: "Jesus was once asleep in a boat when a storm came. He woke up and told the wind and the waves to be still, and they obeyed him. Come to the chapel if you like, and sit quietly for a while."

**C23 · CONSIDER** · `inv_day_210.json` line 4 · `body`
- Current: "…Come to the chapel if you like, and hear the oldest stories of all."
- Why: This claims too much. The Bible's stories are very old, but they are not literally the oldest stories in the world.
- Suggested: "…and hear some of the oldest stories in the world."

The other Sunday letters, including `inv_day_196` (Genesis 8:22, accurate), `inv_day_231`, `inv_day_238` and `inv_day_182`, and every weekday letter, are fine apart from spelling (C34).

---

## D. Other activities (`content/activities/`)

**S5 · SHOULD FIX** · `coast_supplies.json` line 107 · `outro[0].text` (Captain Mara)
- Current: "Thank you, shipmate! The sailors in the Bible trusted God on the wild sea. We will too."
- Why: As a general statement this is wrong:
  - Jonah's sailors each "cried out to his own god" (Jonah 1:5).
  - The disciples in the storm were asked "Why are you so afraid? Do you still have no faith?" (Mark 4:40).
  - Paul's sailors tried to abandon ship (Acts 27:30).

  Only the sailors of Psalm 107 fit the line.
- Suggested: "Thank you, shipmate! There's a song in the Bible about sailors in a storm: they called out to God, and he calmed the sea. We'll trust him too." (Psalm 107:23-30.)

**S6 · SHOULD FIX** · prayer as a job with a reward
- Where:
  - `content/invitations/inv_day_082.json` line 11: the job "Give thanks" (`harvest_thanks`).
  - `harvest_thanks.json`, lines 3-4 and 48-52 (`"mode": "task"`); `harvest_home.json` line 48; `spring_festival.json` line 48.
  - The behaviour comes from `scripts/main.gd` line 486, which shows the "Done!" seal for every activity that is not a story, and from `scripts/ui/hud.gd`, which bursts confetti when a job is ticked.
- Current: after the child writes "Thank you, God, … Amen.", the game shows and says "Done! Giving Thanks" with the chime, and the job "Give thanks" ticks off with confetti.
- Why: `CHRISTIAN_FOUNDATIONS.md` says prayer must not become a quest dispenser or a scored behaviour, and `done_seal.gd` says the seal is "never after a story in the Chapel". Writing the village's grace is a lovely moment, but the job tick, the confetti and the "Done!" seal make the prayer itself the thing accomplished.
- Suggested:
  - Name the day-82 job after the event ("Go to the Harvest Supper"), as days 166 and 250 already do.
  - Show no "Done!" seal or confetti after activities whose heart is a prayer, for example with a per-activity flag that treats them like chapel stories.

**C24 · CONSIDER** · `harvest_beans.json` line 79 · `outro[0].text` (Miss Miriam)
- Current: "Remember the mustard seed? Something tiny, given time and care, grows into something wonderful. Thank God for the harvest!"
- Why: It turns Jesus' parable of the Kingdom into a lesson about patient human care. That is the kind of moralising the Atrium avoids: there the question "I wonder what the Kingdom of God is like" stays open.
- Suggested: "Remember the mustard seed? It starts so tiny, and look how big it grows! Thank God for the harvest!" This is Miss Miriam's own line in `miriam.json`.

**C25 · CONSIDER** · `set_long_table.json` line 152 · `outro[0].text` (Mrs. Ruth)
- Current: "Every place is ready. There's a place for everyone at God's table, too."
- Why: In many churches "God's table" means the altar or the Lord's table at communion. Catholic, Orthodox and some Protestant churches do not invite everyone to communion, so some will read the line as taking a side; others may hear universalism (Q10). A Gospel image gives the welcome without that ambiguity.
- Suggested: "Every place is ready. Jesus told a story about a great feast, where the host invited everyone in from the roads and lanes, so his house would be full." (Luke 14:21-23.)

**C26 · CONSIDER** · `grove_bird_feeders.json` lines 82 and 86 (Mrs. Ruth)
- Current: "…Jesus said, "Look at the birds: they don't sow or reap, and your Father feeds them."" / "Today, He used your hands to do it."
- Why: Read aloud, "your father" sounds like the child's dad; Matthew 6:26 says "your heavenly Father". That leaves "He" unclear too.
- Suggested: "…and your Father in heaven feeds them." / "Today, God used your hands to do it."

**C27 · CONSIDER** · `harvest_thanks.json` line 123 · `steps[0].older.choices.did[1]`
- Current: "forgave", which makes "for the week we forgave," in the prayer.
- Why: The line reads as unfinished.
- Suggested: "forgave each other". Line 33 is covered under C34.

**C28 · CONSIDER** · `get_well_card.json` lines 82 and 99-101 · `steps[0].older`
- Current: the line "We are {pray} for you." with the cards "praying" and "thinking of you".
- Why: Choosing the card that isn't a prayer produces "We are thinking of you for you." Offering that choice is good; the sentence just breaks.
- Suggested: make the line "We are {pray} you." with the cards "praying for" and "thinking of".

**C29 · CONSIDER** · `abbey_day.json` lines 33, 68 and 75
- Current: "Here, every day has its rhythm: a time to pray, a time to work, a time to eat, a time to learn, and a time to rest." The cards must go in the order wake up, pray, work, eat, learn, sleep.
- Why: In a monastery, prayer runs through the whole day, from early morning to night prayer. A single "pray" card that must go second teaches the opposite of *ora et labora*, and it makes prayer's place in the day a right-or-wrong answer.
- Suggested: keep the puzzle, and make the outro: "A day with a rhythm is a peaceful day. We stop to pray many times, from morning until night. Perhaps your days at home have a rhythm too?"

No findings in the other activity lines that mention God or Jesus: `wild_trail`, `book_sort_nature`, `wild_leaves`, `pond_creatures`, `winter_birds`, `coast_catch`, `grove_leaves`, `garden_flower_border`, `farm_seed_to_bread`, `market_scales`, `welcome_travellers`, `mountain_trail`, `find_lamb`, `share_rolls` and `supper_list`. The same goes for the prayer wording of `harvest_home` and `spring_festival` (apart from S6). `sheepfold_hay` is in Q7.

---

## E. Dialogue (`content/dialogue/`)

**C30 · CONSIDER** · `amos.json` line 141 · `nodes.hands.text`
- Current: "Did you know Jesus was a carpenter too, when he was young? I like to think of him working with wood, just like this."
- Why: In Mark 6:3 the grown-up Jesus is called "the carpenter", before he began teaching at about thirty (Luke 3:23). "When he was young" suggests childhood.
- Suggested: "Did you know Jesus was a carpenter too, before he began to teach? …"

**C31 · CONSIDER** · `tobias.json` line 80 · `nodes.sunday.text`, together with `scripts/world/sunday_lunch.gd` lines 20 and 120
- Current: on Sundays Mr. Tobias says "…No baking today. The oven rests, and so do I." When he is the Sunday cook, lunch announces "Today Mr. Tobias made warm bread with butter and honey."
- Why: The two lines contradict each other about Sunday rest, and children notice.
- Suggested: make the meal "bread from his Saturday baking, with butter and honey", or have him say "The shop is shut today, and I'm resting."

No findings in the rest of the dialogue: Ruth's "The Lord is my shepherd" and "God's creatures", the story echoes from Miriam and Tobias, Brother Elias's "Peace be with you", and the Sunday greetings.

---

## F. World data (`content/world/`)

**C32 · CONSIDER** · `atrium_shelf.json` lines 34 and 41, and `docs/design/CHAPEL_ATRIUM.md` lines 36-39
- Current: the east shelf, described as "in the order they happen", runs … Jesus Calls the Fishermen, Jesus and the Children, Bread and Fish for Everyone, Zacchaeus …
- Why: The feeding of the five thousand (Mark 6, Luke 9, John 6) comes before Jesus blesses the children (Mark 10, Luke 18).
- Suggested: Fishermen → Bread and Fish → Jesus and the Children → Zacchaeus.

No findings in `library.json`. "The Lord Is My Shepherd" and "In the Beginning" are faithful, gentle paraphrases.

---

## G. Scripts

**S7 · SHOULD FIX** · `scripts/ui/parent_panel.gd`, `week_stats()` and `at_a_glance()` (line numbers as of 18:31 UTC)
- Current:
  - the stat card "pieces of work" (line 269);
  - "Done most this week: %s" (line 273);
  - "Letters read: %d. Pieces of work finished: %d (%d different kinds)." (line 184);
  - "Done most often: %s." (line 192).

  All of these include Bible stories. Putting a story away records `activity_completed` and adds a "work" entry to the journal (`autoload/activity_runner.gd`, `_finish`).
- Why: The same page promises (line 310): "Scripture and prayer are never scored; the game only notes which story was chosen and roughly how long it was retold." Yet a parent can read "Pieces of work finished: 23" with Bible stories counted in it, and "Done most often: The Good Shepherd (6)". The game deliberately shows no "Done!" seal after a story; the grown-ups' page should match.
- Suggested: leave stories out of these counts and lists, or give them their own neutral line, such as "Bible stories chosen: The Good Shepherd, Noah and the Rainbow".

**C33 · CONSIDER** · `scripts/ui/bedtime_panel.gd` lines 15 and 122
- Current: the item "playing hide-and-seek with Pip, Rosie and Tom" is joined by "Thank you for %s, and for %s.". That produces, for example: "Thank you for playing hide-and-seek with Pip, Rosie and Tom, the fish in the river, and for the eggs from the hens."
- Why: Read aloud, the commas inside the first item run into the list, so it sounds like hide-and-seek with the fish in the river. The prayer itself is sound and suits every tradition.
- Suggested: change the item to "hide-and-seek with my friends" and put "for" before every item: "Thank you for hide-and-seek with my friends, for the fish in the river, and for the eggs from the hens." The existing test only checks that the prayer contains "hide-and-seek".

No findings in these other script lines:
- the graces in `sunday_lunch.gd` (line 119) and `saturday_fun.gd` (line 19);
- the pilgrim lines in `roadside.gd` (lines 36 and 50);
- the Sunday lines in `main.gd` (line 253) and `hud.gd` (line 301);
- on the grown-ups' page: the About text, the "Faith" settings group and the question about stories ("…in their own words, and just listen").

---

## H. Language across the content

**C34 · CONSIDER** · US and UK spelling
- The game is written in British English. UK forms used:
  - "colour" (23 times), "favourite", "cosy" (6), "autumn", "harbour", "travellers" (15), "Saviour", "worshipped";
  - "any more" in `forgiving_father`;
  - "neighbours" in the letters from day 91, in `sunday_lunch.gd` and in `main.gd`.
- US forms remain, most of all "neighbor(s)", 56 times:
  - in `good_samaritan` (lines 45, 85, 91, 92), `lost_sheep` (38, 61), `harvest_thanks` (33, 71, 114, 153) and `harvest_invitations`;
  - in the 12 Sunday letters for days 7 to 84 and several weekday letters (`inv_day_082` reads "the neighbors, the travellers");
  - in `rw_neighbors` and in the `characters.json` roles, if they are shown.
- Other US forms:
  - "Traveler" and "travelers" (`good_samaritan` lines 36 and 72);
  - "toward" (`good_samaritan` line 48, `book_journey` and the summary of `inv_day_198`);
  - "anymore" (`leaven` line 53).
- Suggested: standardise on UK spelling (neighbour, traveller, towards, any more). The owner's "pet, not stroke" is a choice of word, not spelling, and stays.

**C35 · CONSIDER** · capital letters for God's pronouns
- Current: "He gives us days to rest, too" (in the 12 Sunday letters) and "Today, He used your hands to do it" (`grove_bird_feeders` line 86) use a capital, but every retelling and both library books use "he".
- Suggested: use lowercase throughout, as NIV, NRSV, ESV and NABRE do, or capitalise everywhere.

---

## Questions only a human theological reviewer can settle

These are choices that legitimately differ between traditions.

1. **Which stories are called "true".** Noah opens with "a story from long, long ago, in the first book of the Bible", and Creation with "the very first story in the Bible". Four Gospel stories open with "This is a true story" (the Fishermen, the Children, Bread and Fish, Zacchaeus). The Nativity and the Empty Tomb say only "This is the story of…". So, as it stands, Zacchaeus is called true and the Resurrection is not. Traditions read Genesis 1–11 differently. Should "true" be said of all the stories, none of them, or only some?
2. **Sunday.** Should the game present Sunday as the Lord's Day (the day of the Resurrection), as the Christian Sabbath, or as both? Should "God rested on the seventh day" be linked to Sunday at all?
3. **Which text?** Where the Hebrew (Masoretic) and Greek (Septuagint) Old Testaments differ (Genesis 1:8), which should the game follow? The same question arises in the New Testament between the critical and Byzantine texts (Luke 2:14: "those he favours", "good will toward men" or "people of good will"). Or should the wording avoid the choice?
4. **Mary.** Should the nativity say "firstborn" or use a neutral wording? Should it signal the virginal conception ("Mary, who was going to marry him") before there is an Annunciation material?
5. **Genesis 1:2.** "The Spirit of God" (KJV, NIV, ESV, Douay) or "a mighty wind from God" (NABRE, NRSV)?
6. **Noah for ages 5 to 10.** How plainly should the game say that God sent the flood, and that the people outside the ark died?
7. **The Lost Sheep.** End at 15:6, as the CGS "Found Sheep" does, or keep 15:7 with repentance? And is the child always the sheep, as in CGS, or may the child be the shepherd? `sheepfold_hay` (line 44) says "Today, you did too"; `find_lamb` makes the same move; Luke 15:4 begins "Suppose one of you…".
8. **The bedtime prayer.** Should it stay as "Dear God … Amen", or offer an ending "in Jesus' name" or with the sign of the cross? Should it be on by default, with "Amen" the only way to end the day?
9. **The church year.** The 252-day calendar has Lantern Night, the Spring Festival and Harvest Home, but no Advent, Christmas, Lent, Easter or Pentecost. Should these be marked, and if so how, given that the Orthodox date Pascha differently?
10. **"God's table".** Is this language acceptable at all, given the different practices around communion?
11. **Everyday speech in Scripture.** Where Scripture uses everyday speech that science would qualify ("the smallest of all seeds", Mark 4:31), should the retelling keep the words or hedge them? Traditions hold different views of biblical inerrancy.
