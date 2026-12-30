# My learning book

The child's view of the [Learning Orchard](LEARNING_ORCHARD.md) is a picture book. The owner wants a child to understand the same progress a parent can see, without learning how to navigate a diagram. [Screenshots and touch checks](../review/LEARNING_BOOK.md).

## Trying it

- In Parent Academy open **Preview learning book** on Overview, or **Settings → This device → Learning book (preview)**. The book opens in a separate autumn garden with sample work and keepsakes.
- In the sample garden, open **Backpack → My book** or tap the bluebird by the cottage and choose **Open my book**. The bluebird tree still stands by the bench. A real garden keeps its current backpack and yard. The one gate is `scripts/learning/orchard_gate.gd`.
- On desktop run `godot --path . res://tools/orchard_preview.tscn -- --who=begun` with a fresh data folder. Try `new` or `grown`, `--text=1.6`, `--level=older` or `--level=oldest`.

## What a child finds

A picture should answer the first question, the big button the next. **Numbers → Play** opens a suggested activity. **Numbers → Counting** lets a child choose for themselves. Tap a named skill to play the available activity, choose between several games or find out where to look in the village. Nothing needs a drag or pinch. **More** and **Earlier** turn the page when a list has more than six pictures. Back goes one step. **My book** returns to the cover.

| Picture | Child's title | Parent's subject |
|---|---|---|
| Basket of chicks | Numbers | Math |
| Bluebird with a letter | Words | Reading and writing |
| Ladybirds | Nature | Nature and science |
| Windmill | Places | Maps and places |
| Quilt | Making | Home and arts |
| Chapel window | Bible stories | Bible stories |

The whole picture and its words share one tap target. A flower and striped gold mean **Exploring**. A check and solid teal mean **On my own**. The count includes both. The unfilled part represents skills still to discover. A child can try any of them in any order. These are observations of work, with no ranks, deadlines or levels to earn.

The Bible page offers stories by picture, name and reference. A heart marks a story heard. Listening again leaves the number of distinct stories unchanged. Scripture and prayer have no skill fills. **Bread story** in Numbers and Words still joins **Share bread** and **Read together**.

**Scrapbook** on the cover opens work already done. **Keepsakes** opens a child's collection, where a favorite can be put on the shelf at home. A waiting gift is opened by the child. [Keepsakes and visitors](MILESTONES.md).

## Maintaining it

- `scripts/ui/orchard/learning_book.gd` groups existing curriculum strands under the same six shelves as the parent dashboard. Add new strands to `TOPICS`. Keep the number of topics per subject at six or fewer. The tests compare each list of available skills with the curriculum, including duplicates. Recommendations are chosen when a subject opens.
- `learning_tile.gd` keeps pictures proportional and uses the parent journal's progress bar. `painted_orchard.gd` lays out the cover, topic pages, stories, games and case. For new skill art, use the skill's `art` field or the existing `orchard_spot.gd` pictures. Put child-facing words in `child_name`. Keep all type live.
- `orchard_page.gd` owns practice, cancellation and return. A direct link from a keepsake opens the right page with the picture in focus. The old map lives in the diagnostic subclass `tools/orchard_map.gd`, available to the optional `--wide-orchard` probe. Child-facing links stay in the book.
- The record is the garden's own. The book uses `Learner` and `LearningRecord`, with no parallel progress or changes to saves. The separate parent preview uses sample data. Its numbers are independent of the child selected on the parent dashboard.
