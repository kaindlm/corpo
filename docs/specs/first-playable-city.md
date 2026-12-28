# First playable city

Goal: a full game of about half an hour in one city, against one rival corp, to find out whether squeezing a city for profit is fun.

Each turn is a fiscal quarter with five steps: go through the alerts, squeeze (service tiers), invest (districts and research), scheme against the rival, end the turn. The rival uses the same actions, costs and limits.

- Nine districts on a 3 by 3 map. You start with two, the rival with two, and five are for sale. Six industries affect the districts next to them.
- Each district sells its service at one of four tiers. Higher tiers earn more and raise anger. At 50 anger people protest, at 75 they strike, and at 100 the district throws its owner out.
- The board sets an income target every four quarters. Miss three and you are fired.
- You win by owning six districts, by leaving the rival with none, or by having the higher value after quarter 24. The rival can win the same ways.

Limits: no wars, merc teams, elections, fusion, hidden tech, wandering citizens to tap (each district has one resident who speaks) or difficulty levels yet. Landscape only, since 2026-12-28. There are two corps to choose from. All numbers are first guesses, checked by simulated games and not yet by people.

Done when: a game can be played from corp choice to an ending on a phone; every alert can be cleared; the rival buys, upgrades, researches and schemes under the player's rules; closing the app mid-game loses nothing; and in simulated games neither always squeezing hardest nor never squeezing beats adjusting the tiers.

How to test: install `corpo-debug.apk`, play one game to the end, and note where turns feel empty or choices feel obvious. Close the app in the middle once. Automated tests cover the rules, the rival, saving and the main buttons.
