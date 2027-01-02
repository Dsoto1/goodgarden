# The activity table

[Little builders and animal homes](LITTLE_BUILDERS.md) shows a hedgehog crossing the finished bridge, the new workbench and animal groups at play.

See [The potting bench and the pantry](ILLUSTRATED_LESSONS.md) for the 2 January watering, planting, measuring, pouring and weighing update. The earlier gallery below records the previous boards.

Godot 4.3 captures at 1024 × 768, with reduced motion on. These are the game boards in a separate activity workspace. In the village the world is behind the board.

| At the bakery | In the grove |
| --- | --- |
| ![One round loaf on the pale baking stone and seven matching spaces](activity-art/bakery.jpg) | ![A maple leaf placed by tapping the illustrated paper tag](activity-art/leaves.jpg) |
| A pale baking stone keeps even the back row visible. Each empty space uses its own loaf's silhouette. | A child can tap a leaf, then the matching picture on the label. Filling a basket leaves the clue visible. |

| Under the magnifying glass | At the abbey |
| --- | --- |
| ![Five spots seen through the glass on a bean leaf](activity-art/nature.jpg) | ![A meadow and a pond for the flower visitors and water creatures](activity-art/meadow.jpg) |
| The glass and picture share one leaf. The number of spots follows the question. | A pond, sky and meadow are painted without animals. Every animal the child sees is a piece. |

| By the water | Out to sea |
| --- | --- |
| ![Fish, crabs and shells with a willow basket, pot and clear blue water](activity-art/catch.jpg) | ![Sequencing cards including a coil of rope, anchor and boat](activity-art/harbor.jpg) |

| At the workshop | In the orchard |
| --- | --- |
| ![Mr. Amos's table plan, ruler, saw, hammer and paint](activity-art/workshop.jpg) | ![The five stages from seeds to fruit on a tree](activity-art/orchard.jpg) |

## Checks to repeat

- Render every step of the 225 activities in a disposable garden. The day 11 pass covered 248 steps on each setting, younger at 16∶9 and older at 4∶3 with larger text. This samples one day of activities that vary by day. Review the sorting piles, captions and tablet margins, including the older mill board with three bins.
- Tap a maple leaf, then the little leaf on the paper tag. Try placing bread on a matching oven space and tap the ladybird to move the lens. The captures above include the results of simulated screen touches.
- Run the Godot suite. [The activity checks](../../tests/activity_art.gd) include all four bakery tasks at both levels, the leaf tag, separation of painted regions and the shared texture budget.
- On a physical tablet, check first opening and reopening a busy sorting board, sliding a finger across the pieces and counting the smallest marks under the glass. The software renderer cannot measure these on the device.

## Art budget

Five sheets contain 80 individual illustrations. The other three files contain four nature scenes, two work surfaces and a bakery oven. The eight imported textures total 1,030,248 bytes in the local Godot import. This is the gross asset size before removing the previous food snapshots and two backgrounds from exports. The original files remain in the repository.

The board loads the paintings it uses and keeps shared references across activities. Nothing is added to the startup list. The soil speckles and wicker weave are baked into the paintings. The board draws a basket with two texture draws for the shadow and the basket. Geometry still draws accurate tool markings, units, cutlery, pattern shapes, coin values and counting dots. The chapel keeps its story art and felt.
