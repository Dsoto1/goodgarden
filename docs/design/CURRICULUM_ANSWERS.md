# Nine questions, answered

> Written by `tools/ask_curriculum.tscn -- --write` from a made-up garden ([curriculum_sample.json](../../tools/curriculum_sample.json)) on day 52. Mathematics is at Growing and everything else at First steps. The calls behind each answer are in [CURRICULUM_DATA.md](CURRICULUM_DATA.md).

## What has this child met?

`learner.skills_with("encountered", subject)`

- **Mathematics:** Sharing equally, Sharing with some left over, Sorting by a rule, Knowing squares, triangles and circles, Counting what you see
- **Reading:** Following a list with pictures, Listening to a story
- **Writing:** Noting what you saw
- **Nature:** What plants need, Looking closely
- **Practical life:** Tending a garden, Gathering what is needed, Setting a table
- **Geography:** Following arrows on a map, North, south, east and west, Finding places by their pictures
- **Music:** Playing a tune with help, Knowing some songs
- **Scripture:** The Good Shepherd (John 10:3-4, 11, 14), heard to the end once, retold for about 3 minutes. Understanding: not known.

## What has the child shown alone?

`learner.about(skill), learner.words(skill)`

- **Sharing equally.** Did this alone on at least 3 days, in more than one kind of work or place.
- **Sharing with some left over.** Did this alone on at least 2 days.
- **Following arrows on a map.** Did this alone on one day. Another day will tell more.
- **Counting what you see.** Did this alone on one day. Another day will tell more.
- **Looking closely.** Did this alone on one day. Another day will tell more.

Worked at, but not shown alone, and why:

- **North, south, east and west.** Has worked at this. The garden can't say how much was their own. *(The Cart's Way: finished, with the board's help or in their own way.)*
- **Sorting by a rule.** Has worked at this. The garden can't say how much was their own. *(Weeding the Bean Row: some pieces came back and were moved.)*
- **Tending a garden.** Has worked at this. The garden can't say how much was their own. *(Weeding the Bean Row: finished, with the board's help or in their own way.)*
- **Noting what you saw.** Has worked at this. The garden can't say how much was their own. *(Looking Closely at a Bean Leaf: finished, with the board's help or in their own way.)*
- **Setting a table.** Has finished work with this in it. How isn't known. *(Setting the Table: finished, and how isn't known.)*

## What could the child try next?

`Lessons.try_next(map, learner, where, "math", 5)`

- **Halves and quarters of a measure.** Follows on from work already begun. For example **Filling the Bird Feeders** (there now, The Valley).
- **Counting in twos, fives and tens.** Follows on from work already begun. For example **Planting Acorns** (there now, The Valley).
- **Balancing with big and small weights.** Follows on from work already begun. For example **Honest Scales** (there now, The Village).
- **Making an amount with mixed coins.** Follows on from work already begun. For example **Buying at the Market Stall** (there now, The Village).
- **Adding within 20.** Follows on from work already begun. For example **Planting Acorns** (there now, The Valley).

These are suggestions in an order. Nothing is locked, and asking for all of them (`limit` 0) lists what usually comes later too.

## How far does mathematics reach?

`map.extent("math")`

42 skills are in the garden and 10 are only proposed. The longest way up has 8 steps.

- **Number:** Counting one by one, Counting what you see, Reading numbers to 10, Counting out a set, Counting on, Counting out several sets, Adding within 20, How many more?, *Taking away within 20 (proposed)*, Tens and ones, Adding and taking away with tens, *Reading numbers to 1,000 (proposed)*
- **Groups and sharing:** Sharing equally, Sharing with some left over, Making equal groups, Counting in twos, fives and tens, Groups of: the idea of multiplying, Multiplication facts, *Sharing undoes grouping (proposed)*
- **Fractions:** Halves and quarters of a measure, Slices of a whole, Comparing fractions, *A fraction of a set (proposed)*
- **Measuring:** Taller, shorter, heavier, lighter, Filling to a mark, Making a scale balance, Measuring with equal units, Balancing with big and small weights, How much taller?, Real units: inches, kilograms and litres, *Around and inside (proposed)*
- **Shape:** Matching shape and size, Knowing squares, triangles and circles, Turning a shape to fit, *Sides and corners (proposed)*, *Mirror halves (proposed)*
- **Pattern and order:** Carrying on a pattern, Sorting by a rule, Longer patterns, Shortest to longest, *Growing patterns (proposed)*
- **Money:** Paying in single coins, Giving change, Making an amount with mixed coins, Adding prices and keeping to a budget, Change from ten
- **Time:** Days of the week, The order of a day, Telling the hour and half hour, How long will it take?
- **Gathering and showing:** *Keeping a tally (proposed)*, *Reading a chart (proposed)*

## Which work builds “Sharing equally”?

`map.materials_for("math.groups.fair_shares")`

