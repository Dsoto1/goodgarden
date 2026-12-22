# Storybook interface

Godot 4.3 captures with a fictional garden and sample lines. The village behind the conversation is the live 3D scene. The sample words demonstrate the layout and are not additional quests.

## Backpack

![Fern's unlocked backpack](storybook/satchel.jpg)

The four pockets follow existing unlocks. A covered pocket has no action. The teal X, the outer leather and Back dismiss the bag. The player waits while the bag is open.

## Journal

![Journal with two sample entries](storybook/spread.jpg)

The left page selects a garden, lamb, cottage or chapel illustration. The right page scrolls through the existing records. The arrows turn days with entries, including today. Try the discoveries page and a long family letter.

## Conversation

![Miss Miriam's dialogue](storybook/talk.jpg)

Miriam has a portrait. The shared ribbon and paper work for other speakers as well. Large text gets the portrait space back. Replies and choices keep their original words and actions.

## Claude's tablet pass

Compare the same fictional garden on the branch and its base, ec5d2a6. Use a separate browser profile. Record device, OS, browser, quality tier and revision in [the tablet notes](../TABLETS.md). Label simulation explicitly.

1. Compare first and repeat open times for Backpack, Journal and Music. Check the first note after opening Music. Repeat the cycle ten times and inspect memory and delays.
2. Test 4:3 and widescreen landscape with default and maximum text. Try a long nickname, long replies, read-aloud, hold to hear and reduced motion. Tap artwork edges, scroll a long day, turn pages and go back. Check for missed taps and accidental walks.
3. Verify both covered pockets in a new garden, unlock Map and opt a test family in and out. Close each board to a moving world, including Music and Map reached through the bag. Reopen a saved garden.
4. Keep measurements separate from fixes. Report reproducible issues and use a separate branch for changes. Coordinate release against the latest main.

The two opaque boards suppress the viewport's hidden 3D draw. No camera capture is needed. Ten imported textures measured 688,708 bytes in Godot 4.3 with the checked-in WebP import settings. This is compressed asset size, not GPU memory or a browser timing measurement.
