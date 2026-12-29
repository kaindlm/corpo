# City look and advisor

Goal: the playable city gets the gritty blocks from `art/samples/gritty_block`, and the advisor says when the player is short of something. Neither changes a rule or a number. Matt asked for both in one build on 2026-12-29. The advisor's ten lines and the reshaped head are Claude's draft until Matt has seen them in the game.

## City

- Each district is four blocks, with homes in some of the 30 building looks. Its income level picks the group, so squeezing people visibly drags a neighborhood down. An upgrade also changes the look.
- A plot without buildings is an empty lot. The outline has the owner's color, and the billboards in Lagoon's and Ninth Bridge's districts run their own ads.
- Police with flashing lights arrive when people protest. In a strike the block goes dark.
- Zooming out swaps in simpler buildings. The blocks around the nine districts are scenery and can't be tapped.
- When a phone stays under 40 frames a second, the city drops detail in up to three steps and keeps the districts themselves.

## Advisor

- A hologram of a woman in the corp's color comes up above the turn button, says one line in text, and leaves after about three seconds or on a tap.
- It comes up when the player taps a dimmed action, and names the first thing that is missing. Missing costs turn amber.
- Only a power shortage and an idle lab bring it up by itself, once each time they start.
- It gives no advice on strategy, as Matt asked. `walkthrough.md` covers what it shows in a first game.

Limits: no voice, no fires or ambulances, and only three of the company buildings. `living-map.md` covers what moves through the city.

Done when:

- Every district's look follows its income level, level and mood.
- Every dimmed action on a panel has a line, and the words match the ones the lips were filmed with.
- The advisor never covers a panel or the turn button.
- The city runs smoothly on Matt's phone. Nobody has measured it there in the game yet.

How to test: install `corpo-debug.apk`, tap a dimmed action, squeeze one district for several quarters and watch it change, and zoom all the way in and out. Say if the map stutters.