- **First steps:** Bread for Every Family, Hay for the Cows, The Haymakers' Lunch, Harvest Baskets, Pies for Every Friend, Collecting the Eggs (only some mornings), Setting the Table (only some mornings), Breakfast for the Crews, Apples for the Neighbours, A Picnic by the Lake, Sharing the Pies, Bread to Share, Seeds for Everyone, Gifts for Every Friend, Sharing the Work, Into the Barn, Hay for the Long Winter, Share out the bread, One for you, one for me, Share a snack
- **Growing:** Bread for Every Family, Hay for the Cows, The Haymakers' Lunch, Harvest Baskets, Pies for Every Friend, Collecting the Eggs (only some mornings), Setting the Table (only some mornings), Breakfast for the Crews, Apples for the Neighbours, A Picnic by the Lake, Sharing the Pies, Bread to Share, Seeds for Everyone, Gifts for Every Friend, Sharing the Work, Into the Barn, Hay for the Long Winter, Share out the bread, One for you, one for me, Share a snack
- **Reaching:** Hay for the Cows, The Haymakers' Lunch, Harvest Baskets, Collecting the Eggs (only some mornings), Setting the Table (only some mornings), Breakfast for the Crews, Apples for the Neighbours, A Picnic by the Lake, Bread to Share, Seeds for Everyone, Gifts for Every Friend, Sharing the Work, Into the Barn, Hay for the Long Winter, Share out the bread, One for you, one for me, Share a snack

## When and where do they appear?

`Lessons.practice(map, "math.groups.fair_shares", where)`

- **Hay for the Cows** (there now, The Farmlands)
- **Seeds for Everyone** (there now, Miss Miriam's Garden)
- **Share out the bread** (at home, any time)
- **One for you, one for me** (at home, any time)
- **Share a snack** (at home, any time)
- **Bread for Every Family** (from day 103, Bellhaven)
- **The Haymakers' Lunch** (from day 187, The Farmlands)
- **Harvest Baskets** (from day 241, The Village)

## Which work joins several subjects?

`map.joined_work(3, "younger")`

- **Planting the Orchard:** mathematics, practical life, reading, nature
- **The Winter Market:** mathematics, practical life, reading
- **Gifts from the Sea:** mathematics, practical life, reading
- **Setting Sail:** reading, mathematics, practical life
- **Supplies for the Voyage:** mathematics, practical life, reading
- **The Market Cart:** mathematics, practical life, reading
- **From Seed to Bread:** reading, mathematics, science
- **Fetching for the Tables:** mathematics, practical life, reading

## How would a parent put a unit together?

`Lessons.gather(map, {"topic": "bread", ...}, where), Lessons.look_at_unit(map, unit, where)`

Start from a topic, a theme, a skill or a Bible chapter. "Bread" gathers 20 lessons, with today's first. A parent keeps the ones they like. The sample unit, seen from this garden:

**From Seed to Bread.** Follow a loaf from the field to the table. Weigh, order, shape and share. It touches reading, mathematics, nature, science, geography, practical life, scripture.

1. **From Seed to Bread**. Put the whole journey in order first. *From day 193, Mrs. Hannah's Farmhouse. Instead: Planting the Orchard, Stooking the Sheaves, Grind the harvest wheat.*
2. **Flour from the Mill**. Sort grain from chaff and balance the flour. *There now, The Valley.*
3. **Turn the water wheel**. See the river turn the wheel. *There now, The Valley.*
4. **Watch the dough rise**. Watch real dough rise. *At home, any time.*
5. **Baking Day**. Fit each loaf in the oven. *Waits for other work first, The Village. Instead: Setting the Table, A Thank-You Card, Building a Birdhouse.*
6. **Bread to Share**. Share the bread so everyone has the same. *Its week is over. A practice page could still open the board. Instead: Hay for the Cows, Seeds for Everyone, Share out the bread.*
7. **The Leaven** (Matthew 13:33). Hear the story Jesus told about a little leaven. *There now, The Chapel.*

## How is progress told without misleading numbers?

`learner.words(skill), learner.so_far(strand, level)`

- **Sharing equally.** Did this alone on at least 3 days, in more than one kind of work or place.
- **Sharing with some left over.** Did this alone on at least 2 days.
- **Paying in single coins.** Some of their work may include this. The garden didn't keep enough to say.
- **Sorting by a rule.** Has worked at this. The garden can't say how much was their own.
- **Matching shape and size.** Some of their work may include this. The garden didn't keep enough to say.
- **Pouring with care.** You noted this at home.
- **Giving change.** Not met yet.

A count is only given for a list that can be opened: "2 of the 15 sharing lessons" is Bread to Share, Seeds for Everyone, out of Bread for Every Family, Hay for the Cows, The Haymakers' Lunch, Harvest Baskets, Pies for Every Friend, Breakfast for the Crews, Apples for the Neighbours, A Picnic by the Lake, Sharing the Pies, Bread to Share, Seeds for Everyone, Gifts for Every Friend, Sharing the Work, Into the Barn, Hay for the Long Winter.
