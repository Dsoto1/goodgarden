# The Good Garden: review packet for outside reviewers

The Good Garden is a gentle 3D game for children aged 5 to 10. A child lives in
a small village for a year of game days: they read a letter each morning, do
real work with their hands (counting, sorting, measuring, reading and writing
with word cards), care for animals, explore, and visit a chapel with a
Catechesis-of-the-Good-Shepherd-style atrium of Bible story materials. It runs
in a web browser, on Android tablets, on the iPad and on computers.

Before release, three kinds of people need to read it:

| Part | For | Main material |
|---|---|---|
| [1. Scripture and faith](#part-1-scripture-and-faith) | a theological reviewer, ideally one who knows the Catechesis of the Good Shepherd | [review/ATRIUM_STORIES.md](review/ATRIUM_STORIES.md) (all 16 Bible stories as a script), [review/THEOLOGY_NOTES.md](review/THEOLOGY_NOTES.md) |
| [2. Teaching](#part-2-teaching) | a primary teacher (ages 5 to 10, phonics and early maths) | [review/TEACHING_AUDIT.md](review/TEACHING_AUDIT.md) |
| [3. Child privacy](#part-3-child-privacy) | someone who knows children's privacy law and the app stores' rules for children's apps | [review/PRIVACY_AUDIT.md](review/PRIVACY_AUDIT.md) |

Each part says what was checked, what was already fixed, what is still open,
and the questions only a person in that role can answer. The first-pass reports
were written by an AI reviewer on 2026-12-12 and are kept in `docs/review/` as
written; their line numbers refer to the code before the fixes.

To play: open the web build, or ask the developer for a tablet build. The
grown-ups' page is behind a PIN or a three-second hold in the pause menu. Its
"Work level" setting switches between the younger (about 5 to 7) and older
(about 8 to 10) versions of each activity.

---

## Part 1. Scripture and faith

**Who this part is for:** a theological reviewer. Experience with the
Catechesis of the Good Shepherd (CGS) or Godly Play helps, because the chapel
follows that approach: a story told with simple figures on felt, open "I
wonder…" questions, and the child free to retell it with the figures.

**The game's stance** (`docs/design/CHRISTIAN_FOUNDATIONS.md`): broadly
Christian and Scripture-centred, avoiding denominational claims in the core
experience. Prayer, Scripture and faith are never game currency, quest
rewards or scored behaviour. Parent tools may say which story a child chose,
never infer spiritual maturity. Every Scripture material is marked as a draft
until a reviewer has read it.

### What to read

1. [The chapel scripts](review/ATRIUM_STORIES.md) include all 16 stories
   and three library books. Read each retelling aloud and try the optional
   Bible page where a phrase appears in gold on the felt or red in a book.
   The script marks these phrases in bold and gives the source readings
   below each story. Check the flow into and out of each quotation, the
   choice of passage and the language a five-year-old will hear. The source
   notes, closing words and wondering questions are part of this review.
   - East shelf, in the order they happen: The Story of Creation, Noah and the
     Rainbow, The Birth of Jesus, Jesus Calls the Fishermen, Jesus Calms the
     Storm, Bread and Fish for Everyone, Jesus and the Children,
     Zacchaeus, The Empty Tomb.
   - North shelf, the parables: The Good Shepherd, The Lost Sheep, The Good
     Samaritan, The Sower, The Mustard Seed, The Leaven, The Forgiving Father.
2. [review/THEOLOGY_NOTES.md](review/THEOLOGY_NOTES.md): the first-pass
   review of everything that touches faith: the stories, the morning letters,
   the activities that mention God or Jesus, dialogue, the bedtime prayer and
   the grown-ups' page. It found 43 issues: 1 must fix, 7 should fix and 35 to
   consider.
3. Outside the chapel, faith appears lightly: a grace written at the three
   village feasts, a bedtime prayer of thanks (grown-ups can turn it off), the
   Sunday letters, and a few lines from villagers.

### What was fixed

All the must-fix and should-fix findings are settled, and most of the others:

- **The blessing** (must fix): the at-home idea after "Jesus and the Children"
  gave "The Lord bless you and keep you" as Jesus' own blessing. It now says
  it is an old blessing from the Bible (Numbers 6:24).
- **The Birth of Jesus:** "her first child" became "her baby, a little boy";
  "Mary, who was going to marry him"; the Gloria reads "peace to the people he
  loves"; the note says the retelling follows Luke only.
- **The Lost Sheep** keeps Luke 15:7 with its turning back to God ("joy like
  this over one person who turns back to God").
- **The Sunday letters** (days 7 to 84) no longer make Sunday the seventh day.
  They say Sunday is the day Jesus rose from the dead: a day to rest, give
  thanks and be together.
- **The day-217 letter** invites the child to hear Jesus calm the storm. That
  story now exists (Mark 4:35-41), the 16th on the shelf.
- **"The sailors in the Bible trusted God on the wild sea"** is gone (Jonah's
  sailors, the disciples and Paul's sailors did not).
- **Prayer is not a job.** The day-82 job is now "Go to the Harvest Supper",
  not "Give thanks". Activities whose heart is a prayer (the three feast
  graces) end like a chapel story: no "Done!" seal, no chime, no confetti.
- **The grown-ups' page** no longer counts Bible stories as "pieces of work" or
  lists one under "Done most often". It gives a separate, neutral line: "Bible
  stories chosen: …".
- The Samaritan story opens with the teacher's question and the parable
  keeps the contrast between two responses to seeing the wounded traveller.
  Noah's source note explains how the telling handles the flood. Check the
  complete passage a child can open alongside each of the gentler retellings.

### Still open, for you

These are choices that differ between traditions, so the game should not
settle them alone. They are numbered as in THEOLOGY_NOTES.md.

1. **How to introduce a story.** The openings now name a biblical writer,
   invite the child to notice a sound or gesture, or introduce a parable
   through a familiar object. Do children recognise the difference between
   a Gospel narrative and a story Jesus tells in it?
2. **Sunday.** The Lord's Day (the Resurrection), the Christian Sabbath, or
   both? The letters now say the first.
3. **Which text?** The draft uses the Christian Standard Bible (CSB)
   for verbatim excerpts. Is this wording appropriate for this audience?
   Where the Hebrew and Greek Old Testaments differ (Genesis
   1:8), or the New Testament manuscripts do (Luke 2:14), which wording should
   the game follow?
4. **Mary.** "Firstborn" or a neutral wording? Should the Nativity hint at the
   virginal conception before there is an Annunciation story?
5. **Genesis 1:2.** "The Spirit of God" or "a mighty wind from God"?
6. **Noah for ages 5 to 10.** How plainly should the game say that God sent
   the flood and that the people outside the ark died?
7. **The Lost Sheep.** End at 15:6, as the CGS "Found Sheep" does, or keep
   15:7? Is the child always the sheep, or may the child be the shepherd (two
   farm activities make that move)?
8. **The bedtime prayer.** Keep "Dear God … Amen", or offer an ending "in
   Jesus' name" or the sign of the cross? On by default?
9. **The church year.** The calendar has village feasts but no Advent,
   Christmas, Lent, Easter or Pentecost. Mark them, and how, given the
   different Easter dates?
10. **"God's table."** Is this phrase acceptable, given the different practices
    around communion?
11. **Everyday speech in Scripture** ("the smallest of all seeds"): keep the
    words or hedge them?
12. **"Who is the Good Shepherd?"** (C14) The Good Shepherd material lets the
    child find the answer for themselves, as CGS does. Is that enough, or should
    the story say it?

Also wanted: a check of each retelling against the text, of the wondering
questions (are any leading?), and of the at-home ideas for families who are
not churchgoers.

---

## Part 2. Teaching

**Who this part is for:** a primary teacher who knows early reading
(synthetic phonics) and early maths for ages 5 to 10. Montessori experience
helps: the activities follow its "work" pattern (one material, a clear aim,
the child checking their own work, no scores or timers).

**How the teaching works.** About 210 activities use some 20 reusable kinds of
work: counting into places, sharing fairly, patterns, sorting, measuring with
units, weighing on a balance, giving change, telling the time, fitting shapes,
following directions on a grid, building words from letter tiles, labelling
pictures, and composing a letter from word cards. Every activity has a
younger and an older level, set by a grown-up. Mistakes get a gentle line and
a second try, never a cross or a score. `docs/CONTENT_GUIDE.md` has the house
rules for the wording.

### What to read

- [review/TEACHING_AUDIT.md](review/TEACHING_AUDIT.md): the first-pass audit
  of every activity for correct maths, text quality, reading level, facts,
  tone and learning design. Its line numbers refer to the files before the
  fixes.
- Play a few days at each level: days 1 to 7 (the first week), day 46
  (mending a signpost, word building), day 82 (the Harvest Supper) and a
  market day in Bellhaven (giving change).

### What was fixed

- **Activities that could not be finished:** the spring bean row (the pegs
  did not fit at the older level) and the wilderness trail (its younger route
  ended on an empty square).
- **The older level said the younger numbers** in about 30 places ("Four
  crates of four: sixteen jars" when the child packed 3 × 8). Counting and
  sharing lines now take their numbers from the activity itself, in words
  ("Three crates of eight: twenty-four jars"), and the counting-in-twos and
  -tens lines say the skip count ("two, four, six").
- **Jobs that could not be done:** four winter letters asked the child to
  give flowers when no flowers grow; they now ask for winter play.
- **The honesty question** at the market stalls now says what the customer
  meant to pay ("The customer says: 'Here's 5.' Count the coins on the dish.
  Is it 5?"), and the customer's lines are shown under the customer.
- **Facts:** no acorns in spring, no bean pods four days after sowing (pods now
  come after about 40 days), the herb jars show sage, mint and bay leaves, the
  ladybird is sorted with the flyers, bees eat their honey through the winter,
  the spring market sells spring vegetables, a mushroom is no longer shelved
  as a plant.
- **Wording:** broken letter sentences, two wrong "tomorrow"s, grown-ups named
  without their title, 20 long letter sentences split, the one "wrong" line
  and other judging words made gentler ("Over the line! Tap that jar to pour
  it back"), and British spelling throughout (neighbour, not neighbor).
- **The balance scale** now draws its weight dots in rows of five on a taller
  stone, so up to 15 scoops can be counted.
- Nine activity kinds had tests that never ran; they run now, and one hid a
  bug in the test itself.

### Still open, for you

1. **Phonics words that can't be sounded letter by letter** (audit 6.1): fish,
   lamb, mill, hill, well, road, tree and cow are built and sounded one letter
   at a time ("fff, ih, sss, hh"). Should these become consonant-vowel-consonant
   words, or should the game add phonogram tiles (sh, ll, ee, oa, ow) voiced as
   one sound, as the Montessori moveable alphabet does?
2. **Short vowels** (audit 6, advisory): the reading voice may say letter names
   ("ay", "oh") instead of the short sounds when a word is sounded out. Please
   listen on a tablet and say whether this is acceptable.
3. **"Count them yourself"** (6.3): at the older level a place refuses a piece
   once full, so the child never needs to count, and counting in tens is 30 to
   50 single drags. Proposed: let a place take any number and check on a Done
   button, and end by tapping each group to hear "ten, twenty, thirty". Is that
   the right next step?
4. **Labels matched by the first letter alone** (6.4): the older label sets in
   the city library and the market should include pairs like bun/bug and
   jam/jug. Agree?
5. **The rain gauge** pours to lines already drawn, so nothing is measured.
   Should the child read the jars and pick the rainiest day?
6. **Reading level:** letters average about grade 2.3 (Flesch-Kincaid) and
   prompts 1.5; some long two-part intros remain. Every line can be read
   aloud, and five-year-olds will rely on that. Is the level right for
   independent reading at 7 to 8?
7. **Market pictures:** some goods in the Bellhaven stalls (ribbon, cloth,
   spice, honey, a scarf, rope) show a stand-in picture until new icons are
   drawn. Is that confusing enough to hold the release?
8. **The scope and sequence** as a whole (`docs/design/CURRICULUM_ROADMAP.md`):
   is anything important for ages 5 to 10 missing, or out of order?

---

## Part 3. Child privacy

**Who this part is for:** someone who knows children's privacy law and the app stores' rules for children's apps (COPPA, GDPR and UK GDPR with the Age Appropriate Design Code, Apple's Kids Category, Google Play's Families policy).

**Read:** the first-pass audit, [review/PRIVACY_AUDIT.md](review/PRIVACY_AUDIT.md). It lists everything the game keeps, where each platform stores it, every way data could leave the device, and the platform permissions. Its line numbers refer to the code before the fixes below.

### What the game is, in privacy terms

- It has no network code: no ads, analytics, crash reporting, accounts, chat, links or add-ons. The Android build asks for no permissions, not even internet access.
- The gardener creator and bedroom mirror offer an optional pretend name. Choose a suggestion, type up to 14 characters or leave it blank. The garden save stores it as `player.name` alongside appearance choices. A child could enter a real name. It is visible to anyone who can open that garden. Clear the field at the mirror and choose “Keep this look” to remove it from the current garden. Existing backups may retain earlier values.
- The nickname appears on screen in greetings, letters, the journal and on the mailbox. The game keeps it out of saved letter text, narration and the weekly picture. Review third-party keyboards, screenshots and device backups on each platform before release.
- The game does not request age, photo or voice. A grown-up chooses "younger" or "older" work.
- On longer activities, a **Show me** request can now include the number of the part demonstrated. This stays with the local garden and its backups. [Parent practice ideas](review/PRACTICE_IDEAS.md) show that number beside the garden day. No text, touch position, attempted answer or assessment of the child is saved by this feature.
- Up to six gardens share a device. Each saves its world, journal, activity log and preferences. Anyone on the same browser profile can open any garden. Parents can replace the three-second hold with a device PIN. This discourages accidental changes. It does not restrict which child can open a garden.
- Copies that a grown-up saves (**Save a copy**, behind the gate) contain plaintext names, activity and letter content. Shared Downloads folders and synced storage can expose the file. Store privately. On a tablet the file goes to the system's share sheet, where the grown-up picks the place or the person; the game sends it nowhere itself. The PIN and its recovery code stay outside copies.
- A grown-up can type free text for weekday letters. Pending notes are editable and removable. Delivered notes and voluntary replies stay in the journal until the garden is replaced. With narration enabled, the device can speak this text. Avoid personal details.
- Each web save uses IndexedDB plus a localStorage recovery copy. Clearing site data can erase all gardens.

### Findings and what was done

| # | Finding | Status |
|---|---|---|
| F1 | Reading aloud took the first voice on the list, which in Chrome and Edge (and on some Android tablets) can be an online voice, so each sentence read aloud would go to Google or Microsoft. | **Fixed in code; confirm on devices.** The game now uses only a voice that runs on the device: in a browser, one the browser marks as local (`localService`); on Android, never one named "network". It always picks an English voice (the game's text is English), prefers the device's own region, and looks again a moment later when a browser fills its list late. With no local voice, the words stay on screen. (`autoload/audio_service.gd`, `_pick_voice`) |
| F2 | The grown-ups' page promised more than the code could guarantee ("Nothing leaves this device", "no scores, timers"). | **Fixed.** The About page now says the game sends nothing over the internet, keeps the garden on the device, and reads aloud only with a voice on the device; "no ads or purchases, and work is noticed, never graded". The Scripture note says the game notes which story was chosen and roughly how long it was retold. The weekly picture's footer now just says it was made from the child's journal. |
| F3 | The grown-ups' gate is a 3-second press-and-hold, the same gesture children use to hear a button, and it read "Hold here" aloud. | **Partly fixed.** The gate is now silent. The gesture itself is unchanged: see question 1 below. |
| F4 | The game kept more than it showed: a clock time on every event and on the save, every mistake (with the word attempted), and how long each activity took. | **Fixed.** No clock times are kept. The activity log keeps only what the grown-ups' page shows (activities started, finished and set aside, self-corrections, help and read-aloud requests, minutes spent retelling, real-world invitations ticked). Since 25 December a finished activity also notes its work level, whether it was practice and, only where the child is asked to read, whether the reading voice said any of those words: yes or no, never which. The owner agreed to that last one. Older saves are trimmed the same way when they load. (`autoload/observations.gd`) |
| F5 | The weekly picture went to shared folders without saying so; on desktop the message showed the full path; on the iPad app it could not be saved at all. | **Fixed, with one choice left.** The page now says where the picture will go before it is saved, and afterwards names only the folder and file. The button is hidden in the iPad app until there is a share sheet. On Android it still goes to the public Pictures folder, where photo apps (and photo backup) can see it: see question 4. |
| F6 | A child could erase the garden (and everything on the grown-ups' page) from the title screen with two taps. | **Fixed.** Starting a new garden over an existing one now goes through the grown-ups' gate first. |
| F7 | There is no "remove everything this game keeps" button, and on desktop the data sits in a folder named after the engine. | **Open.** Proposed: a gated button in the grown-ups' settings, and a custom data folder name ("The Good Garden"). The folder change moves where existing desktop saves are looked for, so it needs a one-time move of playtest saves. |
| F8 | On the web, the browser may clear the garden (private windows, low space, Safari's clean-up of sites not visited for a while). | **Open.** Proposed: ask the browser to keep the storage (`navigator.storage.persist()`) from the grown-ups' page, offer "download a copy of the garden", and say in the privacy notice that clearing website data removes it. Firefox shows its own prompt for this, which is why it belongs behind the gate. |
| F9 | Turning read-aloud off did not stop every reading, and a voice volume of 0 still sent text to the speech engine. | **Fixed.** Reading starts off. The switch and volume controls apply to all speech, including hints and direct requests. |
| F10 | Desktop builds wrote engine log files. | **Fixed.** File logging is off (`project.godot`, `debug/file_logging/enable_file_logging.pc=false`). |
| F11 | Development screenshots in `build/` were packed into the game. | **Fixed.** Every export preset now leaves out `build/` and `screenshots/`. |
| F12 | A code comment suggested letters are signed with the child's name. | **Fixed.** Word-card letters use the author's signature. A separate, optional garden nickname personalizes incoming greetings on screen. |
| F13 | Android 11+ may need a manifest entry (`<queries>` for the speech service) for reading aloud to work. | **Open, check on the tablets.** It needs Godot's Gradle build to add. |
| F14 | Playtest notes about children are personal data handled outside the game. | **Fixed.** `docs/PLAYTEST.md` now starts with a short consent note: ask first, no names, who sees the notes and when they are deleted. **Owner to confirm** the deletion promise. |

### Checks that need real devices

From the audit's Appendix B, still to do before release:
1. **Voices in browsers:** in Chrome (Windows, macOS, ChromeOS, Android), Edge and Safari on the iPad, open the game, turn on read-aloud, and in the browser console check that the voice speaking has `localService` true. Check that reading aloud still works at all (if a browser has only online English voices, it now stays silent, which is expected).
2. **Voices on the Android tablets:** list the voices, try with Wi-Fi on and off, and check reading aloud works on Android 11+ (F13).
3. **Release APK:** `aapt dump permissions` lists none; the manifest has `allowBackup=false`.
4. **iPad app:** open the generated `PrivacyInfo.xcprivacy`; check the weekly-picture button is hidden.
5. **Web storage:** leave the iPad (Safari and the home-screen icon) unopened for 8+ days of normal use, then check the garden is still there.
6. **The gate:** give a 5–6-year-old the pause menu for a few minutes and watch whether they get through.

### Questions for the privacy reviewer

1. **The gate.** Is a silent 3-second press-and-hold acceptable for a grown-ups' page with no links or purchases (Apple Guideline 1.3 / 5.1.4)? If a privacy-policy or support link is added, which gate would Apple accept? (A sum written in words, answered on a number pad, is the likely replacement; asking for a birth year would collect age.)
2. **Is anything "collected"?** Nothing ever reaches the developer. Please confirm that storage which never leaves the family's device is not collection under COPPA, and what notice is still expected under GDPR, UK GDPR and the AADC.
3. **Reading aloud.** With only on-device voices, is the "Data Not Collected" label (Apple) and "no data collected or shared" (Google Play) accurate? Does a separate system speech app's own network use count toward the game's declaration?
4. **The weekly picture on Android.** Keep the public Pictures folder (easy for parents to find, visible to photo apps and photo backup, survives uninstall) or use the app's own folder (private, removed on uninstall, hard to find)?
5. **Special-category data.** The game is openly Christian. Does the on-device record of which Bible stories a child chose reveal a family's religious beliefs in a way that changes how it should be kept or shown?
6. **The web host.** Hosting on itch.io (or the owner's own domain) means the host sees IP addresses and may set cookies. What must the host page avoid, and do the host's terms allow content aimed at children?
7. **Playtests.** Is the consent note in `docs/PLAYTEST.md` enough for collecting children's ages and observations from playtest families?

The audit's section 8 has the full list (18 questions) and what the privacy-policy page needs at minimum.
