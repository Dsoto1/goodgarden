# A Saturday of my own

These are captures from Godot 4.3 using a fictional garden. The choices and page turns are live controls.

![The picnic, free time and fishing on My Saturday](saturday/plan.jpg)

On a free Saturday, tap **Plan Saturday**. Tap one or two pictures in order, then **Let's go**. Tap a number to change your mind. **Free time** saves the pictures without sending a guide. It's fine to spend the whole day exploring.

The first Saturday can start with a picnic by the pond. On other Saturdays the friends might fly kites or build a snowman. Their picture only appears when they are outside for that activity. The other choices are feeding the hens, petting a lamb, fishing, making music and setting the table.

After a stop, the bluebird leaves. Nothing counts down. Tap the butterfly marked **Free time** when you want to see the second picture. Each garden remembers its own choices through the day. The plan leaves letters, parent assignments, day progression and the journal alone.

![A snowy Saturday with the snowman available](saturday/snow.jpg)

## Reopening during free time

In this Chromium touch playtest, the child chose the piano and the picnic, played a note and closed the game. On reopening, the prayer garden was still available. Only the butterfly suggested another idea.

![Free time after returning to the garden](saturday/break.jpg)

![A check by the piano with the picnic still available](saturday/remembered.jpg)

After the child tapped **Let's go**, the bluebird appeared with the path to the pond.

![The child asks for the next stop](saturday/guide.jpg)

## The bean leaves

Finishing the count puts today's observation in the save immediately. Finish talking with Miriam and tap near the plant again. You can move or tend the row without reopening the notebook. On a later day the magnifying glass is available again. If the child put it away before finishing, they can pick it up that same day.

# The birth of Jesus

Choose **The Birth of Jesus** in the chapel any time of year. In Christmas Mode the outdoor manger by the chapel offers the same story. **Later** leaves the child beside the manger.

![Starting the story from the outdoor manger with large type](saturday/crib.jpg)

## From the road to the manger

![Mary and Joseph approaching Bethlehem at sunset](saturday/road.jpg)

![The newborn Jesus in the manger](saturday/manger.jpg)

## Out in the fields

![The shepherds keeping watch by a fire](saturday/watch.jpg)

![The announcement of the Savior and the link to Luke 2:11](saturday/messenger.jpg)

![The sky fills with angels](saturday/glory.jpg)

The stars, light and short [musical response](../../assets/soundscapes/glory.ogg) accompany the telling. **Less motion** keeps the paintings still. No page turns by itself. The gold text opens the corresponding CSB reading through the verse button. The angels' praise in Luke 2:14 is retold in the narrator's words.

## Come and see

![The shepherds visit Jesus](saturday/visit.jpg)

![Mary keeps these things in her heart](saturday/heart.jpg)

![The shepherds return to the fields praising God](saturday/dawn.jpg)

Select **Figures** at any point in the telling to see the wooden figures on the same page. **Pictures** brings back the painting. The figures return when it is time to wonder and retell. There is no score or reading deadline.

![The same moment with wooden figures at large text](saturday/figures.jpg)

## Engineering notes

Godot 4.3 passed 4,947 checks at a fixed 30 fps. Content validation found no issues across 218 activities, 253 days and 10 dialogues. The browser playtest used touch events in Chromium at 768 × 576. The outdoor manger and the painting switch were also checked in the native game at 1024 × 768 with enlarged text.

The two painting sheets together occupy about 1 MB in the Web package. Keep their import settings alongside the WebP files. Only the Nativity workspace creates the picture controls. The original strings and bells cue was synthesized offline so it does not need to be built when the angels appear. The [review script](ATRIUM_STORIES.md#3-the-birth-of-jesus-luke-21-20) contains the retelling and CSB references for editorial and theological review.

## Checks for the next playtest

- Try one idea, two ideas and a day with no plan. Reload in free time. The second stop should still be waiting, with no guide until requested. Turn off the guide bird and try again.
- Start a song preview. The music choice stays open until the child plays a key. Return to the garden, try a second stop, then sleep. Sunday keeps its own routine.
- Look at the bean leaves on a second visit after talking to Miriam, including a close and reopen right after the correct count. Try the longer notebook with the ant too.
- In Christmas Mode, use **Later**, then reopen the manger. Check **Back**, a verse, **Figures**, **Pictures**, the final wondering and the return to the chapel yard. Check the timing of the music with read-aloud both on and off.
- Check the largest text, touch targets, first page transition and music on an actual tablet. The in-game captures and browser touch test use software rendering. They cannot establish frame rate on a child's device.
