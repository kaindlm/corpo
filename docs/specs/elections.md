# Elections

Goal: a second use for calm districts and media, and a way to win without buying the whole city. Matt approved the design on 2026-12-28. The numbers below live in `game/sim/rules.gd`.

- Influence comes in at 2 a quarter, plus 1 for each media level.
- The city votes at the end of Q6, Q12 and Q18, one vote per resident. Residents of a district below 50 anger vote for its owner. Independent and protesting districts are undecided.
- Each corp chooses how much of its influence to spend: nothing, half or all of it. The choice stays until it is changed. Undecided votes split by how much each corp spends, and neither sees the other's choice.
- Half of the vote wins city hall, which adds 10% income until the next election. Winning all three elections with at least 60% wins the game.
- A war can be fought for votes. Winning it moves 10% of the next vote.
- The rival gathers and spends influence under the same rules.

Limits: no laws to choose at city hall, and influence has no other use.

Done when: an alert announces each election and another gives the result; the player can choose what to spend on the screen; saved games keep city hall and landslides; and the rules hold for both corps.

How to test: play one game to the end on a phone and contest at least one election. Automated tests cover the count, the rival, the screen and the landslide win.
